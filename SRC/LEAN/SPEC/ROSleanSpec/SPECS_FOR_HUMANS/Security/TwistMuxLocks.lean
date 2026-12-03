import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: locks and the emergency stop

Locks (for example an emergency-stop switch) block every source with a lower priority while
they are *active*: their last message said "locked", or they have a timeout and their sender has
been silent for longer than it. These specs say that a lock cannot be bypassed, and that a
silent lock fails safe.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--PRIMARY SPEC
If a lock whose priority is higher than that of every source was last set to "locked", nothing at
all is passed on to the robot.
-/
def not_forward_of_top_lock : Prop :=
  ∀ (cfg : Config) (st : State) (j : Nat) (hj : Handle)
      (hgj : cfg.locks[j]? = some hj) (hval : st.lockValue j = true)
      (htop : ∀ (k : Nat) (hk : Handle), cfg.inputs[k]? = some hk → hk.priority < hj.priority)
      (e : Event),
    (step cfg st e).2 = false

end ROSleanSpec.Mux
