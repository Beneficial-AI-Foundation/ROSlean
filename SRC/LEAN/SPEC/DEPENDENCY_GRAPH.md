# Dependency graph of the specs

An arrow `A → B` means: the proof of spec `A` uses spec `B` (directly, or through
lemmas that are not specs). It was computed from the compiled proofs, not written
by hand.

* A **primary spec** is one of the 20 specs in `SPECS_FOR_HUMANS`; several of them
  merge closely related statements (their *parts*, 45 in all). 16 of them
  are used by no other spec.
* 4 primary specs are **promoted** (marked ⬆ below): the proofs of other specs
  use them. By the graph alone they would be secondary. Two are single-step
  statements of the collision monitor (`stop_for_one_command`,
  `non_numeric_command_is_dropped`), kept with the primary specs because they
  are the simplest statements of what happens to one message. Two are the twist
  mux's rule and its link to the running program, which the proofs of
  `emergency_lock_blocks_everything` and of the further spec
  `out_of_range_settings_behavior` use.
* A **further spec** is one of the 44 specs in `FURTHER_SPECS` (159 parts): proved,
  but not among the specs for humans and not in `specs.csv`. They were primary
  specs until 2026-12-11, four of them until 2026-12-13, one until 2026-12-14; two more were parts of
  primary spec (`FURTHER_SPECS/README.md`). A further spec may be used
  by other specs or by none.
* A **secondary spec** is used in the proof of at least one other spec and is
  neither primary nor further. These are the 179 specs in `SECONDARY_SPECS`.

A name printed in **bold** on the right of an arrow is a promoted primary spec;
a short name that is not bold is a further spec.

The same graph for Graphviz is in `DEPENDENCY_GRAPH.dot`.

## Primary specs and the specs they rest on

### Stability / CollisionMonitorBadInput

* **`refused_settings_mean_stop`** (parts: `CollisionMonitor.FFI.cm_not_ok_after_requests`, `CollisionMonitor.FFI.cm_not_ok_noClock_after_requests`)
  → `after_the_clock_returns`, `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.cmOnCmdFast_eq`, `CollisionMonitor.FFI.execFast_eq_exec`, `CollisionMonitor.FFI.exec_cfg`, `CollisionMonitor.noClock_keeps`, `CollisionMonitor.step_phase`
* **`non_numeric_command_is_dropped`** ⬆ (parts: `CollisionMonitor.step_cmd_of_not_finite`, `CollisionMonitor.FFI.noClock_drops_non_numeric`)
  → `after_the_clock_returns`

### Correctness / TwistMux

* **`forwarding_rule`** ⬆ (`Mux.run_forward_iff_history`)
  → `Mux.forwarding_rule_for_one_command`, `Mux.getD_setPad`, `Mux.inputLive_iff`, `Mux.lockActive_iff`
* **`lock_blocks_weaker_sources`** (parts: `Mux.run_not_forward_of_lock_true`, `Mux.run_not_forward_of_silent_lock`)
  → `Mux.getD_setPad`, `Mux.lockActive_iff`, `Mux.passed_on_command_respects_priorities_and_locks`, `Mux.silent_lock_blocks_in_any_situation`
* **`emergency_lock_blocks_everything`** (`Mux.not_forward_of_top_lock_on`)
  → **`forwarding_rule`**, **`running_program_follows_the_rule`**
* **`stronger_fresh_source_wins`** (parts: `Mux.run_not_forward_of_higher_live`, `Mux.run_not_forward_of_earlier_equal_live`)
  → `Mux.getD_setPad`, `Mux.inputLive_iff`, `Mux.passed_on_command_respects_priorities_and_locks`
* **`running_program_follows_the_rule`** ⬆ (`Mux.muxForward_after_setup`)
  → *(no other spec)*

### Correctness / CollisionMonitorDecision

* **`answer_rule`** (parts: `CollisionMonitor.velocity_eq_pass_iff`, `CollisionMonitor.velocity_eq_slowdown_iff`, `CollisionMonitor.velocity_eq_approach_iff`, `CollisionMonitor.velocity_eq_stopZone_iff`, `CollisionMonitor.velocity_eq_stopSource_iff`)
  → `answer_for_one_command`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_eq_pass_iff`, `CollisionMonitor.evaluate_eq_slowdown_iff`, `CollisionMonitor.evaluate_eq_stopSource_iff`, `CollisionMonitor.evaluate_eq_stopZone_iff`
* **`zone_is_triggered_exactly_when`** (`CollisionMonitor.triggered_iff_shape`)
  → `CollisionMonitor.triggered_iff`
* **`stop_for_one_command`** ⬆ (parts: `CollisionMonitor.stop`, `CollisionMonitor.velocity_of_isStop`)
  → `CollisionMonitor.evaluate_eq_stopZone_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.velocity_cmd`
* **`never_speeds_up_for_one_event`** (`CollisionMonitor.no_amplification`)
  → `answer_for_one_command`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_slowdown_only_if`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* **`slowdown_is_strong_enough_for_one_command`** (`CollisionMonitor.slowdown_bound`)
  → `every_demand_is_met_for_one_command`
* **`clear_surroundings_for_one_command`** (parts: `CollisionMonitor.pass_through`, `CollisionMonitor.pass_through_of_nonzero`)
  → `CollisionMonitor.evaluate_eq_pass_iff`, `CollisionMonitor.velocity_cmd`

### Correctness / CollisionMonitorScanData

* **`unusable_scan_data_for_one_command`** (parts: `CollisionMonitor.source_invalid`, `CollisionMonitor.stale`, `CollisionMonitor.no_transform`)
  → **`stop_for_one_command`**, `CollisionMonitor.evaluate_eq_stopSource_iff`

### Correctness / CollisionMonitorApproachZones

* **`obstacle_inside_approach_zone_means_stop`** (`CollisionMonitor.approach_static_stop`)
  → `every_demand_is_met_for_one_command`, `CollisionMonitor.triggered_iff`
* **`nonsense_estimate_means_stop`** (`CollisionMonitor.approach_nonsense_claim_stop`)
  → `CollisionMonitor.Margin.one_lt_or_zero_iff`, `CollisionMonitor.approach_bad_claim_stop`

### Correctness / CollisionMonitorSwitchingOnAndOff

* **`silent_unless_switched_on`** (parts: `CollisionMonitor.run_silent_before_activate`, `CollisionMonitor.run_silent_after_deactivate`, `CollisionMonitor.run_silent_after_shutdown`, `CollisionMonitor.run_silent_of_no_activate`, `CollisionMonitor.step_of_finalized`, `CollisionMonitor.sent_only_when_switched_on`)
  → `command_while_switched_off_is_dropped`, `CollisionMonitor.output_of_not_active`, `CollisionMonitor.run_output`, `CollisionMonitor.run_phase`, `CollisionMonitor.run_processed`

### Correctness / CollisionMonitorRepeatedStops

* **`zero_speed_is_repeated_for_the_stop_repeat_time`** (parts: `CollisionMonitor.zero_period`, `CollisionMonitor.velocity_of_within_stopPubTimeout`, `CollisionMonitor.first_zero_is_sent`)
  → `answer_for_one_command`, `CollisionMonitor.run_zero_streak`, `CollisionMonitor.step_zero_start`, `CollisionMonitor.velocity_cmd`, `CollisionMonitor.velocity_of_not_prevZero`
* **`no_clock_means_stop`** (parts: `CollisionMonitor.FFI.noClock_answer`, `CollisionMonitor.noClock_processed_iff`)
  → `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_output`

### Correctness / CollisionMonitorRunningProgram

* **`running_program_answers_as_described`** (parts: `CollisionMonitor.FFI.cm_readBack_after_requests`, `CollisionMonitor.FFI.cm_readBack_noClock_after_requests`, `CollisionMonitor.FFI.cm_phase_cases_after_requests`, `CollisionMonitor.FFI.cmOnCmdFast_is_cmOnCmd`, `CollisionMonitor.FFI.cm_out_codes`, `CollisionMonitor.FFI.monitor_after_requests`)
  → `after_the_clock_returns`, `CollisionMonitor.FFI.applyNoClock_of_ok`, `CollisionMonitor.FFI.cmOnCmdFast_eq`, `CollisionMonitor.FFI.execFast_eq_exec`, `CollisionMonitor.FFI.exec_cfg`, `CollisionMonitor.FFI.exec_st`, `CollisionMonitor.FFI.outputOfCodes_codes`, `CollisionMonitor.FFI.readBack_eq`, `CollisionMonitor.inv_init`, `CollisionMonitor.inv_step`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`

## Further specs and the specs they rest on

### Stability / TwistMuxSettings

* **`out_of_range_settings_behavior`** (parts: `Mux.not_forward_of_priority_nonpos`, `Mux.not_forward_of_stronger_unlimited`, `Mux.forward_eq_of_unlimited_lock_off`, `Mux.forward_eq_without_locks_of_top_priority`, `Mux.not_forward_of_earlier_top_unlimited`)
  → **`forwarding_rule`**, **`running_program_follows_the_rule`**

### Stability / CollisionMonitorBadInput

* **`bad_settings_are_never_accepted`** (parts: `CollisionMonitor.FFI.not_ok_of_refused_call`, `CollisionMonitor.FFI.not_ok_of_stray_vertex`, `CollisionMonitor.FFI.not_ok_without_set_source`, `CollisionMonitor.FFI.not_ok_of_entry`, `CollisionMonitor.FFI.foldl_addVertex_refused`, `CollisionMonitor.zone_ok_iff`, `CollisionMonitor.FFI.cmOk_of_source_only`)
  → `CollisionMonitor.FFI.cmOk_iff`, `CollisionMonitor.FFI.exec_marked_mono`, `CollisionMonitor.FFI.exec_marked_of_refused`, `CollisionMonitor.FFI.not_ok_of_marked`, `CollisionMonitor.shape_ok_iff`
* **`settings_are_accepted_exactly_when`** (parts: `CollisionMonitor.FFI.fresh_settings_records`, `CollisionMonitor.FFI.accepted_exactly_when`)
  → `CollisionMonitor.FFI.cmOk_iff`
* **`which_values_are_refused`** (parts: `CollisionMonitor.FFI.vertexOfRaw_eq_none_iff`, `CollisionMonitor.Convert.radiusMm_eq_none_iff`, `CollisionMonitor.Convert.timeoutNs_isSome_iff`, `CollisionMonitor.Convert.sourceTimeoutNs_eq_none_iff`, `CollisionMonitor.Convert.minPointsOfRaw_eq_some_iff`)
  → `CollisionMonitor.Convert.timeoutNs_of_huge`, `CollisionMonitor.Convert.timeoutNs_of_neg`, `CollisionMonitor.Convert.timeoutNs_of_not_finite`, `CollisionMonitor.Convert.vertexMm_isSome_iff`
* **`faulty_readings_are_ignored`** (parts: `CollisionMonitor.output_filter_validBeam`, `CollisionMonitor.state_filter_validBeam`, `CollisionMonitor.points_of_not_validBeam`, `CollisionMonitor.mem_points_iff`, `CollisionMonitor.points_length_le`, `CollisionMonitor.points_eq_nil_iff`)
  → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.points_eq`, `CollisionMonitor.points_length`, `CollisionMonitor.step_cmd`
* **`what_a_valid_reading_is`** (`CollisionMonitor.validBeam_iff_value`)
  → `CollisionMonitor.le_iff_value`
* **`far_away_points_change_nothing`** (parts: `CollisionMonitor.Margin.far_point_in_no_bounded_shape`, `CollisionMonitor.Margin.bounded_zones_ignore_far_points`, `CollisionMonitor.Margin.described_live_zones_bounded`, `CollisionMonitor.Margin.scanPointMm_inRange`, `CollisionMonitor.Margin.inRange_iff`, `CollisionMonitor.Margin.coordLimit_value`)
  → `CollisionMonitor.Convert.coordMm_natAbs_le`, `CollisionMonitor.FFI.cmOk_iff`, `CollisionMonitor.config_ok_iff`, `CollisionMonitor.contains_eq_false_of_far'`, `CollisionMonitor.inv_init`, `CollisionMonitor.inv_step`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`, `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_foreign`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`, `CollisionMonitor.refresh_unusable`, `CollisionMonitor.shape_ok_iff`, `CollisionMonitor.withShape_fields`, `CollisionMonitor.withShape_none`, `CollisionMonitor.withShape_of_fixed`, `CollisionMonitor.withShape_of_topic`

### Correctness / TwistMux

* **`settings_are_kept_as_given_within_limits`** (parts: `Mux.configOf_nil`, `Mux.configOf_addInput`, `Mux.configOf_addLock`)
  → *(no other spec)*

### Correctness / CollisionMonitorDecision

* **`what_a_zone_demands`** (parts: `CollisionMonitor.demand_eq_none_of_stop`, `CollisionMonitor.demand_eq_of_slowdown`, `CollisionMonitor.demand_eq_of_approach_set`, `CollisionMonitor.demand_eq_none_of_approach_off`)
  → *(no other spec)*
* **`what_the_zones_decide`** (parts: `CollisionMonitor.zones_decide_stop_iff`, `CollisionMonitor.zones_decide_slowdown_iff`, `CollisionMonitor.zones_decide_approach_iff`, `CollisionMonitor.zones_decide_pass_iff`, `CollisionMonitor.zones_never_decide_stopSource`, `CollisionMonitor.has_shape_and_is_approach`)
  → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`
* **`zones_tested_are_the_configured_zones`** (parts: `CollisionMonitor.liveConfig_zones_length`, `CollisionMonitor.liveConfig_zone_of_fixed`, `CollisionMonitor.liveConfig_zone_of_topic_none`, `CollisionMonitor.liveConfig_zone_of_topic_some`)
  → `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.refresh_unusable`
* **`answer_for_one_command`** (parts: `CollisionMonitor.velocity_eq_some_iff`, `CollisionMonitor.velocity_eq_none_iff`, `CollisionMonitor.report_eq_some_iff`, `CollisionMonitor.handled_command_state`, `CollisionMonitor.moved_shapes`, `CollisionMonitor.zero_speed_called_for`, `CollisionMonitor.status_of_decision`, `CollisionMonitor.decision_called_for`, `CollisionMonitor.command_acknowledged`)
  → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.processed_iff`, `CollisionMonitor.report_cmd`, `CollisionMonitor.step_cmd`, `CollisionMonitor.velocity_cmd`
* **`every_demand_is_met_for_one_command`** (`CollisionMonitor.demand_bound`)
  → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`
* **`more_obstacle_points_never_lift_a_stop`** (parts: `CollisionMonitor.more_points_keep_a_stop`, `CollisionMonitor.more_points_keep_a_factor`, `CollisionMonitor.zonesAction_perm`, `CollisionMonitor.more_readings_more_points`)
  → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.zonesAction_eq_of_map`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`

### Correctness / CollisionMonitorScanData

* **`points_tested_are_the_scans_valid_readings`** (`CollisionMonitor.sourcePoints_eq_some_iff_readings`)
  → `CollisionMonitor.sourcePoints_eq_some_iff`
* **`scan_changes_only_the_stored_scan`** (`CollisionMonitor.step_scan`)
  → *(no other spec)*
* **`with_the_check_off_unusable_scan_data_never_causes_a_stop`** (parts: `CollisionMonitor.evaluate_ne_stopSource_of_off`, `CollisionMonitor.no_points_when_limit_zero`)
  → `CollisionMonitor.evaluate_eq_stopSource_iff`

### Correctness / CollisionMonitorApproachZones

* **`estimate_caps_the_speed`** (parts: `CollisionMonitor.approach_claim_bound`, `CollisionMonitor.lower_estimates_lower_factor`)
  → `every_demand_is_met_for_one_command`, `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`
* **`without_approach_zones_estimates_are_irrelevant`** (`CollisionMonitor.step_claims_irrelevant`)
  → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.evaluate_of_no_approach`, `CollisionMonitor.step_cmd`
* **`approach_zone_without_shape_never_acts`** (parts: `CollisionMonitor.approach_decision_without_shape`, `CollisionMonitor.named_nowhere_without_shape`)
  → `answer_for_one_command`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.output_of_no_shape`, `CollisionMonitor.processed_iff`, `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.withShape_none`

### Correctness / CollisionMonitorSwitchingOnAndOff

* **`what_the_stage_requests_do`** (parts: `CollisionMonitor.lifecycle_steps`, `CollisionMonitor.stage_after_run`)
  → `CollisionMonitor.run_phase`, `CollisionMonitor.step_phase`
* **`first_command_after_switching_on_is_answered`** (`CollisionMonitor.run_first_command`)
  → `scan_changes_only_the_stored_scan`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.report_cmd`, `CollisionMonitor.run_append`, `CollisionMonitor.run_phase`, `CollisionMonitor.step_activate`, `CollisionMonitor.velocity_of_not_prevZero`
* **`command_while_switched_off_is_dropped`** (`CollisionMonitor.step_cmd_of_not_active`)
  → *(no other spec)*
* **`shape_message_changes_only_its_own_zone`** (parts: `CollisionMonitor.shape_message_step`, `CollisionMonitor.shape_message_accepted_iff`, `CollisionMonitor.step_shape_same`, `CollisionMonitor.shapes_after_accepted`, `CollisionMonitor.zonesAction_withShapes_congr`, `CollisionMonitor.run_shapes_length`)
  → `CollisionMonitor.acceptShape_eq_some_iff`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.withShape_fields`, `CollisionMonitor.zonesAction_eq_of_map`
* **`refreshed_shape_has_the_positions_handed_over`** (parts: `CollisionMonitor.refresh_eq_of_foreign`, `CollisionMonitor.refresh_eq_self`)
  → `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`
* **`unusable_shape_means_stop`** (parts: `CollisionMonitor.run_stop_after_unusable'`, `CollisionMonitor.acceptShape_unusable_iff_mm`, `CollisionMonitor.triggered_unusable_of_triggered`)
  → `CollisionMonitor.acceptShape_eq_some_iff`, `CollisionMonitor.output_of_unusable`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.run_append`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_keeps_unusable`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shape_unusable`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.triggered_of_unusable`, `CollisionMonitor.withShape_fields`
* **`zone_without_shape_never_acts`** (parts: `CollisionMonitor.run_shapeless_zone`, `CollisionMonitor.run_shapeless_state`)
  → `answer_for_one_command`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.no_shape_of_unconfigured`, `CollisionMonitor.output_of_no_shape`, `CollisionMonitor.processed_iff`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.run_append`, `CollisionMonitor.run_phase`, `CollisionMonitor.step_no_shape`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.withShape_none`

### Correctness / CollisionMonitorRepeatedStops

* **`movement_is_never_held_back`** (parts: `CollisionMonitor.velocity_of_not_yieldsZero`, `CollisionMonitor.run_withheld_after_published`)
  → `answer_for_one_command`, `CollisionMonitor.run_withheld_last_published_zero`
* **`no_clock_means_stop_in_the_running_program`** (`CollisionMonitor.FFI.cm_noClock_kind_after_requests`)
  → `after_the_clock_returns`, `CollisionMonitor.FFI.applyNoClock_of_ok`, `CollisionMonitor.FFI.execFast_eq_exec`, `CollisionMonitor.FFI.exec_cfg`, `CollisionMonitor.FFI.exec_st`
* **`after_the_clock_returns`** (parts: `CollisionMonitor.FFI.noClock_handled`, `CollisionMonitor.FFI.noClock_not_handled`, `CollisionMonitor.velocity_after_noClock`, `CollisionMonitor.FFI.cmOnCmdNoClock_keeps`)
  → `CollisionMonitor.evaluate_after_noClock`, `CollisionMonitor.noClock_keeps`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`, `CollisionMonitor.velocity_cmd`
* **`clockless_commands_do_not_escape_the_other_guarantees`** (parts: `CollisionMonitor.mixed_next_velocity`, `CollisionMonitor.noClock_unreachable`)
  → `CollisionMonitor.agreesUpToReport_step`, `CollisionMonitor.mixed_from_init`, `CollisionMonitor.noClock_state`, `CollisionMonitor.source_report_has_zero`

### Correctness / CollisionMonitorGeometry

* **`circle_never_misses_an_obstacle`** (parts: `CollisionMonitor.Convert.circle_safe`, `CollisionMonitor.Margin.circle_safe_shim`, `CollisionMonitor.Margin.circle_test_exact`)
  → `CollisionMonitor.Convert.coordMm_abs_le`, `CollisionMonitor.Convert.radiusMm_ge`, `CollisionMonitor.contains_circle_iff`, `CollisionMonitor.contains_circle_of_truncated`
* **`polygon_edge_is_covered_by_a_safety_margin`** (parts: `CollisionMonitor.Margin.contains_of_shim_mm`, `CollisionMonitor.Margin.contains_of_shim_settings`, `CollisionMonitor.Margin.contains_of_rounded`)
  → `CollisionMonitor.Margin.contains_of_close`, `CollisionMonitor.Margin.scanPointMm_sub_lt`, `CollisionMonitor.Margin.vertexPointMm_sub_le`
* **`inside_test_is_the_usual_one_plus_the_margin`** (parts: `CollisionMonitor.contains_polygon_iff`, `CollisionMonitor.crosses_iff_upstream`, `CollisionMonitor.Margin.margin_is_sqrt5`, `CollisionMonitor.Margin.edges_are_cyclic_pairs`, `CollisionMonitor.Margin.box_crossings_odd`)
  → `CollisionMonitor.nearSegment_iff`
* **`rounding_errors_are_small_and_cautious`** (parts: `CollisionMonitor.Convert.coordMm_abs_gt`, `CollisionMonitor.Margin.coordMm_toward_zero`, `CollisionMonitor.Convert.coordMm_sign`, `CollisionMonitor.Margin.vertexOfRaw_sub_le`, `CollisionMonitor.Margin.vertexPointMm_finite_mm`, `CollisionMonitor.Margin.vertexPointMm_sub_le_mm`, `CollisionMonitor.Margin.vertexPointMm_small`, `CollisionMonitor.Margin.scanPointMm_coords`, `CollisionMonitor.Convert.radiusMm_abs`, `CollisionMonitor.Convert.radiusMm_le_limit`, `CollisionMonitor.Margin.radiusMm_at_least_one_more`, `CollisionMonitor.Convert.radiusMm_lt`)
  → `CollisionMonitor.Convert.coordMm_abs_le`, `CollisionMonitor.Convert.radiusMm_ge`, `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt`, `CollisionMonitor.Margin.vertexMagMm_eq`, `CollisionMonitor.Margin.vertexPointMm_sub_le`

### Correctness / CollisionMonitorNumberFormats

* **`zero_means_plus_or_minus_zero`** (parts: `CollisionMonitor.isZero_iff_of_lt`, `CollisionMonitor.isZero_iff_magVal`, `CollisionMonitor.planarZero_iff`)
  → `CollisionMonitor.magVal_strictMono`
* **`below_one_means_from_zero_up_to_one`** (`CollisionMonitor.lt_one_iff`)
  → `CollisionMonitor.magVal_one`, `CollisionMonitor.magVal_strictMono`
* **`ordinary_number_means_neither_infinite_nor_not_a_number`** (parts: `CollisionMonitor.finite_iff`, `CollisionMonitor.Convert.mant_shift_eq_magVal`)
  → `CollisionMonitor.isFinite_iff`
* **`one_is_read_as_1000_mm_and_1000000000_ns`** (`CollisionMonitor.FFI.one_is_read_at_scale`)
  → *(no other spec)*

### Correctness / CollisionMonitorRunningProgram

* **`request_data_is_read_as_written`** (parts: `CollisionMonitor.FFI.events_lifecycle`, `CollisionMonitor.FFI.events_scan_encoded`, `CollisionMonitor.FFI.events_shape_encoded`, `CollisionMonitor.FFI.events_cmd_encoded`)
  → *(no other spec)*
* **`shape_request_stores_and_reports_the_shape`** (parts: `CollisionMonitor.FFI.shape_request_accepted_iff`, `CollisionMonitor.FFI.cmOnShape_of_accepted`, `CollisionMonitor.FFI.cmOnShape_of_refused`, `CollisionMonitor.FFI.cmShapeUnusable_after`, `CollisionMonitor.FFI.shape_queries_read`)
  → `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.cmShapeAccepted_iff`, `CollisionMonitor.FFI.cmShapeUnusable_eq`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shape_unusable`
* **`settings_are_recorded_as_given`** (parts: `CollisionMonitor.FFI.builderNew_eq`, `CollisionMonitor.FFI.builderSetSource_eq`, `CollisionMonitor.FFI.builderSetStopPubTimeout_eq`, `CollisionMonitor.FFI.zoneOfRaw_fields`, `CollisionMonitor.FFI.actionOfRaw_cases`, `CollisionMonitor.FFI.builderAddCircle_zones`, `CollisionMonitor.FFI.builderAddTopicPolygon_eq`, `CollisionMonitor.FFI.foldl_addVertex`, `CollisionMonitor.FFI.builder_cfg_eq`, `CollisionMonitor.FFI.cmNew_eq`, `CollisionMonitor.FFI.state_init_eq`, `CollisionMonitor.FFI.cmOk_zones_ok`)
  → `CollisionMonitor.FFI.builderAddPolygon_zones`, `CollisionMonitor.FFI.cmOk_iff`
* **`accepted_time_limit_is_used_as_given`** (parts: `CollisionMonitor.Convert.timeoutNs_value`, `CollisionMonitor.Convert.sourceTimeoutNs_own`, `CollisionMonitor.Convert.sourceTimeoutNs_default`, `CollisionMonitor.Convert.nsViaSeconds_bounds`)
  → *(no other spec)*
* **`skipping_unneeded_work_changes_nothing`** (parts: `CollisionMonitor.FFI.cmCmdPlan_cases`, `CollisionMonitor.FFI.cmCmdPlan_three_after_requests`, `CollisionMonitor.FFI.cmCmdPlan_of_refused`, `CollisionMonitor.FFI.cmOnCmdFast_of_plan_zero`, `CollisionMonitor.FFI.cmOnCmdFast_of_plan_one`, `CollisionMonitor.FFI.cmOnCmdFast_without_points`)
  → `after_the_clock_returns`, `CollisionMonitor.FFI.applyNoClock_of_ok`, `CollisionMonitor.FFI.cmCmdPlan_of_ok`, `CollisionMonitor.FFI.cmOnCmdFast_eq`, `CollisionMonitor.FFI.execFast_eq_exec`, `CollisionMonitor.FFI.exec_cfg`, `CollisionMonitor.FFI.exec_st`, `CollisionMonitor.FFI.step_cmd_of_plan_one`, `CollisionMonitor.FFI.step_cmd_of_plan_zero`

## Secondary specs and what they rest on

* `CollisionMonitor.Convert.coordMm_abs_le` → *(no other spec)*
* `CollisionMonitor.Convert.coordMm_natAbs_le` → *(no other spec)*
* `CollisionMonitor.Convert.radiusMm_ge` → *(no other spec)*
* `CollisionMonitor.Convert.timeoutNs_of_huge` → *(no other spec)*
* `CollisionMonitor.Convert.timeoutNs_of_neg` → *(no other spec)*
* `CollisionMonitor.Convert.timeoutNs_of_not_finite` → *(no other spec)*
* `CollisionMonitor.Convert.vertexMm_isSome_iff` → *(no other spec)*
* `CollisionMonitor.FFI.applyCmdFast_eq` → `CollisionMonitor.FFI.pointAt_eq`, `CollisionMonitor.stepCmdFast_eq`
* `CollisionMonitor.FFI.applyNoClock_of_ok` → *(no other spec)*
* `CollisionMonitor.FFI.apply_of_ok` → *(no other spec)*
* `CollisionMonitor.FFI.builderAddPolygon_zones` → *(no other spec)*
* `CollisionMonitor.FFI.cmCmdPlan_of_ok` → *(no other spec)*
* `CollisionMonitor.FFI.cmOk_iff` → `CollisionMonitor.FFI.error_eq_zero_iff`
* `CollisionMonitor.FFI.cmOnCmdFast_eq` → `CollisionMonitor.FFI.applyCmdFast_eq`
* `CollisionMonitor.FFI.cmShapeAccepted_iff` → *(no other spec)*
* `CollisionMonitor.FFI.cmShapeUnusable_eq` → *(no other spec)*
* `CollisionMonitor.FFI.coordMagMm64_toNat` → *(no other spec)*
* `CollisionMonitor.FFI.coordMm64_eq` → `CollisionMonitor.FFI.coordMagMm64_toNat`
* `CollisionMonitor.FFI.coordMmAt_eq` → `CollisionMonitor.FFI.coordMm64_eq`, `CollisionMonitor.FFI.word64At_toNat`
* `CollisionMonitor.FFI.entryError_addCircle_ne_zero` → *(no other spec)*
* `CollisionMonitor.FFI.error_eq_zero_iff` → *(no other spec)*
* `CollisionMonitor.FFI.execFast_eq_exec` → `CollisionMonitor.FFI.cmOnCmdFast_eq`
* `CollisionMonitor.FFI.exec_cfg` → *(no other spec)*
* `CollisionMonitor.FFI.exec_marked_mono` → *(no other spec)*
* `CollisionMonitor.FFI.exec_marked_of_refused` → `CollisionMonitor.FFI.entryError_addCircle_ne_zero`, `CollisionMonitor.FFI.not_ok_of_source_timeout`, `CollisionMonitor.FFI.not_ok_of_stop_pub_timeout`
* `CollisionMonitor.FFI.exec_st` → `CollisionMonitor.FFI.apply_of_ok`
* `CollisionMonitor.FFI.not_ok_of_marked` → `CollisionMonitor.FFI.cmOk_iff`
* `CollisionMonitor.FFI.not_ok_of_source_timeout` → *(no other spec)*
* `CollisionMonitor.FFI.not_ok_of_stop_pub_timeout` → *(no other spec)*
* `CollisionMonitor.FFI.outputOfCodes_codes` → *(no other spec)*
* `CollisionMonitor.FFI.pointAt_eq` → `CollisionMonitor.FFI.coordMmAt_eq`
* `CollisionMonitor.FFI.readBack_eq` → `answer_for_one_command`, `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.outputOfCodes_codes`, `CollisionMonitor.FFI.step_publish_slowdown`, `CollisionMonitor.FFI.step_publish_stopZone`, `CollisionMonitor.FFI.step_report_zone`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.FFI.sourcePoints_of_plan_one` → *(no other spec)*
* `CollisionMonitor.FFI.sourcePoints_of_plan_zero` → *(no other spec)*
* `CollisionMonitor.FFI.step_cmd_of_plan_one` → `CollisionMonitor.FFI.sourcePoints_of_plan_one`
* `CollisionMonitor.FFI.step_cmd_of_plan_zero` → `CollisionMonitor.FFI.sourcePoints_of_plan_zero`, `CollisionMonitor.step_cmd`
* `CollisionMonitor.FFI.step_publish_slowdown` → `answer_for_one_command`, `CollisionMonitor.evaluate_slowdown_only_if`
* `CollisionMonitor.FFI.step_publish_stopZone` → `answer_for_one_command`, `CollisionMonitor.evaluate_stopZone_only_if`
* `CollisionMonitor.FFI.step_report_zone` → `answer_for_one_command`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_slowdown_only_if`, `CollisionMonitor.evaluate_stopZone_only_if`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.FFI.word64At_toNat` → *(no other spec)*
* `CollisionMonitor.Margin.contains_of_close` → `CollisionMonitor.nearSegment_of_close`
* `CollisionMonitor.Margin.coordMm_eq_truncReal` → *(no other spec)*
* `CollisionMonitor.Margin.coordMm_sub_lt` → `CollisionMonitor.Margin.coordMm_eq_truncReal`
* `CollisionMonitor.Margin.one_lt_or_zero_iff` → `ordinary_number_means_neither_infinite_nor_not_a_number`, `CollisionMonitor.isFinite_iff`, `CollisionMonitor.magVal_one`, `CollisionMonitor.magVal_strictMono`
* `CollisionMonitor.Margin.scanPointMm_sub_lt` → `CollisionMonitor.Margin.coordMm_sub_lt`
* `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt` → *(no other spec)*
* `CollisionMonitor.Margin.vertexCoordMm_sub_le` → `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt`, `CollisionMonitor.Margin.vertexMagMm_eq`
* `CollisionMonitor.Margin.vertexMagMm_eq` → *(no other spec)*
* `CollisionMonitor.Margin.vertexPointMm_sub_le` → `CollisionMonitor.Margin.vertexCoordMm_sub_le`
* `CollisionMonitor.acceptShape_eq_some_iff` → `CollisionMonitor.placeVerts_eq_some_iff`
* `CollisionMonitor.agreesUpToReport_mixed` → `CollisionMonitor.agreesUpToReport_step`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`, `CollisionMonitor.run_append`
* `CollisionMonitor.agreesUpToReport_step` → `CollisionMonitor.evaluate_congr`
* `CollisionMonitor.approach_bad_claim_stop` → `every_demand_is_met_for_one_command`
* `CollisionMonitor.bestSlowdownFast_eq` → `CollisionMonitor.triggeredFast_eq`
* `CollisionMonitor.bestSlowdown_eq_some_iff` → *(no other spec)*
* `CollisionMonitor.bestSlowdown_snd_eq_none_iff` → *(no other spec)*
* `CollisionMonitor.boxOf_spec` → *(no other spec)*
* `CollisionMonitor.config_ok_iff` → *(no other spec)*
* `CollisionMonitor.containsEdges_eq` → `CollisionMonitor.crossings_even_of_not_has`, `CollisionMonitor.nearBoundary_near`
* `CollisionMonitor.contains_circle_iff` → *(no other spec)*
* `CollisionMonitor.contains_circle_of_truncated` → `CollisionMonitor.contains_circle_iff`
* `CollisionMonitor.contains_eq_false_of_far'` → `CollisionMonitor.contains_polygon_eq_false_of_beyond`
* `CollisionMonitor.contains_polygon_eq_false_of_beyond` → *(no other spec)*
* `CollisionMonitor.countFast_eq` → `CollisionMonitor.countIn_eq`
* `CollisionMonitor.countIn_eq` → `CollisionMonitor.containsEdges_eq`
* `CollisionMonitor.crossings_even_of_not_has` → `CollisionMonitor.boxOf_spec`, `CollisionMonitor.mem_of_mem_edges`
* `CollisionMonitor.evaluate_after_noClock` → `CollisionMonitor.evaluate_congr`, `CollisionMonitor.noClock_keeps`
* `CollisionMonitor.evaluate_congr` → *(no other spec)*
* `CollisionMonitor.evaluate_eq_approach_iff` → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`
* `CollisionMonitor.evaluate_eq_pass_iff` → `CollisionMonitor.zonesAction_eq_pass_iff`
* `CollisionMonitor.evaluate_eq_slowdown_iff` → `CollisionMonitor.zonesAction_eq_slowdown_iff`
* `CollisionMonitor.evaluate_eq_stopSource_iff` → `CollisionMonitor.sourcePoints_eq_none_iff`
* `CollisionMonitor.evaluate_eq_stopZone_iff` → `CollisionMonitor.zonesAction_eq_stopZone_iff`
* `CollisionMonitor.evaluate_isStop_iff` → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`
* `CollisionMonitor.evaluate_isStop_of_unusable` → `CollisionMonitor.evaluate_isStop_iff`, `CollisionMonitor.liveZone_triggered_of_unusable`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.evaluate_of_no_approach` → `CollisionMonitor.liveConfig_of_no_approach`
* `CollisionMonitor.evaluate_of_no_shape` → `CollisionMonitor.evaluate_eq_slowdown_iff`, `CollisionMonitor.evaluate_eq_stopZone_iff`, `CollisionMonitor.not_triggered_of_no_shape`, `CollisionMonitor.refreshShapes_getD_eq_none_iff`
* `CollisionMonitor.evaluate_slowdown_only_if` → `CollisionMonitor.evaluate_eq_slowdown_iff`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.evaluate_stopZone_only_if` → `CollisionMonitor.evaluate_eq_stopZone_iff`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.firstStopFast_eq` → `CollisionMonitor.triggeredFast_eq`
* `CollisionMonitor.firstStop_eq_none_iff` → *(no other spec)*
* `CollisionMonitor.firstStop_eq_some_iff` → *(no other spec)*
* `CollisionMonitor.inv_init` → *(no other spec)*
* `CollisionMonitor.inv_step` → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `scan_changes_only_the_stored_scan`, `CollisionMonitor.acceptShape_eq_some_iff`, `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_foreign`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`, `CollisionMonitor.refresh_unusable`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_cmd`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shutdown`
* `CollisionMonitor.isFinite_iff` → *(no other spec)*
* `CollisionMonitor.le_iff_value` → `CollisionMonitor.magVal_strictMono`
* `CollisionMonitor.liveConfig_of_no_approach` → `CollisionMonitor.withShape_fields`
* `CollisionMonitor.liveZone_triggered_of_unusable` → `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.triggered_of_unusable`
* `CollisionMonitor.magVal_one` → *(no other spec)*
* `CollisionMonitor.magVal_strictMono` → *(no other spec)*
* `CollisionMonitor.mem_of_mem_edges` → *(no other spec)*
* `CollisionMonitor.mixed_from_init` → `CollisionMonitor.agreesUpToReport_mixed`
* `CollisionMonitor.nearBoundary_near` → `CollisionMonitor.boxOf_spec`, `CollisionMonitor.mem_of_mem_edges`, `CollisionMonitor.nearSegment_box`
* `CollisionMonitor.nearSegment_box` → *(no other spec)*
* `CollisionMonitor.nearSegment_iff` → *(no other spec)*
* `CollisionMonitor.nearSegment_of_close` → `CollisionMonitor.nearSegment_iff`
* `CollisionMonitor.noClock_keeps` → *(no other spec)*
* `CollisionMonitor.noClock_of_not_active` → *(no other spec)*
* `CollisionMonitor.noClock_of_not_finite` → *(no other spec)*
* `CollisionMonitor.noClock_output` → *(no other spec)*
* `CollisionMonitor.noClock_state` → *(no other spec)*
* `CollisionMonitor.no_shape_of_unconfigured` → *(no other spec)*
* `CollisionMonitor.not_triggered_of_no_shape` → `CollisionMonitor.not_triggered_of_topic`, `CollisionMonitor.withShape_none`
* `CollisionMonitor.not_triggered_of_topic` → *(no other spec)*
* `CollisionMonitor.output_eq_silent_iff` → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd`
* `CollisionMonitor.output_of_no_shape` → `answer_for_one_command`, `CollisionMonitor.evaluate_of_no_shape`, `CollisionMonitor.processed_iff`
* `CollisionMonitor.output_of_not_active` → `CollisionMonitor.processed_iff`
* `CollisionMonitor.output_of_not_cmd` → *(no other spec)*
* `CollisionMonitor.output_of_unusable` → `answer_for_one_command`, `CollisionMonitor.evaluate_isStop_of_unusable`, `CollisionMonitor.processed_iff`
* `CollisionMonitor.placeVerts_eq_some_iff` → *(no other spec)*
* `CollisionMonitor.pointsBy_toList` → *(no other spec)*
* `CollisionMonitor.points_eq` → *(no other spec)*
* `CollisionMonitor.points_length` → `CollisionMonitor.points_eq`
* `CollisionMonitor.processed_iff` → `CollisionMonitor.output_eq_silent_iff`, `CollisionMonitor.output_of_not_cmd`
* `CollisionMonitor.reachable_inv` → `CollisionMonitor.inv_init`, `CollisionMonitor.run_inv`
* `CollisionMonitor.refreshShapes_getD_eq_none_iff` → *(no other spec)*
* `CollisionMonitor.refresh_of_base` → *(no other spec)*
* `CollisionMonitor.refresh_of_foreign` → `CollisionMonitor.placeVerts_eq_some_iff`
* `CollisionMonitor.refresh_of_no_transform` → *(no other spec)*
* `CollisionMonitor.refresh_of_refused` → `CollisionMonitor.placeVerts_eq_some_iff`
* `CollisionMonitor.refresh_unusable` → *(no other spec)*
* `CollisionMonitor.report_cmd` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.run_append` → *(no other spec)*
* `CollisionMonitor.run_concat` → `CollisionMonitor.run_append`
* `CollisionMonitor.run_inv` → `CollisionMonitor.inv_step`
* `CollisionMonitor.run_output` → *(no other spec)*
* `CollisionMonitor.run_phase` → `CollisionMonitor.step_phase`
* `CollisionMonitor.run_processed` → `CollisionMonitor.processed_iff`
* `CollisionMonitor.run_withheld_last_published_zero` → `answer_for_one_command`, `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.output_of_not_cmd`, `CollisionMonitor.run_concat`, `CollisionMonitor.run_output`, `CollisionMonitor.run_processed`, `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_zero_record`, `CollisionMonitor.velocity_eq_none_or`
* `CollisionMonitor.run_zero_streak` → `answer_for_one_command`, `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_cmd_stopStamp`, `CollisionMonitor.step_zero_record`, `CollisionMonitor.velocity_eq_none_or`
* `CollisionMonitor.shapeUnusable_refreshShapes` → `CollisionMonitor.refresh_unusable`
* `CollisionMonitor.shape_ok_iff` → *(no other spec)*
* `CollisionMonitor.sourcePointsBy_eq` → `CollisionMonitor.pointsBy_toList`
* `CollisionMonitor.sourcePoints_eq_none_iff` → *(no other spec)*
* `CollisionMonitor.sourcePoints_eq_some_iff` → *(no other spec)*
* `CollisionMonitor.source_report_has_zero` → *(no other spec)*
* `CollisionMonitor.stepCmdFast_eq` → `CollisionMonitor.sourcePointsBy_eq`, `CollisionMonitor.zonesActionFast_eq`
* `CollisionMonitor.step_activate` → *(no other spec)*
* `CollisionMonitor.step_cleanup` → *(no other spec)*
* `CollisionMonitor.step_cmd` → *(no other spec)*
* `CollisionMonitor.step_cmd_prevZero` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_cmd_scan` → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_cmd_shapes` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_cmd_stopStamp` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_configure` → *(no other spec)*
* `CollisionMonitor.step_deactivate` → *(no other spec)*
* `CollisionMonitor.step_keeps_unusable` → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `scan_changes_only_the_stored_scan`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cmd`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shutdown`
* `CollisionMonitor.step_no_shape` → `command_while_switched_off_is_dropped`, **`non_numeric_command_is_dropped`**, `scan_changes_only_the_stored_scan`, `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_cmd_shapes`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`
* `CollisionMonitor.step_phase` → `CollisionMonitor.step_cmd_scan`
* `CollisionMonitor.step_shape_of_accepted` → *(no other spec)*
* `CollisionMonitor.step_shape_of_refused` → *(no other spec)*
* `CollisionMonitor.step_shape_unusable` → `CollisionMonitor.step_shape_of_accepted`
* `CollisionMonitor.step_shutdown` → *(no other spec)*
* `CollisionMonitor.step_zero_record` → `scan_changes_only_the_stored_scan`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_configure`
* `CollisionMonitor.step_zero_start` → `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_cmd_scan`, `CollisionMonitor.step_cmd_stopStamp`, `CollisionMonitor.velocity_of_not_prevZero`
* `CollisionMonitor.triggeredFast_eq` → `CollisionMonitor.countFast_eq`
* `CollisionMonitor.triggered_iff` → *(no other spec)*
* `CollisionMonitor.triggered_of_unusable` → `CollisionMonitor.triggered_withShape_iff`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.triggered_withShape_iff` → `CollisionMonitor.triggered_iff`, `CollisionMonitor.withShape_of_topic`
* `CollisionMonitor.velocity_cmd` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.velocity_eq_none_or` → `answer_for_one_command`
* `CollisionMonitor.velocity_of_not_prevZero` → `answer_for_one_command`
* `CollisionMonitor.withShape_fields` → *(no other spec)*
* `CollisionMonitor.withShape_none` → *(no other spec)*
* `CollisionMonitor.withShape_of_fixed` → *(no other spec)*
* `CollisionMonitor.withShape_of_topic` → *(no other spec)*
* `CollisionMonitor.zonesActionFast_eq` → `CollisionMonitor.bestSlowdownFast_eq`, `CollisionMonitor.firstStopFast_eq`
* `CollisionMonitor.zonesAction_eq_of_map` → *(no other spec)*
* `CollisionMonitor.zonesAction_eq_pass_iff` → `CollisionMonitor.bestSlowdown_snd_eq_none_iff`, `CollisionMonitor.firstStop_eq_none_iff`
* `CollisionMonitor.zonesAction_eq_slowdown_iff` → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`
* `CollisionMonitor.zonesAction_eq_stopZone_iff` → `CollisionMonitor.firstStop_eq_some_iff`
* `Mux.forwarding_rule_for_one_command` → `Mux.getD_setPad`, `Mux.lockPriority_le_iff`, `Mux.select_eq_some_iff`
* `Mux.getD_setPad` → *(no other spec)*
* `Mux.inputLive_iff` → *(no other spec)*
* `Mux.lockActive_iff` → *(no other spec)*
* `Mux.lockPriority_le_iff` → *(no other spec)*
* `Mux.passed_on_command_respects_priorities_and_locks` → `Mux.forwarding_rule_for_one_command`
* `Mux.select_eq_some_iff` → *(no other spec)*
* `Mux.silent_lock_blocks_in_any_situation` → `Mux.lockActive_iff`, `Mux.passed_on_command_respects_priorities_and_locks`
