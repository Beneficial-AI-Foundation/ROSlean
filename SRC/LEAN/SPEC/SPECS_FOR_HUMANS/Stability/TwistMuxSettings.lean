import SPEC.DEFS.Mux.Trace
import SPEC.DEFS.Mux.FFI

set_option linter.unusedVariables false

/-!
# Twist mux: what out-of-range settings do

The twist mux is a switch between the robot's motors and everything that wants
to steer it (a joystick, the autopilot, a remote operator). Each of these
*sources* sends driving commands; the switch passes on the commands of one
source at a time. Every source has a *priority* (a number; higher wins) and
may have a *time limit* after which, if it has been silent, it is considered
stale. A *lock* is an on/off signal with a priority of its own, for example an
emergency-stop button: while it is on, sources of lower priority are blocked.
This file is about settings that are out of range, such as a negative priority
or a priority above 255.
-/

/-!
## Out-of-range settings

What the switch does with a priority or time limit that is zero, negative or
huge.
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- PRIMARY SPEC: What the running program does with a priority or a time
limit that is out of range. (1) It never passes on a command from a source
whose priority was set to zero or less. (2) A source whose time limit was set
to zero or less never goes stale: at any time, however long it has been
silent, it blocks every source whose priority is lower and below 255. (3) A
lock whose time limit was set to zero or less never blocks by being silent:
while its latest message did not say 'on', or it has never spoken, every
decision is the same as if its priority had been set to 0, the lowest there is
(by forwarding_rule a lock blocks only sources of lower priority). (4) No lock
blocks a source whose priority was set to 255 or more: every decision about
such a source is the same as if no lock had been set up. (5) A source is never
passed on if a source set to 255 or more, with a time limit of zero or less,
was added before it, however high its own priority was set. Points (4) and (5)
are what the cap at 255 means in practice (settings_are_kept_as_given_within_limits proves
the cap itself). -/
def out_of_range_settings_behavior : Prop :=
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
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now)) ∧
  -- no lock blocks a source set to 255 or more: the same set-up without locks decides
  -- its commands the same way
  (∀ (s s' : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64) (p t : Int64)
      (hsrc : sourcesOf s' = sourcesOf s)
      (hnolocks : locksOf s' = [])
      (hi : (sourcesOf s)[i.toNat]? = some (p, t))
      (hp : 255 ≤ p.toInt),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) =
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now)) ∧
  -- a source added after one set to 255 or more that has no time limit is never passed
  -- on, however high its own priority was set
  (∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64)
      (p t : Int64) (k : Nat) (pk tk : Int64)
      (hi : (sourcesOf s)[i.toNat]? = some (p, t))
      (hk : (sourcesOf s)[k]? = some (pk, tk))
      (hearlier : k < i.toNat)
      (htk : tk.toInt ≤ 0)
      (hpk : 255 ≤ pk.toInt),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false)

end ROSlean.Mux.Spec
