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
# Secondary specs: `CollisionMonitor.Trace`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Trace` under the same name, and the proof is tied to
this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Trace`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. Running two sequences one after the other. -/
def run_append : Prop :=
  ∀ (cfg : Config) (st : State) (es es' : List Event),
    run cfg st (es ++ es') =
      ((run cfg (run cfg st es).1 es').1,
        (run cfg st es).2 ++ (run cfg (run cfg st es).1 es').2)

/-- SECONDARY SPEC. One more event: the new state and the new output are those
of `step` in the state reached so far. -/
def run_concat : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event) (e : Event),
    run cfg st (es ++ [e]) =
      ((step cfg (run cfg st es).1 e).1,
        (run cfg st es).2 ++ [(step cfg (run cfg st es).1 e).2])

/-- SECONDARY SPEC. The `n`-th output, given the `n`-th event. -/
def run_output : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event) (n : Nat) (e : Event) (h : es[n]? = some e),
    (run cfg st es).2[n]? = some (step cfg (run cfg st (es.take n)).1 e).2

/-- SECONDARY SPEC. **Only processed commands are answered.** If position `n`
of a run has an output other than `silent`, the event there is a finite
command and the node was active when it arrived. -/
def run_processed : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (n : Nat)
      (o : Output)
      (h : (run cfg st es).2[n]? = some o)
      (ho : o ≠ .silent),
    ∃ now v scanPts zoneVerts claims, es[n]? = some (.cmd now v scanPts zoneVerts claims) ∧
      (run cfg st (es.take n)).1.phase = .active ∧ v.finite = true

/-- SECONDARY SPEC. The phase after a run is a function of the phase before it
and the lifecycle events in it. -/
def run_phase : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event),
    (run cfg st es).1.phase = phaseAfter st.phase es

/-- SECONDARY SPEC. The invariants hold after any run from a state in which
they hold. -/
def run_inv : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event) (h : Inv cfg st),
    Inv cfg (run cfg st es).1

/-- SECONDARY SPEC. **Lifecycle invariants.** Every state reachable from
start-up satisfies `Inv`. -/
def reachable_inv : Prop :=
  ∀ (cfg : Config) (es : List Event),
 Inv cfg (run cfg (State.init cfg) es).1

/-- SECONDARY SPEC. After any run, over any events, the stored scan is the one
in force. Commands and shape messages do not touch it. -/
def run_scan : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event),
    (run cfg st es).1.scan = lastScan es st.phase st.scan

/-- SECONDARY SPEC. The scan in force after two stretches of events is the one
found by scanning the second stretch, starting from the phase and the scan the
first stretch left behind. -/
def lastScan_append : Prop :=
  ∀ (es es' : List Event) (p : Phase) (d : Option Scan),
    lastScan (es ++ es') p d = lastScan es' (phaseAfter p es) (lastScan es p d)

/-- SECONDARY SPEC. The points tested after any events since start-up, from
the history alone (R5 to R8, N27). -/
def run_sourcePoints_eq_some_iff : Prop :=
  ∀ (cfg : Config)
      (es : List Event)
      (now : Nat)
      (scanPts : Option (List Coords))
      (pts : List Point),
    sourcePoints cfg (run cfg (State.init cfg) es).1 now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ lastScan es .unconfigured none = none ∧
        cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, lastScan es .unconfigured none = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ s.fits c = true ∧ pts = s.points c) ∨
          (NoScanPoints (run cfg (State.init cfg) es).1 scanPts ∧ cfg.sourceTimeout = 0 ∧
            pts = [])))

/-- SECONDARY SPEC. A stop or slowdown zone with a fixed shape stands in the
zones in force as it is configured, in every state. (An approach zone stands
there with the claim the state holds for it.) -/
def liveConfig_of_fixed : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (z : Zone)
      (s : Shape)
      (hz : cfg.zones[k]? = some z)
      (hs : z.shape = .fixed s)
      (hna : z.isApproach = false),
    (liveConfig cfg st zoneVerts claims).zones[k]? = some z

/-- SECONDARY SPEC. An event other than a shape message for zone `k` does not
give zone `k` a shape. -/
def step_no_shape : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (hn : st.shapes.getD k none = none)
      (he : ∀ verts foreign, e ≠ .shape k verts foreign),
    (step cfg st e).1.shapes.getD k none = none

/-- SECONDARY SPEC. **No shape, over a run.** From a state that holds no shape
for zone `k`, over events none of which is a shape message for zone `k`, the
state still holds none. (An accepted shape message for zone `k` is the only
way to give it one; a cleanup is the only way to take it away.) -/
def run_no_shape : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (k : Nat)
      (hn : st.shapes.getD k none = none)
      (he : ∀ e ∈ es, ∀ verts foreign, e ≠ .shape k verts foreign),
    (run cfg st es).1.shapes.getD k none = none

/-- SECONDARY SPEC. A reachable unconfigured state holds no shape: at start-
up, and after every cleanup that took effect. -/
def no_shape_of_unconfigured : Prop :=
  ∀ (cfg : Config) (st : State) (k : Nat) (hinv : Inv cfg st) (hp : st.phase = .unconfigured),
 st.shapes.getD k none = none

/-- SECONDARY SPEC. The mark of an unusable message for zone `k` is neither
set nor removed by events among which there is no polygon message for zone `k`
and no cleanup. -/
def run_keeps_unusable : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (k : Nat)
      (he : ∀ e ∈ es, (∀ verts foreign, e ≠ .shape k verts foreign) ∧ e ≠ .cleanup),
    shapeUnusable (run cfg st es).1.shapes k = shapeUnusable st.shapes k

/-- SECONDARY SPEC. R15: a processed command for which zero is demanded, after
a command for which it was not, starts a period of zero: it is published, and
the stop stamp becomes its time. -/
def step_zero_start : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (t : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hact : st.phase = .active)
      (hf : v.finite = true)
      (hp : st.prevZero = false)
      (hz : (evaluate cfg st t scanPts zoneVerts claims).yieldsZero v =
        true),
    (step cfg st (.cmd t v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st t scanPts zoneVerts claims) ∧
      (step cfg st (.cmd t v scanPts zoneVerts claims)).1.prevZero = true ∧
      (step cfg st (.cmd t v scanPts zoneVerts claims)).1.stopStamp = t ∧
      (step cfg st (.cmd t v scanPts zoneVerts claims)).1.phase = .active

/-- SECONDARY SPEC. An event that is neither a command nor a `deactivate`
leaves the record of zeros (R15) alone. -/
def step_zero_record : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (hc : ∀ now v scanPts zoneVerts claims, e ≠ .cmd now v scanPts zoneVerts claims)
      (hd : e ≠
        .deactivate),
    (step cfg st e).1.prevZero = st.prevZero ∧ (step cfg st e).1.stopStamp = st.stopStamp

/-- SECONDARY SPEC. R15: during a period of zero the record does not move. If
the previous demanded velocity was zero, no `deactivate` occurs in `mid`, and
every velocity action published during `mid` yields zero for its command, then
afterwards the previous demanded velocity is still zero and the stop stamp is
unchanged. Scans, shape messages, other lifecycle events, ignored commands and
commands whose velocity is withheld may occur in `mid`. -/
def run_zero_streak : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (mid : List Event)
      (hp : st.prevZero = true)
      (hd : ∀ e ∈ mid, e ≠ .deactivate)
      (hz : ∀ (j now : Nat) (v : Twist) (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (o : Output) (a : Action), mid[j]? = some (.cmd now v scanPts zoneVerts claims) →
      (run cfg st mid).2[j]? = some o → o.velocity = some a → a.yieldsZero v = true),
    (run cfg st mid).1.prevZero = true ∧ (run cfg st mid).1.stopStamp = st.stopStamp

/-- SECONDARY SPEC. **A withheld velocity follows a published zero.** In any
run from start-up, over events of all kinds, if a command is processed and
gets no velocity (the output is `answer none _`), then the velocity published
last before it was a zero: an earlier command was answered with an action that
yields zero for it (a stop, a zero command passed on, or a zero ratio), and no
velocity has been published since (`ZeroPublishedLast`, which says nothing
about lifecycle transitions in between).

This is what the robot's base has received when the node withholds under R15,
also when the cause of the zero changes in between: after a zero command has
been repeated for longer than `stop_pub_timeout`, an obstacle that enters a
stop zone together with a non-zero command gets no velocity message, not a
stop message; the last message the base received is the earlier zero. A base
that holds its last command stays stopped; a base that needs a fresh zero to
stay stopped needs its own watchdog (SPEC, A3). -/
def run_withheld_last_published_zero : Prop :=
  ∀ (cfg : Config)
      (es : List Event)
      (n : Nat)
      (rep : Option Report)
      (hs : (run cfg (State.init cfg) es).2[n]? = some (.answer none rep)),
    ZeroPublishedLast cfg es n

end ROSlean.CollisionMonitor.Spec
