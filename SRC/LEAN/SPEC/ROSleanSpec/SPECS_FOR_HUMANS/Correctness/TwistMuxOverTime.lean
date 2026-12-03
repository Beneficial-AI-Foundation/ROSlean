import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: over any sequence of messages

The node runs for a long time. These specs lift the one-message rules to whole runs, and state
the decision in terms of the message history alone, without the model's internal state. Nothing
is assumed about the clock: it may jump back.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--PRIMARY SPEC
After any sequence of messages since start-up, whether a new command is passed on depends only on
when each source and lock last sent a message and what each lock last said (a source or lock that
never sent anything counts as having last sent at time 0, and a lock as having said "unlocked").
The command is passed on exactly when its source has a priority above zero, no higher-priority
lock last said "locked" or has a timeout and has been silent for longer than it, and every other
source that has no timeout or last sent within its timeout has a lower priority, or the same
priority but comes later in the list.
-/
def run_forward_iff_history : Prop :=
  ∀ (cfg : Config) (es : List Event) (i t : Nat),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = true ↔
    ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
      (∀ j hj, cfg.locks[j]? = some hj →
        ((0 < hj.timeout ∧ lastLockStamp j es 0 + hj.timeout < t) ∨
          lastLockValue j es false = true) →
        hj.priority ≤ hi.priority) ∧
      (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
        (hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout) →
        hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

/--PRIMARY SPEC
In any sequence of messages, starting from any state, each message is passed on exactly when it is
a command that meets the three conditions of the basic rule (positive priority, no higher active
lock, no higher or earlier equal live source), judged after all the messages before it.
-/
def run_forward_iff : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event) (n : Nat),
    (run cfg st es).2[n]? = some true ↔
    ∃ i t, es[n]? = some (.input i t) ∧
      ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
        (∀ j hj, cfg.locks[j]? = some hj →
          lockActive cfg (run cfg st (es.take n)).1 t j = true → hj.priority ≤ hi.priority) ∧
        (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
          inputLive cfg (run cfg st (es.take n)).1 t k = true →
          hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

/--PRIMARY SPEC
After any sequence of messages since start-up, if the last message from a lock said "locked", no
command from a source with a lower priority than the lock is passed on, however long ago that
message was.
-/
def run_not_forward_of_lock_true : Prop :=
  ∀ (cfg : Config) (es : List Event) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (j : Nat) (hj : Handle) (hgj : cfg.locks[j]? = some hj)
      (hval : lastLockValue j es false = true) (hlow : hi.priority < hj.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false

/--PRIMARY SPEC
After any sequence of messages since start-up, if a lock that has a timeout last sent a message
(or, if it never sent one, time 0) longer ago than its timeout, no command from a source with a
lower priority than the lock is passed on.
-/
def run_not_forward_of_silent_lock : Prop :=
  ∀ (cfg : Config) (es : List Event) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (j : Nat) (hj : Handle) (hgj : cfg.locks[j]? = some hj) (hto : 0 < hj.timeout)
      (hsilent : lastLockStamp j es 0 + hj.timeout < t) (hlow : hi.priority < hj.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false

/--PRIMARY SPEC
After any sequence of messages since start-up, a command is not passed on while a source with a
higher priority is still live: that source has no timeout, or its last command (time 0 if it never
sent one) is at most its timeout old.
-/
def run_not_forward_of_higher_live : Prop :=
  ∀ (cfg : Config) (es : List Event) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (k : Nat) (hk : Handle) (hgk : cfg.inputs[k]? = some hk)
      (hfresh : hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout)
      (hhigh : hi.priority < hk.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false

/--PRIMARY SPEC
After any sequence of messages since start-up, a command is not passed on while a source with the
same priority that comes earlier in the list is still live: that source has no timeout, or its
last command (time 0 if it never sent one) is at most its timeout old.
-/
def run_not_forward_of_earlier_equal_live : Prop :=
  ∀ (cfg : Config) (es : List Event) (i t : Nat)
      (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (k : Nat) (hk : Handle) (hgk : cfg.inputs[k]? = some hk) (hlt : k < i)
      (hfresh : hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout)
      (heq : hk.priority = hi.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false

end ROSleanSpec.Mux
