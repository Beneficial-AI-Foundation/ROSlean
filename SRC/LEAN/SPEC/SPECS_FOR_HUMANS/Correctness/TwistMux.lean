import SPEC.DEFS.Mux.Trace

set_option linter.unusedVariables false

/-!
# Twist mux: which driving command reaches the motors

The twist mux is a switch between the robot's motors and everything that wants
to steer it (a joystick, the autopilot, a remote operator). Each of these
*sources* sends driving commands; the switch passes on the commands of one
source at a time. Every source has a *priority* (a number; higher wins) and
may have a *time limit* after which, if it has been silent, it is considered
stale. A *lock* is an on/off signal with a priority of its own, for example an
emergency-stop button: while it is on, sources of lower priority are blocked.
-/

/-!
## The rule

The complete rule for which commands are passed on. Everything else in this
file follows from it.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: After any history since start-up, a command from a source is
passed on to the motors exactly when three things hold. (1) The source is one
of the configured sources and its priority is above zero. (2) No engaged lock
has a priority above the source's. A lock is engaged if its latest message
said 'on', or if it has a time limit and has been silent for longer than that.
(3) Every other source that is still fresh has a lower priority, or the same
priority and a later place in the list of sources. A source is fresh if it has
no time limit, or its latest command is no older than its time limit. A source
or lock that has not yet sent anything counts as having last spoken at time 0,
the start. Only the latest message of each source and lock matters, and
nothing is assumed about the clock running forwards. -/
def forwarding_rule : Prop :=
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

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: The same rule holds at every moment of every run, from any
starting situation: the n-th message is passed on exactly when it is a command
from a source that satisfies the three conditions at that moment. In
particular a lock message is never itself passed on to the motors. -/
def forwarding_rule_at_every_moment : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event) (n : Nat),
    (run cfg st es).2[n]? = some true ↔
    ∃ i t, es[n]? = some (.input i t) ∧
      ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
        (∀ j hj, cfg.locks[j]? = some hj →
          lockActive cfg (run cfg st (es.take n)).1 t j = true → hj.priority ≤ hi.priority) ∧
        (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
          inputLive cfg (run cfg st (es.take n)).1 t k = true →
          hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

end ROSlean.Mux.Spec

/-!
## Consequences worth knowing

Each of these follows from the rule; they are spelled out because people rely
on them.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A lock blocks every source whose priority is below the
lock's, in two cases: when the lock's latest message said 'on', however long
ago that was; and when the lock has a time limit and has been silent for
longer than that (so a lock whose sender has died blocks too). -/
def lock_blocks_weaker_sources : Prop :=
  (∀ (cfg : Config)
      (es : List Event)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hval : lastLockValue j es false = true)
      (hlow : hi.priority < hj.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false) ∧
  (∀ (cfg : Config)
      (es : List Event)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hto : 0 < hj.timeout)
      (hsilent : lastLockStamp j es 0 + hj.timeout < t)
      (hlow : hi.priority < hj.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false)

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: If a lock whose priority is strictly above every source's is
'on', nothing at all is passed on to the motors. The lock must be strictly
above: a source with the same priority as the lock is not blocked, and since
priorities are capped at 255 a source at 255 can never be blocked. -/
def emergency_lock_blocks_everything : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (j : Nat)
      (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hval : st.lockValue j = true)
      (htop : ∀ (k : Nat) (hk : Handle), cfg.inputs[k]? = some hk → hk.priority < hj.priority)
      (e : Event),
    (step cfg st e).2 = false

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A command is not passed on while another source with a
higher priority is still fresh, or while an earlier-listed source with the
same priority is still fresh. -/
def stronger_fresh_source_wins : Prop :=
  (∀ (cfg : Config)
      (es : List Event)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (k : Nat)
      (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk)
      (hfresh : hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout)
      (hhigh : hi.priority < hk.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false) ∧
  (∀ (cfg : Config)
      (es : List Event)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (k : Nat)
      (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk)
      (hlt : k < i)
      (hfresh : hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout)
      (heq : hk.priority = hi.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = false)

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A source that has gone stale never holds another one back:
if every other source has lower priority, or loses the tie on list position,
or has been silent for longer than its time limit, and no engaged lock
outranks the source, its command is passed on. -/
def stale_source_never_blocks : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (hpos : 0 < hi.priority)
      (hlocks : ∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
      hj.priority ≤ hi.priority)
      (hothers : ∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
      hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k) ∨
        (0 < hk.timeout ∧ st.inputStamp k + hk.timeout < t)),
    (step cfg st (.input i t)).2 = true

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A source with a time limit is fresh up to and including the
instant 'latest command plus time limit', and stale after it. -/
def time_limit_includes_its_last_instant : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now k : Nat)
      (hk : Handle)
      (hgk : cfg.inputs[k]? = some hk)
      (hto : 0 < hk.timeout),
    inputLive cfg st now k = true ↔ now ≤ st.inputStamp k + hk.timeout

end ROSlean.Mux.Spec

/-!
## One message at a time, in any situation

The specs above speak of whole runs since start-up. The ones in this section
speak of a single command and hold in *any* situation, whatever is remembered
at that moment, including situations that no run from start-up could produce.
The whole-run specs are proved from these; they are listed here because they
are the simplest statements of what happens to one command.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A command arriving from a source at any moment, in any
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

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: Whenever a command is passed on, all of the following are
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

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: The switch does not block needlessly: if a source has a
priority above zero, no engaged lock outranks it, and every other fresh source
has a lower priority or loses the tie on list position, then its command is
passed on. -/
def strongest_fresh_source_gets_through : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (i t : Nat)
      (hi : Handle)
      (hgi : cfg.inputs[i]? = some hi)
      (hpos : 0 < hi.priority)
      (hlocks : ∀ j hj, cfg.locks[j]? = some hj → lockActive cfg st t j = true →
      hj.priority ≤ hi.priority)
      (hothers : ∀ k hk, cfg.inputs[k]? = some hk → k ≠ i → inputLive cfg st t k = true →
      hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k)),
    (step cfg st (.input i t)).2 = true

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A lock with a time limit that has been silent for longer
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

/-!
## The program that actually runs on the robot

The rule above is about a mathematical description of the switch. These specs
tie that description to the compiled program the robot runs.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: The decision the running program reports for a command is
exactly the decision of the rule, for the sources and locks it was set up with
and the messages it has received so far. -/
def running_program_follows_the_rule : Prop :=
  ∀ (b : Builder) (es : List Event) (i : UInt32) (t : UInt64),
    muxForward (muxOnInput (es.foldl Mux.apply (muxNew b)) i t) =
      (step (Config.ofRaw b.inputs b.locks)
        (run (Config.ofRaw b.inputs b.locks) (State.init (Config.ofRaw b.inputs b.locks)) es).1
        (.input i.toNat t.toNat)).2

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: Sources and locks are kept in exactly the order in which
they were set up; none is dropped or reordered, and the only change is the cap
on priorities. The order matters because it decides ties between sources of
equal priority. -/
def settings_keep_their_order : Prop :=
  (∀ (ins locks : List Handle),
    (Config.ofRaw ins locks).inputs = ins.map Handle.clamp ∧
    (Config.ofRaw ins locks).locks = locks.map Handle.clamp) ∧
  (∀ (b : Builder) (p t : Int64),
    (builderAddInput b p t).inputs = b.inputs ++ [handleOfRaw p t] ∧
    (builderAddInput b p t).locks = b.locks) ∧
  (∀ (b : Builder) (p t : Int64),
    (builderAddLock b p t).locks = b.locks ++ [handleOfRaw p t] ∧
    (builderAddLock b p t).inputs = b.inputs)

end ROSlean.Mux.Spec
