import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorApproachZones
import PROOF.ROSlean.CollisionMonitor.Monotone
import PROOF.ROSlean.CollisionMonitor.Shapes
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Approach
import PROOF.ROSlean.CollisionMonitor.Lifecycle

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorApproachZones` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.obstacle_inside_approach_zone_means_stop :
    ROSlean.CollisionMonitor.Spec.obstacle_inside_approach_zone_means_stop :=
  @ROSlean.CollisionMonitor.approach_static_stop

theorem ROSlean.CollisionMonitor.Proved.nonsense_estimate_means_stop :
    ROSlean.CollisionMonitor.Spec.nonsense_estimate_means_stop :=
  @ROSlean.CollisionMonitor.approach_bad_claim_stop

theorem ROSlean.CollisionMonitor.Proved.estimate_caps_the_speed :
    ROSlean.CollisionMonitor.Spec.estimate_caps_the_speed :=
  ⟨@ROSlean.CollisionMonitor.approach_claim_bound,
   @ROSlean.CollisionMonitor.lower_estimates_lower_factor⟩

theorem ROSlean.CollisionMonitor.Proved.without_approach_zones_estimates_are_irrelevant :
    ROSlean.CollisionMonitor.Spec.without_approach_zones_estimates_are_irrelevant :=
  @ROSlean.CollisionMonitor.step_claims_irrelevant

theorem ROSlean.CollisionMonitor.Proved.approach_zone_without_shape_never_acts :
    ROSlean.CollisionMonitor.Spec.approach_zone_without_shape_never_acts :=
  ⟨@ROSlean.CollisionMonitor.approach_decision_without_shape,
   @ROSlean.CollisionMonitor.approach_never_named_without_shape⟩
