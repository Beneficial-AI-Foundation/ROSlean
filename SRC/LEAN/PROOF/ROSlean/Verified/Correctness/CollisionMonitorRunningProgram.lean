import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram
import PROOF.ROSlean.CollisionMonitor.Shapes
import PROOF.ROSlean.CollisionMonitor.Fast
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Requests
import PROOF.ROSlean.CollisionMonitor.Timeout

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.FFI.Proved.running_program_answers_as_described :
    ROSlean.CollisionMonitor.FFI.Spec.running_program_answers_as_described :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_readBack_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_readBack_noClock_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_phase_cases_after_requests,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_is_cmOnCmd,
   @ROSlean.CollisionMonitor.FFI.cm_out_codes,
   @ROSlean.CollisionMonitor.FFI.monitor_after_requests⟩
