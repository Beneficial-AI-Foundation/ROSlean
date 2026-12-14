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
# Collision monitor: switching on and off

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. Like other parts of the robot, the
monitor is taken through stages: set up, switched on (active), switched off
again, reset, shut down. Some zones get their shape from messages that arrive
while the robot runs.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## Switched off means silent

The monitor only ever speaks while it is switched on.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor sends nothing at all unless it is switched on.
Proved, for any run of events: (1) from start-up, nothing is sent before the
first switch-on request, (2) nothing between a switch-off request and the
next switch-on request, and (3) nothing ever again after a shut-down request;
(4) from any situation in which it is not switched on, it stays so and sends
nothing until a switch-on request comes; (5) after shut-down no event changes
anything any more; (6) the headline itself: whenever anything is sent or
acknowledged in a run, it is for a driving command of ordinary numbers that
arrived while the monitor was switched on.

NOTES: A run of events handles the events one after the other, each from
the situation the one before left (secondary spec run_output). -/
def silent_unless_switched_on : Prop :=
  (∀ (cfg : Config)
      (es : List Event)
      (n : Nat)
      (e : Event)
      (he : es[n]? = some e)
      (hno : ∀ m, m < n → es[m]? ≠ some .activate),
    (run cfg (State.init cfg) es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (m n : Nat)
      (e : Event)
      (hmn : m < n)
      (hm : es[m]? = some .deactivate)
      (he : es[n]? = some e)
      (hno : ∀ j, m < j → j < n → es[j]? ≠ some .activate),
    (run cfg st es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (m n : Nat)
      (e : Event)
      (hmn : m < n)
      (hm : es[m]? = some .shutdown)
      (he : es[n]? = some e),
    (run cfg st es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (hp : st.phase ≠ .active)
      (h : ∀ e ∈ es, e ≠ .activate),
    (run cfg st es).1.phase ≠ .active ∧ ∀ o ∈ (run cfg st es).2, o = .silent) ∧
  (∀ (cfg : Config) (st : State) (e : Event) (h : st.phase = .finalized),
    step cfg st e = (st, .silent)) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (n : Nat)
      (o : Output)
      (h : (run cfg st es).2[n]? = some o)
      (ho : o ≠ .silent),
    ∃ now v scanPts zoneVerts claims, es[n]? = some (.cmd now v scanPts zoneVerts claims) ∧
      (run cfg st (es.take n)).1.phase = .active ∧ v.finite = true)

end ROSlean.CollisionMonitor.Spec
