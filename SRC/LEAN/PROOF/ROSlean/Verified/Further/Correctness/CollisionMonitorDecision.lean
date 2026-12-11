import SPEC.FURTHER_SPECS.Correctness.CollisionMonitorDecision
import PROOF.ROSlean.CollisionMonitor.Monotone
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Basic
import PROOF.ROSlean.CollisionMonitor.Lifecycle

/-!
Each further spec of `SPEC.FURTHER_SPECS.Correctness.CollisionMonitorDecision` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.more_obstacle_points_never_lift_a_stop :
    ROSlean.CollisionMonitor.Spec.more_obstacle_points_never_lift_a_stop :=
  ⟨@ROSlean.CollisionMonitor.more_points_keep_a_stop,
   @ROSlean.CollisionMonitor.more_points_keep_a_factor,
   @ROSlean.CollisionMonitor.zonesAction_perm,
   @ROSlean.CollisionMonitor.more_readings_more_points⟩

theorem ROSlean.CollisionMonitor.Proved.what_the_zones_decide :
    ROSlean.CollisionMonitor.Spec.what_the_zones_decide :=
  ⟨@ROSlean.CollisionMonitor.zones_decide_stop_iff,
   @ROSlean.CollisionMonitor.zones_decide_slowdown_iff,
   @ROSlean.CollisionMonitor.zones_decide_approach_iff,
   @ROSlean.CollisionMonitor.zones_decide_pass_iff,
   @ROSlean.CollisionMonitor.zones_never_decide_stopSource,
   @ROSlean.CollisionMonitor.has_shape_and_is_approach⟩
