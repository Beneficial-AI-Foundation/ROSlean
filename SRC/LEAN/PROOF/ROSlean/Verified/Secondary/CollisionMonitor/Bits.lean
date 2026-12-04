import SPEC.SECONDARY_SPECS.CollisionMonitor.Bits
import PROOF.ROSlean.CollisionMonitor.Bits

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.Bits` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.magVal_strictMono :
    ROSlean.CollisionMonitor.Spec.magVal_strictMono :=
  @ROSlean.CollisionMonitor.magVal_strictMono

theorem ROSlean.CollisionMonitor.Proved.le_iff_of_nonneg :
    ROSlean.CollisionMonitor.Spec.le_iff_of_nonneg :=
  @ROSlean.CollisionMonitor.le_iff_of_nonneg

theorem ROSlean.CollisionMonitor.Proved.le_iff_value :
    ROSlean.CollisionMonitor.Spec.le_iff_value :=
  @ROSlean.CollisionMonitor.le_iff_value

theorem ROSlean.CollisionMonitor.Proved.isFinite_iff :
    ROSlean.CollisionMonitor.Spec.isFinite_iff :=
  @ROSlean.CollisionMonitor.isFinite_iff

theorem ROSlean.CollisionMonitor.Proved.magVal_one :
    ROSlean.CollisionMonitor.Spec.magVal_one :=
  @ROSlean.CollisionMonitor.magVal_one

theorem ROSlean.CollisionMonitor.Proved.lt_one_iff :
    ROSlean.CollisionMonitor.Spec.lt_one_iff :=
  @ROSlean.CollisionMonitor.lt_one_iff
