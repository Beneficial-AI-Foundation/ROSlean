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

theorem ROSlean.CollisionMonitor.Proved.movement_is_never_held_back :
    ROSlean.CollisionMonitor.Spec.movement_is_never_held_back :=
  ⟨@ROSlean.CollisionMonitor.velocity_of_not_yieldsZero,
   @ROSlean.CollisionMonitor.run_withheld_after_published⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.no_clock_means_stop :
    ROSlean.CollisionMonitor.FFI.Spec.no_clock_means_stop :=
  ⟨@ROSlean.CollisionMonitor.FFI.noClock_answer,
   @ROSlean.CollisionMonitor.noClock_processed_iff,
   @ROSlean.CollisionMonitor.FFI.cm_noClock_kind_after_requests⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.after_the_clock_returns :
    ROSlean.CollisionMonitor.FFI.Spec.after_the_clock_returns :=
  ⟨@ROSlean.CollisionMonitor.FFI.noClock_handled,
   @ROSlean.CollisionMonitor.FFI.noClock_not_handled,
   @ROSlean.CollisionMonitor.velocity_after_noClock,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdNoClock_keeps⟩

theorem ROSlean.CollisionMonitor.Proved.clockless_commands_do_not_escape_the_other_guarantees :
    ROSlean.CollisionMonitor.Spec.clockless_commands_do_not_escape_the_other_guarantees :=
  ⟨@ROSlean.CollisionMonitor.mixed_next_velocity,
   @ROSlean.CollisionMonitor.noClock_unreachable⟩
