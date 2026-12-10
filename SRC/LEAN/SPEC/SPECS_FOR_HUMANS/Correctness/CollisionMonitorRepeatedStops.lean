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
off. -/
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
command made of ordinary numbers), and the only thing ever sent for it is a
stop. The running program reports exactly that: 'send zero' if those
conditions hold, and 'send nothing' otherwise; never 'let through' and never
'slow down'. -/
def no_clock_means_stop : Prop :=
  (∀ (st : State) (v : Twist) (a : Action) (h : (stepNoClock st v).2.velocity = some a),
 a = .stopSource) ∧
  (∀ (st : State) (v : Twist),
    (stepNoClock st v).2 ≠ .silent ↔ st.phase = .active ∧ v.finite = true) ∧
  (∀ (m : Monitor)
      (lx ly lz ax ay az : UInt64)
      (hp : m.st.phase = .active)
      (hf : Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true),
    cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 4) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64),
    cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 0 ∨
      cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 4)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- PRIMARY SPEC: A command without a clock reading leaves the settings
untouched and keeps the monitor's internal records consistent. The first
command after the clock is back gets its answer sent, even if it is another
stop. -/
def after_the_clock_returns : Prop :=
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
  (∀ (cfg : Config) (st : State) (v : Twist) (h : Inv cfg st),
    Inv cfg (stepNoClock st v).1) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64),
    (cmOnCmdNoClock m lx ly lz ax ay az).cfg = m.cfg ∧
      (cmOnCmdNoClock m lx ly lz ax ay az).ok = m.ok ∧
      (cmOnCmdNoClock m lx ly lz ax ay az).accepted = m.accepted)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A run that contains commands without a clock reading is
answered, from then on, exactly like an ordinary run in which each of those
commands is replaced by an ordinary one, so the guarantees about ordinary runs
still apply to what is sent. (This needs saying because the monitor's internal
bookkeeping after such a command is one that no ordinary run produces.) -/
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
