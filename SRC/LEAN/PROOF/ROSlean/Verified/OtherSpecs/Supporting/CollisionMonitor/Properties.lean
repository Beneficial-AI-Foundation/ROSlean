import SPEC.OtherSpecs.Supporting.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.CollisionMonitor.Properties` holds: it is
exactly the statement of the theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.evaluate_congr :
    ROSlean.CollisionMonitor.Spec.evaluate_congr :=
  @ROSlean.CollisionMonitor.evaluate_congr

theorem ROSlean.CollisionMonitor.Proved.evaluate_eq_stopSource_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_eq_stopSource_iff :=
  @ROSlean.CollisionMonitor.evaluate_eq_stopSource_iff

theorem ROSlean.CollisionMonitor.Proved.evaluate_eq_stopZone_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_eq_stopZone_iff :=
  @ROSlean.CollisionMonitor.evaluate_eq_stopZone_iff

theorem ROSlean.CollisionMonitor.Proved.evaluate_eq_slowdown_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_eq_slowdown_iff :=
  @ROSlean.CollisionMonitor.evaluate_eq_slowdown_iff

theorem ROSlean.CollisionMonitor.Proved.evaluate_eq_approach_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_eq_approach_iff :=
  @ROSlean.CollisionMonitor.evaluate_eq_approach_iff

theorem ROSlean.CollisionMonitor.Proved.evaluate_eq_pass_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_eq_pass_iff :=
  @ROSlean.CollisionMonitor.evaluate_eq_pass_iff

theorem ROSlean.CollisionMonitor.Proved.refresh_unusable :
    ROSlean.CollisionMonitor.Spec.refresh_unusable :=
  @ROSlean.CollisionMonitor.refresh_unusable

theorem ROSlean.CollisionMonitor.Proved.shapeUnusable_refreshShapes :
    ROSlean.CollisionMonitor.Spec.shapeUnusable_refreshShapes :=
  @ROSlean.CollisionMonitor.shapeUnusable_refreshShapes

theorem ROSlean.CollisionMonitor.Proved.step_cmd :
    ROSlean.CollisionMonitor.Spec.step_cmd :=
  @ROSlean.CollisionMonitor.step_cmd

theorem ROSlean.CollisionMonitor.Proved.step_cmd_scan :
    ROSlean.CollisionMonitor.Spec.step_cmd_scan :=
  @ROSlean.CollisionMonitor.step_cmd_scan

theorem ROSlean.CollisionMonitor.Proved.step_cmd_prevZero :
    ROSlean.CollisionMonitor.Spec.step_cmd_prevZero :=
  @ROSlean.CollisionMonitor.step_cmd_prevZero

theorem ROSlean.CollisionMonitor.Proved.step_cmd_stopStamp :
    ROSlean.CollisionMonitor.Spec.step_cmd_stopStamp :=
  @ROSlean.CollisionMonitor.step_cmd_stopStamp

theorem ROSlean.CollisionMonitor.Proved.step_cmd_shapes :
    ROSlean.CollisionMonitor.Spec.step_cmd_shapes :=
  @ROSlean.CollisionMonitor.step_cmd_shapes

theorem ROSlean.CollisionMonitor.Proved.output_eq_silent_iff :
    ROSlean.CollisionMonitor.Spec.output_eq_silent_iff :=
  @ROSlean.CollisionMonitor.output_eq_silent_iff

theorem ROSlean.CollisionMonitor.Proved.velocity_cmd :
    ROSlean.CollisionMonitor.Spec.velocity_cmd :=
  @ROSlean.CollisionMonitor.velocity_cmd

theorem ROSlean.CollisionMonitor.Proved.report_cmd :
    ROSlean.CollisionMonitor.Spec.report_cmd :=
  @ROSlean.CollisionMonitor.report_cmd

theorem ROSlean.CollisionMonitor.Proved.velocity_eq_none_or :
    ROSlean.CollisionMonitor.Spec.velocity_eq_none_or :=
  @ROSlean.CollisionMonitor.velocity_eq_none_or

theorem ROSlean.CollisionMonitor.Proved.velocity_of_not_prevZero :
    ROSlean.CollisionMonitor.Spec.velocity_of_not_prevZero :=
  @ROSlean.CollisionMonitor.velocity_of_not_prevZero

theorem ROSlean.CollisionMonitor.Proved.evaluate_stopZone_only_if :
    ROSlean.CollisionMonitor.Spec.evaluate_stopZone_only_if :=
  @ROSlean.CollisionMonitor.evaluate_stopZone_only_if

theorem ROSlean.CollisionMonitor.Proved.evaluate_slowdown_only_if :
    ROSlean.CollisionMonitor.Spec.evaluate_slowdown_only_if :=
  @ROSlean.CollisionMonitor.evaluate_slowdown_only_if

theorem ROSlean.CollisionMonitor.Proved.evaluate_isStop_iff :
    ROSlean.CollisionMonitor.Spec.evaluate_isStop_iff :=
  @ROSlean.CollisionMonitor.evaluate_isStop_iff

theorem ROSlean.CollisionMonitor.Proved.points_eq :
    ROSlean.CollisionMonitor.Spec.points_eq :=
  @ROSlean.CollisionMonitor.points_eq

theorem ROSlean.CollisionMonitor.Proved.points_length :
    ROSlean.CollisionMonitor.Spec.points_length :=
  @ROSlean.CollisionMonitor.points_length

theorem ROSlean.CollisionMonitor.Proved.approach_bad_claim_stop :
    ROSlean.CollisionMonitor.Spec.approach_bad_claim_stop :=
  @ROSlean.CollisionMonitor.approach_bad_claim_stop
