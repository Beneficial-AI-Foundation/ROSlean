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

/-- PRIMARY SPEC: Whatever is entered, no priority in use is ever above 255.
The running program never passes on a command from a source whose priority was
set to zero or less. A time limit set to zero or less switches the time limit
off. Such a source stays fresh however long it is silent: it blocks, at any
time, every source whose priority is lower and below 255 (above the cap of 255
all priorities count the same). Such a lock never blocks by being silent:
while its latest message did not say 'on', or it has never spoken, every
decision is the same as if its priority were 0, and by forwarding_rule a lock
of priority 0 blocks no source. -/
def unreasonable_settings_made_harmless : Prop :=
  -- no priority in use is above 255
  (∀ (s : List SetupCall),
    (∀ h ∈ (configOf (sourcesOf s) (locksOf s)).inputs, h.priority ≤ 255) ∧
    (∀ h ∈ (configOf (sourcesOf s) (locksOf s)).locks, h.priority ≤ 255)) ∧
  -- a source with priority zero or less is never passed on
  (∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64) (p t : Int64)
      (hi : (sourcesOf s)[i.toNat]? = some (p, t))
      (hp : p.toInt ≤ 0),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false) ∧
  -- a source with a time limit of zero or less blocks weaker sources at any time
  (∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64)
      (p t : Int64) (k : Nat) (pk tk : Int64)
      (hi : (sourcesOf s)[i.toNat]? = some (p, t))
      (hk : (sourcesOf s)[k]? = some (pk, tk))
      (htk : tk.toInt ≤ 0)
      (hlow : p.toInt < pk.toInt)
      (hcap : p.toInt < 255),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false) ∧
  -- a lock with a time limit of zero or less whose latest message did not say 'on'
  -- changes no decision: the same set-up with that lock's priority 0 decides the same
  (∀ (s s' : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64)
      (j : Nat) (p t : Int64)
      (hsrc : sourcesOf s' = sourcesOf s)
      (hj : (locksOf s)[j]? = some (p, t))
      (hlocks : locksOf s' = (locksOf s).set j (0, t))
      (ht : t.toInt ≤ 0)
      (hoff : lastLockValue j (cs.map Call.event) false = false),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) =
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now))

end ROSlean.Mux.Spec
