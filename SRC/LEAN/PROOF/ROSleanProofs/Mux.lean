import SPEC.ROSleanSpec
import PROOF.ROSlean

/-!
# Proofs of the Mux specs

Each spec `ROSleanSpec.Mux.<name>` is proved here by the theorem of the same name, which is
the original theorem `ROSlean.Mux.<name>` (in `PROOF/ROSlean/Mux/`), whose statement the
spec repeats word for word.
-/

namespace ROSleanProofs.Mux

theorem forward_iff : ROSleanSpec.Mux.forward_iff := @ROSlean.Mux.forward_iff

theorem forward_configured : ROSleanSpec.Mux.forward_configured := @ROSlean.Mux.forward_configured

theorem forward_priority : ROSleanSpec.Mux.forward_priority := @ROSlean.Mux.forward_priority

theorem forward_first_of_equal : ROSleanSpec.Mux.forward_first_of_equal := @ROSlean.Mux.forward_first_of_equal

theorem forward_of_highest_live : ROSleanSpec.Mux.forward_of_highest_live := @ROSlean.Mux.forward_of_highest_live

theorem forward_of_others_expired : ROSleanSpec.Mux.forward_of_others_expired := @ROSlean.Mux.forward_of_others_expired

theorem inputLive_iff_le : ROSleanSpec.Mux.inputLive_iff_le := @ROSlean.Mux.inputLive_iff_le

theorem step_lock_snd : ROSleanSpec.Mux.step_lock_snd := @ROSlean.Mux.step_lock_snd

theorem not_forward_of_top_lock : ROSleanSpec.Mux.not_forward_of_top_lock := @ROSlean.Mux.not_forward_of_top_lock

theorem forward_lock : ROSleanSpec.Mux.forward_lock := @ROSlean.Mux.forward_lock

theorem lockActive_of_silent : ROSleanSpec.Mux.lockActive_of_silent := @ROSlean.Mux.lockActive_of_silent

theorem not_forward_of_silent_lock : ROSleanSpec.Mux.not_forward_of_silent_lock := @ROSlean.Mux.not_forward_of_silent_lock

theorem run_forward_iff_history : ROSleanSpec.Mux.run_forward_iff_history := @ROSlean.Mux.run_forward_iff_history

theorem run_forward_iff : ROSleanSpec.Mux.run_forward_iff := @ROSlean.Mux.run_forward_iff

theorem run_not_forward_of_lock_true : ROSleanSpec.Mux.run_not_forward_of_lock_true := @ROSlean.Mux.run_not_forward_of_lock_true

theorem run_not_forward_of_silent_lock : ROSleanSpec.Mux.run_not_forward_of_silent_lock := @ROSlean.Mux.run_not_forward_of_silent_lock

theorem run_not_forward_of_higher_live : ROSleanSpec.Mux.run_not_forward_of_higher_live := @ROSlean.Mux.run_not_forward_of_higher_live

theorem run_not_forward_of_earlier_equal_live : ROSleanSpec.Mux.run_not_forward_of_earlier_equal_live := @ROSlean.Mux.run_not_forward_of_earlier_equal_live

theorem muxForward_after : ROSleanSpec.Mux.muxForward_after := @ROSlean.Mux.muxForward_after

theorem ofRaw_inputs : ROSleanSpec.Mux.ofRaw_inputs := @ROSlean.Mux.ofRaw_inputs

theorem builderAddInput_inputs : ROSleanSpec.Mux.builderAddInput_inputs := @ROSlean.Mux.builderAddInput_inputs

theorem ofRaw_priority_le : ROSleanSpec.Mux.ofRaw_priority_le := @ROSlean.Mux.ofRaw_priority_le

theorem handleOfRaw_priority_of_nonpos : ROSleanSpec.Mux.handleOfRaw_priority_of_nonpos := @ROSlean.Mux.handleOfRaw_priority_of_nonpos

theorem handleOfRaw_timeout_of_nonpos : ROSleanSpec.Mux.handleOfRaw_timeout_of_nonpos := @ROSlean.Mux.handleOfRaw_timeout_of_nonpos

end ROSleanProofs.Mux
