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

/-- PRIMARY SPEC: The monitor's answer to a driving command follows one exact
rule. 'The situation' below is: the monitor is switched on, the command
consists of ordinary numbers, and the scan data gives a list of obstacle
points (also an empty one). (1) It lets the command through unchanged exactly
when, in that situation, no stop zone is triggered and no zone demands a
factor below 1. (2) It slows the command by a zone's factor exactly when, in
that situation, no stop zone is triggered, that zone is a triggered slowdown
zone whose factor is below 1, no zone of either kind (slowdown or approach)
demands a smaller factor, and no earlier zone demands the same. (3) It limits
the command by an approach zone's factor exactly when, in that situation, no
stop zone is triggered, that approach zone demands that factor, the factor is
below 1, no zone of either kind demands a smaller one, and no earlier zone
demands the same. (4) It orders a stop on behalf of a zone exactly when, in
that situation, that zone is the first triggered stop zone in the list. (5) It
orders a stop for unusable scan data exactly when the monitor is switched on,
the command consists of ordinary numbers, the scanner is enabled with a time
limit above 0, and there is no scan, the scan is too old, or the command
hands over no positions, or not exactly one for each reading of the stored
scan. The one exception to all five: an answer that amounts to zero speed is
held back (no speed decision is sent; a status message may still be:
answer_for_one_command (3)) once zero speed has been called for continuously
for longer than the configured stop-repeat time. Factors are compared as
stored bit patterns, so 'smaller' and 'below 1' are about patterns: a
negative factor, minus zero, infinity and 'not a number' count as above 1
(what_the_zones_decide, below_one_means_from_zero_up_to_one). The zones are
the zones as they are for this command: zones_tested_are_the_configured_zones.
When the scan data gives a list of points:
points_tested_are_the_scans_valid_readings. When a zone is triggered:
zone_is_triggered_exactly_when. What a zone demands: what_a_zone_demands.
'Ordinary numbers': ordinary_number_means_neither_infinite_nor_not_a_number.
'Zero speed': zero_means_plus_or_minus_zero, and when it is called for:
answer_for_one_command (6). The record of how long zero speed has been called
for: answer_for_one_command (4). 'Unchanged' is about the forward, sideways
and turning speeds: the node sends a new message with those three, and with
the other three components zero (read from the C++ code, not proved). -/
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
a factor. These three specs say when a zone is triggered, what a zone demands,
and which zones a command is tested against. Which points it is tested against
is `points_tested_are_the_scans_valid_readings`.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A zone is triggered by a list of points exactly when it is
switched on, has a shape, and at least its set number of the points lie inside
that shape. What is proved
about 'inside a shape' is in inside_test_is_the_usual_one_plus_the_margin for
polygons and circle_never_misses_an_obstacle for circles. -/
def zone_is_triggered_exactly_when : Prop :=
  ∀ (z : Zone) (pts : List Point),
    z.triggered pts = true ↔
      z.enabled = true ∧ ∃ s, z.shape = .fixed s ∧ z.minPoints ≤ pts.countP s.contains

/-- PRIMARY SPEC: What a zone demands for a list of points. (1) A stop zone
demands no factor (the rule handles its stop separately). (2) A slowdown zone
demands its configured factor if it is triggered, and nothing if it is not.
(3) An approach zone that is switched on and has a shape always demands a
factor: 0, which means zero speed, if it is triggered; otherwise its estimate,
if the estimate's bit pattern is at most that of 1, and 0 if it is not
(nonsense_estimate_means_stop says which numbers that covers). (4) An approach
zone that is switched off or has no shape demands nothing. -/
def what_a_zone_demands : Prop :=
  (∀ (z : Zone) (pts : List Point)
      (ha : z.action = .stop),
    z.demand pts = none) ∧
  (∀ (z : Zone) (pts : List Point) (r : Nat)
      (ha : z.action = .slowdown r),
    z.demand pts = if z.triggered pts = true then some r else none) ∧
  (∀ (z : Zone) (pts : List Point) (c : Nat) (s : Shape)
      (ha : z.action = .approach c)
      (he : z.enabled = true)
      (hs : z.shape = .fixed s),
    z.demand pts =
      some (if z.triggered pts = true then 0 else if c ≤ F64.one then c else 0)) ∧
  (∀ (z : Zone) (pts : List Point) (c : Nat)
      (ha : z.action = .approach c)
      (hoff : z.enabled = false ∨ z.shape = .topic),
    z.demand pts = none)

/-- PRIMARY SPEC: What the zones decide for a list of obstacle points, case
by case. (1) A stop naming a zone, exactly when that zone is the first
triggered stop zone in the list. (2) A slowdown naming a zone and a factor,
exactly when no stop zone is triggered, the zone is a triggered slowdown zone
with that factor, the factor is below 1, no zone demands a smaller factor, and
no earlier zone demands the same. (3) An approach limit naming a zone and a
factor, exactly when no stop zone is triggered, the zone is an approach zone
that demands that factor, the factor is below 1, no zone demands a smaller
one, and no earlier zone demands the same. (4) Letting the command through,
exactly when no stop zone is triggered and no zone demands a factor below 1.
(5) Never the stop for unusable scan data. (6) Two words used in the specs:
a zone 'has a shape' (ZoneShape.isSet) exactly when its shape is a fixed
one, configured or filled in from a message, and 'is an approach zone'
(Zone.isApproach) exactly when its action is an approach limit. When a zone
is triggered:
zone_is_triggered_exactly_when. What a zone demands: what_a_zone_demands.
That this decision, for the zones and points of a command, is what the
command is answered with: answer_for_one_command (1) and (8). The conditions
are written with the same definitions as answer_rule (IsFirstStop, NoStop,
IsBestSlowdown, IsBestApproach, NoSlowdown, in
SPEC/DEFS/CollisionMonitor/Basic.lean). Factors are compared as stored
numbers, by their bit patterns; what 'below 1' then means:
below_one_means_from_zero_up_to_one. A stored factor that is negative, minus
zero, infinite or 'not a number' compares as above 1, so 'no zone demands a
smaller factor' is about patterns. That the order of patterns is the order
of the numbers for numbers from 0 up to 1 is a property of the number format
and is not proved here. -/
def what_the_zones_decide : Prop :=
  (∀ (cfg : Config) (pts : List Point) (k : Nat),
    zonesAction cfg pts = .stopZone k ↔ IsFirstStop cfg.zones pts k) ∧
  (∀ (cfg : Config) (pts : List Point) (k r : Nat),
    zonesAction cfg pts = .slowdown k r ↔
      NoStop cfg.zones pts ∧ IsBestSlowdown cfg.zones pts k r) ∧
  (∀ (cfg : Config) (pts : List Point) (k r : Nat),
    zonesAction cfg pts = .approach k r ↔
      NoStop cfg.zones pts ∧ IsBestApproach cfg.zones pts k r) ∧
  (∀ (cfg : Config) (pts : List Point),
    zonesAction cfg pts = .pass ↔ NoStop cfg.zones pts ∧ NoSlowdown cfg.zones pts) ∧
  (∀ (cfg : Config) (pts : List Point), zonesAction cfg pts ≠ .stopSource) ∧
  (∀ (z : Zone),
    (z.shape.isSet = true ↔ ∃ s, z.shape = .fixed s) ∧
      (z.isApproach = true ↔ ∃ c, z.action = .approach c))

/-- PRIMARY SPEC: The zones a command is tested against are the configured
zones: there are as many, in the same order, and each has its configured
switch. Its action is the configured one, except that an approach zone
carries the estimate handed over for it with this command, or 0 if none was
handed over. Its shape and set number of points depend on where the shape
comes from. (1) A zone with a configured shape has that shape and its
configured number. (2) A zone that gets its shape from a topic and has none
stored has no shape. (3) A zone that gets its shape from a topic and has one
stored has the stored polygon: as stored if the zone is switched off, and
after the refresh with the positions handed over with this command if it is
switched on (refreshed_shape_has_the_positions_handed_over says what the
refresh gives). Its number is the configured one, or 0 if the stored shape is
marked unusable. -/
def zones_tested_are_the_configured_zones : Prop :=
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (liveConfig cfg st zoneVerts claims).zones.length = cfg.zones.length) ∧
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone) (s : Shape)
      (hk : cfg.zones[k]? = some z0)
      (hs : z0.shape = .fixed s),
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a }) ∧
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone)
      (hk : cfg.zones[k]? = some z0)
      (hs : z0.shape = .topic)
      (hnone : st.shapes.getD k none = none),
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a }) ∧
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone) (t0 : TopicShape)
      (hk : cfg.zones[k]? = some z0)
      (hs : z0.shape = .topic)
      (hsome : st.shapes.getD k none = some t0),
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        shape := .fixed (.polygon
          (if z0.enabled then (t0.refresh (zoneVerts.getD k none)).current else t0.current)),
        minPoints := if t0.unusable then 0 else z0.minPoints,
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a })

end ROSlean.CollisionMonitor.Spec

/-!
## One command at a time, in any situation

The specs in this section speak of a single command or event and hold in *any*
situation, whatever is remembered at that moment, including situations that no
run from start-up could produce.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: What one command that arrives with a clock reading gets
sent, and what it leaves in the monitor's memory, in any situation. Proved:
(1) the monitor sends a speed decision exactly when it is switched on, the
command consists of ordinary numbers, the decision is the one the zones and
the scan call for ((8) says which that is), and it is not a zero-speed
decision that has already been repeated for longer than the stop-repeat time;
(2) it sends no speed decision exactly when it is switched off, or the
command is not made of ordinary numbers, or that zero-speed exception
applies; (3) it sends a status report exactly when it is switched on, the
command consists of ordinary numbers, and the status differs from the last
status it remembers; (4) a command that is handled (monitor switched on,
ordinary numbers) leaves in memory: its own status, sent or not; whether zero
speed was called for, sent or not; the time the current run of zeros began,
which becomes this command's time if zero speed is called for and was not on
record, and stays otherwise; and the zone shapes, refreshed if the scan gives
a list of obstacle points to test (also an empty one; see (8)) and left alone
otherwise; the stage and the stored scan stay; (5) the refreshed list of
shapes has as many entries as before: the shape of a zone that is switched on
and takes its shape from messages is refreshed with the positions this
command hands over for that zone, and every other entry stays; (6) zero speed
is called for exactly when the decision is a stop, or the command's own three
planar speeds are zero, or the decision is a slowdown or an approach limit
whose factor is zero; (7) the status of a decision: 'unusable scan data' for
that stop, 'stop' with the zone for a zone stop, 'slowdown' or 'approach'
with the zone for those, and 'normal' for letting the command through, and
also for a slowdown or an approach limit of a command whose three planar
speeds are already zero; (8) the decision the zones and the scan call for is
the 'unusable scan data' stop if the scan gives no list of obstacle points,
and otherwise the zones' decision for those points, with the zones as they
are for this command; (9) a command is acknowledged exactly when it is
handled, also when neither a speed decision nor a status is sent (read from
the C++ code, not proved: for every acknowledged command the node publishes
the outlines of the enabled zones that are set to be shown). When the scan gives a list of points and which:
points_tested_are_the_scans_valid_readings. The zones as they are for this
command: zones_tested_are_the_configured_zones. 'Ordinary numbers':
ordinary_number_means_neither_infinite_nor_not_a_number. What 'zero' means
for a speed or a factor: zero_means_plus_or_minus_zero. The remembered status
starts as 'normal' (settings_are_recorded_as_given (11)) and is set back to
'normal' when the monitor is switched off (what_the_stage_requests_do (1));
what follows for the first command after switching on:
first_command_after_switching_on_is_answered (3). A command that is not
handled changes nothing: command_while_switched_off_is_dropped,
non_numeric_command_is_dropped. What the refresh of one shape gives:
refreshed_shape_has_the_positions_handed_over. A command without a clock
reading: no_clock_means_stop, after_the_clock_returns. The zones' decision
for a list of points in (8): what_the_zones_decide. Read from the code,
not proved: 'sends a speed decision' and 'sends a status report'
are the two parts of an acknowledgement (Output.velocity, Output.report), and
'not acknowledged' is the output 'silent'. -/
def answer_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (a : Action),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some a ↔
      st.phase = .active ∧ v.finite = true ∧ evaluate cfg st now scanPts zoneVerts claims = a ∧
        ¬ (a.yieldsZero v = true ∧ st.prevZero = true ∧
          st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ↔
      st.phase ≠ .active ∨ v.finite = false ∨
        ((evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = true ∧
          st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (r : Report),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report = some r ↔
      st.phase = .active ∧ v.finite = true ∧
        (evaluate cfg st now scanPts zoneVerts claims).report v = r ∧ r ≠ st.prevReport) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1 =
      { st with
        shapes :=
          if (sourcePoints cfg st now scanPts).isSome = true then
            refreshShapes cfg st.shapes zoneVerts
          else st.shapes
        prevZero := (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v
        stopStamp :=
          if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧
              st.prevZero = false then now
          else st.stopStamp
        prevReport := (evaluate cfg st now scanPts zoneVerts claims).report v }) ∧
  (∀ (cfg : Config)
      (shapes : List (Option TopicShape))
      (zoneVerts : List (Option (List Coords))),
    (refreshShapes cfg shapes zoneVerts).length = shapes.length ∧
      (∀ (k : Nat) (z : Zone), cfg.zones[k]? = some z →
        (refreshShapes cfg shapes zoneVerts)[k]? =
          shapes[k]?.map (fun o =>
            match z.shape with
            | .topic => if z.enabled = true then o.map (·.refresh (zoneVerts.getD k none)) else o
            | .fixed _ => o)) ∧
      ∀ (k : Nat), cfg.zones[k]? = none →
        (refreshShapes cfg shapes zoneVerts)[k]? = shapes[k]?) ∧
  (∀ (a : Action) (v : Twist),
    a.yieldsZero v = true ↔
      (a = .stopSource ∨ ∃ k, a = .stopZone k) ∨ v.planarZero = true ∨
        ∃ k r, (a = .slowdown k r ∨ a = .approach k r) ∧ F64.isZero r = true) ∧
  (∀ (a : Action) (v : Twist),
    a.report v =
      match a with
      | .stopSource => .source
      | .stopZone k => .stop k
      | .slowdown k _ => if v.planarZero = true then .normal else .slowdown k
      | .approach k _ => if v.planarZero = true then .normal else .approach k
      | .pass => .normal) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    evaluate cfg st now scanPts zoneVerts claims =
      match sourcePoints cfg st now scanPts with
      | none => .stopSource
      | some pts => zonesAction (liveConfig cfg st zoneVerts claims) pts) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 ≠ .silent ↔
      st.phase = .active ∧ v.finite = true)

end ROSlean.CollisionMonitor.Spec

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
approach zone, and every such factor is strictly below 1. (What 'below 1'
means for a stored factor is `below_one_means_from_zero_up_to_one`.) -/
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
zone demands a slowdown factor below 1 (in particular, if a slowdown zone with
such a factor is triggered), the decision is a stop, or a slowdown or approach
limit with a factor no larger than that; the factor chosen is then the
smallest demanded by any zone, named after the first zone that demands it. -/
def slowdown_is_strong_enough_for_one_command : Prop :=
  (∀ (cfg : Config)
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
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
  (∀ (cfg : Config)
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
      (hd : z.demand pts = some rz)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: if the monitor is switched
on, the command consists of ordinary numbers, the scan data is usable, no zone
is triggered and every approach zone is told 'no collision expected', then the
decision is to let the command through. A command that is not zero is then
always sent unchanged ('unchanged' as in answer_rule: its forward, sideways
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

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For the same zones (the same shapes and the same estimates
for the approach zones), adding obstacle points never makes the zones'
decision more permissive. Proved: (1) if a collection of points leads to a
stop naming some zone, every collection that contains those points (each at
least as often, in any order) leads to a stop naming that zone or an earlier
one; (2) if a collection leads to a slowdown or an approach limit by some
factor, every such larger collection leads to a stop, or to a slowdown or an
approach limit by a factor no larger; (3) the order of the points does not
matter: two collections with the same points, each as often, lead to the
same decision; (4) a scan with more readings gives such a larger collection:
if the readings of one scan, each with the position handed over for it,
appear in the same order among those of another scan with the same stated
shortest and longest range, then the obstacle points of the second contain
those of the first, each at least as often. So with (1) and (2), adding
readings to a scan never makes the zones' decision more permissive. The
zones' decision: what_the_zones_decide; it is the decision
for a command by answer_for_one_command (8). 'Contains, each at least as
often, in any order' is Mathlib's List.Subperm, and 'appear in the same
order among' its List.Sublist. The obstacle points of a scan are written in
(4) as points_tested_are_the_scans_valid_readings writes them: the valid
readings (what_a_valid_reading_is), in scan order, each at the position
handed over for it in whole millimetres
(rounding_errors_are_small_and_cautious). That spec says when this list is
the points a command is tested against, and when a scan is too old to be
used at all; neither is in (4). The time stamps of the two scans play no
part in (4): they may differ. (4) does not compare scans with different
stated ranges. -/
def more_obstacle_points_never_lift_a_stop : Prop :=
  (∀ (cfg : Config)
      {pts pts' : List Point}
      (h : pts.Subperm pts')
      (k : Nat)
      (hk : zonesAction cfg pts = .stopZone k),
    ∃ k', k' ≤ k ∧ zonesAction cfg pts' = .stopZone k') ∧
  (∀ (cfg : Config)
      {pts pts' : List Point}
      (h : pts.Subperm pts')
      (k r : Nat)
      (hk : zonesAction cfg pts = .slowdown k r ∨ zonesAction cfg pts = .approach k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r) ∧
  (∀ (cfg : Config) {pts pts' : List Point} (h : pts.Perm pts'),
    zonesAction cfg pts = zonesAction cfg pts') ∧
  (∀ (stamp stamp' rangeMin rangeMax : Nat) {bs bs' : List Beam} {c c' : List Coords}
      (h : (bs.zip c).Sublist (bs'.zip c')),
    (((bs.zip c).filter (fun bc => (Scan.mk stamp rangeMin rangeMax bs).validBeam bc.1)).map
        (fun bc => scanPointMm bc.2)).Subperm
      (((bs'.zip c').filter (fun bc => (Scan.mk stamp' rangeMin rangeMax bs').validBeam bc.1)).map
        (fun bc => scanPointMm bc.2)))

end ROSlean.CollisionMonitor.Spec
