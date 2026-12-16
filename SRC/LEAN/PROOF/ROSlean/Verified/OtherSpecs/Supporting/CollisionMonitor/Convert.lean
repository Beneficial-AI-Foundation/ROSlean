import SPEC.OtherSpecs.Supporting.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.Convert

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.CollisionMonitor.Convert` holds: it is exactly
the statement of the theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Convert.Proved.coordMm_natAbs_le :
    ROSlean.CollisionMonitor.Convert.Spec.coordMm_natAbs_le :=
  @ROSlean.CollisionMonitor.Convert.coordMm_natAbs_le

theorem ROSlean.CollisionMonitor.Convert.Proved.coordMm_abs_le :
    ROSlean.CollisionMonitor.Convert.Spec.coordMm_abs_le :=
  @ROSlean.CollisionMonitor.Convert.coordMm_abs_le

theorem ROSlean.CollisionMonitor.Convert.Proved.radiusMm_ge :
    ROSlean.CollisionMonitor.Convert.Spec.radiusMm_ge :=
  @ROSlean.CollisionMonitor.Convert.radiusMm_ge

theorem ROSlean.CollisionMonitor.Convert.Proved.vertexMm_isSome_iff :
    ROSlean.CollisionMonitor.Convert.Spec.vertexMm_isSome_iff :=
  @ROSlean.CollisionMonitor.Convert.vertexMm_isSome_iff

theorem ROSlean.CollisionMonitor.Convert.Proved.timeoutNs_of_not_finite :
    ROSlean.CollisionMonitor.Convert.Spec.timeoutNs_of_not_finite :=
  @ROSlean.CollisionMonitor.Convert.timeoutNs_of_not_finite

theorem ROSlean.CollisionMonitor.Convert.Proved.timeoutNs_of_neg :
    ROSlean.CollisionMonitor.Convert.Spec.timeoutNs_of_neg :=
  @ROSlean.CollisionMonitor.Convert.timeoutNs_of_neg

theorem ROSlean.CollisionMonitor.Convert.Proved.timeoutNs_of_huge :
    ROSlean.CollisionMonitor.Convert.Spec.timeoutNs_of_huge :=
  @ROSlean.CollisionMonitor.Convert.timeoutNs_of_huge
