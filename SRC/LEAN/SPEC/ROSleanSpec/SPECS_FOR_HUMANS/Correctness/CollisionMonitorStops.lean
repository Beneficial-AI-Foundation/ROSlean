import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: stops

A triggered stop zone stops the robot and wins over every slowdown.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--PRIMARY SPEC
If the monitor is active and the command is made of finite numbers, the sensor data is usable, and
some stop zone in force is triggered by the sensor points, the monitor demands a stop named after
the first triggered stop zone, and publishes it unless the previous demanded velocity was also
zero and that zero period began more than the stop-publishing timeout (stop_pub_timeout) ago.
-/
def stop : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (pts : List Point) (z : Zone)
      (hp : st.phase = .active)
      (hf : v.finite = true) (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones) (hs : z.action = .stop)
      (ht : z.triggered pts = true),
    ∃ k, IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k ∧
    evaluate cfg st now scanPts zoneVerts claims = .stopZone k ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some (.stopZone k)

/--PRIMARY SPEC
If the sensor data is usable and a stop zone in force is triggered, the monitor never publishes
"pass" or a slowdown, wherever the stop zone stands in the list of zones.
-/
def stop_not_pass_or_slowdown : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (pts : List Point)
      (z : Zone)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones) (hs : z.action = .stop)
      (ht : z.triggered pts = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity ≠ some .pass ∧
    ∀ k r, (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity ≠ some (.slowdown k r)

end ROSleanSpec.CollisionMonitor
