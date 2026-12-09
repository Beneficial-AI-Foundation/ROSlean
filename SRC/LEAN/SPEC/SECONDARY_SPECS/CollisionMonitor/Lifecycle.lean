import SPEC.DEFS.CollisionMonitor.Approach
import SPEC.DEFS.CollisionMonitor.Basic
import SPEC.DEFS.CollisionMonitor.Bits
import SPEC.DEFS.CollisionMonitor.Convert
import SPEC.DEFS.CollisionMonitor.FFI
import SPEC.DEFS.CollisionMonitor.Fast
import SPEC.DEFS.CollisionMonitor.Geometry
import SPEC.DEFS.CollisionMonitor.Lifecycle
import SPEC.DEFS.CollisionMonitor.Margin
import SPEC.DEFS.CollisionMonitor.NoClock
import SPEC.DEFS.CollisionMonitor.Trace

set_option linter.unusedVariables false
set_option linter.style.longLine false

/-!
# Secondary specs: `CollisionMonitor.Lifecycle`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Lifecycle` under the same name, and the proof is
tied to this statement in
`ROSlean.Verified.Secondary.CollisionMonitor.Lifecycle`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. Only a command is answered: lifecycle transitions, scans
and shape messages publish nothing. -/
def output_of_not_cmd : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (h : ∀ now v scanPts zoneVerts claims, e ≠ .cmd now v scanPts zoneVerts claims),
    (step cfg st e).2 = .silent

/-- SECONDARY SPEC. **Processed (iff).** The output of an event is not
`silent` iff the event is a command, the node is active and the command is
finite. The output is then the `answer` of `output_cmd`, with the velocity of
`velocity_cmd` and the report of `report_cmd`. -/
def processed_iff : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event),
    (step cfg st e).2 ≠ .silent ↔
      ∃ now v scanPts zoneVerts claims, e = .cmd now v scanPts zoneVerts claims ∧ st.phase =
          .active ∧
        v.finite = true

/-- SECONDARY SPEC. **Inactive.** While the node is not active the output of
every event is `silent`. (A command then also leaves the state unchanged:
`step_cmd_of_not_active`.) -/
def output_of_not_active : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event) (h : st.phase ≠ .active),
    (step cfg st e).2 = .silent

/-- SECONDARY SPEC. The phase follows the lifecycle events alone: not scans,
not shapes, not commands, not the configuration. -/
def step_phase : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event),
    (step cfg st e).1.phase = nextPhase st.phase e

/-- SECONDARY SPEC. `configure` leads from unconfigured to inactive and
changes nothing in any other phase; nothing is published. -/
def step_configure : Prop :=
  ∀ (cfg : Config) (st : State),
    step cfg st .configure =
      (if st.phase = .unconfigured then { st with phase := .inactive } else st, .silent)

/-- SECONDARY SPEC. Activation publishes nothing and changes nothing
but the phase. -/
def step_activate : Prop :=
  ∀ (cfg : Config) (st : State),
    step cfg st .activate =
      (if st.phase = .inactive then { st with phase := .active } else st, .silent)

/-- SECONDARY SPEC. Deactivation resets the record of published zeros
and the previous report; the stored scan, the shapes and the stop stamp stay. -/
def step_deactivate : Prop :=
  ∀ (cfg : Config) (st : State),
    step cfg st .deactivate =
      (if st.phase = .active then
          { st with phase := .inactive, prevZero := false, prevReport := .normal }
        else st, .silent)

/-- SECONDARY SPEC. Cleanup discards the stored scan and every shape. -/
def step_cleanup : Prop :=
  ∀ (cfg : Config) (st : State),
    step cfg st .cleanup =
      (if st.phase = .inactive then
          { st with phase := .unconfigured, scan := none,
                    shapes := st.shapes.map (fun _ => none) }
        else st, .silent)

/-- SECONDARY SPEC. `shutdown` leads to `finalized` from every phase; nothing
is published. -/
def step_shutdown : Prop :=
  ∀ (cfg : Config) (st : State),
    step cfg st .shutdown = ({ st with phase := .finalized }, .silent)

/-- SECONDARY SPEC. A scan is stored while the node is inactive
or active, and nothing else changes; nothing is published. -/
def step_scan : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (s : Scan),
    step cfg st (.scan now s) =
      (if st.phase = .inactive ∨ st.phase = .active then { st with scan := some s } else st,
        .silent)

/-- SECONDARY SPEC. What `placeVerts` accepts: every vertex, rounded to the
millimetre, lies within the coordinate limit of `Shape.ok`; the result is the
rounded vertices, in order. -/
def placeVerts_eq_some_iff : Prop :=
  ∀ (verts : List Coords) (ps : List Point),
    placeVerts verts = some ps ↔
      (∀ v ∈ verts, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
        ps = verts.map vertexPointMm

/-- SECONDARY SPEC. **Shape accepted (iff), the decision.** A polygon message
for zone `k` installs the entry `sh` iff

* the node is inactive or active; * zone `k` exists and is a topic zone; *
the shim handed over the vertices in the base frame: `verts = some vs` (if
the message is in another frame, its transform was found); * there are at
least three of them;

and `sh` is

* the shape (whether the frame is foreign, and the rounded vertices), if every
vertex, rounded to the millimetre, lies within the coordinate limit of
`Shape.ok`, which a coordinate that is not finite never does
(`vertexCoordMm_finite_of_lt` in `Margin.lean`); * the mark of an unusable
message otherwise (ND6, `TopicShape.unusableMark`: no vertices; the zone then
demands its action, `triggered_of_unusable`). -/
def acceptShape_eq_some_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape),
    acceptShape cfg st k verts foreign = some sh ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        (((∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
            sh = ⟨foreign, vs.map vertexPointMm, false⟩) ∨
          ((¬ ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
            sh = TopicShape.unusableMark))

/-- SECONDARY SPEC. **Shape accepted: the state.** An accepted message
replaces entry `k` of the shapes by the new shape; nothing else changes: not
the other entries, not the scan, the record of zeros, the stop stamp, the
previous report, the phase. Nothing is published. -/
def step_shape_of_accepted : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape)
      (h : acceptShape cfg st k verts foreign = some sh),
    step cfg st (.shape k verts foreign) =
      ({ st with shapes := st.shapes.set k (some sh) }, .silent)

/-- SECONDARY SPEC. A message that is not accepted changes nothing. -/
def step_shape_of_refused : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (h : acceptShape cfg st k verts foreign = none),
    step cfg st (.shape k verts foreign) = (st, .silent)

/-- SECONDARY SPEC. The refresh neither gives a zone a shape nor takes one
away. -/
def refreshShapes_getD_eq_none_iff : Prop :=
  ∀ (cfg : Config)
      (shapes : List (Option TopicShape))
      (zoneVerts : List (Option (List Coords)))
      (k : Nat),
    (refreshShapes cfg shapes zoneVerts).getD k none = none ↔ shapes.getD k none = none

/-- SECONDARY SPEC. A shape received in the base frame is never moved. -/
def refresh_of_base : Prop :=
  ∀ (sh : TopicShape) (verts : Option (List Coords)) (h : sh.foreign = false),
 sh.refresh verts = sh

/-- SECONDARY SPEC. Without a transform (the command carries no vertices
for the zone) the vertices stay where they were. -/
def refresh_of_no_transform : Prop :=
  ∀ (sh : TopicShape),
 sh.refresh none = sh

/-- SECONDARY SPEC. A shape received in another frame follows that frame:
when the command carries as many vertices as the shape has, all within the
coordinate limit, they become its current vertices, rounded to the millimetre. -/
def refresh_of_foreign : Prop :=
  ∀ (sh : TopicShape)
      (vs : List Coords)
      (h : sh.foreign = true)
      (hlen : vs.length = sh.current.length)
      (hr : ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true),
    (sh.refresh (some vs)).current = vs.map vertexPointMm

/-- SECONDARY SPEC. Vertices that are refused (one of them is not within the
coordinate limit, or they are not as many as the shape has) leave the shape as
it is. -/
def refresh_of_refused : Prop :=
  ∀ (sh : TopicShape)
      (vs : List Coords)
      (h : placeVerts vs = none ∨ vs.length ≠ sh.current.length),
 sh.refresh (some vs) = sh

/-- SECONDARY SPEC. **No shape: not triggered.** A topic zone for which the
shapes hold no entry is not triggered by any points, whatever its `minPoints`. -/
def not_triggered_of_no_shape : Prop :=
  ∀ (cfg : Config)
      (shapes : List (Option TopicShape))
      (k : Nat)
      (z0 z : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hn : shapes.getD k none = none)
      (hz : (cfg.withShapes shapes).zones[k]? = some z)
      (pts : List Point),
 z.triggered pts = false

/-- SECONDARY SPEC. **No shape: no action names the zone.** If zone `k` is a
topic zone and the state holds no shape for it, no command, whatever it
carries, is answered with a stop or a slowdown by zone `k`. This is upstream's
behaviour and it is **not** fail-safe: a stop zone without shape does
not stop. -/
def evaluate_of_no_shape : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none),
    evaluate cfg st now scanPts zoneVerts claims ≠ .stopZone k ∧
      ∀ r, evaluate cfg st now scanPts zoneVerts claims ≠ .slowdown k r

/-- SECONDARY SPEC. **No shape: no output names the zone.** If zone `k` is a
topic zone and the state holds no shape for it, the output for any event
carries neither a velocity action nor a report that names zone `k`. -/
def output_of_no_shape : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none),
    (step cfg st e).2.velocity ≠ some (.stopZone k) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.slowdown k r)) ∧
      (step cfg st e).2.report ≠ some (.stop k) ∧
      (step cfg st e).2.report ≠ some (.slowdown k)

/-- SECONDARY SPEC. After a message that installed the mark, the state holds
it for zone `k` (if the state has an entry for zone `k`, as every reachable
state has: `Inv.len`). -/
def step_shape_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape)
      (h : acceptShape cfg st k verts foreign = some sh)
      (hk : k < st.shapes.length),
    shapeUnusable (step cfg st (.shape k verts foreign)).1.shapes k = sh.unusable

/-- SECONDARY SPEC. **What a topic zone with an entry does (iff).** It is
triggered iff it is enabled and either the entry is the mark of an unusable
message, or at least `minPoints` of the points are inside the polygon of the
entry's vertices (with the margin of D4). -/
def triggered_withShape_iff : Prop :=
  ∀ (z0 : Zone) (t : TopicShape) (pts : List Point) (h : z0.shape = .topic),
    (z0.withShape (some t)).triggered pts = true ↔
      z0.enabled = true ∧
        (t.unusable = true ∨ z0.minPoints ≤ pts.countP (Shape.polygon t.current).contains)

/-- SECONDARY SPEC. **A zone with the mark is triggered exactly while it is
enabled**, whatever the points (also with none) and whatever `minPoints`. -/
def triggered_of_unusable : Prop :=
  ∀ (z0 : Zone)
      (t : TopicShape)
      (pts : List Point)
      (h : z0.shape = .topic)
      (hu : t.unusable = true),
    (z0.withShape (some t)).triggered pts = z0.enabled

/-- SECONDARY SPEC. The zone in force for a topic zone whose entry in the
state is the mark: triggered exactly while the zone is enabled. The refresh at
a command does not change this (`shapeUnusable_refreshShapes`). -/
def liveZone_triggered_of_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (z0 z : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hu : shapeUnusable st.shapes k = true)
      (hz : (liveConfig cfg st zoneVerts claims).zones[k]? = some z)
      (pts : List Point),
    z.triggered pts = z0.enabled

/-- SECONDARY SPEC. **An enabled stop zone with the mark stops every
command.** If zone `k` is an enabled stop zone fed by a topic and the state
holds the mark of an unusable message for it, the action demanded for any
command is a stop: by a stop zone (zone `k` or an earlier triggered one),
or for an invalid source. No hypothesis on the scan, the coordinates, the
clock or `source_timeout`. -/
def evaluate_isStop_of_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (ha : z0.action = .stop)
      (he : z0.enabled = true)
      (hu : shapeUnusable st.shapes k = true),
    (evaluate cfg st now scanPts zoneVerts claims).isStop = true

/-- SECONDARY SPEC. **… and every velocity published is zero.** Under the same
hypotheses, whatever event comes next: if a velocity is published for it, it
is a stop. (A repeated zero may be withheld, as any stop.) -/
def output_of_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (ha : z0.action = .stop)
      (he : z0.enabled = true)
      (hu : shapeUnusable st.shapes k = true)
      (a : Action)
      (h : (step cfg st e).2.velocity = some a),
 a.isStop = true

/-- SECONDARY SPEC. **The mark stays** until a polygon message for that zone
or a cleanup: no other event sets or removes it. (A message for zone `k` that
is ignored, for instance one with two points, leaves it too:
`step_shape_of_refused`.) -/
def step_keeps_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (hs : ∀ verts foreign, e ≠ .shape k verts foreign)
      (hc : e ≠ .cleanup),
    shapeUnusable (step cfg st e).1.shapes k = shapeUnusable st.shapes k

/-- SECONDARY SPEC. The lifecycle invariants hold in the state the monitor
starts in. -/
def inv_init : Prop :=
  ∀ (cfg : Config),
 Inv cfg (State.init cfg)

/-- SECONDARY SPEC. **The invariants are kept by every event.** -/
def inv_step : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event) (h : Inv cfg st),
    Inv cfg (step cfg st e).1

/-- SECONDARY SPEC. **After activation.** If the node is inactive, with no
zero on record and the previous report `normal` (as in every reachable
inactive state: `Inv.quiet`), then after `activate` it is active, and a finite
command that comes next is answered with a velocity, also when that velocity
is zero: a stop is never withheld right after an activation. Its report is
published unless it is `normal`. -/
def after_activation : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .inactive)
      (hq : st.prevZero = false)
      (hr : st.prevReport = .normal)
      (hf : v.finite = true),
    (step cfg st .activate).1.phase = .active ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims) ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg st now scanPts zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg st now scanPts zoneVerts claims).report v)

/-- SECONDARY SPEC. The same for a reachable state: the invariant supplies the
two hypotheses on the record. -/
def after_activation_of_inv : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hinv : Inv cfg st)
      (hp : st.phase = .inactive)
      (hf : v.finite = true),
    (step cfg st .activate).1.phase = .active ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims) ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg st now scanPts zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg st now scanPts zoneVerts claims).report v)

end ROSlean.CollisionMonitor.Spec
