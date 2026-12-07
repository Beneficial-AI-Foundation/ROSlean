import SPEC.DEFS.Mux.Trace

set_option linter.unusedVariables false

/-!
# Secondary specs: `Mux.Properties`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in `ROSlean.Mux.Properties`
under the same name, and the proof is tied to this statement in
`ROSlean.Verified.Secondary.Mux.Properties`.
-/

namespace ROSlean.Mux.Spec

open ROSleanCore.Mux

/-- SECONDARY SPEC. R6: a lock is locked iff it is configured and has expired
or its last value is `true`. -/
def lockActive_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now j : Nat),
    lockActive cfg st now j = true ↔
    ∃ hj, cfg.locks[j]? = some hj ∧
      ((0 < hj.timeout ∧ st.lockStamp j + hj.timeout < now) ∨ st.lockValue j = true)

/-- SECONDARY SPEC. R4: an input is live iff it is configured and has not
expired. -/
def inputLive_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now k : Nat),
    inputLive cfg st now k = true ↔
    ∃ hk, cfg.inputs[k]? = some hk ∧ ¬ (0 < hk.timeout ∧ st.inputStamp k + hk.timeout < now)

end ROSlean.Mux.Spec
