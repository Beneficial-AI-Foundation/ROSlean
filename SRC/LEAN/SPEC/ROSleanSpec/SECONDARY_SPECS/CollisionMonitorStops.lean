import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: stops (secondary specs)

A triggered stop zone stops the robot and wins over every slowdown.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--SECONDARY SPEC
Whenever a stop is demanded (by a zone, or because the sensor data is unusable) and the monitor is
active and the command is made of finite numbers, the stop is published unless the previous
demanded velocity was also zero and that zero period began more than the stop-publishing timeout
(stop_pub_timeout) ago.
-/
def velocity_of_isStop : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true) (h : (evaluate cfg st now scanPts zoneVerts claims).isStop = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
    if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
    else some (evaluate cfg st now scanPts zoneVerts claims)

end ROSleanSpec.CollisionMonitor
