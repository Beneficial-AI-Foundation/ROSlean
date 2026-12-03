import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Geometry`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Geometry`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The cyclic list of pairs (previous element, element), starting with (last,
first). `edges` is this for points. -/
def cyclicPairs {α : Type} (vs : List α) : List (α × α) :=
  match vs.getLast? with
  | none => []
  | some l => (l :: vs).zip vs

/-- The shape lies within the coordinate limit: a circle's radius is at most
`coordLimit`, a polygon's vertices are at least 3 mm inside it. This is
`Shape.ok` without the count of vertices; the shape of a topic zone, which
may be a triangle (N33), satisfies it too. -/
def ShapeBounded (s : Shape) : Prop :=
  match s with
  | .circle r => r ≤ 1000000
  | .polygon vs => ∀ v ∈ vs, -999997 ≤ v.x ∧ v.x ≤ 999997 ∧ -999997 ≤ v.y ∧ v.y ≤ 999997

/-- Every zone that has a shape has one within the coordinate limit. -/
def ZonesBounded (cfg : Config) : Prop :=
  ∀ z ∈ cfg.zones, ∀ s, z.shape = .fixed s → ShapeBounded s

end ROSlean.CollisionMonitor
