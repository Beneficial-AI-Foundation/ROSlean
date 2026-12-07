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
# Secondary specs: `CollisionMonitor.Geometry`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Geometry` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Geometry`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. R9: a point is inside a circle zone iff its squared
distance from the origin is strictly below the squared radius. -/
def contains_circle_iff : Prop :=
  ∀ (r : Nat) (p : Point),
    (Shape.circle r).contains p = true ↔ p.x ^ 2 + p.y ^ 2 < (r : Int) ^ 2

/-- SECONDARY SPEC. **Safe direction for circles.** Let `(x, y)` be a point
strictly inside the circle of radius `R ≥ 0` (real numbers, millimetres). If
the model's radius `r` is at least `R` and the model's point `p` is no further
from each axis than `(x, y)` (truncation toward zero), then the model counts
`p` as inside. -/
def contains_circle_of_truncated : Prop :=
  ∀ (r : Nat)
      (p : Point)
      (R x y : ℝ)
      (hR0 : 0 ≤ R)
      (hR : R ≤ r)
      (hin : x ^ 2 + y ^ 2 < R ^ 2)
      (hx : |(p.x : ℝ)| ≤ |x|)
      (hy : |(p.y : ℝ)| ≤ |y|),
    (Shape.circle r).contains p = true

/-- SECONDARY SPEC. **The margin test is a distance test.** `nearSegment p a
b` holds iff some point of the closed segment from `a` to `b` is at squared
distance at most 5 mm² from `p`, i.e. iff `p` is at most √5 mm from the
segment. -/
def nearSegment_iff : Prop :=
  ∀ (p a b : Point),
    nearSegment p a b = true ↔
      ∃ t : ℝ, 0 ≤ t ∧ t ≤ 1 ∧
        ((p.x : ℝ) - (a.x + t * ((b.x : ℝ) - a.x))) ^ 2 +
          ((p.y : ℝ) - (a.y + t * ((b.y : ℝ) - a.y))) ^ 2 ≤ 5

/-- SECONDARY SPEC. **The margin covers the rounding (one edge).** Let `q` be
a point of the segment from `a` to `b` (real coordinates, millimetres). Let
`a'`, `b'` be integer points within `dv` of `a`, `b` on each axis, and `p'` an
integer point within `dp` of `q` on each axis, with `2·(dv + dp)² ≤ 5`. Then
`p'` is within the margin of the segment from `a'` to `b'`. -/
def nearSegment_of_close : Prop :=
  ∀ (p' a' b' : Point)
      (a b q : ℝ × ℝ)
      (t dv dp : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = a.1 + t * (b.1 - a.1))
      (hqy : q.2 = a.2 + t * (b.2 - a.2))
      (hax : |a.1 - a'.x| ≤ dv)
      (hay : |a.2 - a'.y| ≤ dv)
      (hbx : |b.1 - b'.x| ≤ dv)
      (hby : |b.2 - b'.y| ≤ dv)
      (hpx : |q.1 - p'.x| ≤ dp)
      (hpy : |q.2 - p'.y| ≤ dp)
      (hm : 2 * (dv + dp) ^ 2 ≤ 5),
 nearSegment p' a' b' = true

/-- SECONDARY SPEC. **A polygon zone does not reach beyond its vertices by 3
mm.** A point that is at least 3 mm beyond every vertex along one axis (to the
right, to the left, above or below) is not counted as inside: no odd number of
crossings, and not within the margin. The crossing rule and the margin
together therefore never claim a point outside the bounding box grown by 3 mm. -/
def contains_polygon_eq_false_of_beyond : Prop :=
  ∀ (vs : List Point)
      (p : Point)
      (h : (∀ v ∈ vs, v.x + 3 ≤ p.x) ∨ (∀ v ∈ vs, p.x + 3 ≤ v.x) ∨
      (∀ v ∈ vs, v.y + 3 ≤ p.y) ∨ (∀ v ∈ vs, p.y + 3 ≤ v.y)),
    (Shape.polygon vs).contains p = false

/-- SECONDARY SPEC. What `Shape.ok` requires. -/
def shape_ok_iff : Prop :=
  ∀ (s : Shape),
    s.ok = true ↔
      match s with
      | .circle r => r ≤ 1000000
      | .polygon vs => 4 ≤ vs.length ∧
          ∀ v ∈ vs, -999997 ≤ v.x ∧ v.x ≤ 999997 ∧ -999997 ≤ v.y ∧ v.y ≤ 999997

/-- SECONDARY SPEC. What `Config.ok` requires of each zone: a fixed circle's
radius is at most 1,000,000 mm; a fixed polygon has at least four vertices,
each within 999,997 mm of both axes; a slowdown ratio has its sign bit clear
(D5, D12, R10). A topic zone has no shape in the configuration. -/
def config_ok_iff : Prop :=
  ∀ (cfg : Config),
    cfg.ok = true ↔ ∀ z ∈ cfg.zones,
      z.shape.ok = true ∧ ∀ r, z.action = .slowdown r → r < 0x8000000000000000

/-- SECONDARY SPEC. **A saturated point is in no zone (D12).** If a shape lies
within the coordinate limit (`ShapeBounded`), a point with a coordinate of
magnitude `coordLimit` (1000 m) or more is not inside it: neither by the
circle test, nor by the crossing rule, nor by the margin. The model gives such
a point for a reading that is NaN, infinite or 1000 m or more away. -/
def contains_eq_false_of_far' : Prop :=
  ∀ (s : Shape)
      (p : Point)
      (hok : ShapeBounded s)
      (hfar : coordLimit ≤ p.x.natAbs ∨ coordLimit ≤ p.y.natAbs),
 s.contains p = false

/-- SECONDARY SPEC. **Saturated points do not change the action.** If every
zone lies within the coordinate limit, the zones answer as if the points with
a coordinate of magnitude `coordLimit` or more had been left out. -/
def zonesAction_filter_inRange' : Prop :=
  ∀ (cfg : Config) (hok : ZonesBounded cfg) (pts : List Point),
    zonesAction cfg (pts.filter (·.inRange (coordLimit - 1))) = zonesAction cfg pts

end ROSlean.CollisionMonitor.Spec
