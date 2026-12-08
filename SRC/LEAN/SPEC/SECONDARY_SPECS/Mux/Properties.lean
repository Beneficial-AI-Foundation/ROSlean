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

The last three (`forwarding_rule_for_one_command`,
`passed_on_command_respects_priorities_and_locks`,
`silent_lock_blocks_in_any_situation`) were specs for humans until 2026-12-08.
They keep their names; each is proved by the theorems of `ROSlean.Mux.Properties`
named in its proof.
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

/-- SECONDARY SPEC. A command arriving from a source at any moment, in any
situation, is passed on exactly when: the source is configured with a priority
above zero; no engaged lock has a priority above the source's; and every other
fresh source has a lower priority, or the same priority and a later place in
the list. Engaged and fresh are judged by what was last heard before this
command. -/
def forwarding_rule_for_one_command : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat),
    (step cfg st (.input i t)).2 = true ↔
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
      (∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
        hj.priority ≤ hi.priority) ∧
      (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i → inputLive cfg st t k = true →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

/-- SECONDARY SPEC. Whenever a command is passed on, all of the following are
true at that moment: it came from a configured source with a priority above
zero; no fresh source has a higher priority; no fresh source with the same
priority stands earlier in the list; and no engaged lock has a higher
priority. A lock message is never itself passed on. -/
def passed_on_command_respects_priorities_and_locks : Prop :=
  (∀ (cfg : Config) (st : State) (i t : Nat) (hfwd : (step cfg st (.input i t)).2 = true),
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority) ∧
  (∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (k : Nat)
      (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk)
      (hlive : inputLive cfg st t k = true),
    hk.priority ≤ hi.priority) ∧
  (∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (k : Nat)
      (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk)
      (hlive : inputLive cfg st t k = true)
      (heq : hk.priority = hi.priority),
    i ≤ k) ∧
  (∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hact : lockActive cfg st t j = true),
    hj.priority ≤ hi.priority) ∧
  (∀ (cfg : Config) (st : State) (j : Nat) (v : Bool) (t : Nat),
    (step cfg st (.lock j v t)).2 = false)

/-- SECONDARY SPEC. A lock with a time limit that has been silent for longer
than that limit counts as engaged, whatever it last said, and so no command
from a source with a lower priority is passed on. -/
def silent_lock_blocks_in_any_situation : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hto : 0 < hj.timeout)
      (hsilent : st.lockStamp j + hj.timeout < now),
    lockActive cfg st now j = true) ∧
  (∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hto : 0 < hj.timeout)
      (hsilent : st.lockStamp j + hj.timeout < t)
      (hlow : hi.priority < hj.priority),
    (step cfg st (.input i t)).2 = false)

end ROSlean.Mux.Spec
