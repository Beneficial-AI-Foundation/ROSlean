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
