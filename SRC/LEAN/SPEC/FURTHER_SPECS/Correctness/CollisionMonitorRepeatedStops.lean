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
# Collision monitor: repeating a stop, and commands without a clock (further specs)

Specs that are proved but are not among the specs for humans. They stood in
`SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRepeatedStops.lean`, which introduces the words used here;
`SPEC/FURTHER_SPECS/README.md` records where each one stood.
-/

/-!
## How long a stop is repeated
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: An answer that is not zero speed is always sent. And nothing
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
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- FURTHER SPEC: What the running program reports for a command that
arrives when the clock cannot be read. Proved: with accepted settings, after
any sequence of requests, the running program reports 'send zero' exactly
when the monitor is switched on and the command consists of ordinary numbers,
and 'send nothing' exactly when not, so never 'let through' and never 'slow
down'. 'Switched on' is read off the description for the same requests
(describedState, running_program_answers_as_described). With refused
settings the condition on the numbers falls away: refused_settings_mean_stop.
The same two conditions for the description: no_clock_means_stop, of which
this was part (3). Read from the code, not proved: 'ordinary numbers' is the
program's Twist.finite
(ordinary_number_means_neither_infinite_nor_not_a_number says what is proved
about it). -/
def no_clock_means_stop_in_the_running_program : Prop :=
  ∀ (b : Builder)
      (rs : List Request)
      (lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = true),
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 4 ↔
      (describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true) ∧
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 0 ↔
      ¬ ((describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true))

/-- FURTHER SPEC: What a command without a clock reading changes. Proved:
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

/-- FURTHER SPEC: After a run that contains commands without a clock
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
