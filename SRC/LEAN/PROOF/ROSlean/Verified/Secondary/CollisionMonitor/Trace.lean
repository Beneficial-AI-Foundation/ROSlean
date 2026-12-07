import SPEC.SECONDARY_SPECS.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Trace

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.Trace` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.run_append :
    ROSlean.CollisionMonitor.Spec.run_append :=
  @ROSlean.CollisionMonitor.run_append

theorem ROSlean.CollisionMonitor.Proved.run_concat :
    ROSlean.CollisionMonitor.Spec.run_concat :=
  @ROSlean.CollisionMonitor.run_concat

theorem ROSlean.CollisionMonitor.Proved.run_output :
    ROSlean.CollisionMonitor.Spec.run_output :=
  @ROSlean.CollisionMonitor.run_output

theorem ROSlean.CollisionMonitor.Proved.run_processed :
    ROSlean.CollisionMonitor.Spec.run_processed :=
  @ROSlean.CollisionMonitor.run_processed

theorem ROSlean.CollisionMonitor.Proved.run_phase :
    ROSlean.CollisionMonitor.Spec.run_phase :=
  @ROSlean.CollisionMonitor.run_phase

theorem ROSlean.CollisionMonitor.Proved.run_inv :
    ROSlean.CollisionMonitor.Spec.run_inv :=
  @ROSlean.CollisionMonitor.run_inv

theorem ROSlean.CollisionMonitor.Proved.reachable_inv :
    ROSlean.CollisionMonitor.Spec.reachable_inv :=
  @ROSlean.CollisionMonitor.reachable_inv

theorem ROSlean.CollisionMonitor.Proved.run_scan :
    ROSlean.CollisionMonitor.Spec.run_scan :=
  @ROSlean.CollisionMonitor.run_scan

theorem ROSlean.CollisionMonitor.Proved.lastScan_append :
    ROSlean.CollisionMonitor.Spec.lastScan_append :=
  @ROSlean.CollisionMonitor.lastScan_append

theorem ROSlean.CollisionMonitor.Proved.run_sourcePoints_eq_some_iff :
    ROSlean.CollisionMonitor.Spec.run_sourcePoints_eq_some_iff :=
  @ROSlean.CollisionMonitor.run_sourcePoints_eq_some_iff

theorem ROSlean.CollisionMonitor.Proved.liveConfig_of_fixed :
    ROSlean.CollisionMonitor.Spec.liveConfig_of_fixed :=
  @ROSlean.CollisionMonitor.liveConfig_of_fixed

theorem ROSlean.CollisionMonitor.Proved.step_no_shape :
    ROSlean.CollisionMonitor.Spec.step_no_shape :=
  @ROSlean.CollisionMonitor.step_no_shape

theorem ROSlean.CollisionMonitor.Proved.run_no_shape :
    ROSlean.CollisionMonitor.Spec.run_no_shape :=
  @ROSlean.CollisionMonitor.run_no_shape

theorem ROSlean.CollisionMonitor.Proved.no_shape_of_unconfigured :
    ROSlean.CollisionMonitor.Spec.no_shape_of_unconfigured :=
  @ROSlean.CollisionMonitor.no_shape_of_unconfigured

theorem ROSlean.CollisionMonitor.Proved.run_keeps_unusable :
    ROSlean.CollisionMonitor.Spec.run_keeps_unusable :=
  @ROSlean.CollisionMonitor.run_keeps_unusable

theorem ROSlean.CollisionMonitor.Proved.step_zero_start :
    ROSlean.CollisionMonitor.Spec.step_zero_start :=
  @ROSlean.CollisionMonitor.step_zero_start

theorem ROSlean.CollisionMonitor.Proved.step_zero_record :
    ROSlean.CollisionMonitor.Spec.step_zero_record :=
  @ROSlean.CollisionMonitor.step_zero_record

theorem ROSlean.CollisionMonitor.Proved.run_zero_streak :
    ROSlean.CollisionMonitor.Spec.run_zero_streak :=
  @ROSlean.CollisionMonitor.run_zero_streak

theorem ROSlean.CollisionMonitor.Proved.run_withheld_last_published_zero :
    ROSlean.CollisionMonitor.Spec.run_withheld_last_published_zero :=
  @ROSlean.CollisionMonitor.run_withheld_last_published_zero
