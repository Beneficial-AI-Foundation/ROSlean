import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: which command is passed on

The velocity multiplexer (`twist_mux`) receives driving commands from several sources, for
example a joystick and an autonomous planner, and passes on to the robot only the command of the
source that currently has the right of way. Each source has a priority and an optional timeout;
a source is *live* while its last command is not older than its timeout. These specs say, for
one incoming message, exactly when it is passed on. Statements about `ROSleanCore.Mux.step`.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--PRIMARY SPEC
A source that has gone quiet for longer than its timeout never blocks another source: a command is
passed on when its source has a priority above zero, no active lock has a higher priority, and
every other source either ranks below it (lower priority, or the same priority and later in the
list) or has a timeout and has been quiet for longer than it.
-/
def forward_of_others_expired : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi) (hpos : 0 < hi.priority)
      (hlocks : ∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
        hj.priority ≤ hi.priority)
      (hothers : ∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k) ∨
          (0 < hk.timeout ∧ st.inputStamp k + hk.timeout < t)),
    (step cfg st (.input i t)).2 = true

/--PRIMARY SPEC
A source with a timeout counts as live up to and including the moment its last command is exactly
as old as the timeout, and no longer after that.
-/
def inputLive_iff_le : Prop :=
  ∀ (cfg : Config) (st : State) (now k : Nat) (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk) (hto : 0 < hk.timeout),
    inputLive cfg st now k = true ↔ now ≤ st.inputStamp k + hk.timeout

end ROSleanSpec.Mux
