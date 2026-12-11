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

theorem ROSlean.CollisionMonitor.FFI.Proved.refused_settings_mean_stop :
    ROSlean.CollisionMonitor.FFI.Spec.refused_settings_mean_stop :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_not_ok_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_not_ok_noClock_after_requests⟩

theorem ROSlean.CollisionMonitor.Proved.non_numeric_command_is_dropped :
    ROSlean.CollisionMonitor.Spec.non_numeric_command_is_dropped :=
  ⟨@ROSlean.CollisionMonitor.step_cmd_of_not_finite,
   @ROSlean.CollisionMonitor.FFI.noClock_drops_non_numeric⟩
