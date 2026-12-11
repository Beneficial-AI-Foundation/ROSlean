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

theorem ROSlean.CollisionMonitor.Proved.zone_without_shape_never_acts :
    ROSlean.CollisionMonitor.Spec.zone_without_shape_never_acts :=
  ⟨@ROSlean.CollisionMonitor.run_shapeless_zone,
   @ROSlean.CollisionMonitor.run_shapeless_state⟩
