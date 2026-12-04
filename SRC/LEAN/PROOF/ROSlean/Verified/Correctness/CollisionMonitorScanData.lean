import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorScanData
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorScanData` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.old_or_missing_scan_means_stop :
    ROSlean.CollisionMonitor.Spec.old_or_missing_scan_means_stop :=
  @ROSlean.CollisionMonitor.run_stale

theorem ROSlean.CollisionMonitor.Proved.missing_positions_mean_stop :
    ROSlean.CollisionMonitor.Spec.missing_positions_mean_stop :=
  ⟨@ROSlean.CollisionMonitor.run_no_transform,
   @ROSlean.CollisionMonitor.no_transform_none,
   @ROSlean.CollisionMonitor.wrong_count⟩

theorem ROSlean.CollisionMonitor.Proved.latest_scan_is_the_one_used :
    ROSlean.CollisionMonitor.Spec.latest_scan_is_the_one_used :=
  ⟨@ROSlean.CollisionMonitor.lastScan_append_scan,
   @ROSlean.CollisionMonitor.lastScan_append_cmd⟩

theorem ROSlean.CollisionMonitor.Proved.unusable_scan_data_for_one_command :
    ROSlean.CollisionMonitor.Spec.unusable_scan_data_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.source_invalid,
   @ROSlean.CollisionMonitor.stale,
   @ROSlean.CollisionMonitor.no_transform⟩

theorem ROSlean.CollisionMonitor.Proved.with_the_check_off_scan_data_never_causes_a_stop :
    ROSlean.CollisionMonitor.Spec.with_the_check_off_scan_data_never_causes_a_stop :=
  ⟨@ROSlean.CollisionMonitor.evaluate_ne_stopSource_of_off,
   @ROSlean.CollisionMonitor.sourcePoints_of_no_transform_timeout_zero⟩
