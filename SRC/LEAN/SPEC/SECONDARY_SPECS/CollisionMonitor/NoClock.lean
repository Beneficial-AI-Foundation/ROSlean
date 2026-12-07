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
# Secondary specs: `CollisionMonitor.NoClock`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.NoClock` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.Secondary.CollisionMonitor.NoClock`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. A command without a clock reading is not processed outside
the active phase: nothing is published and nothing changes (N4). -/
def noClock_of_not_active : Prop :=
  ∀ (st : State) (v : Twist) (h : st.phase ≠ .active),
    stepNoClock st v = (st, .silent)

/-- SECONDARY SPEC. A command with a component that is not finite is ignored
without a clock reading as with one (R2). -/
def noClock_of_not_finite : Prop :=
  ∀ (st : State) (v : Twist) (h : v.finite = false),
    stepNoClock st v = (st, .silent)

/-- SECONDARY SPEC. **The answer without a clock reading (D15).** In the
active phase a finite command is answered with the stop for an invalid source;
the report is `source` unless that is what was reported last. Nothing else
enters: not the configuration, not the stored scan, not the zones. -/
def noClock_output : Prop :=
  ∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true),
    (stepNoClock st v).2 =
      .answer (some .stopSource) (if Report.source = st.prevReport then none else some .source)

/-- SECONDARY SPEC. **Stop without a clock.** The velocity is published and it
is a stop: it is never withheld (R15 does not apply; there is no time to
measure). -/
def noClock_velocity : Prop :=
  ∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true),
    (stepNoClock st v).2.velocity = some .stopSource

/-- SECONDARY SPEC. **What changes.** The state after a processed command
without a clock reading: the record of published zeros is reset and the report
is `source`. The phase, the stored scan, the shapes and the stop stamp are as
before. -/
def noClock_state : Prop :=
  ∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true),
    (stepNoClock st v).1 = { st with prevZero := false, prevReport := .source }

/-- SECONDARY SPEC. The phase, the stored scan, the shapes and the stop stamp
are never changed by a command without a clock reading, processed or not. -/
def noClock_keeps : Prop :=
  ∀ (st : State) (v : Twist),
    (stepNoClock st v).1.phase = st.phase ∧ (stepNoClock st v).1.scan = st.scan ∧
      (stepNoClock st v).1.shapes = st.shapes ∧ (stepNoClock st v).1.stopStamp = st.stopStamp

/-- SECONDARY SPEC. **No later decision changes.** The action demanded for a
command with a clock reading is the same after a command without one as before
it. -/
def evaluate_after_noClock : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (v : Twist)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    evaluate cfg (stepNoClock st v).1 now scanPts zoneVerts claims =
      evaluate cfg st now scanPts zoneVerts claims

/-- SECONDARY SPEC. What every state reached from start-up by `Event`s
satisfies and a processed no-clock command breaks: a report `source` on record
comes with a zero on record. -/
def source_report_has_zero : Prop :=
  ∀ (cfg : Config) (es : List Event),
    (run cfg (State.init cfg) es).1.prevReport = .source →
      (run cfg (State.init cfg) es).1.prevZero = true

/-- SECONDARY SPEC. **One event from two states that agree up to the report.**
The states after it agree up to the report again; the velocity published is
the same, and so is whether the event is a processed command. Only the state
message can differ: after a no-clock command the node has `source` on record,
so the first processed command after it reports where the other run, coming
from `normal`, might not, or the other way round. -/
def agreesUpToReport_step : Prop :=
  ∀ (cfg : Config) (a b : State) (e : Event) (h : AgreesUpToReport a b),
    AgreesUpToReport (step cfg a e).1 (step cfg b e).1 ∧
      (step cfg a e).2.velocity = (step cfg b e).2.velocity ∧
      (step cfg a e).2.processed = (step cfg b e).2.processed

/-- SECONDARY SPEC. Two states that agree on everything but the remembered
report still do so after a mixed sequence of ordinary events and clockless
commands on the one side, and the substituted ordinary events on the other. -/
def agreesUpToReport_mixed : Prop :=
  ∀ (cfg : Config) (l : List MixedEvent) (a b : State) (h : AgreesUpToReport a b),
    AgreesUpToReport (l.foldl (mixedStep cfg) a) (run cfg b (substNoClock cfg a l)).1

/-- SECONDARY SPEC. **Mixed runs from start-up (review CM5, finding 4).**
After any sequence of events and commands without a clock reading since start-
up, the node's state agrees, up to the report on record, with the state that
`run` reaches from `State.init` on the substituted events (`substNoClock`:
`deactivate, activate` for every processed no-clock command). Phase, stored
scan, shapes, the record of zeros and the stop stamp are equal.

So every theorem stated on `run cfg (State.init cfg) es` that concludes
something about those five fields, or (with `mixed_next_velocity`) about the
velocity for the next event, holds for the node after no-clock commands, read
on the substituted events. In words: for everything but one state message, a
processed command without a clock reading acts like a deactivation followed at
once by an activation. -/
def mixed_from_init : Prop :=
  ∀ (cfg : Config) (l : List MixedEvent),
    AgreesUpToReport (l.foldl (mixedStep cfg) (State.init cfg))
      (run cfg (State.init cfg) (substNoClock cfg (State.init cfg) l)).1

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- SECONDARY SPEC. An accepted monitor does what `stepNoClock` says. -/
def applyNoClock_of_ok : Prop :=
  ∀ (m : Monitor) (v : Twist) (h : m.ok = true),
    (m.applyNoClock v).st = (stepNoClock m.st v).1 ∧
      (m.applyNoClock v).out = (stepNoClock m.st v).2

end ROSlean.CollisionMonitor.FFI.Spec
