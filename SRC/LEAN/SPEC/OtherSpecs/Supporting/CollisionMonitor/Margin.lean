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
# Supporting specs: `CollisionMonitor.Margin`

A *supporting spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the main specs are in
`MainSpecs`. Each statement below is proved in
`ROSlean.CollisionMonitor.Margin` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.OtherSpecs.Supporting.CollisionMonitor.Margin`.
-/

namespace ROSlean.CollisionMonitor.Margin.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI
open ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- SUPPORTING SPEC. `coordMm` is the value in millimetres, truncated toward
zero and saturated. -/
def coordMm_eq_truncReal : Prop :=
  ∀ (b : Nat) (hf : F64.finite b = true),
    coordMm b = truncReal (sval64 b * 1000)

/-- SUPPORTING SPEC. **A scan coordinate moves by less than 1 mm, toward
zero.** For a finite coordinate that does not saturate, the model's millimetre
value is within 1 mm of the value the shim handed over. -/
def coordMm_sub_lt : Prop :=
  ∀ (b : Nat) (hf : F64.finite b = true) (h : (coordMm b).natAbs < coordLimit),
    |sval64 b * 1000 - ((coordMm b : ℤ) : ℝ)| < 1

/-- SUPPORTING SPEC. A scan point is within 1 mm, on each axis, of the point
the shim handed over, unless it saturates. -/
def scanPointMm_sub_lt : Prop :=
  ∀ (c : Coords)
      (hx : F64.finite c.1 = true)
      (hy : F64.finite c.2 = true)
      (hsx : (scanPointMm c).x.natAbs < coordLimit)
      (hsy : (scanPointMm c).y.natAbs < coordLimit),
    |sval64 c.1 * 1000 - ((scanPointMm c).x : ℝ)| < 1 ∧
      |sval64 c.2 * 1000 - ((scanPointMm c).y : ℝ)| < 1

/-- SUPPORTING SPEC. Below 1024 m the magnitude in millimetres is the exact
product rounded to the nearest integer, a half up. -/
def vertexMagMm_eq : Prop :=
  ∀ (b : Nat) (h : F64.expField b < 1033),
    vertexMagMm b =
      (2 * (F64.mant b * 2 ^ F64.shift b * 1000) + 2 ^ F64.bias) / (2 * 2 ^ F64.bias)

/-- SUPPORTING SPEC. **A vertex coordinate that is not finite is never within
the limit** (ND6): if the millimetre value is below `coordLimit`, the pattern
denotes a finite number below 1024 m. -/
def vertexCoordMm_finite_of_lt : Prop :=
  ∀ (b : Nat) (h : (vertexCoordMm b).natAbs < coordLimit),
    F64.expField b < 1033 ∧ F64.finite b = true

/-- SUPPORTING SPEC. **A vertex moves by at most half a millimetre.** A vertex
coordinate within the coordinate limit is within 1/2 mm of the value the shim
handed over. -/
def vertexCoordMm_sub_le : Prop :=
  ∀ (b : Nat) (h : (vertexCoordMm b).natAbs < coordLimit),
    |sval64 b * 1000 - ((vertexCoordMm b : ℤ) : ℝ)| ≤ 1 / 2

/-- SUPPORTING SPEC. A vertex that `placeVerts` accepts is within 1/2 mm, on
each axis, of the vertex the shim handed over, and both its coordinates are
finite. -/
def vertexPointMm_sub_le : Prop :=
  ∀ (v : Coords) (h : (vertexPointMm v).inRange (coordLimit - 3) = true),
    |sval64 v.1 * 1000 - ((vertexPointMm v).x : ℝ)| ≤ 1 / 2 ∧
      |sval64 v.2 * 1000 - ((vertexPointMm v).y : ℝ)| ≤ 1 / 2

/-- SUPPORTING SPEC. **The margin covers any displacement within its budget.**
Let `vs` be a list of vertex descriptions, `ex v` a real position of each
(millimetres) and `rnd v` an integer point within `dv` of it on each axis. Let
`q` be a point of the boundary of the real polygon (on the edge `e`, at
parameter `t`) and `p'` an integer point within `dp` of `q` on each axis. If
`2·(dv + dp)² ≤ 5`, that is `dv + dp ≤ 1.5811…`, the model counts `p'` as
inside the polygon of the rounded vertices. -/
def contains_of_close : Prop :=
  ∀ {α : Type}
      (vs : List α)
      (ex : α → ℝ × ℝ)
      (rnd : α → Point)
      (dv dp : ℝ)
      (hm : 2 * (dv + dp) ^ 2 ≤ 5)
      (hr : ∀ v ∈ vs, |(ex v).1 - (rnd v).x| ≤ dv ∧ |(ex v).2 - (rnd v).y| ≤ dv)
      (e : α × α)
      (he : e ∈ cyclicPairs vs)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = (ex e.1).1 + t * ((ex e.2).1 - (ex e.1).1))
      (hqy : q.2 = (ex e.1).2 + t * ((ex e.2).2 - (ex e.1).2))
      (p' : Point)
      (hpx : |q.1 - p'.x| ≤ dp)
      (hpy : |q.2 - p'.y| ≤ dp),
    (Shape.polygon (vs.map rnd)).contains p' = true

/-- SUPPORTING SPEC. **The pattern condition on an estimate, as a condition on
the number.** `approach_bad_claim_stop` speaks of a claim whose pattern is
above that of 1.0 or is the pattern 0. (1) Every pattern that denotes a
number above 1 or below 0, or is not finite, or denotes 0, is such a pattern.
(2) For a 64-bit pattern the converse holds: these are all of them. The
number is read with `sval64` (the program's `F64.neg`, `F64.mant`,
`F64.shift`, `F64.bias`) and "finite" with the program's `F64.isFinite`. -/
def one_lt_or_zero_iff : Prop :=
  (∀ c : Nat,
    (1 < sval64 c ∨ sval64 c < 0 ∨ F64.isFinite c = false ∨ sval64 c = 0) →
      (F64.one < c ∨ c = 0)) ∧
  (∀ c : Nat, c < 0x10000000000000000 → (F64.one < c ∨ c = 0) →
    (1 < sval64 c ∨ sval64 c < 0 ∨ F64.isFinite c = false ∨ sval64 c = 0))

end ROSlean.CollisionMonitor.Margin.Spec
