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
# Collision monitor: faulty input never causes misbehaviour

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. This file is about input that is broken:
laser readings that are not numbers, commands that are not numbers, settings
that make no sense, and raw data of the wrong size. In each case the monitor
ignores the broken part or falls back to stopping the robot; it never lets
broken input loosen its decision.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## Refused settings

Settings are checked when the monitor is created. A monitor whose settings
were refused must never let the robot move.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: If any setting is unusable, the whole set of settings is
refused, whatever other settings are given before or after it. Unusable means:
a time limit that is negative, not a number or too large; a circle radius that
is not a number or too large; a required number of points outside the range of
a 32-bit whole number; a polygon corner with a coordinate that is not a
number; a corner given when the zone before it is not a polygon; or never
saying how the laser scanner should be checked. Leaving something out never
counts as agreeing to a default. -/
def bad_settings_are_never_accepted : Prop :=
  (∀ (b : Builder) (cs : List BuilderCall) (h : ∃ c ∈ cs, c.Refused),
 cmOk (cmNew (cs.foldl BuilderCall.exec b)) = false) ∧
  (∀ (b : Builder)
      (pre post : List BuilderCall)
      (x y : UInt32)
      (h : lastIsPolygon (pre.foldl BuilderCall.exec b).zones = false),
    cmOk (cmNew ((pre ++ .addVertex x y :: post).foldl BuilderCall.exec b)) = false) ∧
  (∀ (u : Unit)
      (cs : List BuilderCall)
      (h : ∀ c ∈ cs, ∀ en node hasOwn own, c ≠ .setSource en node hasOwn own),
    cmOk (cmNew (cs.foldl BuilderCall.exec (builderNew u))) = false) ∧
  (∀ (b : Builder) (ze : Zone × UInt8) (hm : ze ∈ b.zones) (h : ze.2 ≠ 0 ∨ ze.1.ok = false),
 cmOk (cmNew b) = false) ∧
  (∀ (b : Builder)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (ps : List (UInt32 × UInt32))
      (h : ∃ xy ∈ ps, vertexOfRaw xy.1 xy.2 = none),
    ∃ ze, (ps.foldl (fun b xy => builderAddVertex b xy.1 xy.2)
      (builderAddPolygon b a r mp en)).zones = b.zones ++ [ze] ∧ ze.2 ≠ 0)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: A monitor whose settings were refused never lets a command
through and never merely slows one. Proved, for the two command calls the
robot uses, after any sequence of requests and whatever the command, the scan
or the other data contain: (1) a driving command is answered with 'send zero'
if the monitor is switched on and with 'send nothing' otherwise; (2) the same
for a driving command that arrives while the clock cannot be read. 'Switched
on' is the stage the description is in for the same requests (describedState
in SPEC/DEFS/CollisionMonitor/Fast.lean): a refused monitor follows the
switch requests like an accepted one. Not proved, done by the C++ node: the
node is written to fail its set-up step for such a monitor, so it is never
switched on; this is the safeguard if it were. -/
def refused_settings_mean_stop : Prop :=
  (∀ (b : Builder)
      (rs : List Request)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = false),
    cmOutKind (cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints
        points zoneVerts claims) =
      if (describedState b.cfg rs).phase = .active then 4 else 0) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = false),
    cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) =
      if (describedState b.cfg rs).phase = .active then 4 else 0)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.Convert.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Exactly which values are refused. A polygon corner is
refused exactly when one of its two coordinates is not an ordinary number (it
is infinite or 'not a number'). A radius that is not an ordinary number is
refused. A time limit is accepted only if it is an ordinary number, not
negative (minus zero is allowed), and below 9.2 billion seconds; the scanner's
time limit is refused whenever the general one is, or its own if it has one. A
required number of points is accepted exactly when it fits a 32-bit whole
number, and a negative one then counts as 0. Read from the code, not proved:
'ordinary number', 'negative' and 'below 9.2 billion' are taken here with the
program's own functions for stored numbers (F32.finite, F64.finite, F64.neg,
F64.mant, and val64 in SPEC/DEFS/CollisionMonitor, which is built from them).
That these read a number as the floating-point standard prescribes has to be
checked by reading them. -/
def which_values_are_refused : Prop :=
  (∀ (x y : UInt32),
    vertexOfRaw x y = none ↔ F32.finite x.toNat = false ∨ F32.finite y.toNat = false) ∧
  (∀ (b : Nat) (h : F64.finite b = false),
 radiusMm b = none) ∧
  (∀ (b : Nat) (h : (timeoutNs b).isSome = true),
    F64.finite b = true ∧ (F64.neg b = true → F64.mant b = 0) ∧ val64 b < 9200000000) ∧
  (∀ (node : Nat)
      (hasOwn : Bool)
      (own : Nat)
      (h : timeoutNs node = none ∨ (hasOwn = true ∧ timeoutNs own = none)),
    sourceTimeoutNs node hasOwn own = none) ∧
  (∀ (v : Int) (n : Nat),
    minPointsOfRaw v = some n ↔ -2 ^ 31 ≤ v ∧ v ≤ 2 ^ 31 - 1 ∧ n = v.toNat)

end ROSlean.CollisionMonitor.Convert.Spec

/-!
## Faulty laser readings

A laser scan is a list of distance readings. Some may be faulty.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A faulty laser reading never changes a decision. Only valid
readings become obstacle points, each at the position handed over for it, so
there are never more points than valid readings, and a scan with no valid
reading has no points at all. Deleting the faulty readings from a scan,
together with their positions, leaves the monitor's answer to a command
exactly the same. -/
def faulty_readings_are_ignored : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s : Scan)
      (c : List Coords)
      (h : s.fits c = true),
    (step cfg
        { st with scan := some { s with
            beams := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.fst } }
        (.cmd now v
          (some (((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.snd))
          zoneVerts claims)).2 =
      (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).2) ∧
  (∀ (stamp rangeMin rangeMax : Nat)
      (bs₁ bs₂ : List Beam)
      (b : Beam)
      (c₁ c₂ : List Coords)
      (x : Coords)
      (hlen : c₁.length = bs₁.length)
      (h : (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).validBeam b = false),
    (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).points (c₁ ++ x :: c₂) =
      (Scan.mk stamp rangeMin rangeMax (bs₁ ++ bs₂)).points (c₁ ++ c₂)) ∧
  (∀ (s : Scan) (c : List Coords) (p : Point),
    p ∈ s.points c ↔
      ∃ b x, (b, x) ∈ s.beams.zip c ∧ s.validBeam b = true ∧ scanPointMm x = p) ∧
  (∀ (s : Scan) (c : List Coords),
    (s.points c).length ≤ (s.beams.filter s.validBeam).length) ∧
  (∀ (s : Scan) (c : List Coords) (h : s.fits c = true),
    s.points c = [] ↔ ∀ b ∈ s.beams, s.validBeam b = false)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A laser reading is valid exactly when none of the reading
and the scanner's stated shortest and longest range is the special value 'not
a number', and the reading lies between those two ranges, ends included.
Infinity itself is not excluded: a reading of plus infinity is valid if the
stated longest range is plus infinity and the shortest is not 'not a number'.
'Not a number' is the program's own test (F32.isNaN). What that test is on the
stored bits is proved in the proof library (the theorem isNaN_iff: the pattern
without its sign bit is above that of infinity), but it is not part of any
primary spec. Read from the code, not proved: the number a stored value stands
for is taken with the program's own functions for the sign and size of a
32-bit number (f32Value in SPEC/DEFS/CollisionMonitor, built from F32.neg and
F32.mag). That these two read a number as the floating-point standard
prescribes has to be checked by reading them. -/
def what_a_valid_reading_is : Prop :=
  ∀ (s : Scan) (b : Beam),
    s.validBeam b = true ↔
      F32.isNaN s.rangeMin = false ∧ F32.isNaN b.range = false ∧ F32.isNaN s.rangeMax = false ∧
        f32Value s.rangeMin ≤ f32Value b.range ∧ f32Value b.range ≤ f32Value s.rangeMax

end ROSlean.CollisionMonitor.Spec

/-!
## Faulty commands

A driving command is six numbers (speeds along and around three axes).
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: With accepted settings, in any situation, a driving
command in which any of the six numbers is infinite or 'not a number' changes
nothing the monitor remembers, and nothing is sent for it. Proved for the
description: (1) for a command with a clock reading; (2) for a command that
arrives while the clock cannot be read. running_program_answers_as_described
ties the running program to the description for both. With refused settings
this does not hold: a switched-on monitor answers every command with a stop
(refused_settings_mean_stop). Read from the code, not proved: 'infinite or
not a number' is the program's Twist.finite
(ordinary_number_means_neither_infinite_nor_not_a_number says what is proved
about it). -/
def non_numeric_command_is_dropped : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (h : v.finite = false),
    step cfg st (.cmd now v scanPts zoneVerts claims) = (st, .silent)) ∧
  (∀ (st : State) (v : Twist) (h : v.finite = false), stepNoClock st v = (st, .silent))

end ROSlean.CollisionMonitor.Spec

/-!
## Extreme and malformed raw data

The surrounding program hands data to the monitor as raw bytes. Nothing about
their size or content is assumed.
-/

namespace ROSlean.CollisionMonitor.Margin.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Positions are capped at 1 kilometre from the robot in each
direction, and with accepted settings every zone lies strictly within that
distance. So a point at or beyond the cap is inside no zone, and removing such
points changes no decision. This covers zones whose shape arrives while the
robot is running, in every state the monitor can reach. -/
def far_away_points_change_nothing : Prop :=
  (∀ (s : Shape)
      (p : Point)
      (hok : s.ok = true)
      (hfar : coordLimit ≤ p.x.natAbs ∨ coordLimit ≤ p.y.natAbs),
 s.contains p = false) ∧
  (∀ (cfg : Config) (hok : cfg.ok = true) (pts : List Point),
    zonesAction cfg (pts.filter (·.inRange (coordLimit - 1))) = zonesAction cfg pts) ∧
  (∀ (cfg : Config)
      (st : State)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hinv : Inv cfg st)
      (hok : cfg.ok = true),
 ZonesBounded (liveConfig cfg st zoneVerts claims)) ∧
  (∀ (c : Coords),
 (scanPointMm c).inRange coordLimit = true)

end ROSlean.CollisionMonitor.Margin.Spec

