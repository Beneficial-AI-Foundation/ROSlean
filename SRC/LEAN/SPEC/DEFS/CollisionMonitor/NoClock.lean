import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.NoClock`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.NoClock`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- Two states agree up to the report on record: they are equal, or they
differ only in that `a` has `source` on record where `b` has `normal`, with
no zero on record, in the active or the finalized phase. `a` is the node
after no-clock commands, `b` the state `run` reaches on the substituted
events (`substNoClock`). -/
def AgreesUpToReport (a b : State) : Prop :=
  a.phase = b.phase ∧ a.scan = b.scan ∧ a.shapes = b.shapes ∧ a.prevZero = b.prevZero ∧
    a.stopStamp = b.stopStamp ∧
    (a.prevReport = b.prevReport ∨
      (a.prevReport = .source ∧ b.prevReport = .normal ∧ a.prevZero = false ∧
        (a.phase = .active ∨ a.phase = .finalized)))

/-- What the node reacts to, with the command without a clock reading
beside the events of the model. -/
inductive MixedEvent where
  /-- An event of the model (`step`). -/
  | ev (e : Event)
  /-- A command that arrived without a valid clock reading
  (`stepNoClock`). -/
  | noClock (v : Twist)

/-- The state after one event of either kind. -/
def mixedStep (cfg : Config) (st : State) : MixedEvent → State
  | .ev e => (step cfg st e).1
  | .noClock v => (stepNoClock st v).1

/-- The events of the model that stand for a mixed sequence run from the
state `a`: every processed no-clock command (active phase, finite) becomes
`deactivate, activate`; every other no-clock command is dropped; the events
of the model stay. Which no-clock commands are processed depends on the
state they arrive in, hence the argument `a`. -/
def substNoClock (cfg : Config) : State → List MixedEvent → List Event
  | _, [] => []
  | a, .ev e :: l => e :: substNoClock cfg (step cfg a e).1 l
  | a, .noClock v :: l =>
    (if a.phase = .active ∧ v.finite = true then [.deactivate, .activate] else []) ++
      substNoClock cfg (stepNoClock a v).1 l

end ROSlean.CollisionMonitor
