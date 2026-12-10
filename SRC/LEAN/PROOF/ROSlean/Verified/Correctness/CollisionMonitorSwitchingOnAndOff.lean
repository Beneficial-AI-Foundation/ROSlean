import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorSwitchingOnAndOff
import PROOF.ROSlean.CollisionMonitor.Shapes
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Lifecycle
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorSwitchingOnAndOff` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.silent_unless_switched_on :
    ROSlean.CollisionMonitor.Spec.silent_unless_switched_on :=
  ⟨@ROSlean.CollisionMonitor.run_silent_before_activate,
   @ROSlean.CollisionMonitor.run_silent_after_deactivate,
   @ROSlean.CollisionMonitor.run_silent_after_shutdown,
   @ROSlean.CollisionMonitor.run_silent_of_no_activate,
   @ROSlean.CollisionMonitor.step_of_finalized,
   @ROSlean.CollisionMonitor.sent_only_when_switched_on⟩

theorem ROSlean.CollisionMonitor.Proved.what_the_stage_requests_do :
    ROSlean.CollisionMonitor.Spec.what_the_stage_requests_do :=
  ⟨@ROSlean.CollisionMonitor.lifecycle_steps,
   @ROSlean.CollisionMonitor.stage_after_run⟩

theorem ROSlean.CollisionMonitor.Proved.first_command_after_switching_on_is_answered :
    ROSlean.CollisionMonitor.Spec.first_command_after_switching_on_is_answered :=
  @ROSlean.CollisionMonitor.run_first_command

theorem ROSlean.CollisionMonitor.Proved.command_while_switched_off_is_dropped :
    ROSlean.CollisionMonitor.Spec.command_while_switched_off_is_dropped :=
  @ROSlean.CollisionMonitor.step_cmd_of_not_active

theorem ROSlean.CollisionMonitor.Proved.shape_message_changes_only_its_own_zone :
    ROSlean.CollisionMonitor.Spec.shape_message_changes_only_its_own_zone :=
  ⟨@ROSlean.CollisionMonitor.shape_message_step,
   @ROSlean.CollisionMonitor.shape_message_accepted_iff,
   @ROSlean.CollisionMonitor.step_shape_same,
   @ROSlean.CollisionMonitor.shapes_after_accepted,
   @ROSlean.CollisionMonitor.zonesAction_withShapes_congr,
   @ROSlean.CollisionMonitor.run_shapes_length⟩

theorem ROSlean.CollisionMonitor.Proved.refreshed_shape_has_the_positions_handed_over :
    ROSlean.CollisionMonitor.Spec.refreshed_shape_has_the_positions_handed_over :=
  ⟨@ROSlean.CollisionMonitor.refresh_eq_of_foreign,
   @ROSlean.CollisionMonitor.refresh_eq_self⟩

theorem ROSlean.CollisionMonitor.Proved.unusable_shape_means_stop :
    ROSlean.CollisionMonitor.Spec.unusable_shape_means_stop :=
  ⟨@ROSlean.CollisionMonitor.run_stop_after_unusable',
   @ROSlean.CollisionMonitor.acceptShape_unusable_iff_mm,
   @ROSlean.CollisionMonitor.triggered_unusable_of_triggered⟩

theorem ROSlean.CollisionMonitor.Proved.zone_without_shape_never_acts :
    ROSlean.CollisionMonitor.Spec.zone_without_shape_never_acts :=
  ⟨@ROSlean.CollisionMonitor.run_shapeless_zone,
   @ROSlean.CollisionMonitor.run_shapeless_state⟩
