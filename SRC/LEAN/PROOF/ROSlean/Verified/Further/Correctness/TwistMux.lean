import SPEC.FURTHER_SPECS.Correctness.TwistMux
import PROOF.ROSlean.Mux.Trace
import PROOF.ROSlean.Mux.Properties
import PROOF.ROSlean.Mux.FFI

/-!
Each further spec of `SPEC.FURTHER_SPECS.Correctness.TwistMux` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.Mux.Proved.settings_are_kept_as_given_within_limits :
    ROSlean.Mux.Spec.settings_are_kept_as_given_within_limits :=
  ⟨ROSlean.Mux.configOf_nil,
   @ROSlean.Mux.configOf_addInput,
   @ROSlean.Mux.configOf_addLock⟩
