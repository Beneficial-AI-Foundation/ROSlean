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
settings_are_kept_as_given_within_limits). A source is fresh if it has no time limit, or its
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
settings_are_kept_as_given_within_limits) is still fresh. -/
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

/-- PRIMARY SPEC: Set the twist mux up with any set-up calls, then let it
receive any messages. The decision the running program reports for a command
is exactly the decision of the rule (forwarding_rule). The rule is applied to
the messages received so far and to the sources and locks that the set-up
calls added, written `configOf (sourcesOf s) (locksOf s)` (definitions in
SPEC/DEFS/Mux/FFI.lean). settings_are_kept_as_given_within_limits proves what that is, piece
by piece: each added source and lock once, in the order of the calls, with its
priority cut to 0–255 and its time limit cut at 0. The messages are those
delivered by the two functions the robot's software actually calls, one for a
command and one for a lock message, each call working on what the call before
it left behind. What the C++ node does before the set-up calls is not proved
(settings_are_kept_as_given_within_limits lists it). -/
def running_program_follows_the_rule : Prop :=
  ∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (t : UInt64),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i t) =
      (step (configOf (sourcesOf s) (locksOf s))
        (run (configOf (sourcesOf s) (locksOf s))
          (State.init (configOf (sourcesOf s) (locksOf s))) (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: After the set-up calls, made in any order, the twist mux
holds exactly the sources and locks that those calls added. Five things are
proved. (1) Before any set-up call it holds no source and no lock. (2) Each
call that adds a source puts exactly one source at the end of the list of
sources and changes no other source and no lock; each call that adds a lock
does the same for the list of locks. So every added source and lock is there
once, in the order of the calls, and nothing else is; the order decides ties
between sources of equal priority. (3) The priority of the added source or
lock is the number handed over in the call, except that a negative one becomes
0 and one above 255 becomes 255. (4) Its time limit is the whole number of
nanoseconds handed over in the call, except that a negative one becomes 0,
which means 'no time limit'. (5) Put in one formula, what it holds is
`configOf (sourcesOf s) (locksOf s)`, which is how the other specs refer to it
(definitions in SPEC/DEFS/Mux/FFI.lean). Three things are not proved, because
the C++ node does them before it makes the set-up calls: it reads the sources
and locks from the parameters; it converts each time limit from seconds to
nanoseconds; and it chooses the order of the calls, which is the alphabetical
(ASCII) order of the names, as in the original, not the order in the parameter
file. -/
def settings_are_kept_as_given_within_limits : Prop :=
  -- (1) nothing before the first set-up call
  ((muxNew (builderAfter [])).cfg = { inputs := [], locks := [] }) ∧
  -- (2)–(4) one more source
  (∀ (s : List SetupCall) (p t : Int64),
    ∃ h : Handle,
      (muxNew (builderAfter (s ++ [.addInput p t]))).cfg.inputs =
        (muxNew (builderAfter s)).cfg.inputs ++ [h] ∧
      (muxNew (builderAfter (s ++ [.addInput p t]))).cfg.locks =
        (muxNew (builderAfter s)).cfg.locks ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt)) ∧
  -- (2)–(4) one more lock
  (∀ (s : List SetupCall) (p t : Int64),
    ∃ h : Handle,
      (muxNew (builderAfter (s ++ [.addLock p t]))).cfg.locks =
        (muxNew (builderAfter s)).cfg.locks ++ [h] ∧
      (muxNew (builderAfter (s ++ [.addLock p t]))).cfg.inputs =
        (muxNew (builderAfter s)).cfg.inputs ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt)) ∧
  -- (5) the same in one formula
  (∀ (s : List SetupCall),
    (muxNew (builderAfter s)).cfg = configOf (sourcesOf s) (locksOf s))

end ROSlean.Mux.Spec
