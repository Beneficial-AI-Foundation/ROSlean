import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: missing, stale and bad input

What happens when the laser scan is missing or too old, when the coordinate transform of its
readings is missing, when a command carries a wrong number of positions or an infinite or "not a
number" value, and when readings are invalid: the monitor fails safe (it stops) or ignores the
bad data, and never lets bad data change a decision in the robot's favour.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--PRIMARY SPEC
If the monitor is active and the command is made of finite numbers, and the sensor source is
enabled with a timeout above zero but there is no laser scan or the scan is older than the
timeout, the monitor demands a stop whatever positions the command carries, and publishes it
unless the previous demanded velocity was also zero and that zero period began more than the stop-
publishing timeout (stop_pub_timeout) ago.
-/
def stale : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true)
      (he : cfg.sourceEnabled = true) (ht : 0 < cfg.sourceTimeout)
      (hs : st.scan = none ∨ ∃ s, st.scan = some s ∧ s.stamp + cfg.sourceTimeout < now),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some .stopSource

/--PRIMARY SPEC
If the monitor is active and the command is made of finite numbers, and the sensor source is
enabled with a timeout above zero but the command carries no positions at all (what the node hands
over when the coordinate transform could not be looked up), the monitor demands a stop, and
publishes it unless the previous demanded velocity was also zero and that zero period began more
than the stop-publishing timeout (stop_pub_timeout) ago.
-/
def no_transform_none : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true)
      (he : cfg.sourceEnabled = true) (ht : 0 < cfg.sourceTimeout),
    evaluate cfg st now none zoneVerts claims = .stopSource ∧
    (step cfg st (.cmd now v none zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some .stopSource

/--PRIMARY SPEC
If the monitor is active and the command is made of finite numbers, the sensor source is enabled
with a timeout above zero, and the command carries a number of positions different from the number
of readings in the stored scan, the positions are not used: the monitor demands a stop, and
publishes it unless the previous demanded velocity was also zero and that zero period began more
than the stop-publishing timeout (stop_pub_timeout) ago.
-/
def wrong_count : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (s : Scan)
      (c : List Coords) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active)
      (hf : v.finite = true) (he : cfg.sourceEnabled = true) (ht : 0 < cfg.sourceTimeout)
      (hs : st.scan = some s) (hc : c.length ≠ s.beams.length),
    evaluate cfg st now (some c) zoneVerts claims = .stopSource ∧
    (step cfg st (.cmd now v (some c) zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some .stopSource

/--PRIMARY SPEC
Invalid laser readings never change a decision: removing them from the stored scan, together with
their positions from the command, gives exactly the same answer, provided the command carries one
position per reading.
-/
def output_filter_validBeam : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (s : Scan) (c : List Coords) (h : s.fits c = true),
    (step cfg
      { st with scan := some { s with
          beams := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.fst } }
      (.cmd now v
        (some (((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.snd))
        zoneVerts claims)).2 =
    (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).2

/--PRIMARY SPEC
Removing one invalid reading from a scan, together with its position (whatever that position is),
leaves the scan's points unchanged, provided the readings before it each have a position.
-/
def points_of_not_validBeam : Prop :=
  ∀ (stamp rangeMin rangeMax : Nat) (bs₁ bs₂ : List Beam) (b : Beam)
      (c₁ c₂ : List Coords) (x : Coords) (hlen : c₁.length = bs₁.length)
      (h : (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).validBeam b = false),
    (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).points (c₁ ++ x :: c₂) =
    (Scan.mk stamp rangeMin rangeMax (bs₁ ++ bs₂)).points (c₁ ++ c₂)

/--PRIMARY SPEC
Two stored scans with the same time stamp, the same number of readings, and the same points for
any positions get exactly the same answer to every command.
-/
def output_congr_scan : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (s s' : Scan)
      (hstamp : s.stamp = s'.stamp) (hlen : s.beams.length = s'.beams.length)
      (hpts : ∀ c, s.points c = s'.points c),
    (step cfg { st with scan := some s } (.cmd now v scanPts zoneVerts claims)).2 =
    (step cfg { st with scan := some s' } (.cmd now v scanPts zoneVerts claims)).2

/--PRIMARY SPEC
A laser reading is valid exactly when neither it nor the scan's two range limits is "not a
number", and the distance it denotes lies between the minimum and the maximum range, inclusive.
-/
def validBeam_iff_value : Prop :=
  ∀ (s : Scan) (b : Beam),
    s.validBeam b = true ↔
    F32.isNaN s.rangeMin = false ∧ F32.isNaN b.range = false ∧ F32.isNaN s.rangeMax = false ∧
      f32Value s.rangeMin ≤ f32Value b.range ∧ f32Value b.range ≤ f32Value s.rangeMax

/--PRIMARY SPEC
A point is one of a scan's points exactly when it is the millimetre conversion of the position
paired with some valid reading.
-/
def mem_points_iff : Prop :=
  ∀ (s : Scan) (c : List Coords) (p : Point),
    p ∈ s.points c ↔
    ∃ b x, (b, x) ∈ s.beams.zip c ∧ s.validBeam b = true ∧ scanPointMm x = p

/--PRIMARY SPEC
A scan never has more points than valid readings, whatever positions the command carries.
-/
def points_length_le : Prop :=
  ∀ (s : Scan) (c : List Coords),
    (s.points c).length ≤ (s.beams.filter s.validBeam).length

/--PRIMARY SPEC
If the command carries one position per reading, the scan has no points exactly when none of its
readings is valid.
-/
def points_eq_nil_iff : Prop :=
  ∀ (s : Scan) (c : List Coords) (h : s.fits c = true),
    s.points c = [] ↔ ∀ b ∈ s.beams, s.validBeam b = false

end ROSleanSpec.CollisionMonitor
