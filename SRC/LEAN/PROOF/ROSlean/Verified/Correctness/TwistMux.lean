import SPEC.SPECS_FOR_HUMANS.Correctness.TwistMux
import PROOF.ROSlean.Mux.Trace
import PROOF.ROSlean.Mux.Properties
import PROOF.ROSlean.Mux.FFI

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.TwistMux` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.Mux.Proved.forwarding_rule :
    ROSlean.Mux.Spec.forwarding_rule :=
  @ROSlean.Mux.run_forward_iff_history

theorem ROSlean.Mux.Proved.lock_blocks_weaker_sources :
    ROSlean.Mux.Spec.lock_blocks_weaker_sources :=
  ⟨@ROSlean.Mux.run_not_forward_of_lock_true,
   @ROSlean.Mux.run_not_forward_of_silent_lock⟩

theorem ROSlean.Mux.Proved.emergency_lock_blocks_everything :
    ROSlean.Mux.Spec.emergency_lock_blocks_everything :=
  @ROSlean.Mux.not_forward_of_top_lock

theorem ROSlean.Mux.Proved.stronger_fresh_source_wins :
    ROSlean.Mux.Spec.stronger_fresh_source_wins :=
  ⟨@ROSlean.Mux.run_not_forward_of_higher_live,
   @ROSlean.Mux.run_not_forward_of_earlier_equal_live⟩

theorem ROSlean.Mux.Proved.running_program_follows_the_rule :
    ROSlean.Mux.Spec.running_program_follows_the_rule :=
  @ROSlean.Mux.muxForward_after_setup

theorem ROSlean.Mux.Proved.settings_are_kept_as_given_within_limits :
    ROSlean.Mux.Spec.settings_are_kept_as_given_within_limits :=
  ⟨ROSlean.Mux.muxNew_builderAfter_nil,
   @ROSlean.Mux.muxNew_builderAfter_addInput,
   @ROSlean.Mux.muxNew_builderAfter_addLock,
   @ROSlean.Mux.muxNew_builderAfter_cfg⟩
