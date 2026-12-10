import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorScanData
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorScanData` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.unusable_scan_data_for_one_command :
    ROSlean.CollisionMonitor.Spec.unusable_scan_data_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.source_invalid,
   @ROSlean.CollisionMonitor.stale,
   @ROSlean.CollisionMonitor.no_transform⟩

theorem ROSlean.CollisionMonitor.Proved.points_tested_are_the_scans_valid_readings :
    ROSlean.CollisionMonitor.Spec.points_tested_are_the_scans_valid_readings :=
  @ROSlean.CollisionMonitor.sourcePoints_eq_some_iff_readings

theorem ROSlean.CollisionMonitor.Proved.scan_changes_only_the_stored_scan :
    ROSlean.CollisionMonitor.Spec.scan_changes_only_the_stored_scan :=
  @ROSlean.CollisionMonitor.step_scan

theorem ROSlean.CollisionMonitor.Proved.with_the_check_off_unusable_scan_data_never_causes_a_stop :
    ROSlean.CollisionMonitor.Spec.with_the_check_off_unusable_scan_data_never_causes_a_stop :=
  ⟨@ROSlean.CollisionMonitor.evaluate_ne_stopSource_of_off,
   @ROSlean.CollisionMonitor.no_points_when_limit_zero⟩
