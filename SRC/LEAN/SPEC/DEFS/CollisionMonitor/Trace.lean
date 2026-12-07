import ROSleanCore
import Mathlib.Tactic
import SPEC.DEFS.CollisionMonitor.Lifecycle

/-!
# Definitions used by the specs: `CollisionMonitor.Trace`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Trace`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The phase after a sequence of events. -/
def phaseAfter (p : Phase) (es : List Event) : Phase := es.foldl nextPhase p

/-- The scan in force after one event: a scan event replaces it while the
node is inactive or active (N4), a cleanup in the inactive phase discards it
(N7), nothing else touches it. -/
def scanAfter (p : Phase) (d : Option Scan) : Event → Option Scan
  | .scan _ s => if p = .inactive ∨ p = .active then some s else d
  | .cleanup => if p = .inactive then none else d
  | _ => d

/-- The scan in force after the sequence, from phase `p` and scan `d`: that
of the scan event received last while the node was inactive or active,
unless a cleanup followed it. The last *received*, whatever the stamps
say. -/
def lastScan : List Event → Phase → Option Scan → Option Scan
  | [], _, d => d
  | e :: es, p, d => lastScan es (nextPhase p e) (scanAfter p d e)

/-- The velocity published last before position `n` of the run from start-up
over `es` was a zero: some earlier command got a velocity action that yields
zero for it, and no velocity was published between it and position `n`. -/
def ZeroPublishedLast (cfg : Config) (es : List Event) (n : Nat) : Prop :=
  ∃ m now v scanPts zoneVerts claims o a, m < n ∧ es[m]? = some (.cmd now v scanPts zoneVerts
      claims) ∧
    (run cfg (State.init cfg) es).2[m]? = some o ∧ o.velocity = some a ∧
    a.yieldsZero v = true ∧
    ∀ j, m < j → j < n → ∀ o', (run cfg (State.init cfg) es).2[j]? = some o' → o'.velocity = none

end ROSlean.CollisionMonitor
