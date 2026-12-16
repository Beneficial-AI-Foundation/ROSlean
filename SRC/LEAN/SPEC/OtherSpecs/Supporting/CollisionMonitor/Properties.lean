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
# Supporting specs: `CollisionMonitor.Properties`

A *supporting spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the main specs are in
`MainSpecs`. Each statement below is proved in
`ROSlean.CollisionMonitor.Properties` under the same name, and the proof is
tied to this statement in
`ROSlean.Verified.OtherSpecs.Supporting.CollisionMonitor.Properties`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SUPPORTING SPEC. `evaluate` reads the state only through the stored scan
and the shapes. -/
def evaluate_congr : Prop :=
  ∀ (cfg : Config)
      (st st' : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (h : st.scan = st'.scan)
      (hs : st.shapes = st'.shapes),
    evaluate cfg st now scanPts zoneVerts claims = evaluate cfg st' now scanPts zoneVerts claims

/-- SUPPORTING SPEC. **When a stop for an invalid source is demanded.**
Iff the source is invalid: enabled, with a non-zero timeout, and no scan
stored, or the stored scan too old, or no usable coordinates for it. -/
def evaluate_eq_stopSource_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ↔ SourceInvalid cfg st now scanPts

/-- SUPPORTING SPEC. **When a stop by zone `k` is demanded.** Iff the
source is valid and `k` is the first stop zone triggered by the points tested. -/
def evaluate_eq_stopZone_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .stopZone k ↔
      ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k

/-- SUPPORTING SPEC. **When a slowdown by ratio `r`, named after zone `k`, is
demanded.** Iff the source is valid, no stop zone is triggered, and
`k` is the first triggered slowdown zone with the smallest ratio pattern, `r`,
which is below the pattern of 1.0. -/
def evaluate_eq_slowdown_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ↔
      ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r

/-- SUPPORTING SPEC. **When an approach by ratio `r`, named after zone `k`, is
demanded.** Iff the source is valid, no stop zone is triggered, and
`k` is an approach zone and the first zone that demands the smallest ratio
pattern, `r`, which is below the pattern of 1.0. -/
def evaluate_eq_approach_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .approach k r ↔
      ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

/-- SUPPORTING SPEC. **When the command is left alone.** Iff the source
is valid, no stop zone is triggered, and no zone demands a ratio below 1: no
slowdown zone with a ratio below 1 is triggered, and no approach zone that is
enabled and has a shape is triggered or has a claim other than 1.0. -/
def evaluate_eq_pass_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    evaluate cfg st now scanPts zoneVerts claims = .pass ↔
      ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        NoSlowdown (liveConfig cfg st zoneVerts claims).zones pts

/-- SUPPORTING SPEC. A refresh keeps the mark of an unusable message. -/
def refresh_unusable : Prop :=
  ∀ (sh : TopicShape) (verts : Option (List Coords)),
    (sh.refresh verts).unusable = sh.unusable

/-- SUPPORTING SPEC. The refresh at a command neither sets nor removes the mark
of an unusable message (ND6). -/
def shapeUnusable_refreshShapes : Prop :=
  ∀ (cfg : Config)
      (shapes : List (Option TopicShape))
      (zoneVerts : List (Option (List Coords)))
      (k : Nat),
    shapeUnusable (refreshShapes cfg shapes zoneVerts) k = shapeUnusable shapes k

/-- SUPPORTING SPEC. **A processed command.** In the active phase a finite
command changes the state and is answered as follows, with `a` the demanded
action. -/
def step_cmd : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    step cfg st (.cmd now v scanPts zoneVerts claims) =
      ({ st with
          shapes := shapesAfter cfg st now scanPts zoneVerts
          prevZero := (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v
          stopStamp :=
            if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v && !st.prevZero then now
            else st.stopStamp
          prevReport := (evaluate cfg st now scanPts zoneVerts claims).report v },
        .answer
          (if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v && st.prevZero &&
              decide (st.stopStamp + cfg.stopPubTimeout < now) then none
            else some (evaluate cfg st now scanPts zoneVerts claims))
          (if (evaluate cfg st now scanPts zoneVerts claims).report v = st.prevReport then none
            else some ((evaluate cfg st now scanPts zoneVerts claims).report v)))

/-- SUPPORTING SPEC. A command never changes the phase or the stored scan. -/
def step_cmd_scan : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.scan = st.scan ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).1.phase = st.phase

/-- SUPPORTING SPEC. After a processed command, `prevZero` says whether
the velocity demanded for it was zero, published or not. -/
def step_cmd_prevZero : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevZero =
      (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v

/-- SUPPORTING SPEC. After a processed command, the stop stamp is `now` if
the demanded velocity is zero and the previous one was not; otherwise it is
unchanged. -/
def step_cmd_stopStamp : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.stopStamp =
      if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = false
          then now
      else st.stopStamp

/-- SUPPORTING SPEC. After a processed command the shapes are the
refreshed ones, or unchanged if the source was invalid. -/
def step_cmd_shapes : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.shapes =
      shapesAfter cfg st now scanPts zoneVerts

/-- SUPPORTING SPEC. **Processed (iff), for a command.** The output of a
command is `silent` iff the node is not active or the command is not
finite. -/
def output_eq_silent_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 = .silent ↔
      st.phase ≠ .active ∨ v.finite = false

/-- SUPPORTING SPEC. **Velocity of a processed command.** The demanded
action, unless the velocity it yields is zero, the velocity demanded for the
previous command was zero too, and the stop stamp is more than
`stop_pub_timeout` before `now`: then none. -/
def velocity_cmd : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now then none
      else some (evaluate cfg st now scanPts zoneVerts claims)

/-- SUPPORTING SPEC. **Report of a processed command.** What the action
reports, unless that is what the previous processed command reported: then
none. The velocity does not enter: a report is made also when the velocity is
withheld. -/
def report_cmd : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report =
      if (evaluate cfg st now scanPts zoneVerts claims).report v = st.prevReport then none
      else some ((evaluate cfg st now scanPts zoneVerts claims).report v)

/-- SUPPORTING SPEC. The velocity of a command is either none or the demanded
action; the node never publishes anything else. -/
def velocity_eq_none_or : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ∨
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims)

/-- SUPPORTING SPEC. The first zero after a non-zero velocity is always
published. -/
def velocity_of_not_prevZero : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hpz : st.prevZero = false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)

/-- SUPPORTING SPEC. **Only if (stop zone).** A stop named after zone `k` is
demanded only if zone `k` of the configuration is a stop zone, is enabled, has
a shape (its fixed one, or the one the state holds for it), and has at least
`minPoints` of the tested points inside that shape, or is a topic zone for
which the state holds the mark of an unusable message (ND6). -/
def evaluate_stopZone_only_if : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (h : evaluate cfg st now scanPts zoneVerts claims = .stopZone k),
    ∃ pts z z0, sourcePoints cfg st now scanPts = some pts ∧
      (liveConfig cfg st zoneVerts claims).zones[k]? = some z ∧ cfg.zones[k]? = some z0 ∧
      z0.action = .stop ∧ z0.enabled = true ∧ z.shape.isSet = true ∧
      (z0.minPoints ≤ pts.countP z.shape.contains ∨
        (z0.shape = .topic ∧ shapeUnusable st.shapes k = true))

/-- SUPPORTING SPEC. **Only if (slowdown).** A slowdown is demanded only if no
stop zone is triggered and the zone it names is an enabled slowdown zone of
the configuration with that ratio, has a shape, and has at least `minPoints`
of the tested points inside or is a topic zone for which the state holds the
mark of an unusable message (ND6). So a monitor that stops whenever a slowdown
zone triggers is not this one. -/
def evaluate_slowdown_only_if : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat)
      (h : evaluate cfg st now scanPts zoneVerts claims = .slowdown k r),
    ∃ pts z z0, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      (liveConfig cfg st zoneVerts claims).zones[k]? = some z ∧ cfg.zones[k]? = some z0 ∧
      z0.action = .slowdown r ∧ r < F64.one ∧ z0.enabled = true ∧ z.shape.isSet = true ∧
      (z0.minPoints ≤ pts.countP z.shape.contains ∨
        (z0.shape = .topic ∧ shapeUnusable st.shapes k = true))

/-- SUPPORTING SPEC. **Only if (stop at all).** Zero is demanded whatever the
command only if the source is invalid or a stop zone is triggered. -/
def evaluate_isStop_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (evaluate cfg st now scanPts zoneVerts claims).isStop = true ↔
      sourcePoints cfg st now scanPts = none ∨
      ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        ∃ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.action = .stop ∧ z.triggered pts = true

/-- SUPPORTING SPEC. The points of a scan under the coordinates `c`: reading
`i` is paired with pair `i`, the pairs of readings that are not valid are
dropped, the others are converted to millimetres. -/
def points_eq : Prop :=
  ∀ (s : Scan) (c : List Coords),
    s.points c =
      ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map (fun bc => scanPointMm bc.2)

/-- SUPPORTING SPEC. **The number of points is decided by the stored scan.** If
the command's coordinates fit the scan, the scan has exactly as many points as
it has valid readings, whatever the coordinates are. The shim cannot add
a point or drop one. -/
def points_length : Prop :=
  ∀ (s : Scan) (c : List Coords) (h : s.fits c = true),
    (s.points c).length = (s.beams.filter s.validBeam).length

/-- SUPPORTING SPEC. **Fail-safe.** If the source is valid and an enabled
approach zone that has a shape carries a claim whose pattern is above that of
1.0 or is the pattern 0, the velocity demanded is zero. Which numbers those
patterns denote: `Margin.one_lt_or_zero_iff`. -/
def approach_bad_claim_stop : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (c : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (ha : z.action = .approach c)
      (he : z.enabled = true)
      (hs : z.shape.isSet = true)
      (hc : F64.one < c ∨ c = 0),
    (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true

end ROSlean.CollisionMonitor.Spec
