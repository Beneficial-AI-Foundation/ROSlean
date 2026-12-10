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

/-- PRIMARY SPEC: Provided the scan data is usable: if an approach zone is
triggered (enough obstacle points lie inside it), zero speed is demanded,
whatever estimate was handed over. The inside test is the monitor's own and
does not rely on the estimate. -/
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

/-- PRIMARY SPEC: Provided the scan data is usable: if the estimate for a
switched-on approach zone that has a shape is not a factor between 0 and 1 (it
is above 1, negative, infinite or 'not a number'), or is zero, zero speed is
demanded. -/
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

/-- PRIMARY SPEC: Provided the scan data is usable, an estimate below 1 for a
switched-on approach zone that has a shape is always honoured: the decision is
a stop, or a slowdown by a factor no larger than the estimate. And a lower
estimate never leads to a higher speed: if every estimate in one list is at
most the corresponding one in another, the resulting factor is at most the
other's. -/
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
      (cs cs' : List Nat)
      (pts : List Point)
      (h : ∀ k, claimRatio (cs'.getD k 0) ≤ claimRatio (cs.getD k 0)),
    actionRatio (zonesAction (cfg.withClaims cs') pts) ≤
      actionRatio (zonesAction (cfg.withClaims cs) pts))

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
the zone behind an approach limit, whatever its estimate. Proved, in any
situation in which no shape is stored for the zone: (1) the decision the
zones and the scan call for is not an approach limit naming it; (2) for any
event, no speed decision that is sent and no status report names it as an
approach zone. That it is named in no stop and no slowdown either, and for
how long no shape is stored: zone_without_shape_never_acts. -/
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
    (∀ r, (step cfg st e).2.velocity ≠ some (.approach k r)) ∧
      (step cfg st e).2.report ≠ some (.approach k))

end ROSlean.CollisionMonitor.Spec
