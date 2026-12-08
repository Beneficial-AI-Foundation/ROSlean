# Dependency graph of the specs

An arrow `A → B` means: the proof of spec `A` uses spec `B` (directly, or through
lemmas that are not specs). It was computed from the compiled proofs, not written
by hand.

* A **primary spec** is one of the 75 specs in `SPECS_FOR_HUMANS`; several of them
  merge closely related statements (their *parts*, 188 in all). 62 of them
  are used by no other spec.
* 13 primary specs are **promoted** (marked ⬆ below): single-step statements
  that the whole-run specs are proved from. By the graph alone they would be
  secondary; they are kept with the primary specs because they are the simplest
  statements of what happens to one message.
* A **secondary spec** is used in the proof of at least one other spec and was
  not promoted. These are the 204 specs in `SECONDARY_SPECS`.

A name printed in **bold** on the right of an arrow is a promoted primary spec.

The same graph for Graphviz is in `DEPENDENCY_GRAPH.dot`.

## Primary specs and the specs they rest on

### Stability / TwistMuxSettings

* **`unreasonable_settings_made_harmless`** (parts: `Mux.handleOfRaw_priority_of_nonpos`, `Mux.handleOfRaw_timeout_of_nonpos`, `Mux.ofRaw_priority_le`)
  → *(no other spec)*

### Stability / CollisionMonitorBadInput

* **`bad_settings_are_never_accepted`** (parts: `CollisionMonitor.FFI.not_ok_of_refused_call`, `CollisionMonitor.FFI.not_ok_of_stray_vertex`, `CollisionMonitor.FFI.not_ok_without_set_source`, `CollisionMonitor.FFI.not_ok_of_entry`, `CollisionMonitor.FFI.foldl_addVertex_refused`)
  → `CollisionMonitor.FFI.cmOk_iff`, `CollisionMonitor.FFI.exec_marked_mono`, `CollisionMonitor.FFI.exec_marked_of_refused`, `CollisionMonitor.FFI.not_ok_of_marked`
* **`refused_settings_mean_stop`** (parts: `CollisionMonitor.FFI.cm_not_ok_after`, `CollisionMonitor.FFI.apply_cmd_of_not_ok`, `CollisionMonitor.FFI.apply_out_of_not_ok`)
  → `CollisionMonitor.FFI.foldl_exec_not_ok`
* **`which_values_are_refused`** (parts: `CollisionMonitor.FFI.vertexOfRaw_eq_none_iff`, `CollisionMonitor.Convert.radiusMm_of_not_finite`, `CollisionMonitor.Convert.timeoutNs_isSome`, `CollisionMonitor.Convert.sourceTimeoutNs_eq_none`, `CollisionMonitor.Convert.minPointsOfRaw_eq_some_iff`)
  → `CollisionMonitor.Convert.timeoutNs_of_huge`, `CollisionMonitor.Convert.timeoutNs_of_neg`, `CollisionMonitor.Convert.timeoutNs_of_not_finite`, `CollisionMonitor.Convert.vertexMm_isSome_iff`
* **`faulty_readings_are_ignored`** (parts: `CollisionMonitor.output_filter_validBeam`, `CollisionMonitor.points_of_not_validBeam`, `CollisionMonitor.mem_points_iff`, `CollisionMonitor.points_length_le`, `CollisionMonitor.points_eq_nil_iff`)
  → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.points_eq`, `CollisionMonitor.points_length`, `CollisionMonitor.step_cmd`
* **`what_a_valid_reading_is`** (`CollisionMonitor.validBeam_iff_value`)
  → `CollisionMonitor.le_iff_value`
* **`non_numeric_command_leaves_no_trace`** (`CollisionMonitor.run_cmd_of_not_finite`)
  → **`non_numeric_command_is_dropped`**, `CollisionMonitor.run_append`
* **`non_numeric_command_is_dropped`** ⬆ (`CollisionMonitor.step_cmd_of_not_finite`)
  → *(no other spec)*
* **`far_away_points_change_nothing`** (parts: `CollisionMonitor.contains_eq_false_of_far`, `CollisionMonitor.zonesAction_filter_inRange`, `CollisionMonitor.liveConfig_bounded`, `CollisionMonitor.Margin.scanPointMm_inRange`)
  → `CollisionMonitor.Convert.coordMm_natAbs_le`, `CollisionMonitor.config_ok_iff`, `CollisionMonitor.contains_eq_false_of_far'`, `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_foreign`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`, `CollisionMonitor.refresh_unusable`, `CollisionMonitor.shape_ok_iff`, `CollisionMonitor.withShape_fields`, `CollisionMonitor.withShape_none`, `CollisionMonitor.withShape_of_fixed`, `CollisionMonitor.withShape_of_topic`, `CollisionMonitor.zonesAction_filter_inRange'`
* **`raw_data_is_read_safely`** (parts: `CollisionMonitor.FFI.beamAt_lt`, `CollisionMonitor.FFI.pairAt_lt`, `CollisionMonitor.FFI.decodeZoneVerts_empty`, `CollisionMonitor.FFI.cmOnLifecycle_of_unknown`)
  → `CollisionMonitor.FFI.lifecycleEvent_eq_none`

### Correctness / TwistMux

* **`forwarding_rule`** (`Mux.run_forward_iff_history`)
  → **`forwarding_rule_for_one_command`**, `Mux.getD_setPad`, `Mux.inputLive_iff`, `Mux.lockActive_iff`
* **`forwarding_rule_at_every_moment`** (`Mux.run_forward_iff`)
  → **`forwarding_rule_for_one_command`**, **`passed_on_command_respects_priorities_and_locks`**
* **`lock_blocks_weaker_sources`** (parts: `Mux.run_not_forward_of_lock_true`, `Mux.run_not_forward_of_silent_lock`)
  → **`passed_on_command_respects_priorities_and_locks`**, **`silent_lock_blocks_in_any_situation`**, `Mux.getD_setPad`, `Mux.lockActive_iff`
* **`emergency_lock_blocks_everything`** (`Mux.not_forward_of_top_lock`)
  → **`passed_on_command_respects_priorities_and_locks`**, `Mux.lockActive_iff`
* **`stronger_fresh_source_wins`** (parts: `Mux.run_not_forward_of_higher_live`, `Mux.run_not_forward_of_earlier_equal_live`)
  → **`passed_on_command_respects_priorities_and_locks`**, `Mux.getD_setPad`, `Mux.inputLive_iff`
* **`stale_source_never_blocks`** (`Mux.forward_of_others_expired`)
  → **`strongest_fresh_source_gets_through`**, `Mux.inputLive_iff`
* **`time_limit_includes_its_last_instant`** (`Mux.inputLive_iff_le`)
  → `Mux.inputLive_iff`
* **`forwarding_rule_for_one_command`** ⬆ (`Mux.forward_iff`)
  → `Mux.getD_setPad`, `Mux.lockPriority_le_iff`, `Mux.select_eq_some_iff`
* **`passed_on_command_respects_priorities_and_locks`** ⬆ (parts: `Mux.forward_configured`, `Mux.forward_priority`, `Mux.forward_first_of_equal`, `Mux.forward_lock`, `Mux.step_lock_snd`)
  → **`forwarding_rule_for_one_command`**
* **`strongest_fresh_source_gets_through`** ⬆ (`Mux.forward_of_highest_live`)
  → **`forwarding_rule_for_one_command`**
* **`silent_lock_blocks_in_any_situation`** ⬆ (parts: `Mux.lockActive_of_silent`, `Mux.not_forward_of_silent_lock`)
  → **`passed_on_command_respects_priorities_and_locks`**, `Mux.lockActive_iff`
* **`running_program_follows_the_rule`** (`Mux.muxForward_after`)
  → *(no other spec)*
* **`settings_keep_their_order`** (parts: `Mux.ofRaw_inputs`, `Mux.builderAddInput_inputs`, `Mux.builderAddLock_locks`)
  → *(no other spec)*

### Correctness / CollisionMonitorDecision

* **`answer_rule`** (parts: `CollisionMonitor.velocity_eq_pass_iff`, `CollisionMonitor.velocity_eq_slowdown_iff`, `CollisionMonitor.velocity_eq_approach_iff`, `CollisionMonitor.velocity_eq_stopZone_iff`, `CollisionMonitor.velocity_eq_stopSource_iff`)
  → **`answer_for_one_command`**, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_eq_pass_iff`, `CollisionMonitor.evaluate_eq_slowdown_iff`, `CollisionMonitor.evaluate_eq_stopSource_iff`, `CollisionMonitor.evaluate_eq_stopZone_iff`
* **`obstacle_in_stop_zone_means_stop`** (`CollisionMonitor.run_stop`)
  → **`stop_for_one_command`**, `CollisionMonitor.liveConfig_of_fixed`, `CollisionMonitor.run_phase`, `CollisionMonitor.run_sourcePoints_eq_some_iff`
* **`stop_beats_slowdown`** (`CollisionMonitor.stop_not_pass_or_slowdown`)
  → `CollisionMonitor.evaluate_eq_stopZone_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.velocity_eq_none_or`
* **`clear_surroundings_mean_unchanged_command`** (`CollisionMonitor.run_pass_through`)
  → **`clear_surroundings_for_one_command`**, `CollisionMonitor.run_phase`, `CollisionMonitor.run_sourcePoints_eq_some_iff`
* **`monitor_never_speeds_the_robot_up`** (parts: `CollisionMonitor.run_no_amplification`, `CollisionMonitor.published_ratio_in_unit_interval`, `CollisionMonitor.published_approach_ratio_in_unit_interval`)
  → **`answer_for_one_command`**, **`never_speeds_up_for_one_event`**, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_slowdown_only_if`, `CollisionMonitor.lt_one_iff`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* **`slowdown_is_strong_enough_for_every_zone`** (parts: `CollisionMonitor.evaluate_slowdown_le`, `CollisionMonitor.run_slowdown_bound`)
  → **`slowdown_is_strong_enough_for_one_command`**, `CollisionMonitor.liveConfig_of_fixed`, `CollisionMonitor.run_sourcePoints_eq_some_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`
* **`more_obstacles_never_relax_the_answer`** (parts: `CollisionMonitor.zonesAction_slowdown_mono`, `CollisionMonitor.evaluate_isStop_mono`)
  → **`more_obstacle_points_never_lift_a_stop`**, `CollisionMonitor.zonesAction_eq_slowdown_iff`
* **`zone_named_in_the_answer_is_unique`** (parts: `CollisionMonitor.IsFirstStop.unique`, `CollisionMonitor.IsBestSlowdown.unique`)
  → *(no other spec)*
* **`answer_depends_only_on_obstacle_points`** (`CollisionMonitor.output_congr_scan`)
  → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd`
* **`zone_that_needs_no_points`** (`CollisionMonitor.triggered_nil_iff`)
  → *(no other spec)*
* **`answer_has_a_speed_part_and_a_status_part`** (parts: `CollisionMonitor.output_cmd`, `CollisionMonitor.step_cmd_prevReport`)
  → `CollisionMonitor.step_cmd`
* **`answer_for_one_command`** ⬆ (parts: `CollisionMonitor.velocity_eq_some_iff`, `CollisionMonitor.velocity_eq_none_iff`, `CollisionMonitor.report_eq_some_iff`)
  → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.report_cmd`, `CollisionMonitor.velocity_cmd`
* **`stop_for_one_command`** ⬆ (parts: `CollisionMonitor.stop`, `CollisionMonitor.velocity_of_isStop`)
  → `CollisionMonitor.evaluate_eq_stopZone_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.velocity_cmd`
* **`never_speeds_up_for_one_event`** ⬆ (`CollisionMonitor.no_amplification`)
  → **`answer_for_one_command`**, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_slowdown_only_if`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* **`slowdown_is_strong_enough_for_one_command`** ⬆ (parts: `CollisionMonitor.slowdown_bound`, `CollisionMonitor.demand_bound`)
  → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`
* **`clear_surroundings_for_one_command`** ⬆ (parts: `CollisionMonitor.pass_through`, `CollisionMonitor.pass_through_of_nonzero`)
  → `CollisionMonitor.evaluate_eq_pass_iff`, `CollisionMonitor.velocity_cmd`
* **`more_obstacle_points_never_lift_a_stop`** ⬆ (parts: `CollisionMonitor.zonesAction_stop_mono`, `CollisionMonitor.zonesAction_ratio_mono`)
  → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`

### Correctness / CollisionMonitorScanData

* **`old_or_missing_scan_means_stop`** (`CollisionMonitor.run_stale`)
  → **`unusable_scan_data_for_one_command`**, `CollisionMonitor.run_phase`, `CollisionMonitor.run_scan`
* **`missing_positions_mean_stop`** (parts: `CollisionMonitor.run_no_transform`, `CollisionMonitor.no_transform_none`, `CollisionMonitor.wrong_count`)
  → **`unusable_scan_data_for_one_command`**, `CollisionMonitor.run_phase`
* **`latest_scan_is_the_one_used`** (parts: `CollisionMonitor.lastScan_append_scan`, `CollisionMonitor.lastScan_append_cmd`)
  → `CollisionMonitor.lastScan_append`
* **`unusable_scan_data_for_one_command`** ⬆ (parts: `CollisionMonitor.source_invalid`, `CollisionMonitor.stale`, `CollisionMonitor.no_transform`)
  → **`stop_for_one_command`**, `CollisionMonitor.evaluate_eq_stopSource_iff`
* **`with_the_check_off_scan_data_never_causes_a_stop`** (parts: `CollisionMonitor.evaluate_ne_stopSource_of_off`, `CollisionMonitor.sourcePoints_of_no_transform_timeout_zero`)
  → `CollisionMonitor.evaluate_eq_stopSource_iff`, `CollisionMonitor.sourcePoints_eq_some_iff`

### Correctness / CollisionMonitorApproachZones

* **`obstacle_inside_approach_zone_means_stop`** (`CollisionMonitor.approach_static_stop`)
  → **`slowdown_is_strong_enough_for_one_command`**, `CollisionMonitor.triggered_iff`
* **`nonsense_estimate_means_stop`** (`CollisionMonitor.approach_bad_claim_stop`)
  → **`slowdown_is_strong_enough_for_one_command`**
* **`estimate_caps_the_speed`** (parts: `CollisionMonitor.approach_claim_bound`, `CollisionMonitor.zonesAction_ratio_claims_mono`)
  → **`slowdown_is_strong_enough_for_one_command`**, `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`, `CollisionMonitor.firstStop_eq_some_iff`, `CollisionMonitor.zonesAction_eq_pass_iff`, `CollisionMonitor.zonesAction_eq_slowdown_iff`, `CollisionMonitor.zonesAction_eq_stopZone_iff`
* **`without_approach_zones_estimates_are_irrelevant`** (`CollisionMonitor.step_claims_irrelevant`)
  → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.evaluate_of_no_approach`, `CollisionMonitor.step_cmd`
* **`approach_zone_without_shape_never_acts`** (`CollisionMonitor.evaluate_approach_of_no_shape`)
  → `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.withShape_none`

### Correctness / CollisionMonitorSwitchingOnAndOff

* **`silent_unless_switched_on`** (parts: `CollisionMonitor.run_silent_before_activate`, `CollisionMonitor.run_silent_after_deactivate`, `CollisionMonitor.run_silent_after_shutdown`, `CollisionMonitor.run_silent_of_no_activate`, `CollisionMonitor.step_of_finalized`)
  → **`command_while_switched_off_is_dropped`**, `CollisionMonitor.output_of_not_active`, `CollisionMonitor.run_output`, `CollisionMonitor.run_phase`, `CollisionMonitor.run_processed`
* **`first_command_after_switching_on_is_answered`** (`CollisionMonitor.run_after_activation`)
  → `CollisionMonitor.after_activation_of_inv`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.run_concat`, `CollisionMonitor.run_phase`
* **`command_while_switched_off_is_dropped`** ⬆ (`CollisionMonitor.step_cmd_of_not_active`)
  → *(no other spec)*
* **`shape_message_changes_only_its_own_zone`** (parts: `CollisionMonitor.step_shape_changes`, `CollisionMonitor.step_shape_same`, `CollisionMonitor.shapes_after_accepted`, `CollisionMonitor.refresh_foreign`, `CollisionMonitor.zonesAction_withShapes_congr`)
  → `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_foreign`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.withShape_fields`, `CollisionMonitor.zonesAction_eq_of_map`
* **`unusable_shape_means_stop`** (parts: `CollisionMonitor.run_stop_after_unusable`, `CollisionMonitor.acceptShape_unusable_iff`, `CollisionMonitor.triggered_unusable_of_triggered`)
  → `CollisionMonitor.acceptShape_eq_some_iff`, `CollisionMonitor.output_of_unusable`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.run_append`, `CollisionMonitor.run_keeps_unusable`, `CollisionMonitor.step_shape_unusable`, `CollisionMonitor.triggered_iff`, `CollisionMonitor.triggered_of_unusable`, `CollisionMonitor.withShape_fields`
* **`zone_without_shape_never_acts`** (`CollisionMonitor.run_output_of_no_shape`)
  → `CollisionMonitor.no_shape_of_unconfigured`, `CollisionMonitor.output_of_no_shape`, `CollisionMonitor.reachable_inv`, `CollisionMonitor.run_append`, `CollisionMonitor.run_no_shape`, `CollisionMonitor.run_phase`

### Correctness / CollisionMonitorRepeatedStops

* **`zero_speed_is_repeated_for_the_stop_repeat_time`** (parts: `CollisionMonitor.zero_period`, `CollisionMonitor.velocity_of_within_stopPubTimeout`)
  → **`answer_for_one_command`**, `CollisionMonitor.run_zero_streak`, `CollisionMonitor.step_zero_start`, `CollisionMonitor.velocity_cmd`
* **`movement_is_never_held_back`** (parts: `CollisionMonitor.velocity_of_not_yieldsZero`, `CollisionMonitor.run_withheld_after_published`)
  → **`answer_for_one_command`**, `CollisionMonitor.run_withheld_last_published_zero`
* **`no_clock_means_stop`** (parts: `CollisionMonitor.noClock_velocity_isStop`, `CollisionMonitor.noClock_processed_iff`, `CollisionMonitor.FFI.cmOnCmdNoClock_kind`, `CollisionMonitor.FFI.cmOnCmdNoClock_kind_cases`)
  → `CollisionMonitor.FFI.applyNoClock_of_ok`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_output`, `CollisionMonitor.noClock_velocity`
* **`after_the_clock_returns`** (parts: `CollisionMonitor.velocity_after_noClock`, `CollisionMonitor.inv_noClock`, `CollisionMonitor.FFI.cmOnCmdNoClock_keeps`)
  → `CollisionMonitor.evaluate_after_noClock`, `CollisionMonitor.noClock_keeps`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`, `CollisionMonitor.velocity_cmd`
* **`clockless_commands_do_not_escape_the_other_guarantees`** (parts: `CollisionMonitor.mixed_next_velocity`, `CollisionMonitor.noClock_unreachable`)
  → `CollisionMonitor.agreesUpToReport_step`, `CollisionMonitor.mixed_from_init`, `CollisionMonitor.noClock_state`, `CollisionMonitor.source_report_has_zero`

### Correctness / CollisionMonitorGeometry

* **`circle_never_misses_an_obstacle`** (parts: `CollisionMonitor.Convert.circle_safe`, `CollisionMonitor.Margin.circle_safe_shim`)
  → `CollisionMonitor.Convert.coordMm_abs_le`, `CollisionMonitor.Convert.radiusMm_ge`, `CollisionMonitor.contains_circle_of_truncated`
* **`polygon_edge_is_covered_by_a_safety_margin`** (parts: `CollisionMonitor.Margin.contains_of_shim`, `CollisionMonitor.Margin.contains_of_shim_fixed`, `CollisionMonitor.Margin.contains_of_rounded`, `CollisionMonitor.nearBoundary_of_rounded`)
  → `CollisionMonitor.Margin.contains_of_close`, `CollisionMonitor.Margin.scanPointMm_sub_lt`, `CollisionMonitor.Margin.vertexPointMm_sub_le`, `CollisionMonitor.nearSegment_of_close`
* **`inside_test_is_the_usual_one_plus_the_margin`** (parts: `CollisionMonitor.contains_polygon_iff`, `CollisionMonitor.crosses_iff_upstream`, `CollisionMonitor.insidePolygon_box`)
  → *(no other spec)*
* **`rounding_errors_are_small_and_cautious`** (parts: `CollisionMonitor.Convert.coordMm_abs_gt`, `CollisionMonitor.Convert.coordMm_sign`, `CollisionMonitor.Convert.vertexMm_abs_sub_le`, `CollisionMonitor.Margin.vertexPointMm_finite`, `CollisionMonitor.Convert.radiusMm_abs`, `CollisionMonitor.Convert.radiusMm_le_limit`, `CollisionMonitor.Convert.radiusMm_lt`)
  → `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt`

### Correctness / CollisionMonitorNumberFormats

* **`comparisons_follow_the_standard`** (parts: `CollisionMonitor.le_of_isNaN_left`, `CollisionMonitor.le_of_isNaN_right`, `CollisionMonitor.le_iff_of_le_inf`)
  → `CollisionMonitor.le_iff_of_nonneg`
* **`zero_means_plus_or_minus_zero`** (parts: `CollisionMonitor.isZero_iff_of_lt`, `CollisionMonitor.isZero_iff_magVal`, `CollisionMonitor.planarZero_iff`)
  → `CollisionMonitor.magVal_strictMono`
* **`ordinary_number_means_neither_infinite_nor_not_a_number`** (parts: `CollisionMonitor.finite_iff`, `CollisionMonitor.Convert.mant_shift_eq_magVal`)
  → `CollisionMonitor.isFinite_iff`

### Correctness / CollisionMonitorRunningProgram

* **`running_program_answers_as_described`** (parts: `CollisionMonitor.FFI.cm_readBack_after_fast`, `CollisionMonitor.FFI.cm_out_after`, `CollisionMonitor.FFI.cm_phase_after`)
  → `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.cmOnCmdFast_eq`, `CollisionMonitor.FFI.cm_readBack_after`, `CollisionMonitor.FFI.execFast_eq`, `CollisionMonitor.FFI.foldl_exec_run`
* **`each_request_is_one_described_event`** (parts: `CollisionMonitor.FFI.cmOnLifecycle_eq`, `CollisionMonitor.FFI.cmOnScan_eq`, `CollisionMonitor.FFI.cmOnShape_eq`, `CollisionMonitor.FFI.cmOnCmd_eq`, `CollisionMonitor.FFI.foldl_apply`, `CollisionMonitor.FFI.lifecycleEvent_codes`, `CollisionMonitor.FFI.cmPhase_eq`, `CollisionMonitor.FFI.kindOf_eq_zero_iff`, `CollisionMonitor.FFI.kindOf_eq_five_iff`)
  → `CollisionMonitor.FFI.apply_of_ok`
* **`shape_request_reports_what_happened`** (parts: `CollisionMonitor.FFI.cmOnShape_st_of_accepted`, `CollisionMonitor.FFI.cmOnShape_st_of_refused`, `CollisionMonitor.FFI.cmShapeUnusable_after`)
  → `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.apply_st_of_not_ok`, `CollisionMonitor.FFI.cmShapeAccepted_iff`, `CollisionMonitor.FFI.cmShapeUnusable_eq`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shape_unusable`
* **`settings_are_recorded_as_given`** (parts: `CollisionMonitor.FFI.builderNew_eq`, `CollisionMonitor.FFI.builderSetSource_cfg`, `CollisionMonitor.FFI.builderSetStopPubTimeout_cfg`, `CollisionMonitor.FFI.zoneOfRaw_fields`, `CollisionMonitor.FFI.builderAddCircle_zones`, `CollisionMonitor.FFI.builderAddTopicPolygon_zones`, `CollisionMonitor.FFI.foldl_addVertex`, `CollisionMonitor.FFI.cmNew_eq`, `CollisionMonitor.FFI.cmOk_cfg_ok`)
  → `CollisionMonitor.FFI.builderAddPolygon_zones`, `CollisionMonitor.FFI.cmOk_iff`
* **`data_survives_the_handover`** (parts: `CollisionMonitor.FFI.decodeBeams_encodeRanges`, `CollisionMonitor.FFI.decodePairs_encodePairs`, `CollisionMonitor.FFI.decodeZoneVerts_encodeZoneVerts`)
  → `CollisionMonitor.FFI.decodeBeams_length`, `CollisionMonitor.FFI.decodePairs_length`, `CollisionMonitor.FFI.getElem_decodeBeams`, `CollisionMonitor.FFI.getElem_decodePairs`, `CollisionMonitor.FFI.pairAt_encodePairs`, `CollisionMonitor.FFI.parseZoneVerts_flatMap`, `CollisionMonitor.FFI.u32At_encodeRanges`
* **`positions_are_matched_to_readings_one_to_one`** (parts: `CollisionMonitor.FFI.fits_decode`, `CollisionMonitor.FFI.points_decode`)
  → `CollisionMonitor.FFI.decodeBeams_length`, `CollisionMonitor.FFI.decodePairs_length`
* **`skipping_unneeded_work_changes_nothing`** (parts: `CollisionMonitor.FFI.cmdPlan_cases`, `CollisionMonitor.FFI.cmdPlan_eq_three_iff`, `CollisionMonitor.FFI.cmOnCmd_of_plan_zero`, `CollisionMonitor.FFI.cmOnCmd_of_plan_one`)
  → `CollisionMonitor.FFI.cmCmdPlan_of_ok`, `CollisionMonitor.FFI.step_cmd_of_plan_one`, `CollisionMonitor.FFI.step_cmd_of_plan_zero`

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
* `CollisionMonitor.FFI.apply_st_of_not_ok` → *(no other spec)*
* `CollisionMonitor.FFI.builderAddPolygon_zones` → *(no other spec)*
* `CollisionMonitor.FFI.cmCmdPlan_of_ok` → *(no other spec)*
* `CollisionMonitor.FFI.cmOk_iff` → `CollisionMonitor.FFI.error_eq_zero_iff`
* `CollisionMonitor.FFI.cmOnCmdFast_eq` → `CollisionMonitor.FFI.applyCmdFast_eq`
* `CollisionMonitor.FFI.cmShapeAccepted_iff` → *(no other spec)*
* `CollisionMonitor.FFI.cmShapeUnusable_eq` → *(no other spec)*
* `CollisionMonitor.FFI.cm_readBack_after` → `CollisionMonitor.FFI.foldl_exec_run`, `CollisionMonitor.FFI.readBack_eq`
* `CollisionMonitor.FFI.coordMagMm64_toNat` → *(no other spec)*
* `CollisionMonitor.FFI.coordMm64_eq` → `CollisionMonitor.FFI.coordMagMm64_toNat`
* `CollisionMonitor.FFI.coordMmAt_eq` → `CollisionMonitor.FFI.coordMm64_eq`, `CollisionMonitor.FFI.word64At_toNat`
* `CollisionMonitor.FFI.decodeBeams_length` → *(no other spec)*
* `CollisionMonitor.FFI.decodePairs_length` → *(no other spec)*
* `CollisionMonitor.FFI.entryError_addCircle_ne_zero` → *(no other spec)*
* `CollisionMonitor.FFI.error_eq_zero_iff` → *(no other spec)*
* `CollisionMonitor.FFI.execFast_eq` → `CollisionMonitor.FFI.execFast_eq_exec`
* `CollisionMonitor.FFI.execFast_eq_exec` → `CollisionMonitor.FFI.cmOnCmdFast_eq`
* `CollisionMonitor.FFI.exec_cfg` → *(no other spec)*
* `CollisionMonitor.FFI.exec_marked_mono` → *(no other spec)*
* `CollisionMonitor.FFI.exec_marked_of_refused` → `CollisionMonitor.FFI.entryError_addCircle_ne_zero`, `CollisionMonitor.FFI.not_ok_of_source_timeout`, `CollisionMonitor.FFI.not_ok_of_stop_pub_timeout`
* `CollisionMonitor.FFI.exec_st` → `CollisionMonitor.FFI.apply_of_ok`
* `CollisionMonitor.FFI.foldl_exec_cfg` → `CollisionMonitor.FFI.exec_cfg`
* `CollisionMonitor.FFI.foldl_exec_not_ok` → `CollisionMonitor.FFI.foldl_exec_cfg`
* `CollisionMonitor.FFI.foldl_exec_run` → `CollisionMonitor.FFI.exec_cfg`, `CollisionMonitor.FFI.exec_st`, `CollisionMonitor.run_append`
* `CollisionMonitor.FFI.getElem_decodeBeams` → *(no other spec)*
* `CollisionMonitor.FFI.getElem_decodePairs` → *(no other spec)*
* `CollisionMonitor.FFI.leNat_leBytes` → *(no other spec)*
* `CollisionMonitor.FFI.lifecycleEvent_eq_none` → *(no other spec)*
* `CollisionMonitor.FFI.not_ok_of_marked` → `CollisionMonitor.FFI.cmOk_iff`
* `CollisionMonitor.FFI.not_ok_of_source_timeout` → *(no other spec)*
* `CollisionMonitor.FFI.not_ok_of_stop_pub_timeout` → *(no other spec)*
* `CollisionMonitor.FFI.outputOfCodes_codes` → *(no other spec)*
* `CollisionMonitor.FFI.pairAt_encodePairs` → *(no other spec)*
* `CollisionMonitor.FFI.parseZoneVerts_flatMap` → `CollisionMonitor.FFI.leNat_leBytes`, `CollisionMonitor.FFI.takePairs_flatMap`
* `CollisionMonitor.FFI.pointAt_eq` → `CollisionMonitor.FFI.coordMmAt_eq`
* `CollisionMonitor.FFI.readBack_eq` → **`answer_for_one_command`**, `CollisionMonitor.FFI.apply_of_ok`, `CollisionMonitor.FFI.outputOfCodes_codes`, `CollisionMonitor.FFI.step_publish_slowdown`, `CollisionMonitor.FFI.step_publish_stopZone`, `CollisionMonitor.FFI.step_report_zone`, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.FFI.sourcePoints_of_plan_one` → *(no other spec)*
* `CollisionMonitor.FFI.sourcePoints_of_plan_zero` → *(no other spec)*
* `CollisionMonitor.FFI.step_cmd_of_plan_one` → `CollisionMonitor.FFI.sourcePoints_of_plan_one`
* `CollisionMonitor.FFI.step_cmd_of_plan_zero` → `CollisionMonitor.FFI.sourcePoints_of_plan_zero`, `CollisionMonitor.step_cmd`
* `CollisionMonitor.FFI.step_publish_slowdown` → **`answer_for_one_command`**, `CollisionMonitor.evaluate_slowdown_only_if`
* `CollisionMonitor.FFI.step_publish_stopZone` → **`answer_for_one_command`**, `CollisionMonitor.evaluate_stopZone_only_if`
* `CollisionMonitor.FFI.step_report_zone` → **`answer_for_one_command`**, `CollisionMonitor.evaluate_eq_approach_iff`, `CollisionMonitor.evaluate_slowdown_only_if`, `CollisionMonitor.evaluate_stopZone_only_if`, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.FFI.takePairs_flatMap` → `CollisionMonitor.FFI.leNat_leBytes`
* `CollisionMonitor.FFI.u32At_encodeRanges` → *(no other spec)*
* `CollisionMonitor.FFI.word64At_toNat` → *(no other spec)*
* `CollisionMonitor.Margin.contains_of_close` → `CollisionMonitor.nearSegment_of_close`
* `CollisionMonitor.Margin.coordMm_eq_truncReal` → *(no other spec)*
* `CollisionMonitor.Margin.coordMm_sub_lt` → `CollisionMonitor.Margin.coordMm_eq_truncReal`
* `CollisionMonitor.Margin.scanPointMm_sub_lt` → `CollisionMonitor.Margin.coordMm_sub_lt`
* `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt` → *(no other spec)*
* `CollisionMonitor.Margin.vertexCoordMm_sub_le` → `CollisionMonitor.Margin.vertexCoordMm_finite_of_lt`, `CollisionMonitor.Margin.vertexMagMm_eq`
* `CollisionMonitor.Margin.vertexMagMm_eq` → *(no other spec)*
* `CollisionMonitor.Margin.vertexPointMm_sub_le` → `CollisionMonitor.Margin.vertexCoordMm_sub_le`
* `CollisionMonitor.acceptShape_eq_some_iff` → `CollisionMonitor.placeVerts_eq_some_iff`
* `CollisionMonitor.after_activation` → `CollisionMonitor.evaluate_congr`, `CollisionMonitor.report_cmd`, `CollisionMonitor.step_activate`, `CollisionMonitor.velocity_of_not_prevZero`
* `CollisionMonitor.after_activation_of_inv` → `CollisionMonitor.after_activation`
* `CollisionMonitor.agreesUpToReport_mixed` → `CollisionMonitor.agreesUpToReport_step`, `CollisionMonitor.noClock_of_not_active`, `CollisionMonitor.noClock_of_not_finite`, `CollisionMonitor.noClock_state`, `CollisionMonitor.run_append`
* `CollisionMonitor.agreesUpToReport_step` → `CollisionMonitor.evaluate_congr`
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
* `CollisionMonitor.inv_step` → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.acceptShape_eq_some_iff`, `CollisionMonitor.placeVerts_eq_some_iff`, `CollisionMonitor.refresh_of_base`, `CollisionMonitor.refresh_of_foreign`, `CollisionMonitor.refresh_of_no_transform`, `CollisionMonitor.refresh_of_refused`, `CollisionMonitor.refresh_unusable`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_cmd`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_scan`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shutdown`
* `CollisionMonitor.isFinite_iff` → *(no other spec)*
* `CollisionMonitor.lastScan_append` → *(no other spec)*
* `CollisionMonitor.le_iff_of_nonneg` → *(no other spec)*
* `CollisionMonitor.le_iff_value` → `CollisionMonitor.magVal_strictMono`
* `CollisionMonitor.liveConfig_of_fixed` → `CollisionMonitor.withShape_of_fixed`
* `CollisionMonitor.liveConfig_of_no_approach` → `CollisionMonitor.withShape_fields`
* `CollisionMonitor.liveZone_triggered_of_unusable` → `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.triggered_of_unusable`
* `CollisionMonitor.lt_one_iff` → `CollisionMonitor.magVal_one`, `CollisionMonitor.magVal_strictMono`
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
* `CollisionMonitor.noClock_velocity` → `CollisionMonitor.noClock_output`
* `CollisionMonitor.no_shape_of_unconfigured` → *(no other spec)*
* `CollisionMonitor.not_triggered_of_no_shape` → `CollisionMonitor.not_triggered_of_topic`, `CollisionMonitor.withShape_none`
* `CollisionMonitor.not_triggered_of_topic` → *(no other spec)*
* `CollisionMonitor.output_eq_silent_iff` → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd`
* `CollisionMonitor.output_of_no_shape` → **`answer_for_one_command`**, `CollisionMonitor.evaluate_of_no_shape`, `CollisionMonitor.processed_iff`
* `CollisionMonitor.output_of_not_active` → `CollisionMonitor.processed_iff`
* `CollisionMonitor.output_of_not_cmd` → *(no other spec)*
* `CollisionMonitor.output_of_unusable` → **`answer_for_one_command`**, `CollisionMonitor.evaluate_isStop_of_unusable`, `CollisionMonitor.processed_iff`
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
* `CollisionMonitor.run_keeps_unusable` → `CollisionMonitor.step_keeps_unusable`
* `CollisionMonitor.run_no_shape` → `CollisionMonitor.step_no_shape`
* `CollisionMonitor.run_output` → *(no other spec)*
* `CollisionMonitor.run_phase` → `CollisionMonitor.step_phase`
* `CollisionMonitor.run_processed` → `CollisionMonitor.processed_iff`
* `CollisionMonitor.run_scan` → `CollisionMonitor.step_cmd_scan`, `CollisionMonitor.step_phase`
* `CollisionMonitor.run_sourcePoints_eq_some_iff` → `CollisionMonitor.run_scan`, `CollisionMonitor.sourcePoints_eq_some_iff`
* `CollisionMonitor.run_withheld_last_published_zero` → **`answer_for_one_command`**, **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.output_of_not_cmd`, `CollisionMonitor.run_concat`, `CollisionMonitor.run_output`, `CollisionMonitor.run_processed`, `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_zero_record`, `CollisionMonitor.velocity_eq_none_or`
* `CollisionMonitor.run_zero_streak` → **`answer_for_one_command`**, **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_cmd_stopStamp`, `CollisionMonitor.step_zero_record`, `CollisionMonitor.velocity_eq_none_or`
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
* `CollisionMonitor.step_cmd_scan` → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_cmd_shapes` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_cmd_stopStamp` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.step_configure` → *(no other spec)*
* `CollisionMonitor.step_deactivate` → *(no other spec)*
* `CollisionMonitor.step_keeps_unusable` → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.shapeUnusable_refreshShapes`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cmd`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_scan`, `CollisionMonitor.step_shape_of_accepted`, `CollisionMonitor.step_shape_of_refused`, `CollisionMonitor.step_shutdown`
* `CollisionMonitor.step_no_shape` → **`command_while_switched_off_is_dropped`**, **`non_numeric_command_is_dropped`**, `CollisionMonitor.refreshShapes_getD_eq_none_iff`, `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_cmd_shapes`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_deactivate`, `CollisionMonitor.step_scan`
* `CollisionMonitor.step_phase` → `CollisionMonitor.step_cmd_scan`
* `CollisionMonitor.step_scan` → *(no other spec)*
* `CollisionMonitor.step_shape_of_accepted` → *(no other spec)*
* `CollisionMonitor.step_shape_of_refused` → *(no other spec)*
* `CollisionMonitor.step_shape_unusable` → `CollisionMonitor.step_shape_of_accepted`
* `CollisionMonitor.step_shutdown` → *(no other spec)*
* `CollisionMonitor.step_zero_record` → `CollisionMonitor.step_activate`, `CollisionMonitor.step_cleanup`, `CollisionMonitor.step_configure`, `CollisionMonitor.step_scan`
* `CollisionMonitor.step_zero_start` → `CollisionMonitor.step_cmd_prevZero`, `CollisionMonitor.step_cmd_scan`, `CollisionMonitor.step_cmd_stopStamp`, `CollisionMonitor.velocity_of_not_prevZero`
* `CollisionMonitor.triggeredFast_eq` → `CollisionMonitor.countFast_eq`
* `CollisionMonitor.triggered_iff` → *(no other spec)*
* `CollisionMonitor.triggered_of_unusable` → `CollisionMonitor.triggered_withShape_iff`, `CollisionMonitor.withShape_fields`
* `CollisionMonitor.triggered_withShape_iff` → `CollisionMonitor.triggered_iff`, `CollisionMonitor.withShape_of_topic`
* `CollisionMonitor.velocity_cmd` → `CollisionMonitor.step_cmd`
* `CollisionMonitor.velocity_eq_none_or` → **`answer_for_one_command`**
* `CollisionMonitor.velocity_of_not_prevZero` → **`answer_for_one_command`**
* `CollisionMonitor.withShape_fields` → *(no other spec)*
* `CollisionMonitor.withShape_none` → *(no other spec)*
* `CollisionMonitor.withShape_of_fixed` → *(no other spec)*
* `CollisionMonitor.withShape_of_topic` → *(no other spec)*
* `CollisionMonitor.zonesActionFast_eq` → `CollisionMonitor.bestSlowdownFast_eq`, `CollisionMonitor.firstStopFast_eq`
* `CollisionMonitor.zonesAction_congr` → `CollisionMonitor.zonesAction_eq_of_map`
* `CollisionMonitor.zonesAction_eq_of_map` → *(no other spec)*
* `CollisionMonitor.zonesAction_eq_pass_iff` → `CollisionMonitor.bestSlowdown_snd_eq_none_iff`, `CollisionMonitor.firstStop_eq_none_iff`
* `CollisionMonitor.zonesAction_eq_slowdown_iff` → `CollisionMonitor.bestSlowdown_eq_some_iff`, `CollisionMonitor.firstStop_eq_none_iff`
* `CollisionMonitor.zonesAction_eq_stopZone_iff` → `CollisionMonitor.firstStop_eq_some_iff`
* `CollisionMonitor.zonesAction_filter_inRange'` → `CollisionMonitor.contains_eq_false_of_far'`, `CollisionMonitor.zonesAction_congr`
* `Mux.getD_setPad` → *(no other spec)*
* `Mux.inputLive_iff` → *(no other spec)*
* `Mux.lockActive_iff` → *(no other spec)*
* `Mux.lockPriority_le_iff` → *(no other spec)*
* `Mux.select_eq_some_iff` → *(no other spec)*
