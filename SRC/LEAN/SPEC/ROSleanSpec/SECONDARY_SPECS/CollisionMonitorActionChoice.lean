import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: which action is demanded (secondary specs)

Which action the zones demand (`evaluate`): stop because the sensor data is unusable, stop
because of a zone, slow down, approach (slow down because a collision is predicted), or pass the
command through. Each is characterised exactly ("if and only if").
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--SECONDARY SPEC
The monitor demands a stop because of its sensor exactly when the sensor source is invalid: it is
enabled, its timeout is above zero, and there is no laser scan, or the scan is older than the
timeout, or the command carries no usable positions for the scan's readings.
-/
def evaluate_eq_stopSource_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ↔ SourceInvalid cfg st now scanPts

/--SECONDARY SPEC
The monitor demands a stop named after zone k exactly when the sensor data is usable and k is the
first stop zone, in the configured order, that the sensor points trigger (zones as currently in
force).
-/
def evaluate_eq_stopZone_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .stopZone k ↔
    ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k

/--SECONDARY SPEC
The monitor demands a slowdown by zone k to ratio r exactly when the sensor data is usable, no
stop zone is triggered, k is a triggered slowdown zone whose ratio r is below 1, no zone demands a
smaller ratio, and no zone before k demands the same ratio.
-/
def evaluate_eq_slowdown_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k r : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ↔
    ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r

/--SECONDARY SPEC
The monitor demands an approach slowdown by zone k to ratio r exactly when the sensor data is
usable, no stop zone is triggered, k is an approach zone that demands the ratio r, which is below
1, no zone demands a smaller ratio, and no zone before k demands the same ratio.
-/
def evaluate_eq_approach_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k r : Nat),
    evaluate cfg st now scanPts zoneVerts claims = .approach k r ↔
    ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

/--SECONDARY SPEC
The monitor lets the command through unchanged exactly when the sensor data is usable, no stop
zone is triggered, and no zone demands slowing down to a ratio below 1.
-/
def evaluate_eq_pass_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    evaluate cfg st now scanPts zoneVerts claims = .pass ↔
    ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      NoSlowdown (liveConfig cfg st zoneVerts claims).zones pts

/--SECONDARY SPEC
The sensor points the zones are tested against are pts exactly when: the source is disabled and
there are no points; or it is enabled, no scan is stored, its timeout is 0, and there are no
points; or it is enabled, a scan is stored that is not older than a non-zero timeout, and either
the command carries exactly one position per reading and pts are the points of the scan's valid
readings at those positions, or it carries no usable positions, the timeout is 0, and there are no
points.
-/
def sourcePoints_eq_some_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords)) (pts : List Point),
    sourcePoints cfg st now scanPts = some pts ↔
    (cfg.sourceEnabled = false ∧ pts = []) ∨
    (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
    (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
      ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
      ((∃ c, scanPts = some c ∧ s.fits c = true ∧ pts = s.points c) ∨
        (NoScanPoints st scanPts ∧ cfg.sourceTimeout = 0 ∧ pts = [])))

/--SECONDARY SPEC
The sensor data counts as unusable exactly when the sensor source is invalid: enabled, with a
timeout above zero, and the scan missing, older than the timeout, or without usable positions in
the command.
-/
def sourcePoints_eq_none_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords)),
    sourcePoints cfg st now scanPts = none ↔ SourceInvalid cfg st now scanPts

/--SECONDARY SPEC
A slowdown by zone k to ratio r is demanded only if the sensor data is usable, no stop zone is
triggered, zone k is configured as an enabled slowdown zone with ratio r below 1 and has a shape,
and either at least its minimum number of sensor points lie inside it, or its shape comes from a
topic and the last message for it was unusable.
-/
def evaluate_slowdown_only_if : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k r : Nat)
      (h : evaluate cfg st now scanPts zoneVerts claims = .slowdown k r),
    ∃ pts z z0, sourcePoints cfg st now scanPts = some pts ∧
    NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
    (liveConfig cfg st zoneVerts claims).zones[k]? = some z ∧ cfg.zones[k]? = some z0 ∧
    z0.action = .slowdown r ∧ r < F64.one ∧ z0.enabled = true ∧ z.shape.isSet = true ∧
    (z0.minPoints ≤ pts.countP z.shape.contains ∨
      (z0.shape = .topic ∧ shapeUnusable st.shapes k = true))

/--SECONDARY SPEC
If the monitor is active and the command is made of finite numbers, the sensor data is usable, no
zone in force is triggered, and every approach zone carries the prediction "no collision" (1.0),
the monitor demands to pass the command through unchanged, and publishes that unless the command
is zero, the previous demanded velocity was also zero, and that zero period began more than the
stop-publishing timeout ago.
-/
def pass_through : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (pts : List Point) (hp : st.phase = .active)
      (hf : v.finite = true) (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
          F64.one),
    evaluate cfg st now scanPts zoneVerts claims = .pass ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now
      then none else some .pass

end ROSleanSpec.CollisionMonitor
