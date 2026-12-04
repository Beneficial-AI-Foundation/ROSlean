import SPEC.DEFS.Mux.Trace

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

/-- PRIMARY SPEC: A priority set to zero or less is treated as 0, and a source
with priority 0 is never chosen. A time limit set to zero or less is treated
as 0, which switches the time limit off. Whatever is entered, no priority in
use is ever above 255. -/
def unreasonable_settings_made_harmless : Prop :=
  (∀ (p t : Int64) (h : p.toInt ≤ 0),
    (handleOfRaw p t).priority = 0) ∧
  (∀ (p t : Int64) (h : t.toInt ≤ 0),
    (handleOfRaw p t).timeout = 0) ∧
  (∀ (ins locks : List Handle),
    (∀ hi ∈ (Config.ofRaw ins locks).inputs, hi.priority ≤ maxPriority) ∧
    (∀ hj ∈ (Config.ofRaw ins locks).locks, hj.priority ≤ maxPriority))

end ROSlean.Mux.Spec
