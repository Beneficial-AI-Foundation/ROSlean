import SPEC.OtherSpecs.Supporting.CollisionMonitor.Margin
import PROOF.ROSlean.CollisionMonitor.Margin

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.CollisionMonitor.Margin` holds: it is exactly
the statement of the theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Margin.Proved.coordMm_eq_truncReal :
    ROSlean.CollisionMonitor.Margin.Spec.coordMm_eq_truncReal :=
  @ROSlean.CollisionMonitor.Margin.coordMm_eq_truncReal

theorem ROSlean.CollisionMonitor.Margin.Proved.coordMm_sub_lt :
    ROSlean.CollisionMonitor.Margin.Spec.coordMm_sub_lt :=
  @ROSlean.CollisionMonitor.Margin.coordMm_sub_lt

theorem ROSlean.CollisionMonitor.Margin.Proved.scanPointMm_sub_lt :
    ROSlean.CollisionMonitor.Margin.Spec.scanPointMm_sub_lt :=
  @ROSlean.CollisionMonitor.Margin.scanPointMm_sub_lt

theorem ROSlean.CollisionMonitor.Margin.Proved.vertexMagMm_eq :
    ROSlean.CollisionMonitor.Margin.Spec.vertexMagMm_eq :=
  @ROSlean.CollisionMonitor.Margin.vertexMagMm_eq

theorem ROSlean.CollisionMonitor.Margin.Proved.vertexCoordMm_finite_of_lt :
    ROSlean.CollisionMonitor.Margin.Spec.vertexCoordMm_finite_of_lt :=
  @ROSlean.CollisionMonitor.Margin.vertexCoordMm_finite_of_lt

theorem ROSlean.CollisionMonitor.Margin.Proved.vertexCoordMm_sub_le :
    ROSlean.CollisionMonitor.Margin.Spec.vertexCoordMm_sub_le :=
  @ROSlean.CollisionMonitor.Margin.vertexCoordMm_sub_le

theorem ROSlean.CollisionMonitor.Margin.Proved.vertexPointMm_sub_le :
    ROSlean.CollisionMonitor.Margin.Spec.vertexPointMm_sub_le :=
  @ROSlean.CollisionMonitor.Margin.vertexPointMm_sub_le

theorem ROSlean.CollisionMonitor.Margin.Proved.contains_of_close :
    ROSlean.CollisionMonitor.Margin.Spec.contains_of_close :=
  @ROSlean.CollisionMonitor.Margin.contains_of_close

theorem ROSlean.CollisionMonitor.Margin.Proved.one_lt_or_zero_iff :
    ROSlean.CollisionMonitor.Margin.Spec.one_lt_or_zero_iff :=
  @ROSlean.CollisionMonitor.Margin.one_lt_or_zero_iff
