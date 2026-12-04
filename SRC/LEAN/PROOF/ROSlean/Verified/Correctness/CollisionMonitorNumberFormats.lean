import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorNumberFormats
import PROOF.ROSlean.CollisionMonitor.Bits
import PROOF.ROSlean.CollisionMonitor.Convert

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorNumberFormats` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.comparisons_follow_the_standard :
    ROSlean.CollisionMonitor.Spec.comparisons_follow_the_standard :=
  ⟨@ROSlean.CollisionMonitor.le_of_isNaN_left,
   @ROSlean.CollisionMonitor.le_of_isNaN_right,
   @ROSlean.CollisionMonitor.le_iff_of_le_inf⟩

theorem ROSlean.CollisionMonitor.Proved.zero_means_plus_or_minus_zero :
    ROSlean.CollisionMonitor.Spec.zero_means_plus_or_minus_zero :=
  ⟨@ROSlean.CollisionMonitor.isZero_iff_of_lt,
   @ROSlean.CollisionMonitor.isZero_iff_magVal,
   @ROSlean.CollisionMonitor.planarZero_iff⟩

theorem ROSlean.CollisionMonitor.Convert.Proved.ordinary_number_means_neither_infinite_nor_not_a_number :
    ROSlean.CollisionMonitor.Convert.Spec.ordinary_number_means_neither_infinite_nor_not_a_number :=
  ⟨@ROSlean.CollisionMonitor.finite_iff,
   @ROSlean.CollisionMonitor.Convert.mant_shift_eq_magVal⟩
