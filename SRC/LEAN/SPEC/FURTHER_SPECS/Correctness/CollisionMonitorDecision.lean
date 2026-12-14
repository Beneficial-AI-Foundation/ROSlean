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
# Collision monitor: let through, slow down or stop (further specs)

Specs that are proved but are not among the specs for humans. They stood in
`SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean`, which introduces the words used here;
`SPEC/FURTHER_SPECS/README.md` records where each one stood.
-/

/-!
## What the rule speaks of
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: What a zone demands for a list of points. (1) A stop zone
demands no factor (the rule handles its stop separately). (2) A slowdown zone
demands its configured factor if it is triggered, and nothing if it is not.
(3) An approach zone that is switched on and has a shape always demands a
factor: 0, which means zero speed, if it is triggered; otherwise its estimate,
if the estimate's bit pattern is at most that of 1, and 0 if it is not
(the secondary spec one_lt_or_zero_iff says which numbers that covers). (4) An approach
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

/-- FURTHER SPEC: What the zones decide for a list of obstacle points, case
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

/-- FURTHER SPEC: The zones a command is tested against are the configured
zones: there are as many, in the same order, and each has its configured
switch. Its action is the configured one, except that an approach zone
carries the estimate handed over for it with this command, or 0 if none was
handed over. Its shape and set number of points depend on where the shape
comes from. (1) A zone with a configured shape has that shape and its
configured number. (2) A zone that gets its shape from a topic and has none
stored has no shape. (3) A zone that gets its shape from a topic and has one
stored has the stored polygon. -/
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
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: What one command that arrives with a clock reading gets
sent, and what it leaves in the monitor's memory, in any situation. Proved:
- (1) the monitor sends a speed decision exactly when it is switched on, the
command consists of ordinary numbers, the decision is the one the zones and
the scan call for ((8) says which that is), and it is not a zero-speed
decision that has already been repeated for longer than the stop-repeat time;

- (2) it sends no speed decision exactly when it is switched off, or the
command is not made of ordinary numbers, or that zero-speed exception
applies;

- (3) it sends a status report exactly when it is switched on, the
command consists of ordinary numbers, and the status differs from the last
status it remembers;

- (4) a command that is handled (monitor switched on,
ordinary numbers) leaves in memory: its own status, sent or not; whether zero
speed was called for, sent or not; the time the current run of zeros began,
which becomes this command's time if zero speed is called for and was not on
record, and stays otherwise; and the zone shapes, refreshed if the scan gives
a list of obstacle points to test (also an empty one; see (8)) and left alone
otherwise; the stage and the stored scan stay;

- (5) the refreshed list of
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

/-- FURTHER SPEC: The general case of
slowdown_is_strong_enough_for_one_command, for any zone, approach zones
included. For one command in any situation with usable scan data: if a zone
demands a factor below 1, the decision is a stop, or a slowdown or approach
limit with a factor no larger than that; the factor chosen is then the
smallest demanded by any zone, named after the first zone that demands it.
What a zone demands: what_a_zone_demands. -/
def every_demand_is_met_for_one_command : Prop :=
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
      (hd : z.demand pts = some rz)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r

/-- FURTHER SPEC: For the same zones (the same shapes and the same estimates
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
