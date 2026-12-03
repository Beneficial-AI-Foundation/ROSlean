import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: which action is demanded

Which action the zones demand (`evaluate`): stop because the sensor data is unusable, stop
because of a zone, slow down, approach (slow down because a collision is predicted), or pass the
command through. Each is characterised exactly ("if and only if").
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--PRIMARY SPEC
The monitor publishes "pass the command through unchanged" exactly when the monitor is active and
the command is made of finite numbers, the sensor data is usable, no stop zone is triggered, no
zone demands slowing down to a ratio below 1, and it is not the case that the command is zero, the
previous demanded velocity was also zero, and that zero period began more than the stop-publishing
timeout ago.
-/
def velocity_eq_pass_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass ↔
    st.phase = .active ∧ v.finite = true ∧
    (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      NoSlowdown (liveConfig cfg st zoneVerts claims).zones pts) ∧
    ¬ (v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)

/--PRIMARY SPEC
The monitor publishes a slowdown by zone k to ratio r exactly when the monitor is active and the
command is made of finite numbers, the sensor data is usable, no stop zone is triggered, k is the
winning slowdown zone with ratio r (below 1, no smaller ratio demanded by any zone, none earlier
with the same ratio), and it is not the case that the result is zero (zero command or zero ratio),
the previous demanded velocity was also zero, and that zero period began more than the stop-
publishing timeout ago.
-/
def velocity_eq_slowdown_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (k r : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.slowdown k r) ↔
    st.phase = .active ∧ v.finite = true ∧
    (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
      IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
    ¬ ((v.planarZero = true ∨ F64.isZero r = true) ∧ st.prevZero = true ∧
      st.stopStamp + cfg.stopPubTimeout < now)

/--PRIMARY SPEC
The monitor publishes a stop named after zone k exactly when the monitor is active and the command
is made of finite numbers, the sensor data is usable, k is the first stop zone the sensor points
trigger, and it is not the case that the previous demanded velocity was also zero and that zero
period began more than the stop-publishing timeout ago.
-/
def velocity_eq_stopZone_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (k : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.stopZone k) ↔
    st.phase = .active ∧ v.finite = true ∧
    (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k) ∧
    ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)

/--PRIMARY SPEC
The monitor publishes a stop because of its sensor exactly when the monitor is active and the
command is made of finite numbers, the sensor source is invalid, and it is not the case that the
previous demanded velocity was also zero and that zero period began more than the stop-publishing
timeout ago.
-/
def velocity_eq_stopSource_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .stopSource ↔
    st.phase = .active ∧ v.finite = true ∧ SourceInvalid cfg st now scanPts ∧
    ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)

/--PRIMARY SPEC
A stop named after zone k is demanded only if the sensor data is usable, zone k is configured as
an enabled stop zone and has a shape, and either at least its minimum number of sensor points lie
inside it, or its shape comes from a topic and the last message for it was unusable.
-/
def evaluate_stopZone_only_if : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat)
      (h : evaluate cfg st now scanPts zoneVerts claims = .stopZone k),
    ∃ pts z z0, sourcePoints cfg st now scanPts = some pts ∧
    (liveConfig cfg st zoneVerts claims).zones[k]? = some z ∧ cfg.zones[k]? = some z0 ∧
    z0.action = .stop ∧ z0.enabled = true ∧ z.shape.isSet = true ∧
    (z0.minPoints ≤ pts.countP z.shape.contains ∨
      (z0.shape = .topic ∧ shapeUnusable st.shapes k = true))

/--PRIMARY SPEC
The monitor demands zero velocity, whatever the command, exactly when the sensor data is unusable
or some stop zone in force is triggered by the sensor points.
-/
def evaluate_isStop_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (evaluate cfg st now scanPts zoneVerts claims).isStop = true ↔
    sourcePoints cfg st now scanPts = none ∨
    ∃ pts, sourcePoints cfg st now scanPts = some pts ∧
      ∃ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.action = .stop ∧ z.triggered pts = true

/--PRIMARY SPEC
If the sensor source is disabled or its timeout is 0, the monitor never demands a stop because of
the sensor.
-/
def evaluate_ne_stopSource_of_off : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (h : cfg.sourceEnabled = false ∨ cfg.sourceTimeout = 0),
    evaluate cfg st now scanPts zoneVerts claims ≠ .stopSource

/--PRIMARY SPEC
If the sensor source is enabled with timeout 0, a scan is stored, and the command carries no
usable positions for its readings, the zones are tested against no points at all.
-/
def sourcePoints_of_no_transform_timeout_zero : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat)
      (scanPts : Option (List Coords)) (s : Scan) (he : cfg.sourceEnabled = true)
      (h0 : cfg.sourceTimeout = 0) (hs : st.scan = some s) (hn : NoScanPoints st scanPts),
    sourcePoints cfg st now scanPts = some []

/--PRIMARY SPEC
If the monitor is active and the command is made of finite numbers, the command is not zero, the
sensor data is usable, no zone in force is triggered, and every approach zone carries the
prediction "no collision" (1.0), the command is published unchanged.
-/
def pass_through_of_nonzero : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (pts : List Point)
      (hp : st.phase = .active) (hf : v.finite = true) (hnz : v.planarZero = false)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
          F64.one),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass

end ROSleanSpec.CollisionMonitor
