import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRepeatedStops
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.NoClock
import PROOF.ROSlean.CollisionMonitor.Requests

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRepeatedStops` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.zero_speed_is_repeated_for_the_stop_repeat_time :
    ROSlean.CollisionMonitor.Spec.zero_speed_is_repeated_for_the_stop_repeat_time :=
  ⟨@ROSlean.CollisionMonitor.zero_period,
   @ROSlean.CollisionMonitor.velocity_of_within_stopPubTimeout,
   @ROSlean.CollisionMonitor.first_zero_is_sent⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.no_clock_means_stop :
    ROSlean.CollisionMonitor.FFI.Spec.no_clock_means_stop :=
  ⟨@ROSlean.CollisionMonitor.FFI.noClock_answer,
   @ROSlean.CollisionMonitor.noClock_processed_iff,
   @ROSlean.CollisionMonitor.FFI.cm_noClock_kind_after_requests⟩
