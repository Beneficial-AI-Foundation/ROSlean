# Further specs

The 44 specs in this folder are proved, like every other spec, but they are
not among the specs for humans: they are not in [`specs.csv`](../../../../specs.csv)
and so are not shown where that table is shown.

Until 2026-12-11 they were primary specs in `SPEC/SPECS_FOR_HUMANS`. They were
moved out because `specs.csv` lists every primary spec, and the list was to
hold only the 25 most important ones. Four of those 25, `what_a_zone_demands`,
`zones_tested_are_the_configured_zones`, `answer_for_one_command` and
`points_tested_are_the_scans_valid_readings`, were moved out the same way on
2026-12-13, and a fifth, `zone_without_shape_never_acts`, on 2026-12-14, which
leaves 20. Two specs here were
never primary specs of their own: `every_demand_is_met_for_one_command` was the
second part of `slowdown_is_strong_enough_for_one_command`, which keeps its
first part (the case of a triggered slowdown zone); it was split off on
2026-12-13. `no_clock_means_stop_in_the_running_program` was the third part of
`no_clock_means_stop`, which keeps its two parts about the description; it
was split off on 2026-12-14. Moving them was the way to do that with
the tools as they are. If a way to mark a spec as "not shown" without moving
it is added later, this file says where each spec belongs.

## What was moved, and how

- Each statement moved from `SPEC/SPECS_FOR_HUMANS/<category>/<file>.lean` to
  the file of the same name in `SPEC/FURTHER_SPECS/<category>/`. Its Lean name
  and namespace did not change. Its comment starts with `FURTHER SPEC:` where
  it used to start with `PRIMARY SPEC:`; nothing else in the comment changed.
- Each proof `X.Proved.name` moved from `PROOF/ROSlean/Verified/<category>/<file>.lean`
  to `PROOF/ROSlean/Verified/Further/<category>/<file>.lean`, unchanged.
- Three files moved whole, because every spec in them moved:
  `Correctness/CollisionMonitorGeometry.lean`, `Correctness/CollisionMonitorNumberFormats.lean`, `Stability/TwistMuxSettings.lean`. They keep their
  introductions and section headings. The other files here have a short
  introduction of their own, and a section heading keeps its explanation only
  if the whole section moved.
- `scripts/SpecGraph.lean` knows a third class, FURTHER, for the specs of this
  folder. `scripts/specs_csv.py --further FILE` lists them, and CI checks the
  axioms of their proofs from that list.

Descriptions of the specs that stayed still refer to some of these specs by
name (for example to `which_values_are_refused` and
`rounding_errors_are_small_and_cautious`). The names are valid; the specs are
here.

## Where each spec stood

Paths in the second column are under `SPEC/SPECS_FOR_HUMANS/`. "Stood after"
is the spec directly above it in that file, in the order of 2026-12-11; that
order was the reading order and the order of `specs.csv`. The files were read
in this order (`SPEC/ROSleanSpec.lean`): `Stability/TwistMuxSettings`,
`Stability/CollisionMonitorBadInput`, `Correctness/TwistMux`,
`Correctness/CollisionMonitorDecision`, `Correctness/CollisionMonitorScanData`,
`Correctness/CollisionMonitorApproachZones`,
`Correctness/CollisionMonitorSwitchingOnAndOff`,
`Correctness/CollisionMonitorRepeatedStops`,
`Correctness/CollisionMonitorGeometry`,
`Correctness/CollisionMonitorNumberFormats`,
`Correctness/CollisionMonitorRunningProgram`.

| Spec | File it stood in | Section | Stood after | Proof |
| --- | --- | --- | --- | --- |
| `estimate_caps_the_speed` | `Correctness/CollisionMonitorApproachZones.lean` | The estimate cannot make things less safe | `nonsense_estimate_means_stop` | `ROSlean.CollisionMonitor.Proved.estimate_caps_the_speed` |
| `without_approach_zones_estimates_are_irrelevant` | `Correctness/CollisionMonitorApproachZones.lean` | When approach zones play no part | `estimate_caps_the_speed` | `ROSlean.CollisionMonitor.Proved.without_approach_zones_estimates_are_irrelevant` |
| `approach_zone_without_shape_never_acts` | `Correctness/CollisionMonitorApproachZones.lean` | When approach zones play no part | `without_approach_zones_estimates_are_irrelevant` | `ROSlean.CollisionMonitor.Proved.approach_zone_without_shape_never_acts` |
| `what_a_zone_demands` | `Correctness/CollisionMonitorDecision.lean` | What the rule speaks of | `zone_is_triggered_exactly_when` | `ROSlean.CollisionMonitor.Proved.what_a_zone_demands` |
| `what_the_zones_decide` | `Correctness/CollisionMonitorDecision.lean` | What the rule speaks of | `what_a_zone_demands` | `ROSlean.CollisionMonitor.Proved.what_the_zones_decide` |
| `zones_tested_are_the_configured_zones` | `Correctness/CollisionMonitorDecision.lean` | What the rule speaks of | `what_the_zones_decide` | `ROSlean.CollisionMonitor.Proved.zones_tested_are_the_configured_zones` |
| `answer_for_one_command` | `Correctness/CollisionMonitorDecision.lean` | One command at a time, in any situation | `zones_tested_are_the_configured_zones` | `ROSlean.CollisionMonitor.Proved.answer_for_one_command` |
| `every_demand_is_met_for_one_command` | `Correctness/CollisionMonitorDecision.lean` | One command at a time, in any situation | (was the second part of `slowdown_is_strong_enough_for_one_command`) | `ROSlean.CollisionMonitor.Proved.every_demand_is_met_for_one_command` |
| `more_obstacle_points_never_lift_a_stop` | `Correctness/CollisionMonitorDecision.lean` | One command at a time, in any situation | `clear_surroundings_for_one_command` | `ROSlean.CollisionMonitor.Proved.more_obstacle_points_never_lift_a_stop` |
| `circle_never_misses_an_obstacle` | `Correctness/CollisionMonitorGeometry.lean` | Rounding never loses an obstacle | (first in the file) | `ROSlean.CollisionMonitor.Margin.Proved.circle_never_misses_an_obstacle` |
| `polygon_edge_is_covered_by_a_safety_margin` | `Correctness/CollisionMonitorGeometry.lean` | Rounding never loses an obstacle | `circle_never_misses_an_obstacle` | `ROSlean.CollisionMonitor.Margin.Proved.polygon_edge_is_covered_by_a_safety_margin` |
| `inside_test_is_the_usual_one_plus_the_margin` | `Correctness/CollisionMonitorGeometry.lean` | Rounding never loses an obstacle | `polygon_edge_is_covered_by_a_safety_margin` | `ROSlean.CollisionMonitor.Proved.inside_test_is_the_usual_one_plus_the_margin` |
| `rounding_errors_are_small_and_cautious` | `Correctness/CollisionMonitorGeometry.lean` | How far rounding moves things | `inside_test_is_the_usual_one_plus_the_margin` | `ROSlean.CollisionMonitor.Margin.Proved.rounding_errors_are_small_and_cautious` |
| `zero_means_plus_or_minus_zero` | `Correctness/CollisionMonitorNumberFormats.lean` | Special values are read as the standard prescribes | (first in the file) | `ROSlean.CollisionMonitor.Proved.zero_means_plus_or_minus_zero` |
| `below_one_means_from_zero_up_to_one` | `Correctness/CollisionMonitorNumberFormats.lean` | Special values are read as the standard prescribes | `zero_means_plus_or_minus_zero` | `ROSlean.CollisionMonitor.Proved.below_one_means_from_zero_up_to_one` |
| `ordinary_number_means_neither_infinite_nor_not_a_number` | `Correctness/CollisionMonitorNumberFormats.lean` | Special values are read as the standard prescribes | `below_one_means_from_zero_up_to_one` | `ROSlean.CollisionMonitor.Convert.Proved.ordinary_number_means_neither_infinite_nor_not_a_number` |
| `one_is_read_as_1000_mm_and_1000000000_ns` | `Correctness/CollisionMonitorNumberFormats.lean` | The scale of a stored number, checked at the value 1 | `ordinary_number_means_neither_infinite_nor_not_a_number` | `ROSlean.CollisionMonitor.FFI.Proved.one_is_read_as_1000_mm_and_1000000000_ns` |
| `movement_is_never_held_back` | `Correctness/CollisionMonitorRepeatedStops.lean` | How long a stop is repeated | `zero_speed_is_repeated_for_the_stop_repeat_time` | `ROSlean.CollisionMonitor.Proved.movement_is_never_held_back` |
| `no_clock_means_stop_in_the_running_program` | `Correctness/CollisionMonitorRepeatedStops.lean` | When the clock cannot be read | (was the third part of `no_clock_means_stop`) | `ROSlean.CollisionMonitor.FFI.Proved.no_clock_means_stop_in_the_running_program` |
| `after_the_clock_returns` | `Correctness/CollisionMonitorRepeatedStops.lean` | When the clock cannot be read | `no_clock_means_stop` | `ROSlean.CollisionMonitor.FFI.Proved.after_the_clock_returns` |
| `clockless_commands_do_not_escape_the_other_guarantees` | `Correctness/CollisionMonitorRepeatedStops.lean` | When the clock cannot be read | `after_the_clock_returns` | `ROSlean.CollisionMonitor.Proved.clockless_commands_do_not_escape_the_other_guarantees` |
| `request_data_is_read_as_written` | `Correctness/CollisionMonitorRunningProgram.lean` | The running program does what the description says | `running_program_answers_as_described` | `ROSlean.CollisionMonitor.FFI.Proved.request_data_is_read_as_written` |
| `shape_request_stores_and_reports_the_shape` | `Correctness/CollisionMonitorRunningProgram.lean` | The running program does what the description says | `request_data_is_read_as_written` | `ROSlean.CollisionMonitor.FFI.Proved.shape_request_stores_and_reports_the_shape` |
| `settings_are_recorded_as_given` | `Correctness/CollisionMonitorRunningProgram.lean` | Settings arrive intact | `shape_request_stores_and_reports_the_shape` | `ROSlean.CollisionMonitor.FFI.Proved.settings_are_recorded_as_given` |
| `accepted_time_limit_is_used_as_given` | `Correctness/CollisionMonitorRunningProgram.lean` | Settings arrive intact | `settings_are_recorded_as_given` | `ROSlean.CollisionMonitor.Convert.Proved.accepted_time_limit_is_used_as_given` |
| `skipping_unneeded_work_changes_nothing` | `Correctness/CollisionMonitorRunningProgram.lean` | A shortcut that saves work | `accepted_time_limit_is_used_as_given` | `ROSlean.CollisionMonitor.FFI.Proved.skipping_unneeded_work_changes_nothing` |
| `points_tested_are_the_scans_valid_readings` | `Correctness/CollisionMonitorScanData.lean` | Which points the zones are tested against | `unusable_scan_data_for_one_command` | `ROSlean.CollisionMonitor.Proved.points_tested_are_the_scans_valid_readings` |
| `scan_changes_only_the_stored_scan` | `Correctness/CollisionMonitorScanData.lean` | What a new scan changes | `points_tested_are_the_scans_valid_readings` | `ROSlean.CollisionMonitor.Proved.scan_changes_only_the_stored_scan` |
| `with_the_check_off_unusable_scan_data_never_causes_a_stop` | `Correctness/CollisionMonitorScanData.lean` | A caveat: the check can be switched off | `scan_changes_only_the_stored_scan` | `ROSlean.CollisionMonitor.Proved.with_the_check_off_unusable_scan_data_never_causes_a_stop` |
| `what_the_stage_requests_do` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Switched off means silent | `silent_unless_switched_on` | `ROSlean.CollisionMonitor.Proved.what_the_stage_requests_do` |
| `first_command_after_switching_on_is_answered` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Switched off means silent | `what_the_stage_requests_do` | `ROSlean.CollisionMonitor.Proved.first_command_after_switching_on_is_answered` |
| `command_while_switched_off_is_dropped` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | One command at a time, in any situation | `first_command_after_switching_on_is_answered` | `ROSlean.CollisionMonitor.Proved.command_while_switched_off_is_dropped` |
| `shape_message_changes_only_its_own_zone` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Zones whose shape arrives while running | `command_while_switched_off_is_dropped` | `ROSlean.CollisionMonitor.Proved.shape_message_changes_only_its_own_zone` |
| `refreshed_shape_has_the_positions_handed_over` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Zones whose shape arrives while running | `shape_message_changes_only_its_own_zone` | `ROSlean.CollisionMonitor.Proved.refreshed_shape_has_the_positions_handed_over` |
| `unusable_shape_means_stop` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Zones whose shape arrives while running | `refreshed_shape_has_the_positions_handed_over` | `ROSlean.CollisionMonitor.Proved.unusable_shape_means_stop` |
| `zone_without_shape_never_acts` | `Correctness/CollisionMonitorSwitchingOnAndOff.lean` | Zones whose shape arrives while running | `unusable_shape_means_stop` | `ROSlean.CollisionMonitor.Proved.zone_without_shape_never_acts` |
| `settings_are_kept_as_given_within_limits` | `Correctness/TwistMux.lean` | The program that actually runs on the robot | `running_program_follows_the_rule` | `ROSlean.Mux.Proved.settings_are_kept_as_given_within_limits` |
| `bad_settings_are_never_accepted` | `Stability/CollisionMonitorBadInput.lean` | Refused settings | (first in the file) | `ROSlean.CollisionMonitor.FFI.Proved.bad_settings_are_never_accepted` |
| `settings_are_accepted_exactly_when` | `Stability/CollisionMonitorBadInput.lean` | Refused settings | `bad_settings_are_never_accepted` | `ROSlean.CollisionMonitor.FFI.Proved.settings_are_accepted_exactly_when` |
| `which_values_are_refused` | `Stability/CollisionMonitorBadInput.lean` | Refused settings | `refused_settings_mean_stop` | `ROSlean.CollisionMonitor.Convert.Proved.which_values_are_refused` |
| `faulty_readings_are_ignored` | `Stability/CollisionMonitorBadInput.lean` | Faulty laser readings | `which_values_are_refused` | `ROSlean.CollisionMonitor.Proved.faulty_readings_are_ignored` |
| `what_a_valid_reading_is` | `Stability/CollisionMonitorBadInput.lean` | Faulty laser readings | `faulty_readings_are_ignored` | `ROSlean.CollisionMonitor.Proved.what_a_valid_reading_is` |
| `far_away_points_change_nothing` | `Stability/CollisionMonitorBadInput.lean` | Extreme and malformed raw data | `non_numeric_command_is_dropped` | `ROSlean.CollisionMonitor.Margin.Proved.far_away_points_change_nothing` |
| `out_of_range_settings_behavior` | `Stability/TwistMuxSettings.lean` | Out-of-range settings | (first in the file) | `ROSlean.Mux.Proved.out_of_range_settings_behavior` |

## Putting a spec back

1. Move its `def`, with its comment, back to the file and place given above,
   inside a `namespace … .Spec` block like its neighbours, and change
   `FURTHER SPEC:` to `PRIMARY SPEC:`. If the file no longer exists in
   `SPECS_FOR_HUMANS`, move the whole file back and add its import to
   `SPEC/ROSleanSpec.lean` at its place in the reading order.
2. Move its `Proved` theorem back from `PROOF/ROSlean/Verified/Further/…` to
   the file of the same name under `PROOF/ROSlean/Verified/…`, and fix the
   imports in `PROOF/ROSlean/Verified.lean` if a file appears or disappears.
3. From `SRC/LEAN`: `lake build`, then
   `lake env lean --run ../../scripts/SpecGraph.lean`. At the repository root:
   `python3 scripts/specs_csv.py` and `python3 scripts/challenge.py`.
4. Update the counts in `SRC/LEAN/README.md` and `SPEC/DEPENDENCY_GRAPH.md`,
   and the table above.

`every_demand_is_met_for_one_command` was a part and not a spec. To put it
back, make its statement the second conjunct of
`slowdown_is_strong_enough_for_one_command` again and
`ROSlean.CollisionMonitor.demand_bound` the second component of that spec's
proof, and remove the further spec and its proof; then steps 3 and 4.
Likewise `no_clock_means_stop_in_the_running_program`: make its statement the third conjunct of
`no_clock_means_stop` again and
`ROSlean.CollisionMonitor.FFI.cm_noClock_kind_after_requests` the third
component of that spec's proof.

The commit before the move has every file as it was.
