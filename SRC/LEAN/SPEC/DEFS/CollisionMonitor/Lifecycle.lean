import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Lifecycle`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Lifecycle`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The phase after an event (N2–N8). A transition that the current phase
does not allow changes nothing; `shutdown` leads to `finalized` from
everywhere; no other event changes the phase. -/
def nextPhase (p : Phase) : Event → Phase
  | .configure => if p = .unconfigured then .inactive else p
  | .activate => if p = .inactive then .active else p
  | .deactivate => if p = .active then .inactive else p
  | .cleanup => if p = .inactive then .unconfigured else p
  | .shutdown => .finalized
  | _ => p

/-- What every stored entry satisfies: at least three vertices, unless it is
the mark of an unusable message (ND6), and all vertices within the
coordinate limit of `Shape.ok`. -/
def ShapeOk (sh : TopicShape) : Prop :=
  (sh.unusable = false → 3 ≤ sh.current.length) ∧
    sh.current.all (·.inRange (coordLimit - 3)) = true

/-- **Lifecycle invariants.** What holds in every state reachable from
`State.init cfg` (`inv_init`, `inv_step`; over runs: `run_inv` in
`Trace.lean`):

* `quiet`: while the node is unconfigured or inactive, no zero is on record
  and the previous report is `normal`. (Not claimed for `finalized`: a node
  shut down from the active phase keeps these two fields as they were; they
  are never read again, `step_of_finalized`.)
* `empty`: while it is unconfigured, no scan and no shape is stored;
* `len`, `topic`: the shapes have one entry per zone, and an entry only
  at a topic zone;
* `ok`: every stored shape satisfies `ShapeOk`. -/
structure Inv (cfg : Config) (st : State) : Prop where
  quiet : st.phase = .unconfigured ∨ st.phase = .inactive →
    st.prevZero = false ∧ st.prevReport = .normal
  empty : st.phase = .unconfigured → st.scan = none ∧ ∀ o ∈ st.shapes, o = none
  len : st.shapes.length = cfg.zones.length
  topic : ∀ (k : Nat) (sh : TopicShape), st.shapes[k]? = some (some sh) →
    ∃ z : Zone, cfg.zones[k]? = some z ∧ z.shape = ZoneShape.topic
  ok : ∀ (k : Nat) (sh : TopicShape), st.shapes[k]? = some (some sh) → ShapeOk sh

end ROSlean.CollisionMonitor
