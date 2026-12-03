import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: which command is passed on (secondary specs)

The velocity multiplexer (`twist_mux`) receives driving commands from several sources, for
example a joystick and an autonomous planner, and passes on to the robot only the command of the
source that currently has the right of way. Each source has a priority and an optional timeout;
a source is *live* while its last command is not older than its timeout. These specs say, for
one incoming message, exactly when it is passed on. Statements about `ROSleanCore.Mux.step`.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--SECONDARY SPEC
A driving command from a source is passed on to the robot exactly when three things hold at the
moment it arrives: the source is configured and its priority is above zero; no active lock has a
higher priority than the source; and every other source that is still live has a lower priority,
or the same priority but comes later in the list of sources.
-/
def forward_iff : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat),
    (step cfg st (.input i t)).2 = true ↔
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
      (∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
        hj.priority ≤ hi.priority) ∧
      (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i → inputLive cfg st t k = true →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

/--SECONDARY SPEC
A command is passed on only if it comes from a configured source whose priority is above zero.
-/
def forward_configured : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true),
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority

/--SECONDARY SPEC
If a command from a source is passed on, no live source has a higher priority than that source.
-/
def forward_priority : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (k : Nat) (hk : Handle) (hgk : cfg.inputs[k]? = some hk)
      (hlive : inputLive cfg st t k = true),
    hk.priority ≤ hi.priority

/--SECONDARY SPEC
If a command from a source is passed on, no live source with the same priority comes earlier in
the list of sources.
-/
def forward_first_of_equal : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hfwd : (step cfg st (.input i t)).2 = true)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (k : Nat) (hk : Handle) (hgk : cfg.inputs[k]? = some hk)
      (hlive : inputLive cfg st t k = true) (heq : hk.priority = hi.priority),
    i ≤ k

/--SECONDARY SPEC
A command is always passed on when its source has a priority above zero, no active lock has a
higher priority, and every other live source has a lower priority, or the same priority but comes
later in the list.
-/
def forward_of_highest_live : Prop :=
  ∀ (cfg : Config) (st : State) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi) (hpos : 0 < hi.priority)
      (hlocks : ∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
        hj.priority ≤ hi.priority)
      (hothers : ∀ k hk, cfg.inputs[k]? = some hk → k ≠ i → inputLive cfg st t k = true →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k)),
    (step cfg st (.input i t)).2 = true

/--SECONDARY SPEC
A message from a lock (for example an emergency-stop switch) is never passed on to the robot as a
driving command.
-/
def step_lock_snd : Prop :=
  ∀ (cfg : Config) (st : State) (j : Nat) (v : Bool) (t : Nat),
    (step cfg st (.lock j v t)).2 = false

end ROSleanSpec.Mux
