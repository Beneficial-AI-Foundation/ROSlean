import SPEC.SECONDARY_SPECS.CollisionMonitor.NoClock
import PROOF.ROSlean.CollisionMonitor.NoClock

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.NoClock` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.noClock_of_not_active :
    ROSlean.CollisionMonitor.Spec.noClock_of_not_active :=
  @ROSlean.CollisionMonitor.noClock_of_not_active

theorem ROSlean.CollisionMonitor.Proved.noClock_of_not_finite :
    ROSlean.CollisionMonitor.Spec.noClock_of_not_finite :=
  @ROSlean.CollisionMonitor.noClock_of_not_finite

theorem ROSlean.CollisionMonitor.Proved.noClock_output :
    ROSlean.CollisionMonitor.Spec.noClock_output :=
  @ROSlean.CollisionMonitor.noClock_output

theorem ROSlean.CollisionMonitor.Proved.noClock_velocity :
    ROSlean.CollisionMonitor.Spec.noClock_velocity :=
  @ROSlean.CollisionMonitor.noClock_velocity

theorem ROSlean.CollisionMonitor.Proved.noClock_state :
    ROSlean.CollisionMonitor.Spec.noClock_state :=
  @ROSlean.CollisionMonitor.noClock_state

theorem ROSlean.CollisionMonitor.Proved.noClock_keeps :
    ROSlean.CollisionMonitor.Spec.noClock_keeps :=
  @ROSlean.CollisionMonitor.noClock_keeps

theorem ROSlean.CollisionMonitor.Proved.evaluate_after_noClock :
    ROSlean.CollisionMonitor.Spec.evaluate_after_noClock :=
  @ROSlean.CollisionMonitor.evaluate_after_noClock

theorem ROSlean.CollisionMonitor.Proved.source_report_has_zero :
    ROSlean.CollisionMonitor.Spec.source_report_has_zero :=
  @ROSlean.CollisionMonitor.source_report_has_zero

theorem ROSlean.CollisionMonitor.Proved.agreesUpToReport_step :
    ROSlean.CollisionMonitor.Spec.agreesUpToReport_step :=
  @ROSlean.CollisionMonitor.agreesUpToReport_step

theorem ROSlean.CollisionMonitor.Proved.agreesUpToReport_mixed :
    ROSlean.CollisionMonitor.Spec.agreesUpToReport_mixed :=
  @ROSlean.CollisionMonitor.agreesUpToReport_mixed

theorem ROSlean.CollisionMonitor.Proved.mixed_from_init :
    ROSlean.CollisionMonitor.Spec.mixed_from_init :=
  @ROSlean.CollisionMonitor.mixed_from_init

theorem ROSlean.CollisionMonitor.FFI.Proved.applyNoClock_of_ok :
    ROSlean.CollisionMonitor.FFI.Spec.applyNoClock_of_ok :=
  @ROSlean.CollisionMonitor.FFI.applyNoClock_of_ok
