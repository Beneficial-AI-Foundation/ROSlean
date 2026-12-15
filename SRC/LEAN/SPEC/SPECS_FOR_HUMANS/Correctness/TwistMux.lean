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
has a priority above the source's. (A lock is engaged if its latest message
said 'on', or if it has a time limit and has been silent for longer than that.)
(3) Every other source that is still fresh has a lower priority, or the same
priority and a later place in the list of sources. (A source is fresh if it has no time limit, or its
latest command is no older than its time limit.)

NOTES: Priorities are those in use: one set above 255 counts as 255, a
negative one as 0 (settings_are_kept_as_given_within_limits). A source or lock
that has not sent anything yet counts as having last spoken at clock time 0,
and such a lock's latest message as 'off'. So on a clock that shows the date,
a lock with a time limit of, say, a few seconds is engaged from start-up until
its first message arrives. -/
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

/-- PRIMARY SPEC: A lock blocks every source whose priority (as in use, capped
at 255) is below the lock's, in two cases: when the lock's latest message said
'on', however long ago that was; and when the lock has a time limit and has
been silent for longer than that (so a lock whose sender has died blocks too).
No lock blocks a source set to 255 or more (out_of_range_settings_behavior). -/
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
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: If the latest message of a lock said 'on', and every source
was set up with a priority below that lock's and below 255, the running
program passes nothing at all on to the motors.
NOTE: Unlike other properties, this one is not on the function `step`, but on a lower-level `muxForward`.
While in principle every property could be stated on the level of `muxForward`, we decided against it for readability.
The connection between `step` and `muxForward` is established in `running_program_follows_the_rule`.
 -/
def emergency_lock_blocks_everything : Prop :=
  ∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64)
      (j : Nat) (pj tj : Int64)
      (hj : (locksOf s)[j]? = some (pj, tj))
      (hon : lastLockValue j (cs.map Call.event) false = true)
      (htop : ∀ pt ∈ sourcesOf s, pt.1.toInt < pj.toInt ∧ pt.1.toInt < 255),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false

end ROSlean.Mux.Spec

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux

/-- PRIMARY SPEC: A command is not passed on while another source with a
higher priority is still fresh, or while a source with the same priority that
comes earlier in the list of sources (the set-up order, see
settings_are_kept_as_given_within_limits) is still fresh.

NOTES: Priorities are those in use, capped at 255: two sources set to 255 or
more count as having the same priority, and the one later in the list is not
passed on while the earlier one is fresh. -/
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

The rule above is about a mathematical description of the switch. This spec
ties that description to the compiled program the robot runs.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: Set the twist mux up with any set-up calls, then let it
receive any messages. The decision the running program reports for a command
is exactly the decision of the rule (forwarding_rule). -/
def running_program_follows_the_rule : Prop :=
  ∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (t : UInt64),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i t) =
      (step (configOf (sourcesOf s) (locksOf s))
        (run (configOf (sourcesOf s) (locksOf s))
          (State.init (configOf (sourcesOf s) (locksOf s))) (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2

end ROSlean.Mux.Spec
