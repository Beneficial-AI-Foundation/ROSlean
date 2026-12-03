import SPEC.ROSleanSpec
import PROOF.ROSlean

/-!
# Proofs of the CollisionMonitor specs

Each spec `ROSleanSpec.CollisionMonitor.<name>` is proved here by the theorem of the same name, which is
the original theorem `ROSlean.CollisionMonitor.<name>` (in `PROOF/ROSlean/CollisionMonitor/`), whose statement the
spec repeats word for word.
-/

namespace ROSleanProofs.CollisionMonitor

theorem processed_iff : ROSleanSpec.CollisionMonitor.processed_iff := @ROSlean.CollisionMonitor.processed_iff

theorem output_eq_silent_iff : ROSleanSpec.CollisionMonitor.output_eq_silent_iff := @ROSlean.CollisionMonitor.output_eq_silent_iff

theorem velocity_eq_some_iff : ROSleanSpec.CollisionMonitor.velocity_eq_some_iff := @ROSlean.CollisionMonitor.velocity_eq_some_iff

theorem velocity_eq_none_iff : ROSleanSpec.CollisionMonitor.velocity_eq_none_iff := @ROSlean.CollisionMonitor.velocity_eq_none_iff

theorem velocity_cmd : ROSleanSpec.CollisionMonitor.velocity_cmd := @ROSlean.CollisionMonitor.velocity_cmd

theorem velocity_eq_none_or : ROSleanSpec.CollisionMonitor.velocity_eq_none_or := @ROSlean.CollisionMonitor.velocity_eq_none_or

theorem report_eq_some_iff : ROSleanSpec.CollisionMonitor.report_eq_some_iff := @ROSlean.CollisionMonitor.report_eq_some_iff

theorem report_cmd : ROSleanSpec.CollisionMonitor.report_cmd := @ROSlean.CollisionMonitor.report_cmd

theorem step_cmd_prevReport : ROSleanSpec.CollisionMonitor.step_cmd_prevReport := @ROSlean.CollisionMonitor.step_cmd_prevReport

theorem step_cmd : ROSleanSpec.CollisionMonitor.step_cmd := @ROSlean.CollisionMonitor.step_cmd

theorem output_cmd : ROSleanSpec.CollisionMonitor.output_cmd := @ROSlean.CollisionMonitor.output_cmd

theorem step_cmd_scan : ROSleanSpec.CollisionMonitor.step_cmd_scan := @ROSlean.CollisionMonitor.step_cmd_scan

theorem step_cmd_prevZero : ROSleanSpec.CollisionMonitor.step_cmd_prevZero := @ROSlean.CollisionMonitor.step_cmd_prevZero

theorem step_cmd_stopStamp : ROSleanSpec.CollisionMonitor.step_cmd_stopStamp := @ROSlean.CollisionMonitor.step_cmd_stopStamp

theorem step_cmd_shapes : ROSleanSpec.CollisionMonitor.step_cmd_shapes := @ROSlean.CollisionMonitor.step_cmd_shapes

theorem velocity_of_not_yieldsZero : ROSleanSpec.CollisionMonitor.velocity_of_not_yieldsZero := @ROSlean.CollisionMonitor.velocity_of_not_yieldsZero

theorem velocity_of_not_prevZero : ROSleanSpec.CollisionMonitor.velocity_of_not_prevZero := @ROSlean.CollisionMonitor.velocity_of_not_prevZero

theorem velocity_of_within_stopPubTimeout : ROSleanSpec.CollisionMonitor.velocity_of_within_stopPubTimeout := @ROSlean.CollisionMonitor.velocity_of_within_stopPubTimeout

theorem evaluate_eq_stopSource_iff : ROSleanSpec.CollisionMonitor.evaluate_eq_stopSource_iff := @ROSlean.CollisionMonitor.evaluate_eq_stopSource_iff

theorem evaluate_eq_stopZone_iff : ROSleanSpec.CollisionMonitor.evaluate_eq_stopZone_iff := @ROSlean.CollisionMonitor.evaluate_eq_stopZone_iff

theorem evaluate_eq_slowdown_iff : ROSleanSpec.CollisionMonitor.evaluate_eq_slowdown_iff := @ROSlean.CollisionMonitor.evaluate_eq_slowdown_iff

theorem evaluate_eq_approach_iff : ROSleanSpec.CollisionMonitor.evaluate_eq_approach_iff := @ROSlean.CollisionMonitor.evaluate_eq_approach_iff

theorem evaluate_eq_pass_iff : ROSleanSpec.CollisionMonitor.evaluate_eq_pass_iff := @ROSlean.CollisionMonitor.evaluate_eq_pass_iff

theorem sourcePoints_eq_some_iff : ROSleanSpec.CollisionMonitor.sourcePoints_eq_some_iff := @ROSlean.CollisionMonitor.sourcePoints_eq_some_iff

theorem sourcePoints_eq_none_iff : ROSleanSpec.CollisionMonitor.sourcePoints_eq_none_iff := @ROSlean.CollisionMonitor.sourcePoints_eq_none_iff

theorem velocity_eq_pass_iff : ROSleanSpec.CollisionMonitor.velocity_eq_pass_iff := @ROSlean.CollisionMonitor.velocity_eq_pass_iff

theorem velocity_eq_slowdown_iff : ROSleanSpec.CollisionMonitor.velocity_eq_slowdown_iff := @ROSlean.CollisionMonitor.velocity_eq_slowdown_iff

theorem velocity_eq_stopZone_iff : ROSleanSpec.CollisionMonitor.velocity_eq_stopZone_iff := @ROSlean.CollisionMonitor.velocity_eq_stopZone_iff

theorem velocity_eq_stopSource_iff : ROSleanSpec.CollisionMonitor.velocity_eq_stopSource_iff := @ROSlean.CollisionMonitor.velocity_eq_stopSource_iff

theorem evaluate_stopZone_only_if : ROSleanSpec.CollisionMonitor.evaluate_stopZone_only_if := @ROSlean.CollisionMonitor.evaluate_stopZone_only_if

theorem evaluate_slowdown_only_if : ROSleanSpec.CollisionMonitor.evaluate_slowdown_only_if := @ROSlean.CollisionMonitor.evaluate_slowdown_only_if

theorem evaluate_isStop_iff : ROSleanSpec.CollisionMonitor.evaluate_isStop_iff := @ROSlean.CollisionMonitor.evaluate_isStop_iff

theorem evaluate_ne_stopSource_of_off : ROSleanSpec.CollisionMonitor.evaluate_ne_stopSource_of_off := @ROSlean.CollisionMonitor.evaluate_ne_stopSource_of_off

theorem sourcePoints_of_no_transform_timeout_zero : ROSleanSpec.CollisionMonitor.sourcePoints_of_no_transform_timeout_zero := @ROSlean.CollisionMonitor.sourcePoints_of_no_transform_timeout_zero

theorem pass_through : ROSleanSpec.CollisionMonitor.pass_through := @ROSlean.CollisionMonitor.pass_through

theorem pass_through_of_nonzero : ROSleanSpec.CollisionMonitor.pass_through_of_nonzero := @ROSlean.CollisionMonitor.pass_through_of_nonzero

theorem stop : ROSleanSpec.CollisionMonitor.stop := @ROSlean.CollisionMonitor.stop

theorem velocity_of_isStop : ROSleanSpec.CollisionMonitor.velocity_of_isStop := @ROSlean.CollisionMonitor.velocity_of_isStop

theorem stop_not_pass_or_slowdown : ROSleanSpec.CollisionMonitor.stop_not_pass_or_slowdown := @ROSlean.CollisionMonitor.stop_not_pass_or_slowdown

theorem stale : ROSleanSpec.CollisionMonitor.stale := @ROSlean.CollisionMonitor.stale

theorem no_transform : ROSleanSpec.CollisionMonitor.no_transform := @ROSlean.CollisionMonitor.no_transform

theorem no_transform_none : ROSleanSpec.CollisionMonitor.no_transform_none := @ROSlean.CollisionMonitor.no_transform_none

theorem source_invalid : ROSleanSpec.CollisionMonitor.source_invalid := @ROSlean.CollisionMonitor.source_invalid

theorem wrong_count : ROSleanSpec.CollisionMonitor.wrong_count := @ROSlean.CollisionMonitor.wrong_count

theorem step_cmd_of_not_finite : ROSleanSpec.CollisionMonitor.step_cmd_of_not_finite := @ROSlean.CollisionMonitor.step_cmd_of_not_finite

theorem output_filter_validBeam : ROSleanSpec.CollisionMonitor.output_filter_validBeam := @ROSlean.CollisionMonitor.output_filter_validBeam

theorem points_of_not_validBeam : ROSleanSpec.CollisionMonitor.points_of_not_validBeam := @ROSlean.CollisionMonitor.points_of_not_validBeam

theorem output_congr_scan : ROSleanSpec.CollisionMonitor.output_congr_scan := @ROSlean.CollisionMonitor.output_congr_scan

theorem validBeam_iff_value : ROSleanSpec.CollisionMonitor.validBeam_iff_value := @ROSlean.CollisionMonitor.validBeam_iff_value

theorem points_eq : ROSleanSpec.CollisionMonitor.points_eq := @ROSlean.CollisionMonitor.points_eq

theorem mem_points_iff : ROSleanSpec.CollisionMonitor.mem_points_iff := @ROSlean.CollisionMonitor.mem_points_iff

theorem points_length : ROSleanSpec.CollisionMonitor.points_length := @ROSlean.CollisionMonitor.points_length

theorem points_length_le : ROSleanSpec.CollisionMonitor.points_length_le := @ROSlean.CollisionMonitor.points_length_le

theorem points_eq_nil_iff : ROSleanSpec.CollisionMonitor.points_eq_nil_iff := @ROSlean.CollisionMonitor.points_eq_nil_iff

theorem no_amplification : ROSleanSpec.CollisionMonitor.no_amplification := @ROSlean.CollisionMonitor.no_amplification

theorem published_ratio_in_unit_interval : ROSleanSpec.CollisionMonitor.published_ratio_in_unit_interval := @ROSlean.CollisionMonitor.published_ratio_in_unit_interval

theorem published_approach_ratio_in_unit_interval : ROSleanSpec.CollisionMonitor.published_approach_ratio_in_unit_interval := @ROSlean.CollisionMonitor.published_approach_ratio_in_unit_interval

theorem lt_one_iff : ROSleanSpec.CollisionMonitor.lt_one_iff := @ROSlean.CollisionMonitor.lt_one_iff

theorem slowdown_bound : ROSleanSpec.CollisionMonitor.slowdown_bound := @ROSlean.CollisionMonitor.slowdown_bound

theorem evaluate_slowdown_le : ROSleanSpec.CollisionMonitor.evaluate_slowdown_le := @ROSlean.CollisionMonitor.evaluate_slowdown_le

theorem demand_bound : ROSleanSpec.CollisionMonitor.demand_bound := @ROSlean.CollisionMonitor.demand_bound

theorem zonesAction_stop_mono : ROSleanSpec.CollisionMonitor.zonesAction_stop_mono := @ROSlean.CollisionMonitor.zonesAction_stop_mono

theorem zonesAction_slowdown_mono : ROSleanSpec.CollisionMonitor.zonesAction_slowdown_mono := @ROSlean.CollisionMonitor.zonesAction_slowdown_mono

theorem zonesAction_ratio_mono : ROSleanSpec.CollisionMonitor.zonesAction_ratio_mono := @ROSlean.CollisionMonitor.zonesAction_ratio_mono

theorem evaluate_isStop_mono : ROSleanSpec.CollisionMonitor.evaluate_isStop_mono := @ROSlean.CollisionMonitor.evaluate_isStop_mono

end ROSleanProofs.CollisionMonitor
