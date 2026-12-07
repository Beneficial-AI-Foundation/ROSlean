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
# Secondary specs: `CollisionMonitor.Fast`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Fast` under the same name, and the proof is tied to
this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Fast`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. **The one-pass points are the scan's points.** If `f i` is
the converted pair `g i` for every index, `Scan.pointsBy` gives `Scan.points`
under the coordinates `g 0, g 1, …`, one per reading. -/
def pointsBy_toList : Prop :=
  ∀ (s : Scan) (f : Nat → Point) (g : Nat → Coords) (hf : ∀ i, f i = scanPointMm (g i)),
    (s.pointsBy f).toList = s.points ((List.range s.beams.length).map g)

/-- SECONDARY SPEC. **`sourcePointsBy` is `sourcePoints`** under the
coordinates `g 0, …, g (n - 1)`, or none. -/
def sourcePointsBy_eq : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (n : Option Nat)
      (f : Nat → Point)
      (g : Nat → Coords)
      (hf : ∀ i, f i = scanPointMm (g i)),
    sourcePointsBy cfg st now n f =
      (sourcePoints cfg st now (n.map fun n => (List.range n).map g)).map List.toArray

/-- SECONDARY SPEC. **A point near a segment is near the segment's box.** If
`p` is within the margin of D4 (√5 mm) of the segment from `a` to `b`, then on
each axis it is at most 2 mm outside the range the two end points span. -/
def nearSegment_box : Prop :=
  ∀ (p a b : Point) (h : nearSegment p a b = true),
    min a.x b.x - 2 ≤ p.x ∧ p.x ≤ max a.x b.x + 2 ∧
      min a.y b.y - 2 ≤ p.y ∧ p.y ≤ max a.y b.y + 2

/-- SECONDARY SPEC. Every vertex is in the box of the vertices. -/
def boxOf_spec : Prop :=
  ∀ (vs : List Point) (v : Point) (hv : v ∈ vs),
    (boxOf vs).minX ≤ v.x ∧ v.x ≤ (boxOf vs).maxX ∧
      (boxOf vs).minY ≤ v.y ∧ v.y ≤ (boxOf vs).maxY

/-- SECONDARY SPEC. Both ends of an edge are vertices. -/
def mem_of_mem_edges : Prop :=
  ∀ (vs : List Point) (e : Point × Point) (he : e ∈ edges vs),
    e.1 ∈ vs ∧ e.2 ∈ vs

/-- SECONDARY SPEC. **The test that is skipped would have said "no".** A point
within the margin of the polygon's boundary is within 2 mm of the polygon's
bounding box. -/
def nearBoundary_near : Prop :=
  ∀ (vs : List Point) (p : Point) (h : nearBoundary vs p = true),
    (boxOf vs).near p = true

/-- SECONDARY SPEC. **A point outside the bounding box has an even number of
crossings**, so it is not inside by upstream's rule (R10). To the right of the
box, above it or below it there is no crossing at all; to the left of it every
edge that passes the point's height is crossed, and around a closed polygon
those are even in number. -/
def crossings_even_of_not_has : Prop :=
  ∀ (vs : List Point) (p : Point) (h : (boxOf vs).has p = false),
    (edges vs).countP (fun e => crosses p e.1 e.2) % 2 = 0

/-- SECONDARY SPEC. The polygon test with the edges and the box computed
beforehand is `Shape.contains`. -/
def containsEdges_eq : Prop :=
  ∀ (vs : List Point) (p : Point),
    containsEdges (edges vs) (boxOf vs) p = (Shape.polygon vs).contains p

/-- SECONDARY SPEC. Counting in an array with the shape prepared is counting
with `Shape.contains`. -/
def countIn_eq : Prop :=
  ∀ (s : Shape) (pts : Array Point),
    s.countIn pts = pts.toList.countP s.contains

/-- SECONDARY SPEC. **The fast count is the count.** -/
def countFast_eq : Prop :=
  ∀ (z : Zone) (pts : Array Point),
 z.countFast pts = z.count pts.toList

/-- SECONDARY SPEC. The fast test of whether a zone is triggered agrees with
the plain one. -/
def triggeredFast_eq : Prop :=
  ∀ (z : Zone) (pts : Array Point),
    z.triggeredFast pts = z.triggered pts.toList

/-- SECONDARY SPEC. The fast search for the first triggered stop zone agrees
with the plain one. -/
def firstStopFast_eq : Prop :=
  ∀ (cfg : Config) (pts : Array Point),
    firstStopFast cfg pts = firstStop cfg pts.toList

/-- SECONDARY SPEC. The fast search for the strongest slowdown agrees with the
plain one. -/
def bestSlowdownFast_eq : Prop :=
  ∀ (cfg : Config) (pts : Array Point),
    bestSlowdownFast cfg pts = bestSlowdown cfg pts.toList

/-- SECONDARY SPEC. **The fast zone decision is the zone decision.** -/
def zonesActionFast_eq : Prop :=
  ∀ (cfg : Config) (pts : Array Point),
    zonesActionFast cfg pts = zonesAction cfg pts.toList

/-- SECONDARY SPEC. **The fast command step is `step`.** For every
configuration, state, time and velocity: if `f i` is the converted pair `g i`
for every index, `stepCmdFast` returns the state and the output that `step`
returns for the command event carrying the coordinates `g 0, …, g (n - 1)` (or
none). -/
def stepCmdFast_eq : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (n : Option Nat)
      (f : Nat → Point)
      (g : Nat → Coords)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hf : ∀ i, f i = scanPointMm (g i)),
    stepCmdFast cfg st now v n f zoneVerts claims =
      step cfg st (.cmd now v (n.map fun n => (List.range n).map g) zoneVerts claims)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- SECONDARY SPEC. The machine word read from eight bytes is the pattern
`u64At` reads. -/
def word64At_toNat : Prop :=
  ∀ (a : ByteArray) (o : Nat),
 (word64At a o).toNat = u64At a o

/-- SECONDARY SPEC. The magnitude computed on a machine word is `coordMagMm`
of the pattern. -/
def coordMagMm64_toNat : Prop :=
  ∀ (mag : UInt64),
 (coordMagMm64 mag).toNat = coordMagMm mag.toNat

/-- SECONDARY SPEC. **The conversion on a machine word is `coordMm`** of the
pattern. -/
def coordMm64_eq : Prop :=
  ∀ (b : UInt64),
 coordMm64 b = coordMm b.toNat

/-- SECONDARY SPEC. Reading a coordinate straight from the byte array gives
the same millimetre value as decoding the 64-bit pattern first and converting
it. -/
def coordMmAt_eq : Prop :=
  ∀ (a : ByteArray) (o : Nat),
 coordMmAt a o = coordMm (u64At a o)

/-- SECONDARY SPEC. **The point read from the bytes is the model's point** of
the pair's coordinates. -/
def pointAt_eq : Prop :=
  ∀ (a : ByteArray) (i : Nat),
 pointAt a i = scanPointMm (pairAt a i)

/-- SECONDARY SPEC. **The fast command is `Monitor.apply`** on the command
event that carries the coordinate pairs of the array (or none) and the zone
vertices. -/
def applyCmdFast_eq : Prop :=
  ∀ (m : Monitor)
      (now : Nat)
      (v : Twist)
      (hasPoints : Bool)
      (points : ByteArray)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    m.applyCmdFast now v hasPoints points zoneVerts claims =
      m.apply
        (.cmd now v (if hasPoints then some (decodePairs points) else none) zoneVerts claims)

/-- SECONDARY SPEC. **The exported command call is `cmOnCmd`**, on every
monitor and for all arguments: the same state, the same output, every field. -/
def cmOnCmdFast_eq : Prop :=
  ∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims

/-- SECONDARY SPEC. **What C calls is what the theorems are about.** Each
exported call returns the monitor that the definition the theorems are stated
on returns (`Call.exec`), on every monitor; so does any sequence of calls. -/
def execFast_eq_exec : Prop :=
 Call.execFast = Call.exec

/-- SECONDARY SPEC. A sequence of calls has the same effect whether commands
take the fast path or the plain one. -/
def execFast_eq : Prop :=
  ∀ (m : Monitor) (cs : List Call),
    cs.foldl Call.execFast m = cs.foldl Call.exec m

end ROSlean.CollisionMonitor.FFI.Spec
