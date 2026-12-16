import SPEC.OtherSpecs.Supporting.CollisionMonitor.Approach
import PROOF.ROSlean.CollisionMonitor.Approach

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.CollisionMonitor.Approach` holds: it is exactly
the statement of the theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.liveConfig_of_no_approach :
    ROSlean.CollisionMonitor.Spec.liveConfig_of_no_approach :=
  @ROSlean.CollisionMonitor.liveConfig_of_no_approach

theorem ROSlean.CollisionMonitor.Proved.evaluate_of_no_approach :
    ROSlean.CollisionMonitor.Spec.evaluate_of_no_approach :=
  @ROSlean.CollisionMonitor.evaluate_of_no_approach
