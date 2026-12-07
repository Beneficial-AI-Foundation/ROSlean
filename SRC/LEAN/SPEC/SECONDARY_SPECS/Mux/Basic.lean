import SPEC.DEFS.Mux.Trace

set_option linter.unusedVariables false

/-!
# Secondary specs: `Mux.Basic`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in `ROSlean.Mux.Basic`
under the same name, and the proof is tied to this statement in
`ROSlean.Verified.Secondary.Mux.Basic`.
-/

namespace ROSlean.Mux.Spec

open ROSleanCore.Mux

/-- SECONDARY SPEC. `setPad` and `getD` behave as a total map: reading back
the written index gives the written value, and every other index is unchanged. -/
def getD_setPad : Prop :=
  ∀ {α : Type} (l : List α) (i k : Nat) (v d : α),
    (setPad l i v d).getD k d = if k = i then v else l.getD k d

/-- SECONDARY SPEC. The lock priority is at most `p` iff every locked lock has
priority at most `p`. -/
def lockPriority_le_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (p : Nat),
    lockPriority cfg st now ≤ p ↔
    ∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st now j = true → hj.priority ≤ p

/-- SECONDARY SPEC. **Selection.** Input `i` is selected iff it is configured
with a positive priority, is live, is not outranked by the lock priority, and
every other live input either has strictly lower priority or has the same
priority and comes later in the list (R9, R10). -/
def select_eq_some_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (i : Nat),
    select cfg st now = some i ↔
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧ inputLive cfg st now i = true ∧
      lockPriority cfg st now ≤ hi.priority ∧
      ∀ k hk, cfg.inputs[k]? = some hk → k ≠ i → inputLive cfg st now k = true →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k)

end ROSlean.Mux.Spec
