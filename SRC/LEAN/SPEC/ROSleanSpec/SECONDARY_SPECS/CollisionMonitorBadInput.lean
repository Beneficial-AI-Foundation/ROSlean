import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: missing, stale and bad input (secondary specs)

What happens when the laser scan is missing or too old, when the coordinate transform of its
readings is missing, when a command carries a wrong number of positions or an infinite or "not a
number" value, and when readings are invalid: the monitor fails safe (it stops) or ignores the
bad data, and never lets bad data change a decision in the robot's favour.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--SECONDARY SPEC
If the monitor is active and the command is made of finite numbers, and the sensor source is
enabled with a timeout above zero but the command carries no usable positions for the scan's
readings, the monitor demands a stop, and publishes it unless the previous demanded velocity was
also zero and that zero period began more than the stop-publishing timeout (stop_pub_timeout) ago.
-/
def no_transform : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active) (hf : v.finite = true)
      (he : cfg.sourceEnabled = true) (ht : 0 < cfg.sourceTimeout)
      (hn : NoScanPoints st scanPts),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some .stopSource

/--SECONDARY SPEC
If the monitor is active and the command is made of finite numbers, and the sensor source is
invalid (enabled, timeout above zero, and the scan missing, too old, or without usable positions),
the monitor demands a stop, and publishes it unless the previous demanded velocity was also zero
and that zero period began more than the stop-publishing timeout (stop_pub_timeout) ago.
-/
def source_invalid : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true)
      (hs : SourceInvalid cfg st now scanPts),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some .stopSource

/--SECONDARY SPEC
A velocity command with an infinite or "not a number" value gets no answer, and the monitor's
state does not change.
-/
def step_cmd_of_not_finite : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (h : v.finite = false),
    step cfg st (.cmd now v scanPts zoneVerts claims) = (st, .silent)

/--SECONDARY SPEC
The points of a scan are, in order, the positions paired with its valid readings (the first
position with the first reading, and so on), each converted to whole millimetres.
-/
def points_eq : Prop :=
  ∀ (s : Scan) (c : List Coords),
    s.points c =
    ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map (fun bc => scanPointMm bc.2)

/--SECONDARY SPEC
If the command carries one position per reading, the scan has exactly as many points as valid
readings, whatever the positions are.
-/
def points_length : Prop :=
  ∀ (s : Scan) (c : List Coords) (h : s.fits c = true),
    (s.points c).length = (s.beams.filter s.validBeam).length

end ROSleanSpec.CollisionMonitor
