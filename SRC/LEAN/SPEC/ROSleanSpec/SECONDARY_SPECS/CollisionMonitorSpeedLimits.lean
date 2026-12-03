import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: it never speeds the robot up (secondary specs)

The monitor only ever passes a command through, stops, or scales it by a ratio below 1; the ratio
is bounded by every triggered zone; and more obstacles never make the decision less cautious.
Not proved (trusted): that the C++ floating-point product `command × ratio` is no larger than the
command.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--SECONDARY SPEC
A ratio, stored as a 64-bit floating-point bit pattern, is below the pattern of 1.0 exactly when
its sign is positive and the number it denotes is below 1.
-/
def lt_one_iff : Prop :=
  ∀ (r : Nat),
    r < F64.one ↔ r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074

/--SECONDARY SPEC
If the sensor data is usable and some zone in force demands a ratio rz below 1, the monitor
demands a stop by a zone, or a slowdown or approach slowdown with a ratio of at most rz from the
winning zone.
-/
def demand_bound : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (pts : List Point) (z : Zone) (rz : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hd : z.demand pts = some rz) (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
    (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
      IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
    ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
      IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

/--SECONDARY SPEC
More sensor points never lift a stop: if the zones demand a stop by zone k for some points, then
for those points with others added they demand a stop by zone k or an earlier zone.
-/
def zonesAction_stop_mono : Prop :=
  ∀ (cfg : Config) {pts pts' : List Point} (h : pts.Sublist pts')
      (k : Nat) (hk : zonesAction cfg pts = .stopZone k),
    ∃ k', k' ≤ k ∧ zonesAction cfg pts' = .stopZone k'

/--SECONDARY SPEC
If, for some points, zone k wins with ratio r, then with points added the zones demand a stop, or
a slowdown or approach slowdown with a ratio of at most r.
-/
def zonesAction_ratio_mono : Prop :=
  ∀ (cfg : Config) {pts pts' : List Point} (h : pts.Sublist pts')
      (k r : Nat) (hb : IsBest cfg.zones pts k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
    (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
    ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r

end ROSleanSpec.CollisionMonitor
