import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: locks and the emergency stop (secondary specs)

Locks (for example an emergency-stop switch) block every source with a lower priority while
they are *active*: their last message said "locked", or they have a timeout and their sender has
been silent for longer than it. These specs say that a lock cannot be bypassed, and that a
silent lock fails safe.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--SECONDARY SPEC
If a command from a source is passed on, no active lock has a higher priority than that source.
-/
def forward_lock : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (j : Nat) (hj : Handle) (hgj : cfg.locks[j]? = some hj)
      (hact : lockActive cfg st t j = true),
    hj.priority ≤ hi.priority

/--SECONDARY SPEC
A lock that has a timeout and whose sender has been silent for longer than that timeout counts as
locked, whatever it last said.
-/
def lockActive_of_silent : Prop :=
  ∀ (cfg : Config) (st : State) (now j : Nat) (hj : Handle)
      (hgj : cfg.locks[j]? = some hj) (hto : 0 < hj.timeout)
      (hsilent : st.lockStamp j + hj.timeout < now),
    lockActive cfg st now j = true

/--SECONDARY SPEC
If a lock that has a timeout has been silent for longer than that timeout, no command from a
source with a lower priority than the lock is passed on.
-/
def not_forward_of_silent_lock : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (j : Nat) (hj : Handle) (hgj : cfg.locks[j]? = some hj) (hto : 0 < hj.timeout)
      (hsilent : st.lockStamp j + hj.timeout < t) (hlow : hi.priority < hj.priority),
    (step cfg st (.input i t)).2 = false

end ROSleanSpec.Mux
