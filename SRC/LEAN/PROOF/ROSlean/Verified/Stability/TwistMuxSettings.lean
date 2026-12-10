import SPEC.SPECS_FOR_HUMANS.Stability.TwistMuxSettings
import PROOF.ROSlean.Mux.FFI

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Stability.TwistMuxSettings` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.Mux.Proved.unreasonable_settings_made_harmless :
    ROSlean.Mux.Spec.unreasonable_settings_made_harmless :=
  ⟨@ROSlean.Mux.not_forward_of_priority_nonpos,
   @ROSlean.Mux.not_forward_of_stronger_unlimited,
   @ROSlean.Mux.forward_eq_of_unlimited_lock_off,
   @ROSlean.Mux.forward_eq_without_locks_of_top_priority,
   @ROSlean.Mux.not_forward_of_earlier_top_unlimited⟩
