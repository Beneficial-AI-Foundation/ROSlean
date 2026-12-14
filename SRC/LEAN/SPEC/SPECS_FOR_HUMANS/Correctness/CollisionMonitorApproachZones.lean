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
speeds.
NOTES: The inside test is the monitor's own and does not rely on the
estimate. The zone is one of the zones as they are for this command:
zones_tested_are_the_configured_zones. Triggered:
zone_is_triggered_exactly_when. -/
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
or is zero, zero speed is called for.

NOTES: An estimate that the command does not hand over for the zone counts as
zero (zones_tested_are_the_configured_zones). Read from the code, not proved:
the number an estimate stands for is taken with the program's own functions
(sval64, F64.isFinite). -/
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
      (hc : 1 < Margin.sval64 c ∨ Margin.sval64 c < 0 ∨ F64.isFinite c = false ∨
        Margin.sval64 c = 0),
    (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true

end ROSlean.CollisionMonitor.Spec
