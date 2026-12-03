import SECONDARY_SPECS.CollisionMonitor.Approach
import ROSlean.CollisionMonitor.Approach

/-!
Each secondary spec of `SECONDARY_SPECS.CollisionMonitor.Approach` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.liveConfig_of_no_approach :
    ROSlean.CollisionMonitor.Spec.liveConfig_of_no_approach :=
  @ROSlean.CollisionMonitor.liveConfig_of_no_approach

theorem ROSlean.CollisionMonitor.Proved.evaluate_of_no_approach :
    ROSlean.CollisionMonitor.Spec.evaluate_of_no_approach :=
  @ROSlean.CollisionMonitor.evaluate_of_no_approach
