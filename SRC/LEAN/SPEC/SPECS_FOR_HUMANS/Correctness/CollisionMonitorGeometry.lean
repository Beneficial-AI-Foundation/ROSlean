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
rounded. These specs say that the rounding never causes an obstacle to be
missed: every zone is treated as very slightly larger than drawn, never
smaller.

A caveat on how numbers are read. These specs compare the whole millimetres
with "the number that was handed over". That number is taken with the
program's own functions for the sign and size of a stored floating-point
number (`sval64`, `val64`, `val32` in `SPEC/DEFS/CollisionMonitor`). That those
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
configured, calculated exactly, the monitor counts it as inside. This still
holds if the position the monitor is given is off by up to half a millimetre
in each direction from the true one.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias). That these read a number as the
floating-point standard prescribes has to be checked by reading them; the one
part that is proved is that the size before scaling agrees with the specs'
own definition (ordinary_number_means_neither_infinite_nor_not_a_number). -/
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
    (Shape.circle r).contains (scanPointMm c) = true)

end ROSlean.CollisionMonitor.Margin.Spec

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: A point on the edge of a polygon zone, or within the
rounding error of it, is counted as inside. Precisely: corners are rounded by
at most half a millimetre and points by less than one millimetre in each
direction, and any point that after this rounding is still that close to the
true edge counts as inside. This also holds when the positions handed to the
monitor differ slightly from the true ones (by up to 1/25 mm when the shape
arrives while running, 2/25 mm for a fixed shape). Not proved: that a point
well inside a polygon can only come to be counted as outside by first crossing
this covered edge; that step is argued in the project's documents.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias). That these read a number as the
floating-point standard prescribes has to be checked by reading them; the one
part that is proved is that the size before scaling agrees with the specs'
own definition (ordinary_number_means_neither_infinite_nor_not_a_number). -/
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
      (vs : List (ℝ × ℝ))
      (rnd : ℝ × ℝ → Point)
      (hr : ∀ v ∈ vs, |v.1 - (rnd v).x| ≤ 1 / 2 ∧ |v.2 - (rnd v).y| ≤ 1 / 2)
      (c : Coords)
      (hx : F64.finite c.1 = true)
      (hy : F64.finite c.2 = true)
      (hsx : (scanPointMm c).x.natAbs < coordLimit)
      (hsy : (scanPointMm c).y.natAbs < coordLimit)
      (e : (ℝ × ℝ) × (ℝ × ℝ))
      (he : e ∈ cyclicPairs vs)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = e.1.1 + t * (e.2.1 - e.1.1))
      (hqy : q.2 = e.1.2 + t * (e.2.2 - e.1.2))
      (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ)
      (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ),
    (Shape.polygon (vs.map rnd)).contains (scanPointMm c) = true) ∧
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
    (Shape.polygon (vs.map rnd)).contains p' = true) ∧
  (∀ (vs : List (ℝ × ℝ))
      (rnd : ℝ × ℝ → Point)
      (hr : ∀ v ∈ vs, |v.1 - (rnd v).x| ≤ 1 / 2 ∧ |v.2 - (rnd v).y| ≤ 1 / 2)
      (e : (ℝ × ℝ) × (ℝ × ℝ))
      (he : e ∈ cyclicPairs vs)
      (q : ℝ × ℝ)
      (t : ℝ)
      (ht0 : 0 ≤ t)
      (ht1 : t ≤ 1)
      (hqx : q.1 = e.1.1 + t * (e.2.1 - e.1.1))
      (hqy : q.2 = e.1.2 + t * (e.2.2 - e.1.2))
      (p' : Point)
      (hpx : |q.1 - p'.x| ≤ 1)
      (hpy : |q.2 - p'.y| ≤ 1),
    (Shape.polygon (vs.map rnd)).contains p' = true)

end ROSlean.CollisionMonitor.Margin.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor counts a point as inside a polygon exactly when
the standard test says so (a line drawn from the point to the right crosses
the polygon's edges an odd number of times, calculated without rounding error)
or the point is within the safety margin of an edge. For a plain rectangle the
test gives the expected result: every point strictly inside it is inside. -/
def inside_test_is_the_usual_one_plus_the_margin : Prop :=
  (∀ (vs : List Point) (p : Point),
    (Shape.polygon vs).contains p = true ↔
      ((edges vs).countP (fun e => crosses p e.1 e.2) % 2 = 1) ∨
      ∃ e ∈ edges vs, nearSegment p e.1 e.2 = true) ∧
  (∀ (p a b : Point),
    crosses p a b = true ↔
      ((p.y ≤ a.y) ↔ (b.y < p.y)) ∧
        (p.x : ℚ) < a.x + ((p.y : ℚ) - a.y) * ((b.x : ℚ) - a.x) / ((b.y : ℚ) - a.y)) ∧
  (∀ (x0 x1 y0 y1 : ℤ)
      (p : Point)
      (hx0 : x0 < p.x)
      (hx1 : p.x < x1)
      (hy0 : y0 < p.y)
      (hy1 : p.y < y1),
    insidePolygon [⟨x1, y1⟩, ⟨x1, y0⟩, ⟨x0, y0⟩, ⟨x0, y1⟩] p = true)

end ROSlean.CollisionMonitor.Spec

/-!
## How far rounding moves things

The size of each rounding step, which the guarantees above build on.
-/

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Converting incoming measurements to whole millimetres moves
them only slightly. A position (below the 1 kilometre cap) is cut short by
less than 1 mm and keeps its sign; the point of a laser reading is its two
positions, each converted this way. A corner of a configured polygon moves by
at most half a millimetre. A corner of a polygon received on a topic, if after
rounding it is at most 999,997 mm from the origin along each axis, came from
ordinary numbers and moved by at most half a millimetre along each axis. A
circle's radius is taken without its sign, never exceeds the cap, and exceeds
the configured radius by less than 2 mm.
Read from the code, not proved: the number that a stored value stands for is
taken here with the program's own functions for the sign and size of a
64-bit number (sval64 and val64 in SPEC/DEFS/CollisionMonitor, built from
F64.neg, F64.mant, F64.shift and F64.bias). That these read a number as the
floating-point standard prescribes has to be checked by reading them; the one
part that is proved is that the size before scaling agrees with the specs'
own definition (ordinary_number_means_neither_infinite_nor_not_a_number).
The same goes for the 32-bit numbers of configured corners (val32, built from
F32.mant, F32.shift and F32.bias), of which no part is proved, and for the
sign test (F64.neg) and the 'not a number' test (F64.isNaN) that this spec
uses directly. -/
def rounding_errors_are_small_and_cautious : Prop :=
  (∀ (b : Nat) (hlt : (coordMm b).natAbs < coordLimit),
    val64 b * 1000 < |((coordMm b : ℤ) : ℝ)| + 1) ∧
  (∀ (b : Nat),
    (F64.neg b = false → 0 ≤ coordMm b) ∧
    (F64.neg b = true → F64.isNaN (b % 0x8000000000000000) = false → coordMm b ≤ 0)) ∧
  (∀ (b : Nat) (v : Int) (h : vertexMm b = some v),
    |(|(v : ℝ)| - val32 b * 1000)| ≤ 1 / 2) ∧
  (∀ (v : Coords)
      (h : (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997),
    F64.finite v.1 = true ∧ F64.finite v.2 = true) ∧
  (∀ (v : Coords)
      (h : (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997),
    |sval64 v.1 * 1000 - ((vertexPointMm v).x : ℝ)| ≤ 1 / 2 ∧
      |sval64 v.2 * 1000 - ((vertexPointMm v).y : ℝ)| ≤ 1 / 2) ∧
  (∀ (c : Coords),
    (scanPointMm c).x = coordMm c.1 ∧ (scanPointMm c).y = coordMm c.2) ∧
  (∀ (b : Nat),
 radiusMm (b % 0x8000000000000000) = radiusMm b) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r),
 r ≤ coordLimit) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r),
 (r : ℝ) < val64 b * 1000 + 2)

end ROSlean.CollisionMonitor.Margin.Spec
