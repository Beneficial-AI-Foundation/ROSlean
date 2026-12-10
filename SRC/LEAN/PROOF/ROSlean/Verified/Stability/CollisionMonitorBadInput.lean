import SPEC.SPECS_FOR_HUMANS.Stability.CollisionMonitorBadInput
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Bits
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Geometry
import PROOF.ROSlean.CollisionMonitor.Lifecycle
import PROOF.ROSlean.CollisionMonitor.Margin
import PROOF.ROSlean.CollisionMonitor.Requests
import PROOF.ROSlean.CollisionMonitor.Rounding

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Stability.CollisionMonitorBadInput` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.FFI.Proved.bad_settings_are_never_accepted :
    ROSlean.CollisionMonitor.FFI.Spec.bad_settings_are_never_accepted :=
  ⟨@ROSlean.CollisionMonitor.FFI.not_ok_of_refused_call,
   @ROSlean.CollisionMonitor.FFI.not_ok_of_stray_vertex,
   @ROSlean.CollisionMonitor.FFI.not_ok_without_set_source,
   @ROSlean.CollisionMonitor.FFI.not_ok_of_entry,
   @ROSlean.CollisionMonitor.FFI.foldl_addVertex_refused,
   @ROSlean.CollisionMonitor.zone_ok_iff,
   @ROSlean.CollisionMonitor.FFI.cmOk_of_source_only⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.settings_are_accepted_exactly_when :
    ROSlean.CollisionMonitor.FFI.Spec.settings_are_accepted_exactly_when :=
  ⟨@ROSlean.CollisionMonitor.FFI.fresh_settings_records,
   @ROSlean.CollisionMonitor.FFI.accepted_exactly_when⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.refused_settings_mean_stop :
    ROSlean.CollisionMonitor.FFI.Spec.refused_settings_mean_stop :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_not_ok_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_not_ok_noClock_after_requests⟩

theorem ROSlean.CollisionMonitor.Convert.Proved.which_values_are_refused :
    ROSlean.CollisionMonitor.Convert.Spec.which_values_are_refused :=
  ⟨@ROSlean.CollisionMonitor.FFI.vertexOfRaw_eq_none_iff,
   @ROSlean.CollisionMonitor.Convert.radiusMm_eq_none_iff,
   @ROSlean.CollisionMonitor.Convert.timeoutNs_isSome_iff,
   @ROSlean.CollisionMonitor.Convert.sourceTimeoutNs_eq_none_iff,
   @ROSlean.CollisionMonitor.Convert.minPointsOfRaw_eq_some_iff⟩

theorem ROSlean.CollisionMonitor.Proved.faulty_readings_are_ignored :
    ROSlean.CollisionMonitor.Spec.faulty_readings_are_ignored :=
  ⟨@ROSlean.CollisionMonitor.output_filter_validBeam,
   @ROSlean.CollisionMonitor.state_filter_validBeam,
   @ROSlean.CollisionMonitor.points_of_not_validBeam,
   @ROSlean.CollisionMonitor.mem_points_iff,
   @ROSlean.CollisionMonitor.points_length_le,
   @ROSlean.CollisionMonitor.points_eq_nil_iff⟩

theorem ROSlean.CollisionMonitor.Proved.what_a_valid_reading_is :
    ROSlean.CollisionMonitor.Spec.what_a_valid_reading_is :=
  @ROSlean.CollisionMonitor.validBeam_iff_value

theorem ROSlean.CollisionMonitor.Proved.non_numeric_command_is_dropped :
    ROSlean.CollisionMonitor.Spec.non_numeric_command_is_dropped :=
  ⟨@ROSlean.CollisionMonitor.step_cmd_of_not_finite,
   @ROSlean.CollisionMonitor.FFI.noClock_drops_non_numeric⟩

theorem ROSlean.CollisionMonitor.Margin.Proved.far_away_points_change_nothing :
    ROSlean.CollisionMonitor.Margin.Spec.far_away_points_change_nothing :=
  ⟨@ROSlean.CollisionMonitor.Margin.far_point_in_no_bounded_shape,
   @ROSlean.CollisionMonitor.Margin.bounded_zones_ignore_far_points,
   @ROSlean.CollisionMonitor.Margin.described_live_zones_bounded,
   @ROSlean.CollisionMonitor.Margin.scanPointMm_inRange,
   @ROSlean.CollisionMonitor.Margin.inRange_iff,
   @ROSlean.CollisionMonitor.Margin.coordLimit_value⟩
