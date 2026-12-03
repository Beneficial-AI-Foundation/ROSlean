import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: it never speeds the robot up

The monitor only ever passes a command through, stops, or scales it by a ratio below 1; the ratio
is bounded by every triggered zone; and more obstacles never make the decision less cautious.
Not proved (trusted): that the C++ floating-point product `command × ratio` is no larger than the
command.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--PRIMARY SPEC
Whatever velocity the monitor publishes, for any event, is one of: the command passed through
unchanged; a stop; a slowdown by a zone's own configured ratio, which is below 1; or an approach
slowdown by an approach zone, with a ratio below 1. This holds for every configuration, every
state, and whatever collision predictions the command carries.
-/
def no_amplification : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event) (a : Action)
      (h : (step cfg st e).2.velocity = some a),
    a = .pass ∨ (∃ k, a = .stopZone k) ∨ a = .stopSource ∨
    (∃ k r, a = .slowdown k r ∧ r < F64.one ∧
      ∃ z, cfg.zones[k]? = some z ∧ z.action = .slowdown r) ∨
    ∃ k r, a = .approach k r ∧ r < F64.one ∧
      ∃ z, cfg.zones[k]? = some z ∧ z.isApproach = true

/--PRIMARY SPEC
Any slowdown ratio the monitor publishes is a number from 0 up to, but not including, 1: its sign
is positive and its size is below 1.
-/
def published_ratio_in_unit_interval : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event) (k r : Nat)
      (h : (step cfg st e).2.velocity = some (.slowdown k r)),
    r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074

/--PRIMARY SPEC
Any approach slowdown ratio the monitor publishes is a number from 0 up to, but not including, 1:
its sign is positive and its size is below 1.
-/
def published_approach_ratio_in_unit_interval : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event)
      (k r : Nat) (h : (step cfg st e).2.velocity = some (.approach k r)),
    r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074

/--PRIMARY SPEC
If the sensor data is usable and a slowdown zone in force with ratio rz below 1 is triggered, the
monitor demands a stop by a zone, or a slowdown or approach slowdown with a ratio of at most rz
from the winning zone.
-/
def slowdown_bound : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (pts : List Point) (z : Zone) (rz : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (ha : z.action = .slowdown rz) (ht : z.triggered pts = true) (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
    (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
      IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
    ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
      IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

/--PRIMARY SPEC
When the sensor data is usable and a slowdown is demanded, its ratio is at most the ratio that any
zone in force demands.
-/
def evaluate_slowdown_le : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k r : Nat) (pts : List Point)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (h : evaluate cfg st now scanPts zoneVerts claims = .slowdown k r)
      (z : Zone) (rz : Nat) (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hd : z.demand pts = some rz),
    r ≤ rz

/--PRIMARY SPEC
More sensor points never turn a slowdown into "pass" or into a milder slowdown: with points added,
the zones demand a stop, or a slowdown or approach slowdown with a ratio at most the original one.
-/
def zonesAction_slowdown_mono : Prop :=
  ∀ (cfg : Config) {pts pts' : List Point} (h : pts.Sublist pts')
      (k r : Nat) (hk : zonesAction cfg pts = .slowdown k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
    (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
    ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r

/--PRIMARY SPEC
More laser readings never lift a stop: if zero velocity is demanded for a stored scan, it is still
demanded when readings (each with its position) are added to the scan, at the same time and with
the same zone outlines and collision predictions.
-/
def evaluate_isStop_mono : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (stamp rangeMin rangeMax : Nat)
      {bs bs' : List Beam} {c c' : List Coords} (hc : c.length = bs.length)
      (hc' : c'.length = bs'.length) (h : (bs.zip c).Sublist (bs'.zip c'))
      (hs : (evaluate cfg { st with scan := some ⟨stamp, rangeMin, rangeMax, bs⟩ } now (some c)
        zoneVerts claims).isStop = true),
    (evaluate cfg { st with scan := some ⟨stamp, rangeMin, rangeMax, bs'⟩ } now (some c')
    zoneVerts claims).isStop = true

end ROSleanSpec.CollisionMonitor
