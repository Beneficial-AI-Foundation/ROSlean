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
# Collision monitor: approach zones

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. For an approach zone, the surrounding
program estimates how much the robot must slow down to keep a set time away
from a collision, and hands that estimate over as a factor between 0 and 1 (1
meaning 'no collision expected'). The estimate is computed outside the
verified part, so these specs say what holds *whatever* estimate arrives.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## The estimate cannot make things less safe

However wrong the estimate, an approach zone protects at least as well as a
stop zone of the same shape.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Provided the scan gives a list of obstacle points to test:
if an approach zone is triggered by them (it is switched on, has a shape, and
at least its set number of the points lie inside it), zero speed is called
for, whatever estimate was handed over, and whatever the command's own
speeds. The inside test is the monitor's own and does not rely on the
estimate. The zone is one of the zones as they are for this command:
zones_tested_are_the_configured_zones. Triggered:
zone_is_triggered_exactly_when. 'Approach zone' as the Lean writes it
(Zone.isApproach): what_the_zones_decide (6). When the scan gives a list of
points and which: points_tested_are_the_scans_valid_readings. When zero speed is called
for, in terms of the decision: answer_for_one_command (6); the decision here
is in fact a stop, or a slowdown or approach limit by a factor of zero. -/
def obstacle_inside_approach_zone_means_stop : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hap : z.isApproach = true)
      (ht : z.triggered pts = true),
    (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Provided the scan gives a list of obstacle points to test:
if the estimate for a switched-on approach zone that has a shape is not a
factor between 0 and 1 (it is above 1, negative, infinite or 'not a number'),
or is zero, zero speed is called for. In the Lean the condition is on the
stored number: its bit pattern is above that of 1, that is, the number is
neither 1 nor at least 0 and below 1 (below_one_means_from_zero_up_to_one
says this of 'below'), which leaves the numbers above 1, the negative ones
including minus zero, the infinities and 'not a number'; or it is the pattern
of zero. An estimate that the command does not hand over for the zone
counts as zero: zones_tested_are_the_configured_zones, which also says that
the zone here is one of the zones as they are for this command. When the scan
gives a list of points: points_tested_are_the_scans_valid_readings. When zero
speed is called for: answer_for_one_command (6). 'Has a shape' as the Lean
writes it (ZoneShape.isSet): what_the_zones_decide (6). -/
def nonsense_estimate_means_stop : Prop :=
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

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: An estimate below 1 for a switched-on approach zone that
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

/-- PRIMARY SPEC: If no approach zone is configured, the estimates handed over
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

/-- PRIMARY SPEC: An approach zone whose shape is supplied while running (for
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
