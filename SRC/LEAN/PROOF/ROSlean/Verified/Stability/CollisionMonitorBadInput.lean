import SPEC.SPECS_FOR_HUMANS.Stability.CollisionMonitorBadInput
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Bits
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Geometry
import PROOF.ROSlean.CollisionMonitor.Lifecycle
import PROOF.ROSlean.CollisionMonitor.Margin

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
   @ROSlean.CollisionMonitor.FFI.foldl_addVertex_refused⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.refused_settings_mean_stop :
    ROSlean.CollisionMonitor.FFI.Spec.refused_settings_mean_stop :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_not_ok_after,
   @ROSlean.CollisionMonitor.FFI.apply_cmd_of_not_ok,
   @ROSlean.CollisionMonitor.FFI.apply_out_of_not_ok⟩

theorem ROSlean.CollisionMonitor.Convert.Proved.which_values_are_refused :
    ROSlean.CollisionMonitor.Convert.Spec.which_values_are_refused :=
  ⟨@ROSlean.CollisionMonitor.FFI.vertexOfRaw_eq_none_iff,
   @ROSlean.CollisionMonitor.Convert.radiusMm_of_not_finite,
   @ROSlean.CollisionMonitor.Convert.timeoutNs_isSome,
   @ROSlean.CollisionMonitor.Convert.sourceTimeoutNs_eq_none,
   @ROSlean.CollisionMonitor.Convert.minPointsOfRaw_eq_some_iff⟩

theorem ROSlean.CollisionMonitor.Proved.faulty_readings_are_ignored :
    ROSlean.CollisionMonitor.Spec.faulty_readings_are_ignored :=
  ⟨@ROSlean.CollisionMonitor.output_filter_validBeam,
   @ROSlean.CollisionMonitor.points_of_not_validBeam,
   @ROSlean.CollisionMonitor.mem_points_iff,
   @ROSlean.CollisionMonitor.points_length_le,
   @ROSlean.CollisionMonitor.points_eq_nil_iff⟩

theorem ROSlean.CollisionMonitor.Proved.what_a_valid_reading_is :
    ROSlean.CollisionMonitor.Spec.what_a_valid_reading_is :=
  @ROSlean.CollisionMonitor.validBeam_iff_value

theorem ROSlean.CollisionMonitor.Proved.non_numeric_command_leaves_no_trace :
    ROSlean.CollisionMonitor.Spec.non_numeric_command_leaves_no_trace :=
  @ROSlean.CollisionMonitor.run_cmd_of_not_finite

theorem ROSlean.CollisionMonitor.Proved.non_numeric_command_is_dropped :
    ROSlean.CollisionMonitor.Spec.non_numeric_command_is_dropped :=
  @ROSlean.CollisionMonitor.step_cmd_of_not_finite

theorem ROSlean.CollisionMonitor.Margin.Proved.far_away_points_change_nothing :
    ROSlean.CollisionMonitor.Margin.Spec.far_away_points_change_nothing :=
  ⟨@ROSlean.CollisionMonitor.contains_eq_false_of_far,
   @ROSlean.CollisionMonitor.zonesAction_filter_inRange,
   @ROSlean.CollisionMonitor.liveConfig_bounded,
   @ROSlean.CollisionMonitor.Margin.scanPointMm_inRange⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.raw_data_is_read_safely :
    ROSlean.CollisionMonitor.FFI.Spec.raw_data_is_read_safely :=
  ⟨@ROSlean.CollisionMonitor.FFI.beamAt_lt,
   @ROSlean.CollisionMonitor.FFI.pairAt_lt,
   @ROSlean.CollisionMonitor.FFI.decodeZoneVerts_empty,
   @ROSlean.CollisionMonitor.FFI.cmOnLifecycle_of_unknown⟩
