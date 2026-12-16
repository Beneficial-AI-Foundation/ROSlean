import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision
import PROOF.ROSlean.CollisionMonitor.Monotone
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Basic
import PROOF.ROSlean.CollisionMonitor.Lifecycle

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision` holds. The proofs
are the theorems of the proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.answer_rule :
    ROSlean.CollisionMonitor.Spec.answer_rule :=
  ⟨@ROSlean.CollisionMonitor.velocity_eq_pass_iff,
   @ROSlean.CollisionMonitor.velocity_eq_slowdown_iff,
   @ROSlean.CollisionMonitor.velocity_eq_approach_iff,
   @ROSlean.CollisionMonitor.velocity_eq_stopZone_iff,
   @ROSlean.CollisionMonitor.velocity_eq_stopSource_iff⟩

theorem ROSlean.CollisionMonitor.Proved.zone_is_triggered_exactly_when :
    ROSlean.CollisionMonitor.Spec.zone_is_triggered_exactly_when :=
  @ROSlean.CollisionMonitor.triggered_iff_shape

theorem ROSlean.CollisionMonitor.Proved.stop_for_one_command :
    ROSlean.CollisionMonitor.Spec.stop_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.stop,
   @ROSlean.CollisionMonitor.velocity_of_isStop⟩

theorem ROSlean.CollisionMonitor.Proved.never_speeds_up_for_one_event :
    ROSlean.CollisionMonitor.Spec.never_speeds_up_for_one_event :=
  @ROSlean.CollisionMonitor.no_amplification

theorem ROSlean.CollisionMonitor.Proved.slowdown_is_strong_enough_for_one_command :
    ROSlean.CollisionMonitor.Spec.slowdown_is_strong_enough_for_one_command :=
  @ROSlean.CollisionMonitor.slowdown_bound

theorem ROSlean.CollisionMonitor.Proved.clear_surroundings_for_one_command :
    ROSlean.CollisionMonitor.Spec.clear_surroundings_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.pass_through,
   @ROSlean.CollisionMonitor.pass_through_of_nonzero⟩
