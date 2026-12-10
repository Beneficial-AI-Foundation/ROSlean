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
ignores the broken part or falls back to stopping the robot. One caveat, kept
from the original: a laser reading that is not valid counts as free space, so
a scan whose stated shortest or longest range is 'not a number' shows no
obstacles at all (`what_a_valid_reading_is`).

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
refused, whatever other settings are given before or after it. Proved: (1) a
request that carries a refused value makes the settings refused, whether the
value is a time limit, a circle radius, a required number of points or a
polygon corner (which values are refused is stated exactly in
which_values_are_refused); (2) so does a corner given when there is no zone
before it or the zone before it is not a polygon; (3) so does never saying,
after starting from fresh settings, how the laser scanner should be checked:
this is refused rather than taken as 'no check'; (4) so does any zone that is
marked as carrying a refused value or that fails the zone checks; (5) a
polygon with a refused corner is so marked; (6) the zone checks are exactly
these: a circle has a radius of at most 1000000 mm, a polygon has at least 4
corners, each within 999997 mm of the robot along both axes, a zone whose
shape arrives while running has no shape to check, and a slowdown factor is
stored as a pattern below 2 to the power 63; (7) not everything is refused:
fresh settings followed by one scanner request with accepted time limits, and
nothing else, are accepted, so leaving out the stop-repeat time (it stays 0)
or having no zones is not a reason for refusal. Read from the code, not
proved: that a pattern below 2 to the power 63 is a number whose sign is not
set (the sign is the top bit of the 64), so not negative and not minus zero;
nothing else about the factor is checked here, and it may be 1 or more,
infinite or 'not a number'. Also read from the code: 'the zone before it is a
polygon' is the program's lastIsPolygon. Not covered: the defaults the C++
node fills in for parameters that are not set. -/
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
      (builderAddPolygon b a r mp en)).zones = b.zones ++ [ze] ∧ ze.2 ≠ 0) ∧
  (∀ (z : Zone),
    z.ok = true ↔
      (match z.shape with
        | .fixed (.circle r) => r ≤ 1000000
        | .fixed (.polygon vs) => 4 ≤ vs.length ∧
            ∀ v ∈ vs, -999997 ≤ v.x ∧ v.x ≤ 999997 ∧ -999997 ≤ v.y ∧ v.y ≤ 999997
        | .topic => True) ∧
      ∀ r, z.action = .slowdown r → r < 2 ^ 63) ∧
  (∀ (u : Unit)
      (enabled : UInt8)
      (node : UInt64)
      (hasOwn : UInt8)
      (own : UInt64)
      (t : Nat)
      (h : sourceTimeoutNs node.toNat (hasOwn != 0) own.toNat = some t),
    cmOk (cmNew (builderSetSource (builderNew u) enabled node hasOwn own)) = true)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Settings are accepted exactly when nothing on record speaks
against them and every zone passes the zone checks. The settings under
construction keep four records and a mark per zone (the fields sourceErr,
stopPubBad, sourceSet and stray of Builder, and the number stored with each
zone, in CODE/ROSleanCore/CollisionMonitorFFI.lean). Proved: (1) fresh
settings have no zones, no refused scanner time limit on record, no refused
stop-repeat time limit on record, no corner given to no polygon on record,
and the record that the scanner has not been set; (2) a monitor created from
any settings counts as acceptable exactly when no scanner time limit is on
record as refused, no stop-repeat time limit is on record as refused, the
scanner is on record as set, no corner is on record as given to no polygon,
and every zone is unmarked and passes the zone checks. What the zone checks
are: bad_settings_are_never_accepted (6). That a request with accepted values
leaves the four records as they are, except that a scanner request records
that the scanner was set, and that it adds its zone unmarked:
settings_are_recorded_as_given (2), (3), (4), (6), (7), (8). That every
request with a refused value, and a corner given to no polygon, ends in
refusal: bad_settings_are_never_accepted (1), (2). That a polygon with a
refused corner is marked: the same spec (5). Otherwise read from the code,
not proved: which record or mark such a request sets. -/
def settings_are_accepted_exactly_when : Prop :=
  (∀ (u : Unit),
    (builderNew u).zones = [] ∧ (builderNew u).sourceErr = 0 ∧
      (builderNew u).stopPubBad = false ∧ (builderNew u).sourceSet = false ∧
      (builderNew u).stray = false) ∧
  (∀ (b : Builder),
    cmOk (cmNew b) = true ↔
      b.sourceErr = 0 ∧ b.stopPubBad = false ∧ b.sourceSet = true ∧ b.stray = false ∧
        ∀ ze ∈ b.zones, ze.2 = 0 ∧ ze.1.ok = true)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: A monitor whose settings were refused never lets a command
through and never merely slows one. Proved, for the two command calls the
robot uses, after any sequence of requests and whatever the command, the scan
or the other data contain: (1) a driving command is answered with 'send zero'
if the monitor is switched on and with 'send nothing' otherwise, in both
cases without a status message; (2) the same for a driving command that
arrives while the clock cannot be read. 'Switched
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
      (if (describedState b.cfg rs).phase = .active then 4 else 0) ∧
    cmOutReport (cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints
        points zoneVerts claims) = 0) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = false),
    cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) =
      (if (describedState b.cfg rs).phase = .active then 4 else 0) ∧
    cmOutReport (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 0)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.Convert.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Exactly which values are refused. Proved: (1) the value of
a polygon corner is refused exactly when one of its two coordinates is not an
ordinary number (it is infinite or 'not a number'); (2) a circle radius is
refused exactly when it is not an ordinary number or its size, without the
sign, times 1000 is more than 999999 (more than 999999 mm; the stored number
nearest to 999.999 m is slightly more than that and is refused); (3) a time limit
is accepted exactly when it is an ordinary number, not negative (minus zero is
allowed), and below 9200000000 seconds; (4) the scanner's time limit is
refused exactly when the general one is, or when it has its own and that one
is; (5) a required number of points is accepted exactly when it fits a 32-bit
whole number, and a negative one then counts as 0. What a refused value leads
to, and how a polygon can be refused as a whole: bad_settings_are_never_accepted.
What an accepted time limit is converted to: accepted_time_limit_is_used_as_given.
Read from the code, not proved: 'ordinary number', 'negative', 'size' and
'below 9200000000' are taken here with the program's own functions for stored
numbers (F32.finite, F64.finite, F64.neg, F64.mant, and val64 in
SPEC/DEFS/CollisionMonitor, which is built from F64.mant, F64.shift and
F64.bias). That these read a number as the floating-point standard prescribes
has to be checked by reading them. -/
def which_values_are_refused : Prop :=
  (∀ (x y : UInt32),
    vertexOfRaw x y = none ↔ F32.finite x.toNat = false ∨ F32.finite y.toNat = false) ∧
  (∀ (b : Nat),
    radiusMm b = none ↔ F64.finite b = false ∨ 999999 < val64 b * 1000) ∧
  (∀ (b : Nat),
    (timeoutNs b).isSome = true ↔
      F64.finite b = true ∧ (F64.neg b = true → F64.mant b = 0) ∧ val64 b < 9200000000) ∧
  (∀ (node : Nat) (hasOwn : Bool) (own : Nat),
    sourceTimeoutNs node hasOwn own = none ↔
      timeoutNs node = none ∨ (hasOwn = true ∧ timeoutNs own = none)) ∧
  (∀ (v : Int) (n : Nat),
    minPointsOfRaw v = some n ↔ -2 ^ 31 ≤ v ∧ v ≤ 2 ^ 31 - 1 ∧ n = v.toNat)

end ROSlean.CollisionMonitor.Convert.Spec

/-!
## Faulty laser readings

A laser scan is a list of distance readings. Some may be faulty.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A laser reading that is not valid never changes the answer
to a command. 'Not valid' covers a faulty reading and one outside the
scanner's stated range: what_a_valid_reading_is. Proved: (1) for a command
that hands over one position per reading of the stored scan, deleting the
readings that are not valid from the scan, together with their positions,
leaves the monitor's answer exactly the same, the zone shapes handed over and
the approach estimates being the same; (2) under the same conditions it also
leaves everything the monitor remembers afterwards the same, apart from the
stored scan itself; (3) deleting one reading that is not valid, with its
position, leaves the obstacle points the same; (4) the obstacle points of a
scan are exactly the positions handed over for its valid readings, each
cut to whole millimetres; (5) so there are never more points than valid
readings; (6) with one position per reading, a scan has no points exactly
when it has no valid reading. A later command sees the stored scan, so after
(2) its answer is the same only if its positions are thinned out in the same
way; that is (1) again, not a separate statement. How far the cut moves a
point: rounding_errors_are_small_and_cautious (1) to (3). When the obstacle points of
the stored scan are the ones tested: points_tested_are_the_scans_valid_readings.
The approach estimates are worked out from the scan by the surrounding
program; that they do not depend on readings that are not valid is not
covered here. Read from the code, not proved: 'one position per reading' is
the program's Scan.fits; 'the obstacle points of a scan' is its Scan.points,
of which (4) says what is in it and (3) and (5) what order and number allow;
the cut to whole millimetres is scanPointMm. -/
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
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s : Scan)
      (c : List Coords)
      (h : s.fits c = true),
    { (step cfg
        { st with scan := some { s with
            beams := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.fst } }
        (.cmd now v
          (some (((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.snd))
          zoneVerts claims)).1 with scan := some s } =
      (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).1) ∧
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
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert ROSlean.CollisionMonitor.FFI

/-- PRIMARY SPEC: Positions are capped at 1 kilometre from the robot in each
direction, and with accepted settings every zone a command is tested against
lies within that distance, so a point at or beyond the cap changes no
decision. Proved: (1) a point at 1000000 mm or more from the robot along
either axis is inside no shape that lies within the limit, that is, no circle
of radius at most 1000000 mm and no polygon whose corners are all at most
999997 mm from the robot along both axes; (2) every zone among zones whose
shapes all lie within the limit is triggered exactly as before, and demands
the same, when the points more than 999999 mm from the robot along either
axis are removed (zone_is_triggered_exactly_when and what_a_zone_demands say
what these are; answer_rule builds the answer from them); (3) with accepted
settings, after any sequence of requests (commands without a clock reading
included), the zones a command is tested against all lie within the limit,
whatever corners and estimates the command hands over; this includes a shape
received while running, which may be a triangle; (4) every obstacle position
is at most 1000000 mm from the robot along each axis; (5) 'at most n from the
robot along each axis', as used in (2) and (4), is the program's
Point.inRange, and means exactly that; (6) the cap, coordLimit, is 1000000.
'The zones a command is tested against' is liveConfig
(zones_tested_are_the_configured_zones says what they are), on the
description for the same requests (describedState,
running_program_answers_as_described). Not covered: the estimates for
approach zones, which the surrounding program works out from the positions
before they are rounded. -/
def far_away_points_change_nothing : Prop :=
  (∀ (s : Shape)
      (p : Point)
      (hb : ShapeBounded s)
      (hfar : coordLimit ≤ p.x.natAbs ∨ coordLimit ≤ p.y.natAbs),
    s.contains p = false) ∧
  (∀ (cfg : Config) (hb : ZonesBounded cfg) (pts : List Point) (z : Zone) (hz : z ∈ cfg.zones),
    z.triggered (pts.filter (·.inRange (coordLimit - 1))) = z.triggered pts ∧
      z.demand (pts.filter (·.inRange (coordLimit - 1))) = z.demand pts) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hok : cmOk (cmNew b) = true),
    ZonesBounded (liveConfig b.cfg (describedState b.cfg rs) zoneVerts claims)) ∧
  (∀ (c : Coords),
    (scanPointMm c).inRange coordLimit = true) ∧
  (∀ (p : Point) (n : Nat),
    p.inRange n = true ↔ p.x.natAbs ≤ n ∧ p.y.natAbs ≤ n) ∧
  coordLimit = 1000000

end ROSlean.CollisionMonitor.Margin.Spec

