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
# Collision monitor: the program that actually runs on the robot

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. All other specs are about a mathematical
description of the monitor. The robot runs a compiled program that is fed raw
data by a surrounding program written in another language (C++). These specs
tie the two together: what the running program reports is what the description
says. Not covered: the surrounding C++ program itself, which reads sensors,
the clock and the settings.
-/

/-!
## The running program does what the description says

The link that makes every other spec apply to the real robot.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Create the monitor with accepted settings, then make any
sequence of requests of it, in any order: switch on or off, a new scan, a new
zone shape, a driving command, a driving command while the clock cannot be
read. These are all the requests the surrounding program makes of a running
monitor. Proved: (1) the answer the running program reports for the next
driving command is exactly the answer of the mathematical description for the
same sequence (for up to about four billion zones); (2) the same for the
next driving command that arrives while the clock cannot be read; (3) the
stage the program reports is 0, 1, 2 or 3 exactly when the description is not
set up, set up but switched off, switched on, or shut down; (4) the fast
command call that the robot uses returns exactly what the plain one returns,
which only tests call; (5) the numbers an answer is reported with are always
from the agreed table: the kind is at most 6, the status code at most 5, and
an answer of kind 0 (send nothing) has status code 0 (no status message), so
the comparison in (1) and (2), which reads the numbers through outputOfCodes
(SPEC/DEFS/CollisionMonitor/FFI.lean), loses nothing the surrounding program
acts on; (6) what the monitor holds after the requests: its settings are the
recorded ones, what it remembers is exactly what the description remembers
after the same sequence, and there is one slot for a stored shape per zone.
Which settings are accepted and what 'the recorded ones' are:
settings_are_recorded_as_given.
'The description for the same sequence' is
describedState in SPEC/DEFS/CollisionMonitor/Fast.lean: from start-up, one
step of the description (step) for each thing a call hands over, and its
clockless step (stepNoClock) for each command without a clock reading. What
a call hands over is read from its bytes by the program;
request_data_is_read_as_written says what is proved about that.
clockless_commands_do_not_escape_the_other_guarantees relates sequences with
clockless commands to sequences without. -/
def running_program_answers_as_described : Prop :=
  (∀ (b : Builder)
      (rs : List Request)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = true)
      (hz : b.zones.length ≤ 2 ^ 32),
    let m := cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
      zoneVerts claims
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (step b.cfg (describedState b.cfg rs)
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = true),
    let m := cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (stepNoClock (describedState b.cfg rs)
        ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩).2) ∧
  (∀ (b : Builder) (rs : List Request) (hok : cmOk (cmNew b) = true),
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 0 ↔
      (describedState b.cfg rs).phase = .unconfigured) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 1 ↔
      (describedState b.cfg rs).phase = .inactive) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 2 ↔
      (describedState b.cfg rs).phase = .active) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 3 ↔
      (describedState b.cfg rs).phase = .finalized)) ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims) ∧
  (∀ (m : Monitor),
    cmOutKind m ≤ 6 ∧ cmOutReport m ≤ 5 ∧ (cmOutKind m = 0 → cmOutReport m = 0)) ∧
  (∀ (b : Builder) (rs : List Request) (hok : cmOk (cmNew b) = true),
    (rs.foldl Request.exec (cmNew b)).cfg = b.cfg ∧
      (rs.foldl Request.exec (cmNew b)).st = describedState b.cfg rs ∧
      (describedState b.cfg rs).shapes.length = b.cfg.zones.length)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: The data of a request reaches the description as it was
written, if the bytes are laid out the agreed way. Proved, for each kind of
call, what the description is told (Call.events, which
running_program_answers_as_described uses through describedState and
Request.told in SPEC/DEFS/CollisionMonitor/Fast.lean): (1) a switch request
with code 0, 1, 2, 3 or 4 is 'set up', 'switch on', 'switch off', 'clean up'
or 'shut down', and any other code is nothing at all; (2) a scan request
carries the time given, the stamp given (a negative stamp counts as 0), the
two range limits given, and the readings in order; (3) a zone-shape request
carries the zone number, the corners in order (or none if the 'has corners'
flag is 0) and whether the 'other frame' flag is non-zero; (4) a driving
command carries the time, the six numbers in the order linear x, y, z,
angular x, y, z, the positions in order (or none if the 'has positions' flag
is 0), for each zone its corners or none, and the estimates in order. The
agreed layout is the encoders in SPEC/DEFS/CollisionMonitor/FFI.lean
(encodeRanges, encodePairs, encodeZoneVerts, encodeClaims): every number
least significant byte first, 4 bytes per reading, 8 + 8 bytes per position
or corner, per zone a 4-byte count followed by its corners with the count
0xFFFFFFFF for 'none', 8 bytes per estimate. Each number must fit its field
and a zone must have fewer than 0xFFFFFFFF corners. Not proved: that the
surrounding C++ program writes the bytes this way. Its writers for readings,
positions and corners are tested in ros/roslean_collision_monitor/test
(smoke_conversions.cpp, smoke_transforms.cpp); its writers for the per-zone
corner lists and for the estimates have no test of their own. Nothing is said
here about bytes laid out any other way. A command without a clock reading has no bytes: its six numbers are
handed over directly. -/
def request_data_is_read_as_written : Prop :=
  (Call.events (.lifecycle 0) = [.configure] ∧ Call.events (.lifecycle 1) = [.activate] ∧
      Call.events (.lifecycle 2) = [.deactivate] ∧ Call.events (.lifecycle 3) = [.cleanup] ∧
      Call.events (.lifecycle 4) = [.shutdown] ∧
      ∀ t : UInt8, 4 < t → Call.events (.lifecycle t) = []) ∧
  (∀ (now : UInt64) (stamp : Int64) (rmin rmax : UInt32) (rs : List Nat)
      (h : ∀ r ∈ rs, r < 2 ^ 32),
    Call.events (.scan now stamp rmin rmax (encodeRanges rs)) =
      [.scan now.toNat
        { stamp := stamp.toInt.toNat, rangeMin := rmin.toNat, rangeMax := rmax.toNat,
          beams := rs.map (fun r => { range := r }) }]) ∧
  (∀ (zone : UInt32) (foreign hasVerts : UInt8) (cs : List Coords)
      (h : ∀ c ∈ cs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64),
    Call.events (.shape zone foreign hasVerts (encodePairs cs)) =
      [.shape zone.toNat (if hasVerts ≠ 0 then some cs else none) (foreign != 0)]) ∧
  (∀ (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (pts : List Coords) (zs : List (Option (List Coords))) (cl : List Nat)
      (hp : ∀ c ∈ pts, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64)
      (hz : ∀ z ∈ zs, ZoneEntryFits z)
      (hc : ∀ c ∈ cl, c < 2 ^ 64),
    Call.events (.cmd now lx ly lz ax ay az hasPoints (encodePairs pts) (encodeZoneVerts zs)
        (encodeClaims cl)) =
      [.cmd now.toNat ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩
        (if hasPoints ≠ 0 then some pts else none) zs cl])

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: With accepted settings, a zone-shape request stores the
shape exactly when the description accepts the message; with refused
settings it stores nothing; and the program reports truthfully whether it
stored the shape. Proved: (1) 'accepted' is reported exactly when the
settings were accepted and the message is one the description accepts
(shape_message_changes_only_its_own_zone (2) says which those are); (2) if
it is reported, exactly that zone's stored shape was replaced, nothing is
sent, and nothing else of the monitor changed: not the settings, not whether
they were accepted, not the error codes, not any other part of what it
remembers; (3) if it is not reported, nothing changed except that nothing is
pending to be sent and 'not accepted' is recorded; (4) after an accepted
request for a zone that has a slot among the stored shapes, the 'unusable
shape' flag for that zone is raised exactly when the request marked the zone
unusable; (5) at any time, 'accepted' reads the note the last shape request
left, and the 'unusable shape' flag for a zone is raised exactly when the
shape stored for it carries the mark. With accepted settings, after any
requests, the monitor's settings are the recorded ones, what it remembers is
what the description remembers after the same requests, and there is one
slot per zone (running_program_answers_as_described (6)), so (1) to (4)
speak of the description's situation and the condition in (4) holds for
every configured zone. The surrounding program asks both questions
right after a shape request; that no other request changes the 'accepted'
note is not proved (for the command without a clock reading it is:
after_the_clock_returns (4)). Read from the code, not proved: the data
of the request is read as request_data_is_read_as_written says (vertsOfRaw);
a zone number is used as it is (zone.toNat). -/
def shape_request_stores_and_reports_the_shape : Prop :=
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray),
    cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true ↔
      m.ok = true ∧ ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts)
        (foreign != 0) = some sh) ∧
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true),
    ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
      cmOnShape m zone foreign hasVerts verts =
        { m with st := { m.st with shapes := m.st.shapes.set zone.toNat (some sh) },
                 out := .silent, accepted := true }) ∧
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = false),
    cmOnShape m zone foreign hasVerts verts = { m with out := .silent, accepted := false }) ∧
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true)
      (hk : zone.toNat < m.st.shapes.length),
    cmShapeUnusable (cmOnShape m zone foreign hasVerts verts) zone = true ↔
      ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
        sh.unusable = true) ∧
  (∀ (m : Monitor) (zone : UInt32),
    cmShapeAccepted m = m.accepted ∧
      (cmShapeUnusable m zone = true ↔
        ∃ sh, m.st.shapes.getD zone.toNat none = some sh ∧ sh.unusable = true))

end ROSlean.CollisionMonitor.FFI.Spec

/-!
## Settings arrive intact

No setting is lost, reordered or reinterpreted on the way in.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Settings are recorded exactly as given. Proved: (1) a fresh
set of settings has no zones, the scanner check switched on and both time
limits 0, and is not yet acceptable; (2) a scanner request with accepted time
limits changes only the scanner's on/off flag, its time limit and the record
that the scanner was set; (3) a stop-repeat request with an accepted time
limit changes only that time limit; (4) a zone gets the shape, the required
number of points and the on/off flag given, and (5) its action from the action
code: 1 is slowdown by the factor given, 2 is approach (stored with the
estimate 0; zones_tested_are_the_configured_zones says how a command's
estimate takes its place), and any other code is stop; (6) a circle request
with an accepted radius appends exactly one zone, a circle of the converted
radius, and changes nothing else; (7) a request for a polygon whose shape
arrives while running appends exactly one zone without a shape and changes
nothing else; (8) a polygon request followed by accepted corners appends
exactly one zone with exactly those corners, in order, and changes nothing
else; (9) the settings a monitor is created with are the zones in the order
added, the scanner's on/off flag and the two time limits, and nothing else;
(10) a monitor is created with exactly those settings, silent, and in the
start-up state; (11) the start-up state is: not set up, no scan stored, no
shape received for any zone, no stop on record and no status reported yet;
(12) if the monitor counts as acceptable, its settings pass the check that
later specs assume (Config.ok) and every zone passes the zone checks. What the
zone checks are, and that a refused value makes the settings refused:
bad_settings_are_never_accepted. Which values are accepted:
which_values_are_refused. What an accepted value is converted to: a time limit
in accepted_time_limit_is_used_as_given; a radius (at least 1 mm and less than
2 mm more than the number given) and a corner (within half a millimetre of the
number given, sign included) in rounding_errors_are_small_and_cautious. Read
from the code, not proved: the error codes a monitor is created with
(Builder.error, entryError), which the surrounding program uses for its
messages only, and that Config.ok is the zone checks for every zone (it is
defined so). -/
def settings_are_recorded_as_given : Prop :=
  (∀ (u : Unit),
    (builderNew u).cfg =
      { zones := [], sourceEnabled := true, sourceTimeout := 0, stopPubTimeout := 0 } ∧
    (builderNew u).error = 5) ∧
  (∀ (b : Builder)
      (enabled : UInt8)
      (node : UInt64)
      (hasOwn : UInt8)
      (own : UInt64)
      (t : Nat)
      (h : sourceTimeoutNs node.toNat (hasOwn != 0) own.toNat = some t),
    builderSetSource b enabled node hasOwn own =
      { b with sourceEnabled := enabled != 0, sourceTimeout := t, sourceSet := true }) ∧
  (∀ (b : Builder) (timeout : UInt64) (t : Nat) (h : timeoutNs timeout.toNat = some t),
    builderSetStopPubTimeout b timeout = { b with stopPubTimeout := t }) ∧
  (∀ (s : ZoneShape)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (n : Nat)
      (h : minPointsOfRaw mp.toInt = some n),
    zoneOfRaw s a r mp en =
      ({ shape := s, action := actionOfRaw a r, minPoints := n, enabled := en != 0 }, 0)) ∧
  (∀ (a : UInt8) (r : UInt64),
    actionOfRaw a r =
      if a = 1 then .slowdown r.toNat else if a = 2 then .approach 0 else .stop) ∧
  (∀ (b : Builder)
      (radius : UInt64)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (rmm : Nat)
      (h : radiusMm radius.toNat = some rmm),
    builderAddCircle b radius a r mp en =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.circle rmm)) a r mp en] }) ∧
  (∀ (b : Builder) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    builderAddTopicPolygon b a r mp en =
      { b with zones := b.zones ++ [zoneOfRaw .topic a r mp en] }) ∧
  (∀ (b : Builder)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (ps : List (UInt32 × UInt32))
      (vs : List Point)
      (h : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some),
    ps.foldl (fun b xy => builderAddVertex b xy.1 xy.2) (builderAddPolygon b a r mp en) =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.polygon vs)) a r mp en] }) ∧
  (∀ (b : Builder),
    b.cfg = { zones := b.zones.map (·.1), sourceEnabled := b.sourceEnabled,
              sourceTimeout := b.sourceTimeout, stopPubTimeout := b.stopPubTimeout }) ∧
  (∀ (b : Builder),
    cmNew b = { cfg := b.cfg, ok := b.error == 0, err := b.error,
                zoneErrs := b.zones.map entryError, st := State.init b.cfg, out := .silent,
                accepted := false }) ∧
  (∀ (cfg : Config),
    State.init cfg = { phase := .unconfigured, scan := none,
                       shapes := cfg.zones.map (fun _ => none), prevZero := false,
                       stopStamp := 0, prevReport := .normal }) ∧
  (∀ (b : Builder) (h : cmOk (cmNew b) = true),
    (cmNew b).cfg.ok = true ∧ ∀ z ∈ (cmNew b).cfg.zones, z.ok = true)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.Convert.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: An accepted time limit is used as the number of nanoseconds
it stands for. Proved: (1) the nanoseconds of an accepted time limit are its
value in seconds times 1000000000, up to one part in 2 to the power 53 and the
cut to a whole number of nanoseconds; (2) if the scanner has a time limit of
its own and the general one is accepted, the scanner's time limit is the
conversion of its own; (3) if it has none, the scanner's time limit is the
general one's nanoseconds passed through a second conversion (to seconds and
back, as upstream does with a default); (4) that second conversion changes a
number of nanoseconds by at most 3 such parts in 2 to the power 53 and the cut
to a whole number, so it can return a slightly different number, smaller or
larger. Tested, not proved: that the nanoseconds are exactly the number
upstream computes (one multiplication in floating point, then the cut); the
allowance of one part in 2 to the power 53 is there for the rounding of that
multiplication. Read from the code, not proved: the value of a time limit in
seconds is taken with val64 (SPEC/DEFS/CollisionMonitor/Convert.lean), which
is built from the program's own functions F64.mant, F64.shift and F64.bias;
that these read a number as the floating-point standard prescribes has to be
checked by reading them. -/
def accepted_time_limit_is_used_as_given : Prop :=
  (∀ (b n : Nat) (h : timeoutNs b = some n),
    (n : ℝ) ≤ val64 b * 1000000000 * (1 + (2 : ℝ)⁻¹ ^ 53) ∧
      val64 b * 1000000000 * (1 - (2 : ℝ)⁻¹ ^ 53) < (n : ℝ) + 1) ∧
  (∀ (node own n : Nat) (h : timeoutNs node = some n),
    sourceTimeoutNs node true own = timeoutNs own) ∧
  (∀ (node own n : Nat) (h : timeoutNs node = some n),
    sourceTimeoutNs node false own = some (nsViaSeconds n)) ∧
  (∀ (ns : Nat),
    (nsViaSeconds ns : ℝ) ≤ (ns : ℝ) * (1 + (2 : ℝ)⁻¹ ^ 53) ^ 3 ∧
      (ns : ℝ) * (1 - (2 : ℝ)⁻¹ ^ 53) ^ 3 < (nsViaSeconds ns : ℝ) + 1)

end ROSlean.CollisionMonitor.Convert.Spec

/-!
## A shortcut that saves work

Working out positions is costly, so the surrounding program first asks whether
they will be needed.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Before a command, the program says how much data the answer
will need: none, zone shapes only, or everything. Proved, on the calls the
robot uses: (1) it always says one of the three; (2) with accepted settings,
after any sequence of requests, it asks for everything exactly when the
monitor is switched on, the command consists of ordinary numbers, the scanner
is enabled and a scan is stored that is not too old (its stamp plus the time
limit is not before now, or the time limit is 0); (3) a monitor whose
settings were refused always says 'none'; (4) when it says 'none', the
command call returns the same whatever data is handed over; (5) when it says
'zone shapes only', the command call returns the same whatever scan positions
are handed over; (6) with the scanner enabled and a time limit that is not 0,
a command handed over without scan positions gets the same result whatever
zone corners and estimates come with it (the surrounding program leaves these
out when it asked for everything but could not work out the positions).
'Switched on' and 'a scan is stored' are read off the
description for the same requests (describedState,
running_program_answers_as_described). Read from the code, not proved:
'ordinary numbers' is the program's Twist.finite
(ordinary_number_means_neither_infinite_nor_not_a_number says what is proved
about it). -/
def skipping_unneeded_work_changes_nothing : Prop :=
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64),
    cmCmdPlan m now lx ly lz ax ay az = 0 ∨ cmCmdPlan m now lx ly lz ax ay az = 1 ∨
      cmCmdPlan m now lx ly lz ax ay az = 3) ∧
  (∀ (b : Builder)
      (rs : List Request)
      (now lx ly lz ax ay az : UInt64)
      (hok : cmOk (cmNew b) = true),
    cmCmdPlan (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az = 3 ↔
      (describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true ∧
        b.cfg.sourceEnabled = true ∧
        ∃ s, (describedState b.cfg rs).scan = some s ∧
          ¬ (0 < b.cfg.sourceTimeout ∧ s.stamp + b.cfg.sourceTimeout < now.toNat)) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (h : cmOk m = false),
    cmCmdPlan m now lx ly lz ax ay az = 0) ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 0),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts' claims') ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts claims : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 1),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts claims) ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
      (he : m.cfg.sourceEnabled = true)
      (ht : m.cfg.sourceTimeout ≠ 0),
    cmOnCmdFast m now lx ly lz ax ay az 0 points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az 0 points' zoneVerts' claims')

end ROSlean.CollisionMonitor.FFI.Spec
