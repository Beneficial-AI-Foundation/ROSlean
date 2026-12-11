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

end ROSlean.CollisionMonitor.Spec

/-!
## One command at a time, in any situation
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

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
