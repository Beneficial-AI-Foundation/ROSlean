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
# Collision monitor: is a point inside a zone?

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. Inside the verified part, all positions
are whole millimetres. The numbers that come in (with fractions) are therefore
rounded. These specs say how the rounding is kept from losing an obstacle:
a circle is treated as slightly larger than drawn, never smaller, and a band
of a little over 2 mm around every polygon edge counts as inside. Proved: a
point strictly inside a circle as configured is counted as inside, and so is
a point on a polygon's edge, also when its position is handed over with an
error of up to 1/25 mm (2/25 mm for a polygon from the settings). Not proved:
that a point well inside a polygon as configured is counted as inside after
rounding; the argument (rounding moves a corner by at most half a millimetre
and a point by less than one, which the band covers) is in the project's
documents, not in Lean.

A caveat on how numbers are read. These specs compare the whole millimetres
with "the number that was handed over". That number is taken with the
program's own functions for the sign and size of a stored floating-point
number (`sval64`, `val64`, `sval32`, `val32` in `SPEC/DEFS/CollisionMonitor`). That those
functions follow the floating-point standard is read from the code, not
proved; each spec below says so where it applies.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## Rounding never loses an obstacle

The headline guarantees, one for circles and one for polygons.
-/

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: If an obstacle point lies strictly inside a circular zone as
configured, calculated exactly, the monitor counts it as inside. Proved, for
an accepted radius (which_values_are_refused says which are) and a position
made of ordinary numbers: (1) this, for the position the monitor is given;
(2) the same if the position the monitor is given is off by up to half a
millimetre in each direction from the true one; (3) the circle test is
exactly this: the square of the distance from the robot, in whole
millimetres, is below the square of the radius in whole millimetres. So the
monitor counts nothing beyond the radius it uses; by how much that radius
exceeds the configured one (at least 1 mm, less than 2 mm) is in
rounding_errors_are_small_and_cautious.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias), and 'ordinary number' is the
program's F64.finite. That these read a number as the floating-point standard
prescribes has to be checked by reading them; the one part that is proved is
that the size before scaling is twice the specs' own reading of the pattern
(magVal, in ordinary_number_means_neither_infinite_nor_not_a_number). -/
def circle_never_misses_an_obstacle : Prop :=
  (∀ (br bx by' r : Nat)
      (hr : radiusMm br = some r)
      (hx : F64.finite bx = true)
      (hy : F64.finite by' = true)
      (hin : val64 bx ^ 2 + val64 by' ^ 2 < val64 br ^ 2),
    (Shape.circle r).contains ⟨coordMm bx, coordMm by'⟩ = true) ∧
  (∀ (δ : ℝ)
      (hδ : δ ≤ 1 / 2)
      (br r : Nat)
      (hr : radiusMm br = some r)
      (c : Coords)
      (hx : F64.finite c.1 = true)
      (hy : F64.finite c.2 = true)
      (ux uy : ℝ)
      (hux : |ux - sval64 c.1 * 1000| ≤ δ)
      (huy : |uy - sval64 c.2 * 1000| ≤ δ)
      (hin : ux ^ 2 + uy ^ 2 < (val64 br * 1000) ^ 2),
    (Shape.circle r).contains (scanPointMm c) = true) ∧
  (∀ (r : Nat) (p : Point),
    (Shape.circle r).contains p = true ↔ p.x ^ 2 + p.y ^ 2 < (r : Int) ^ 2)

end ROSlean.CollisionMonitor.Margin.Spec

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: A point on the edge of a polygon zone is counted as inside,
also when its position is handed over with a small error (up to 1/25 mm for a
shape that arrives while running, 2/25 mm for one from the settings). An
edge runs from one corner to the next, the last corner back to the first
included. Proved: (1) for a shape that arrives while running: take corners
known to within 1/25 mm of the numbers handed over, each at most 999997 mm
from the robot along both axes after rounding, and a point on an edge; an
obstacle whose position is handed over within 1/25 mm of that point (and is
below the cap of 1000000 mm) is counted as inside the polygon of the rounded
corners (refreshed_shape_has_the_positions_handed_over says that this is the
polygon the monitor uses); (2) for a shape from the settings: take a point on
an edge between corners exactly as the settings give them, sign included; an
obstacle whose position is handed over within 2/25 mm of that point (and is
below the cap of 1000000 mm) is counted as inside the polygon that the
polygon request and its corner requests build
(settings_are_recorded_as_given (8) says that it is this polygon); (3) the
fact behind both: if every corner is rounded by at most half a millimetre
along each axis, any whole-millimetre point within 1 mm along each axis of a
point on a true edge is inside the rounded polygon. Not proved: that a point
well inside a polygon as configured is counted as inside. The argument that it
can only come to be counted as outside by first crossing this covered edge is
in the project's documents, not in Lean.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias), and 'ordinary number' is the
program's F64.finite. That these read a number as the floating-point standard
prescribes has to be checked by reading them; the one part that is proved is
that the size before scaling is twice the specs' own reading of the pattern
(magVal, in ordinary_number_means_neither_infinite_nor_not_a_number).
The same goes for the 32-bit numbers of configured corners (sval32 and val32,
built from F32.neg, F32.mant, F32.shift and F32.bias), of which no part is
proved. The edges of a list of corners are cyclicPairs
(SPEC/DEFS/CollisionMonitor/Geometry.lean), which pairs each corner with the
one before it and the first with the last; that is read from that
definition. -/
def polygon_edge_is_covered_by_a_safety_margin : Prop :=
  (∀ (δ : ℝ)
      (hδ0 : 0 ≤ δ)
      (hδ : δ ≤ 1 / 25)
      (raw : List Coords)
      (hraw : ∀ v ∈ raw,
        (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997)
      (up : Coords → ℝ × ℝ)
      (hup : ∀ v ∈ raw, |(up v).1 - sval64 v.1 * 1000| ≤ δ ∧ |(up v).2 - sval64 v.2 * 1000| ≤ δ)
      (c : Coords)
      (hx : F64.finite c.1 = true)
      (hy : F64.finite c.2 = true)
      (hsx : (scanPointMm c).x.natAbs < coordLimit)
      (hsy : (scanPointMm c).y.natAbs < coordLimit)
      (e : Coords × Coords)
      (he : e ∈ cyclicPairs raw)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = (up e.1).1 + t * ((up e.2).1 - (up e.1).1))
      (hqy : q.2 = (up e.1).2 + t * ((up e.2).2 - (up e.1).2))
      (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ)
      (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ),
    (Shape.polygon (raw.map vertexPointMm)).contains (scanPointMm c) = true) ∧
  (∀ (δ : ℝ)
      (hδ0 : 0 ≤ δ)
      (hδ : δ ≤ 2 / 25)
      (ps : List (UInt32 × UInt32))
      (vs : List Point)
      (hvs : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some)
      (c : Coords)
      (hx : F64.finite c.1 = true)
      (hy : F64.finite c.2 = true)
      (hsx : (scanPointMm c).x.natAbs < coordLimit)
      (hsy : (scanPointMm c).y.natAbs < coordLimit)
      (e : (UInt32 × UInt32) × (UInt32 × UInt32))
      (he : e ∈ cyclicPairs ps)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = sval32 e.1.1.toNat * 1000 +
        t * (sval32 e.2.1.toNat * 1000 - sval32 e.1.1.toNat * 1000))
      (hqy : q.2 = sval32 e.1.2.toNat * 1000 +
        t * (sval32 e.2.2.toNat * 1000 - sval32 e.1.2.toNat * 1000))
      (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ)
      (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ),
    (Shape.polygon vs).contains (scanPointMm c) = true) ∧
  (∀ {α : Type}
      (vs : List α)
      (ex : α → ℝ × ℝ)
      (rnd : α → Point)
      (hr : ∀ v ∈ vs, |(ex v).1 - (rnd v).x| ≤ 1 / 2 ∧ |(ex v).2 - (rnd v).y| ≤ 1 / 2)
      (e : α × α)
      (he : e ∈ cyclicPairs vs)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = (ex e.1).1 + t * ((ex e.2).1 - (ex e.1).1))
      (hqy : q.2 = (ex e.1).2 + t * ((ex e.2).2 - (ex e.1).2))
      (p' : Point)
      (hpx : |q.1 - p'.x| ≤ 1)
      (hpy : |q.2 - p'.y| ≤ 1),
    (Shape.polygon (vs.map rnd)).contains p' = true)

end ROSlean.CollisionMonitor.Margin.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor counts a point as inside a polygon exactly when
the standard test says so or the point is within the safety margin of an edge.
Proved: (1) this, with the standard test being that a line drawn from the
point to the right crosses the polygon's edges an odd number of times; (2) the
line crosses an edge exactly when the edge's two ends lie on opposite sides
of the horizontal line through the point (an end exactly on that line counts
as above it) and the place where the edge meets that line is strictly to the
right of the point, calculated without rounding error; (3) a point is within
the safety margin of an edge exactly when some point of the edge is at a
distance whose square is at most 5 (so at most the square root of 5 mm, about
2.24 mm); (4) the edges the program walks are the list cyclicPairs; (5) a
check of (1) on an example: for a rectangle with its sides along the axes, a
line from any point strictly inside crosses an odd number of edges. Read from
the definition, not proved: cyclicPairs
(SPEC/DEFS/CollisionMonitor/Geometry.lean) pairs each corner with the one
before it and the first with the last, so the edges are the ones from each
corner to the next, the one from the last corner back to the first
included. -/
def inside_test_is_the_usual_one_plus_the_margin : Prop :=
  (∀ (vs : List Point) (p : Point),
    (Shape.polygon vs).contains p = true ↔
      ((edges vs).countP (fun e => crosses p e.1 e.2) % 2 = 1) ∨
      ∃ e ∈ edges vs, nearSegment p e.1 e.2 = true) ∧
  (∀ (p a b : Point),
    crosses p a b = true ↔
      ((p.y ≤ a.y) ↔ (b.y < p.y)) ∧
        (p.x : ℚ) < a.x + ((p.y : ℚ) - a.y) * ((b.x : ℚ) - a.x) / ((b.y : ℚ) - a.y)) ∧
  (∀ (p a b : Point),
    nearSegment p a b = true ↔
      ∃ t : ℝ, 0 ≤ t ∧ t ≤ 1 ∧
        ((p.x : ℝ) - (a.x + t * ((b.x : ℝ) - a.x))) ^ 2 +
          ((p.y : ℝ) - (a.y + t * ((b.y : ℝ) - a.y))) ^ 2 ≤ 5) ∧
  (∀ (vs : List Point), edges vs = cyclicPairs vs) ∧
  (∀ (x0 x1 y0 y1 : ℤ)
      (p : Point)
      (hx0 : x0 < p.x)
      (hx1 : p.x < x1)
      (hy0 : y0 < p.y)
      (hy1 : p.y < y1),
    (edges [⟨x1, y1⟩, ⟨x1, y0⟩, ⟨x0, y0⟩, ⟨x0, y1⟩]).countP
      (fun e => crosses p e.1 e.2) % 2 = 1)

end ROSlean.CollisionMonitor.Spec

/-!
## How far rounding moves things

The size of each rounding step, which the guarantees above build on.
-/

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Converting incoming measurements to whole millimetres moves
them only slightly, a position toward the robot and a radius upward. Proved:
(1) a position below the cap of 1000000 mm is cut short by less than 1 mm;
(2) a position that is an ordinary number is never moved away from zero; (3)
it keeps its sign; (4) a corner of a configured polygon, as accepted from the
settings, is within half a millimetre of the number given along each axis,
sign included; (5) a corner of a polygon received while running, if after
rounding it is at most 999997 mm from the robot along each axis, came from
ordinary numbers and (6) moved by at most half a millimetre along each axis;
(7) such a corner is within that limit after rounding whenever the numbers
handed over are at most 999997 mm in size; (8) the point of a laser reading
is its two positions, each converted as in (1) to (3); (9) a circle's radius
is taken without its sign, (10) never exceeds the cap of 1000000 mm, (11) is
at least 1 mm more than the configured radius and (12) less than 2 mm more.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias), and 'ordinary number' is the
program's F64.finite. That these read a number as the floating-point standard
prescribes has to be checked by reading them; the one part that is proved is
that the size before scaling is twice the specs' own reading of the pattern
(magVal, in ordinary_number_means_neither_infinite_nor_not_a_number).
The same goes for the 32-bit numbers of configured corners (sval32 and val32,
built from F32.neg, F32.mant, F32.shift and F32.bias), of which no part is
proved, and for the sign test (F64.neg) and the 'not a number' test
(F64.isNaN) that this spec uses directly. -/
def rounding_errors_are_small_and_cautious : Prop :=
  (∀ (b : Nat) (hlt : (coordMm b).natAbs < coordLimit),
    val64 b * 1000 < |((coordMm b : ℤ) : ℝ)| + 1) ∧
  (∀ (b : Nat) (hf : F64.finite b = true),
    |((coordMm b : ℤ) : ℝ)| ≤ val64 b * 1000) ∧
  (∀ (b : Nat),
    (F64.neg b = false → 0 ≤ coordMm b) ∧
    (F64.neg b = true → F64.isNaN (b % 0x8000000000000000) = false → coordMm b ≤ 0)) ∧
  (∀ (x y : UInt32) (p : Point) (h : vertexOfRaw x y = some p),
    |sval32 x.toNat * 1000 - (p.x : ℝ)| ≤ 1 / 2 ∧
      |sval32 y.toNat * 1000 - (p.y : ℝ)| ≤ 1 / 2) ∧
  (∀ (v : Coords)
      (h : (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997),
    F64.finite v.1 = true ∧ F64.finite v.2 = true) ∧
  (∀ (v : Coords)
      (h : (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997),
    |sval64 v.1 * 1000 - ((vertexPointMm v).x : ℝ)| ≤ 1 / 2 ∧
      |sval64 v.2 * 1000 - ((vertexPointMm v).y : ℝ)| ≤ 1 / 2) ∧
  (∀ (v : Coords)
      (hx : val64 v.1 * 1000 ≤ 999997)
      (hy : val64 v.2 * 1000 ≤ 999997),
    (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997) ∧
  (∀ (c : Coords),
    (scanPointMm c).x = coordMm c.1 ∧ (scanPointMm c).y = coordMm c.2) ∧
  (∀ (b : Nat),
    radiusMm (b % 0x8000000000000000) = radiusMm b) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r),
    r ≤ coordLimit) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r),
    val64 b * 1000 + 1 ≤ (r : ℝ)) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r),
    (r : ℝ) < val64 b * 1000 + 2)

end ROSlean.CollisionMonitor.Margin.Spec
