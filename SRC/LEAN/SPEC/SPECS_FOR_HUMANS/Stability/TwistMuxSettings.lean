import SPEC.DEFS.Mux.Trace
import SPEC.DEFS.Mux.FFI

set_option linter.unusedVariables false

/-!
# Twist mux: unreasonable settings are made harmless

The twist mux is a switch between the robot's motors and everything that wants
to steer it (a joystick, the autopilot, a remote operator). Each of these
*sources* sends driving commands; the switch passes on the commands of one
source at a time. Every source has a *priority* (a number; higher wins) and
may have a *time limit* after which, if it has been silent, it is considered
stale. A *lock* is an on/off signal with a priority of its own, for example an
emergency-stop button: while it is on, sources of lower priority are blocked.
This file is about settings that make no sense, such as a negative priority.
-/

/-!
## Unreasonable settings

What the switch does with a priority or time limit that is zero, negative or
huge.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: A priority set to zero or less is treated as 0, and the
running program never passes on a command from a source with priority 0. A
time limit set to zero or less is treated as 0, which switches the time limit
off: such a source stays fresh however long it is silent, so it keeps blocking
every source of lower priority, and such a lock never blocks by being silent,
only by saying 'on'. Whatever is entered, no priority in use is ever above
255. -/
def unreasonable_settings_made_harmless : Prop :=
  (∀ (p t : Int64) (h : p.toInt ≤ 0),
    (handleOfRaw p t).priority = 0) ∧
  (∀ (p t : Int64) (h : t.toInt ≤ 0),
    (handleOfRaw p t).timeout = 0) ∧
  (∀ (ins locks : List Handle),
    (∀ hi ∈ (Config.ofRaw ins locks).inputs, hi.priority ≤ maxPriority) ∧
    (∀ hj ∈ (Config.ofRaw ins locks).locks, hj.priority ≤ maxPriority)) ∧
  -- a source with priority zero or less is never passed on
  (∀ (ins locks : List (Int64 × Int64)) (cs : List Call) (i : UInt32) (now : UInt64) (p t : Int64)
      (hi : ins[i.toNat]? = some (p, t))
      (hp : p.toInt ≤ 0),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf ins locks))) i now) = false) ∧
  -- a source with a time limit of zero or less blocks weaker sources at any time
  (∀ (ins locks : List (Int64 × Int64)) (cs : List Call) (i : UInt32) (now : UInt64)
      (p t : Int64) (k : Nat) (pk tk : Int64)
      (hi : ins[i.toNat]? = some (p, t))
      (hk : ins[k]? = some (pk, tk))
      (htk : tk.toInt ≤ 0)
      (hlow : p.toInt < pk.toInt)
      (hcap : p.toInt < 255),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf ins locks))) i now) = false) ∧
  -- locks with a time limit of zero or less never block by silence: a lone source
  -- with a priority above zero is passed on at any time, unless a lock said 'on'
  (∀ (locks : List (Int64 × Int64)) (cs : List Call) (now : UInt64) (p t : Int64)
      (hp : 0 < p.toInt)
      (hlocks : ∀ pt ∈ locks, pt.2.toInt ≤ 0)
      (hoff : ∀ (j : UInt32) (tl : UInt64), Call.lock j true tl ∉ cs),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf [(p, t)] locks))) 0 now) = true)

end ROSlean.Mux.Spec
