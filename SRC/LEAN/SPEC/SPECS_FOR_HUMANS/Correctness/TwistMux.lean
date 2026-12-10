import SPEC.DEFS.Mux.Trace
import SPEC.DEFS.Mux.FFI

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

Link to the running program: `running_program_follows_the_rule`.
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
priority and a later place in the list of sources (the set-up order, see
settings_keep_their_order). A source is fresh if it has no time limit, or its
latest command is no older than its time limit. Priorities are those in use: a
priority above 255 counts as 255. A source or lock that has not yet sent
anything counts as having last spoken at clock time 0, the clock's zero, which
need not be the moment the node started. Only the latest message of each
source and lock matters, and nothing is assumed about the clock running
forwards. -/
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
higher priority is still fresh, or while a source with the same priority that
comes earlier in the list of sources (the set-up order, see
settings_keep_their_order) is still fresh. -/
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

/-!
## The program that actually runs on the robot

The rule above is about a mathematical description of the switch. These specs
tie that description to the compiled program the robot runs.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: The decision the running program reports for a command is
exactly the decision of the rule, for the sources and locks it was set up with
and the messages it has received so far. Each priority and time limit is taken
as entered, except that a negative value counts as 0 and a priority above 255
as 255 (settings_keep_their_order). The messages are those delivered by the
two functions the robot's software actually calls, one for a command and one
for a lock message, each call working on what the call before it left
behind. -/
def running_program_follows_the_rule : Prop :=
  ∀ (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew b)) i t) =
      (step (Config.ofRaw b.inputs b.locks)
        (run (Config.ofRaw b.inputs b.locks) (State.init (Config.ofRaw b.inputs b.locks))
          (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: The sources and locks the twist mux runs with are exactly
the configured ones, each once, in the order in which they were set up. None
is dropped, added or reordered. Each keeps its time limit to the nanosecond
(zero or less means 'no time limit') and its priority, except that a negative
priority counts as 0 and a priority above 255 as 255. The order matters
because it decides ties between sources of equal priority. The set-up order is
the order in which the node reads the sources and locks from its parameters,
as the original does: the alphabetical (ASCII) order of their names, not the
order in the parameter file. Reading the parameters and handing them over in
that order is done by the C++ node and is not proved. -/
def settings_keep_their_order : Prop :=
  (∀ (ins locks : List (Int64 × Int64)),
    (muxNew (builderOf ins locks)).cfg =
      { inputs := ins.map (fun pt =>
          ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)),
        locks := locks.map (fun pt =>
          ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)) }) ∧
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
