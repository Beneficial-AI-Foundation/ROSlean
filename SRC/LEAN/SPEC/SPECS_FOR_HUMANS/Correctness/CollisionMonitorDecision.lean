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
# Collision monitor: let through, slow down or stop

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged (its forward, sideways and turning speeds; see `answer_rule`), slow
it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## The rule

The complete rule for the answer to one driving command.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor's answer to a driving command that arrives with a
clock reading follows one exact rule. The setup has the monitor switched on and
the command consisting of ordinary numbers; for (1) to (4), the scan data is
also given as a list of obstacle points (possibly empty). (1) It lets the command through unchanged exactly
when no stop zone is triggered and no zone demands a
factor below 1. (2) It slows the command by a zone's factor exactly when
no stop zone is triggered, that zone is a triggered slowdown
zone whose factor is below 1, no zone of either kind (slowdown or approach)
demands a smaller factor, and no earlier zone demands the same. (3) It limits
the command by an approach zone's factor exactly when no
stop zone is triggered, that approach zone demands that factor, the factor is
below 1, no zone of either kind demands a smaller one, and no earlier zone
demands the same. (4) It orders a stop on behalf of a zone exactly when
that zone is the first triggered stop zone in the list. (5) It
orders a stop for unusable scan data exactly when the scan data is unusable:
SourceInvalid in SPEC/DEFS/CollisionMonitor/Basic.lean (in words:
unusable_scan_data_for_one_command).

The one exception to all five: an answer that amounts to zero speed is
held back (no speed decision is sent; a status message may still be:
answer_for_one_command (3)) once zero speed has been called for continuously
for longer than the configured stop-repeat time, counted from the recorded
start of the zeros. A handled command without a clock reading gets a stop
(no_clock_means_stop) and clears that record (after_the_clock_returns), so the
time is counted anew after it. -/
def answer_rule : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        NoSlowdown (liveConfig cfg st zoneVerts claims).zones pts) ∧
      ¬ (v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.slowdown k r) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
      ¬ ((v.planarZero = true ∨ F64.isZero r = true) ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.approach k r) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
      ¬ ((v.planarZero = true ∨ F64.isZero r = true) ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.stopZone k) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k) ∧
      ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .stopSource ↔
      st.phase = .active ∧ v.finite = true ∧ SourceInvalid cfg st now scanPts ∧
      ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now))

end ROSlean.CollisionMonitor.Spec

/-!
## What the rule speaks of

The rule speaks of zones that are triggered by obstacle points and that demand
a factor. This spec says when a zone is triggered. What a zone demands is
`what_a_zone_demands`, which zones a command is tested against is
`zones_tested_are_the_configured_zones`, and which points it is tested against
is `points_tested_are_the_scans_valid_readings` (all three in
`SPEC/FURTHER_SPECS`).
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A zone is triggered by a list of points exactly when it is
switched on, has a shape, and at least its set number of the points lie inside
that shape. -/
def zone_is_triggered_exactly_when : Prop :=
  ∀ (z : Zone) (pts : List Point),
    z.triggered pts = true ↔
      z.enabled = true ∧ ∃ s, z.shape = .fixed s ∧ z.minPoints ≤ pts.countP s.contains

end ROSlean.CollisionMonitor.Spec

/-!
## One command at a time, in any situation

The specs in this section speak of a single command or event and hold in *any*
situation, whatever is remembered at that moment, including situations that no
run from start-up could produce.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: if the monitor is switched
on, the command consists of ordinary numbers, the scan data is usable and a
stop zone is triggered, then a stop is called for, naming the first triggered
stop zone. While the monitor is switched on and the command consists of
ordinary numbers, any stop that is called for, whether by a zone or for
unusable scan data, is sent, unless zero speed has already been called for
longer than the stop-repeat time; then, and only then, it is held back. -/
def stop_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hs : z.action = .stop)
      (ht : z.triggered pts = true),
    ∃ k, IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k ∧
      evaluate cfg st now scanPts zoneVerts claims = .stopZone k ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
        else some (.stopZone k)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (h : (evaluate cfg st now scanPts zoneVerts claims).isStop = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some (evaluate cfg st now scanPts zoneVerts claims))

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For any single event in any situation: whatever speed
decision the monitor sends is the unchanged command, a stop, a slowdown by the
factor configured for the zone it names, or an approach limit belonging to an
approach zone, and every such factor is strictly below 1. -/
def never_speeds_up_for_one_event : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (a : Action)
      (h : (step cfg st e).2.velocity = some a),
    a = .pass ∨ (∃ k, a = .stopZone k) ∨ a = .stopSource ∨
      (∃ k r, a = .slowdown k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.action = .slowdown r) ∨
      ∃ k r, a = .approach k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.isApproach = true

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation with usable scan data: if a
slowdown zone with a factor below 1 is triggered, the decision is a stop, or a
slowdown or approach limit with a factor no larger than that; the factor
chosen is then the smallest demanded by any zone, named after the first zone
that demands it. -/
def slowdown_is_strong_enough_for_one_command : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (rz : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (ha : z.action = .slowdown rz)
      (ht : z.triggered pts = true)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: if the monitor is switched
on, the command consists of ordinary numbers, the scan data is usable, no zone
is triggered and every approach zone is told 'no collision expected', then the
decision is to let the command through. A command that is not zero is then
always sent unchanged ('unchanged' here means: its forward, sideways
and turning speeds); a command that is itself zero is sent too, unless zero
speed has already been called for longer than the stop-repeat time. A command
is zero when its forward, sideways and turning speeds are all zero
(zero_means_plus_or_minus_zero); its other three components do not count. -/
def clear_surroundings_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
        F64.one),
    evaluate cfg st now scanPts zoneVerts claims = .pass ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now
        then none else some .pass) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hnz : v.planarZero = false)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
        F64.one),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass)

end ROSlean.CollisionMonitor.Spec
