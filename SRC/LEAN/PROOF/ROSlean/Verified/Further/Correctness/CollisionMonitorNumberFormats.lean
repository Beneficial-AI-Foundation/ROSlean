import SPEC.FURTHER_SPECS.Correctness.CollisionMonitorNumberFormats
import PROOF.ROSlean.CollisionMonitor.Bits
import PROOF.ROSlean.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.FFI

/-!
Each further spec of `SPEC.FURTHER_SPECS.Correctness.CollisionMonitorNumberFormats` holds. The
proofs are the theorems of the proof library; a merged spec is the conjunction of several of them.
-/

set_option linter.style.longLine false -- one theorem name below is longer than a line

theorem ROSlean.CollisionMonitor.Proved.zero_means_plus_or_minus_zero :
    ROSlean.CollisionMonitor.Spec.zero_means_plus_or_minus_zero :=
  ⟨@ROSlean.CollisionMonitor.isZero_iff_of_lt,
   @ROSlean.CollisionMonitor.isZero_iff_magVal,
   @ROSlean.CollisionMonitor.planarZero_iff⟩

theorem ROSlean.CollisionMonitor.Proved.below_one_means_from_zero_up_to_one :
    ROSlean.CollisionMonitor.Spec.below_one_means_from_zero_up_to_one :=
  @ROSlean.CollisionMonitor.lt_one_iff

theorem ROSlean.CollisionMonitor.Convert.Proved.ordinary_number_means_neither_infinite_nor_not_a_number :
    ROSlean.CollisionMonitor.Convert.Spec.ordinary_number_means_neither_infinite_nor_not_a_number :=
  ⟨@ROSlean.CollisionMonitor.finite_iff,
   @ROSlean.CollisionMonitor.Convert.mant_shift_eq_magVal⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.one_is_read_as_1000_mm_and_1000000000_ns :
    ROSlean.CollisionMonitor.FFI.Spec.one_is_read_as_1000_mm_and_1000000000_ns :=
  @ROSlean.CollisionMonitor.FFI.one_is_read_at_scale
