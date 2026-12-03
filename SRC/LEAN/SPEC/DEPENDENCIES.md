# Spec dependencies

Generated from `dependencies.json`, which `SRC/TOOLS/SpecGraph.lean` computes from the elaborated
proofs (`cd SRC/LEAN && lake env lean --run ../TOOLS/SpecGraph.lean`). "Uses" lists the specs whose
proofs the proof of a spec uses, directly or through helper lemmas that are not specs. A spec no
other spec uses is PRIMARY (`SPECS_FOR_HUMANS/`); the others are SECONDARY (`SECONDARY_SPECS/`).

| Spec | Class | Uses | Used by |
| --- | --- | --- | --- |
| `ROSleanSpec.CollisionMonitor.demand_bound` | SECONDARY | — | `slowdown_bound` |
| `ROSleanSpec.CollisionMonitor.evaluate_eq_approach_iff` | SECONDARY | — | `no_amplification`, `published_approach_ratio_in_unit_interval` |
| `ROSleanSpec.CollisionMonitor.evaluate_eq_pass_iff` | SECONDARY | — | `pass_through`, `velocity_eq_pass_iff` |
| `ROSleanSpec.CollisionMonitor.evaluate_eq_slowdown_iff` | SECONDARY | — | `evaluate_slowdown_only_if`, `velocity_eq_slowdown_iff` |
| `ROSleanSpec.CollisionMonitor.evaluate_eq_stopSource_iff` | SECONDARY | `sourcePoints_eq_none_iff` | `evaluate_ne_stopSource_of_off`, `source_invalid`, `velocity_eq_stopSource_iff` |
| `ROSleanSpec.CollisionMonitor.evaluate_eq_stopZone_iff` | SECONDARY | — | `evaluate_stopZone_only_if`, `stop`, `stop_not_pass_or_slowdown`, `velocity_eq_stopZone_iff` |
| `ROSleanSpec.CollisionMonitor.evaluate_isStop_iff` | PRIMARY | — | — |
| `ROSleanSpec.CollisionMonitor.evaluate_isStop_mono` | PRIMARY | `zonesAction_stop_mono` | — |
| `ROSleanSpec.CollisionMonitor.evaluate_ne_stopSource_of_off` | PRIMARY | `evaluate_eq_stopSource_iff` | — |
| `ROSleanSpec.CollisionMonitor.evaluate_slowdown_le` | PRIMARY | — | — |
| `ROSleanSpec.CollisionMonitor.evaluate_slowdown_only_if` | SECONDARY | `evaluate_eq_slowdown_iff` | `no_amplification`, `published_ratio_in_unit_interval` |
| `ROSleanSpec.CollisionMonitor.evaluate_stopZone_only_if` | PRIMARY | `evaluate_eq_stopZone_iff` | — |
| `ROSleanSpec.CollisionMonitor.lt_one_iff` | SECONDARY | — | `published_approach_ratio_in_unit_interval`, `published_ratio_in_unit_interval` |
| `ROSleanSpec.CollisionMonitor.mem_points_iff` | PRIMARY | — | — |
| `ROSleanSpec.CollisionMonitor.no_amplification` | PRIMARY | `evaluate_eq_approach_iff`, `evaluate_slowdown_only_if`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.no_transform` | SECONDARY | `source_invalid` | `no_transform_none`, `wrong_count` |
| `ROSleanSpec.CollisionMonitor.no_transform_none` | PRIMARY | `no_transform` | — |
| `ROSleanSpec.CollisionMonitor.output_cmd` | PRIMARY | `step_cmd` | — |
| `ROSleanSpec.CollisionMonitor.output_congr_scan` | PRIMARY | `step_cmd`, `step_cmd_of_not_finite` | — |
| `ROSleanSpec.CollisionMonitor.output_eq_silent_iff` | SECONDARY | `step_cmd`, `step_cmd_of_not_finite` | `processed_iff` |
| `ROSleanSpec.CollisionMonitor.output_filter_validBeam` | PRIMARY | `points_eq`, `step_cmd`, `step_cmd_of_not_finite` | — |
| `ROSleanSpec.CollisionMonitor.pass_through` | SECONDARY | `evaluate_eq_pass_iff`, `velocity_cmd` | `pass_through_of_nonzero` |
| `ROSleanSpec.CollisionMonitor.pass_through_of_nonzero` | PRIMARY | `pass_through` | — |
| `ROSleanSpec.CollisionMonitor.points_eq` | SECONDARY | — | `output_filter_validBeam`, `points_length`, `points_length_le` |
| `ROSleanSpec.CollisionMonitor.points_eq_nil_iff` | PRIMARY | `points_length` | — |
| `ROSleanSpec.CollisionMonitor.points_length` | SECONDARY | `points_eq` | `points_eq_nil_iff` |
| `ROSleanSpec.CollisionMonitor.points_length_le` | PRIMARY | `points_eq` | — |
| `ROSleanSpec.CollisionMonitor.points_of_not_validBeam` | PRIMARY | — | — |
| `ROSleanSpec.CollisionMonitor.processed_iff` | PRIMARY | `output_eq_silent_iff` | — |
| `ROSleanSpec.CollisionMonitor.published_approach_ratio_in_unit_interval` | PRIMARY | `evaluate_eq_approach_iff`, `lt_one_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.published_ratio_in_unit_interval` | PRIMARY | `evaluate_slowdown_only_if`, `lt_one_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.report_cmd` | SECONDARY | `step_cmd` | `report_eq_some_iff` |
| `ROSleanSpec.CollisionMonitor.report_eq_some_iff` | PRIMARY | `report_cmd`, `step_cmd_of_not_finite` | — |
| `ROSleanSpec.CollisionMonitor.slowdown_bound` | PRIMARY | `demand_bound` | — |
| `ROSleanSpec.CollisionMonitor.sourcePoints_eq_none_iff` | SECONDARY | — | `evaluate_eq_stopSource_iff` |
| `ROSleanSpec.CollisionMonitor.sourcePoints_eq_some_iff` | SECONDARY | — | `sourcePoints_of_no_transform_timeout_zero` |
| `ROSleanSpec.CollisionMonitor.sourcePoints_of_no_transform_timeout_zero` | PRIMARY | `sourcePoints_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.source_invalid` | SECONDARY | `evaluate_eq_stopSource_iff`, `velocity_of_isStop` | `no_transform`, `stale` |
| `ROSleanSpec.CollisionMonitor.stale` | PRIMARY | `source_invalid` | — |
| `ROSleanSpec.CollisionMonitor.step_cmd` | SECONDARY | — | `output_cmd`, `output_congr_scan`, `output_eq_silent_iff`, `output_filter_validBeam`, `report_cmd`, `step_cmd_prevReport`, `step_cmd_prevZero`, `step_cmd_scan`, `step_cmd_shapes`, `step_cmd_stopStamp`, `velocity_cmd` |
| `ROSleanSpec.CollisionMonitor.step_cmd_of_not_finite` | SECONDARY | — | `output_congr_scan`, `output_eq_silent_iff`, `output_filter_validBeam`, `report_eq_some_iff`, `step_cmd_scan`, `velocity_eq_none_iff`, `velocity_eq_some_iff` |
| `ROSleanSpec.CollisionMonitor.step_cmd_prevReport` | PRIMARY | `step_cmd` | — |
| `ROSleanSpec.CollisionMonitor.step_cmd_prevZero` | PRIMARY | `step_cmd` | — |
| `ROSleanSpec.CollisionMonitor.step_cmd_scan` | PRIMARY | `step_cmd`, `step_cmd_of_not_finite` | — |
| `ROSleanSpec.CollisionMonitor.step_cmd_shapes` | PRIMARY | `step_cmd` | — |
| `ROSleanSpec.CollisionMonitor.step_cmd_stopStamp` | PRIMARY | `step_cmd` | — |
| `ROSleanSpec.CollisionMonitor.stop` | PRIMARY | `evaluate_eq_stopZone_iff`, `velocity_of_isStop` | — |
| `ROSleanSpec.CollisionMonitor.stop_not_pass_or_slowdown` | PRIMARY | `evaluate_eq_stopZone_iff`, `velocity_eq_none_or` | — |
| `ROSleanSpec.CollisionMonitor.validBeam_iff_value` | PRIMARY | — | — |
| `ROSleanSpec.CollisionMonitor.velocity_cmd` | SECONDARY | `step_cmd` | `pass_through`, `velocity_eq_none_iff`, `velocity_eq_some_iff`, `velocity_of_isStop` |
| `ROSleanSpec.CollisionMonitor.velocity_eq_none_iff` | SECONDARY | `step_cmd_of_not_finite`, `velocity_cmd` | `velocity_eq_none_or` |
| `ROSleanSpec.CollisionMonitor.velocity_eq_none_or` | SECONDARY | `velocity_eq_none_iff`, `velocity_eq_some_iff` | `stop_not_pass_or_slowdown` |
| `ROSleanSpec.CollisionMonitor.velocity_eq_pass_iff` | PRIMARY | `evaluate_eq_pass_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_eq_slowdown_iff` | PRIMARY | `evaluate_eq_slowdown_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_eq_some_iff` | SECONDARY | `step_cmd_of_not_finite`, `velocity_cmd` | `no_amplification`, `published_approach_ratio_in_unit_interval`, `published_ratio_in_unit_interval`, `velocity_eq_none_or`, `velocity_eq_pass_iff`, `velocity_eq_slowdown_iff`, `velocity_eq_stopSource_iff`, `velocity_eq_stopZone_iff`, `velocity_of_not_prevZero`, `velocity_of_not_yieldsZero`, `velocity_of_within_stopPubTimeout` |
| `ROSleanSpec.CollisionMonitor.velocity_eq_stopSource_iff` | PRIMARY | `evaluate_eq_stopSource_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_eq_stopZone_iff` | PRIMARY | `evaluate_eq_stopZone_iff`, `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_of_isStop` | SECONDARY | `velocity_cmd` | `source_invalid`, `stop` |
| `ROSleanSpec.CollisionMonitor.velocity_of_not_prevZero` | PRIMARY | `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_of_not_yieldsZero` | PRIMARY | `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.velocity_of_within_stopPubTimeout` | PRIMARY | `velocity_eq_some_iff` | — |
| `ROSleanSpec.CollisionMonitor.wrong_count` | PRIMARY | `no_transform` | — |
| `ROSleanSpec.CollisionMonitor.zonesAction_ratio_mono` | SECONDARY | — | `zonesAction_slowdown_mono` |
| `ROSleanSpec.CollisionMonitor.zonesAction_slowdown_mono` | PRIMARY | `zonesAction_ratio_mono` | — |
| `ROSleanSpec.CollisionMonitor.zonesAction_stop_mono` | SECONDARY | — | `evaluate_isStop_mono` |
| `ROSleanSpec.Mux.builderAddInput_inputs` | PRIMARY | — | — |
| `ROSleanSpec.Mux.forward_configured` | SECONDARY | `forward_iff` | `not_forward_of_top_lock` |
| `ROSleanSpec.Mux.forward_first_of_equal` | SECONDARY | `forward_iff` | `run_not_forward_of_earlier_equal_live` |
| `ROSleanSpec.Mux.forward_iff` | SECONDARY | — | `forward_configured`, `forward_first_of_equal`, `forward_lock`, `forward_of_highest_live`, `forward_priority`, `run_forward_iff`, `run_forward_iff_history` |
| `ROSleanSpec.Mux.forward_lock` | SECONDARY | `forward_iff` | `not_forward_of_silent_lock`, `not_forward_of_top_lock`, `run_not_forward_of_lock_true` |
| `ROSleanSpec.Mux.forward_of_highest_live` | SECONDARY | `forward_iff` | `forward_of_others_expired` |
| `ROSleanSpec.Mux.forward_of_others_expired` | PRIMARY | `forward_of_highest_live` | — |
| `ROSleanSpec.Mux.forward_priority` | SECONDARY | `forward_iff` | `run_not_forward_of_higher_live` |
| `ROSleanSpec.Mux.handleOfRaw_priority_of_nonpos` | PRIMARY | — | — |
| `ROSleanSpec.Mux.handleOfRaw_timeout_of_nonpos` | PRIMARY | — | — |
| `ROSleanSpec.Mux.inputLive_iff_le` | PRIMARY | — | — |
| `ROSleanSpec.Mux.lockActive_of_silent` | SECONDARY | — | `not_forward_of_silent_lock` |
| `ROSleanSpec.Mux.muxForward_after` | PRIMARY | — | — |
| `ROSleanSpec.Mux.not_forward_of_silent_lock` | SECONDARY | `forward_lock`, `lockActive_of_silent` | `run_not_forward_of_silent_lock` |
| `ROSleanSpec.Mux.not_forward_of_top_lock` | PRIMARY | `forward_configured`, `forward_lock`, `step_lock_snd` | — |
| `ROSleanSpec.Mux.ofRaw_inputs` | PRIMARY | — | — |
| `ROSleanSpec.Mux.ofRaw_priority_le` | PRIMARY | — | — |
| `ROSleanSpec.Mux.run_forward_iff` | PRIMARY | `forward_iff`, `step_lock_snd` | — |
| `ROSleanSpec.Mux.run_forward_iff_history` | PRIMARY | `forward_iff` | — |
| `ROSleanSpec.Mux.run_not_forward_of_earlier_equal_live` | PRIMARY | `forward_first_of_equal` | — |
| `ROSleanSpec.Mux.run_not_forward_of_higher_live` | PRIMARY | `forward_priority` | — |
| `ROSleanSpec.Mux.run_not_forward_of_lock_true` | PRIMARY | `forward_lock` | — |
| `ROSleanSpec.Mux.run_not_forward_of_silent_lock` | PRIMARY | `not_forward_of_silent_lock` | — |
| `ROSleanSpec.Mux.step_lock_snd` | SECONDARY | — | `not_forward_of_top_lock`, `run_forward_iff` |
