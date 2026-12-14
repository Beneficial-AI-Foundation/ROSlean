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
# Collision monitor: approach zones (further specs)

Specs that are proved but are not among the specs for humans. They stood in
`SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorApproachZones.lean`, which introduces the words used here;
`SPEC/FURTHER_SPECS/README.md` records where each one stood.
-/

/-!
## The estimate cannot make things less safe
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: An estimate below 1 for a switched-on approach zone that
has a shape is honoured, and lowering an estimate that is at most 1 never
leads to a higher speed. Nothing is claimed for an estimate that is above 1
and is lowered to a number above 0 and at most 1: an estimate above 1 counts
as zero. Proved: (1) provided the scan gives a list of obstacle points to test,
if such a zone's estimate is below 1, the decision for the command is a stop
by a zone, or a slowdown or an approach limit by a factor no larger than the
estimate; (2) take two commands that differ only in their estimates, such
that, for every approach zone, the first command's estimate is at most the
second command's and the second command's is itself at most 1, or the first
command's estimate is zero or compares above 1 (that is, it is above 1,
negative including minus zero, infinite or 'not a number', as in
nonsense_estimate_means_stop, and so counts as zero); then the factor of the
decision for the first is at most the factor of the decision for the second.
The estimates of zones that are not approach zones do not matter. An estimate
that is not handed over counts as zero. 'Has a shape' and 'approach zone' as
the Lean writes them: what_the_zones_decide (6). That an approach zone
which is not triggered demands exactly its estimate, and not less:
what_a_zone_demands (3) with what_the_zones_decide (3). The zone in (1) is
one of the zones as they are for this command:
zones_tested_are_the_configured_zones. 'Below', 'at most' and 'above' compare
stored numbers by their bit patterns; what 'below 1' then means:
below_one_means_from_zero_up_to_one. That the order of patterns is the order
of the numbers for numbers from 0 up to 1 is a property of the number format
and is not proved here. 'The factor of a decision'
(actionRatio in SPEC/DEFS/CollisionMonitor/Approach.lean) is 1 for letting
the command through, the factor of a slowdown or an approach limit, and 0 for
a stop of either kind. -/
def estimate_caps_the_speed : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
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
      (hc : c < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ c) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ c) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (cs cs' : List Nat)
      (h : ∀ k z c, cfg.zones[k]? = some z → z.action = .approach c →
        (cs'.getD k 0 ≤ cs.getD k 0 ∧ cs.getD k 0 ≤ F64.one) ∨
          F64.one < cs'.getD k 0 ∨ cs'.getD k 0 = 0),
    actionRatio (evaluate cfg st now scanPts zoneVerts cs') ≤
      actionRatio (evaluate cfg st now scanPts zoneVerts cs))

end ROSlean.CollisionMonitor.Spec

/-!
## When approach zones play no part

Approach zones were added later; these specs say the addition changes nothing
where it should not.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: If no approach zone is configured, the estimates handed over
with a command have no effect whatsoever on the answer or on what the monitor
remembers. -/
def without_approach_zones_estimates_are_irrelevant : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims claims' : List Nat)
      (h : ∀ z ∈ cfg.zones, z.isApproach = false),
    step cfg st (.cmd now v scanPts zoneVerts claims) =
      step cfg st (.cmd now v scanPts zoneVerts claims')

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: An approach zone whose shape is supplied while running (for
example the robot's outline) and has not been supplied yet is never named as
the zone behind an approach limit, whatever its estimate. Proved, for a zone
of any kind that takes its shape from messages, in any situation in which no
shape is stored for it: (1) the decision the zones and the scan call for
(answer_for_one_command (8)) is not an approach limit naming it; (2) for any
event, no speed decision that is sent names it (as a stop, a slowdown or an
approach limit) and no status report does. When no shape is stored, over a
run from start-up: zone_without_shape_never_acts (2). -/
def approach_zone_without_shape_never_acts : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none)
      (r : Nat),
    evaluate cfg st now scanPts zoneVerts claims ≠ .approach k r) ∧
  (∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none),
    (step cfg st e).2.velocity ≠ some (.stopZone k) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.approach k r)) ∧
      (step cfg st e).2.report ≠ some (.stop k) ∧
      (step cfg st e).2.report ≠ some (.slowdown k) ∧
      (step cfg st e).2.report ≠ some (.approach k))

end ROSlean.CollisionMonitor.Spec
