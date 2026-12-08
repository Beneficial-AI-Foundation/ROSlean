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

theorem ROSlean.Mux.Proved.forwarding_rule_at_every_moment :
    ROSlean.Mux.Spec.forwarding_rule_at_every_moment :=
  @ROSlean.Mux.run_forward_iff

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

theorem ROSlean.Mux.Proved.stale_source_never_blocks :
    ROSlean.Mux.Spec.stale_source_never_blocks :=
  @ROSlean.Mux.forward_of_others_expired

theorem ROSlean.Mux.Proved.time_limit_includes_its_last_instant :
    ROSlean.Mux.Spec.time_limit_includes_its_last_instant :=
  @ROSlean.Mux.inputLive_iff_le

theorem ROSlean.Mux.Proved.forwarding_rule_for_one_command :
    ROSlean.Mux.Spec.forwarding_rule_for_one_command :=
  @ROSlean.Mux.forward_iff

theorem ROSlean.Mux.Proved.passed_on_command_respects_priorities_and_locks :
    ROSlean.Mux.Spec.passed_on_command_respects_priorities_and_locks :=
  ⟨@ROSlean.Mux.forward_configured,
   @ROSlean.Mux.forward_priority,
   @ROSlean.Mux.forward_first_of_equal,
   @ROSlean.Mux.forward_lock,
   @ROSlean.Mux.step_lock_snd⟩

theorem ROSlean.Mux.Proved.strongest_fresh_source_gets_through :
    ROSlean.Mux.Spec.strongest_fresh_source_gets_through :=
  @ROSlean.Mux.forward_of_highest_live

theorem ROSlean.Mux.Proved.silent_lock_blocks_in_any_situation :
    ROSlean.Mux.Spec.silent_lock_blocks_in_any_situation :=
  ⟨@ROSlean.Mux.lockActive_of_silent,
   @ROSlean.Mux.not_forward_of_silent_lock⟩

theorem ROSlean.Mux.Proved.running_program_follows_the_rule :
    ROSlean.Mux.Spec.running_program_follows_the_rule :=
  @ROSlean.Mux.muxForward_after

theorem ROSlean.Mux.Proved.settings_keep_their_order :
    ROSlean.Mux.Spec.settings_keep_their_order :=
  ⟨@ROSlean.Mux.ofRaw_inputs,
   @ROSlean.Mux.builderAddInput_inputs,
   @ROSlean.Mux.builderAddLock_locks⟩
