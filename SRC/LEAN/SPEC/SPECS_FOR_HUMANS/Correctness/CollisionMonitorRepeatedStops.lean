import SPEC.DEFS.CollisionMonitor.Approach
import SPEC.DEFS.CollisionMonitor.Basic
import SPEC.DEFS.CollisionMonitor.Bits
import SPEC.DEFS.CollisionMonitor.Convert
import SPEC.DEFS.CollisionMonitor.FFI
import SPEC.DEFS.CollisionMonitor.Fast
import SPEC.DEFS.CollisionMonitor.Geometry
import SPEC.DEFS.CollisionMonitor.Lifecycle
import SPEC.DEFS.CollisionMonitor.Margin
import SPEC.DEFS.CollisionMonitor.NoClock
import SPEC.DEFS.CollisionMonitor.Trace

set_option linter.unusedVariables false
set_option linter.style.longLine false

/-!
# Collision monitor: repeating a stop, and commands without a clock

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. While zero speed is called for, the
monitor keeps sending 'zero' for a configured *stop-repeat time* and then
falls silent, as the original software does, until movement is called for
again. The monitor also needs the time of day to judge how old a scan is;
occasionally the clock cannot be read.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## How long a stop is repeated

Zero speed is repeated for a limited time; anything else is always sent.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: From the first command for which zero speed is called for,
zero is sent for every command up to and including the stop-repeat time later,
whatever the cause (a stop zone, unusable scan data, a command that is itself
zero, a slowdown factor of zero). After that, further zeros are held back, as
long as zero speed keeps being called for without the monitor being switched
off. Proved: (1) take a handled command for which zero speed is called for
while no zero is on record, then any events that do not switch the monitor
off and among which every speed decision sent is a zero-speed one; the next
handled command gets its answer sent, except when zero speed is called for
and its time is more than the stop-repeat time after the first command's:
then nothing is sent; (2) for one command in any situation: up to and
including the stop-repeat time after the recorded start of the zeros, the
answer is sent; (3) with no zero on record, the answer is sent, so the first
zero always is. 'No zero on record' is a note in the monitor's memory. It is
not proved here as one statement, but follows from three: the note is absent
at start-up (settings_are_recorded_as_given (11)), every handled command sets
it to whether zero speed was called for (answer_for_one_command (4)), and
switching off removes it (what_the_stage_requests_do (1)). When zero speed is
called for: answer_for_one_command (6). 'Handled' means the monitor is
switched on and the command consists of ordinary numbers
(ordinary_number_means_neither_infinite_nor_not_a_number). All of this is
for commands that arrive with a clock reading. One without is answered with a
stop if it is handled, and the record starts anew after it:
no_clock_means_stop, after_the_clock_returns. Read from the code, not
proved: a run of events is the program's run, which handles the events one
after the other. -/
def zero_speed_is_repeated_for_the_stop_repeat_time : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (t : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (mid : List Event)
      (now' : Nat)
      (v' : Twist)
      (scanPts' : Option (List Coords))
      (zoneVerts' : List (Option (List Coords)))
      (claims' : List Nat)
      (hact : st.phase = .active)
      (hf : v.finite = true)
      (hp : st.prevZero = false)
      (hz : (evaluate cfg st t scanPts zoneVerts claims).yieldsZero v = true)
      (hd : ∀ e ∈ mid, e ≠ .deactivate)
      (hmid : ∀ (j now₁ : Nat) (v₁ : Twist) (s₁ : Option (List Coords))
      (z₁ : List (Option (List Coords))) (c₁ : List Nat)
      (o : Output) (a : Action), mid[j]? = some (.cmd now₁ v₁ s₁ z₁ c₁) →
      (run cfg (step cfg st (.cmd t v scanPts zoneVerts claims)).1 mid).2[j]? = some o →
        o.velocity = some a → a.yieldsZero v₁ = true)
      (hact' : (run cfg (step cfg st (.cmd t v scanPts zoneVerts claims)).1 mid).1.phase = .active)
      (hf' : v'.finite = true),
    (step cfg (run cfg (step cfg st (.cmd t v scanPts zoneVerts claims)).1 mid).1
        (.cmd now' v' scanPts' zoneVerts' claims')).2.velocity =
      if (evaluate cfg (run cfg (step cfg st (.cmd t v scanPts zoneVerts claims)).1 mid).1 now'
          scanPts' zoneVerts' claims').yieldsZero v' = true ∧ t + cfg.stopPubTimeout < now'
      then none
      else some (evaluate cfg (run cfg (step cfg st (.cmd t v scanPts zoneVerts claims)).1 mid).1
        now' scanPts' zoneVerts' claims')) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (ht : now ≤ st.stopStamp + cfg.stopPubTimeout),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hz : st.prevZero = false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims))

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: An answer that is not zero speed is always sent. And nothing
is ever held back before something has been sent: the first command handled
after start-up always gets its answer. -/
def movement_is_never_held_back : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hz : (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v =
        false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)) ∧
  (∀ (cfg : Config)
      (es : List Event)
      (n : Nat)
      (rep : Option Report)
      (hs : (run cfg (State.init cfg) es).2[n]? = some (.answer none rep)),
    ∃ m o a, m < n ∧ (run cfg (State.init cfg) es).2[m]? = some o ∧ o.velocity = some a)

end ROSlean.CollisionMonitor.Spec

/-!
## When the clock cannot be read

Without the time, the age of the scan cannot be judged, so the monitor takes
the cautious path.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- PRIMARY SPEC: A command that arrives when the clock cannot be read is
handled under the same two conditions as any other (monitor switched on,
command made of ordinary numbers), and the only speed ever sent for it is
zero. Proved: (1) in the description, the answer to such a command that is
handled is exactly: send the stop for unusable scan data, and send the status
'unusable scan data' unless that was the status reported last; (2) in the
description, such a command is answered at all (the answer is not silence)
exactly when the monitor is switched on and the command consists of ordinary
numbers; (3) with accepted settings, after any sequence
of requests, the running program reports 'send zero' exactly when those two
conditions hold and 'send nothing' exactly when they do not, so never 'let
through' and never 'slow down'. 'Switched on' in (3) is read off the
description for the same requests (describedState,
running_program_answers_as_described). With refused settings the condition
on the numbers falls away: refused_settings_mean_stop. When the clock counts
as unreadable, and so which of the two command requests is made, is decided
by the surrounding program and is not covered here. Read from the code,
not proved: 'ordinary numbers' is the program's Twist.finite
(ordinary_number_means_neither_infinite_nor_not_a_number says what is proved
about it). -/
def no_clock_means_stop : Prop :=
  (∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true),
    (stepNoClock st v).2 =
      .answer (some .stopSource) (if st.prevReport = .source then none else some .source)) ∧
  (∀ (st : State) (v : Twist),
    (stepNoClock st v).2 ≠ .silent ↔ st.phase = .active ∧ v.finite = true) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = true),
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 4 ↔
      (describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true) ∧
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 0 ↔
      ¬ ((describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true)))

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- PRIMARY SPEC: What a command without a clock reading changes. Proved:
(1) if it is handled (monitor switched on, command made of ordinary numbers),
the monitor forgets that it was repeating a stop and remembers 'unusable scan
data' as the status reported last, and nothing else it remembers changes: not
the stage, the stored scan, the zone shapes or the time the last stop began;
(2) if it is not handled, nothing changes and nothing is sent; (3) the first
command with a clock reading right after a handled one, if it consists of
ordinary numbers, gets its answer sent, even if it is another stop; (4) the
running program's call leaves the settings, whether they were accepted, and
the record of the last zone-shape request as they were. (1) to (3) are about
the description; running_program_answers_as_described ties the running
program to it, clockless commands included. After a clockless command that
was not handled, the stop-repeat record is as before, so (3) does not apply. -/
def after_the_clock_returns : Prop :=
  (∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true),
    (stepNoClock st v).1 = { st with prevZero := false, prevReport := .source }) ∧
  (∀ (st : State) (v : Twist) (h : ¬ (st.phase = .active ∧ v.finite = true)),
    stepNoClock st v = (st, .silent)) ∧
  (∀ (cfg : Config)
      (st : State)
      (v v' : Twist)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hf' : v'.finite = true),
    (step cfg (stepNoClock st v).1 (.cmd now v' scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64),
    (cmOnCmdNoClock m lx ly lz ax ay az).cfg = m.cfg ∧
      (cmOnCmdNoClock m lx ly lz ax ay az).ok = m.ok ∧
      (cmOnCmdNoClock m lx ly lz ax ay az).accepted = m.accepted)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: After a run that contains commands without a clock
reading, an ordinary event gets the speed answer it would get after an
ordinary run. Proved: (1) take any
sequence of ordinary events and clockless commands from start-up, and the
ordinary sequence in which every handled clockless command (monitor switched
on, ordinary numbers) is replaced by switching the monitor off and on again,
and every other clockless command is left out; for any next event the speed
answer is the same after both, and so is whether the event is a handled
command. This is how the guarantees about ordinary runs that concern the
speed sent carry over to the ordinary events of such a run; that step is an
argument from (1), not a statement in Lean. What a clockless command itself
is answered with: no_clock_means_stop. The status message is not covered: after a handled clockless command
the monitor remembers 'unusable scan data' as the status reported last, so
the next status message can differ from the ordinary run's. (2) This needs
saying because the monitor's records after a handled clockless command are
ones that no ordinary run from start-up produces. The replacement is
substNoClock in SPEC/DEFS/CollisionMonitor/NoClock.lean. -/
def clockless_commands_do_not_escape_the_other_guarantees : Prop :=
  (∀ (cfg : Config) (l : List MixedEvent) (e : Event),
    (step cfg (l.foldl (mixedStep cfg) (State.init cfg)) e).2.velocity =
        (step cfg (run cfg (State.init cfg) (substNoClock cfg (State.init cfg) l)).1 e).2.velocity ∧
      (step cfg (l.foldl (mixedStep cfg) (State.init cfg)) e).2.processed =
        (step cfg (run cfg (State.init cfg) (substNoClock cfg (State.init cfg) l)).1
          e).2.processed) ∧
  (∀ (st : State)
      (v : Twist)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (cfg : Config)
      (es : List Event),
    (stepNoClock st v).1 ≠ (run cfg (State.init cfg) es).1)

end ROSlean.CollisionMonitor.Spec
