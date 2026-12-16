import SPEC.OtherSpecs.Supporting.Mux.Properties
import PROOF.ROSlean.Mux.Properties

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.Mux.Properties` holds: it is exactly the
statement of the theorem of the same name in the proof library.
-/

theorem ROSlean.Mux.Proved.lockActive_iff :
    ROSlean.Mux.Spec.lockActive_iff :=
  @ROSlean.Mux.lockActive_iff

theorem ROSlean.Mux.Proved.inputLive_iff :
    ROSlean.Mux.Spec.inputLive_iff :=
  @ROSlean.Mux.inputLive_iff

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

theorem ROSlean.Mux.Proved.silent_lock_blocks_in_any_situation :
    ROSlean.Mux.Spec.silent_lock_blocks_in_any_situation :=
  ⟨@ROSlean.Mux.lockActive_of_silent,
   @ROSlean.Mux.not_forward_of_silent_lock⟩
