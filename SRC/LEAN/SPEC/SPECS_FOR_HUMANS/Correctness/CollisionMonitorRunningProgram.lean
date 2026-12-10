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
stage the program reports being in is the stage of the description; (4) the
fast command call that the robot uses returns exactly what the plain one
returns, which only tests call. 'The description for the same sequence' is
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
    cmPhase (rs.foldl Request.exec (cmNew b)) = phaseCode (describedState b.cfg rs).phase) ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims)

end ROSlean.CollisionMonitor.FFI.Spec

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: The data of a request reaches the description as it was
written, if the bytes are laid out the agreed way. Proved, for each kind of
call, what the description is told (Call.events, the term
running_program_answers_as_described is stated on): (1) a switch request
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
surrounding C++ program writes the bytes this way (ros/roslean_core tests it
in test_cm_ffi.cpp), and nothing is said here about bytes laid out any other
way. A command without a clock reading has no bytes: its six numbers are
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

/-- PRIMARY SPEC: After a zone-shape request, the program reports truthfully
whether it was accepted. If it was, exactly that zone's shape was replaced and
nothing else changed, and the 'unusable shape' flag is raised exactly when the
zone was marked unusable. If it was not, nothing changed. -/
def shape_request_reports_what_happened : Prop :=
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true),
    ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
      (cmOnShape m zone foreign hasVerts verts).st =
        { m.st with shapes := m.st.shapes.set zone.toNat (some sh) }) ∧
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = false),
    (cmOnShape m zone foreign hasVerts verts).st = m.st) ∧
  (∀ (m : Monitor)
      (zone : UInt32)
      (foreign hasVerts : UInt8)
      (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true)
      (hk : zone.toNat < m.st.shapes.length),
    cmShapeUnusable (cmOnShape m zone foreign hasVerts verts) zone = true ↔
      ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
        sh.unusable = true)

end ROSlean.CollisionMonitor.FFI.Spec

/-!
## Settings arrive intact

No setting is lost, reordered or reinterpreted on the way in.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor.Convert

/-- PRIMARY SPEC: Settings are recorded exactly as given. A fresh set of
settings has no zones and is not yet acceptable. Each setting request changes
only what it names. Zones are kept in the order they were added; a circle gets
the radius given, and a polygon gets exactly the corners given, in order. A
monitor starts out not set up and silent, with exactly those settings, and
counts as acceptable only if no setting was refused, in which case all its
zones are within the 1 kilometre cap. -/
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
    (builderSetSource b enabled node hasOwn own).cfg =
      { b.cfg with sourceEnabled := enabled != 0, sourceTimeout := t }) ∧
  (∀ (b : Builder) (timeout : UInt64) (t : Nat) (h : timeoutNs timeout.toNat = some t),
    (builderSetStopPubTimeout b timeout).cfg = { b.cfg with stopPubTimeout := t }) ∧
  (∀ (s : ZoneShape)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (n : Nat)
      (h : minPointsOfRaw mp.toInt = some n),
    zoneOfRaw s a r mp en =
      ({ shape := s, action := actionOfRaw a r, minPoints := n, enabled := en != 0 }, 0)) ∧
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
    (builderAddTopicPolygon b a r mp en).cfg.zones =
      b.cfg.zones ++ [(zoneOfRaw .topic a r mp en).1]) ∧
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
    cmNew b = { cfg := b.cfg, ok := b.error == 0, err := b.error,
                zoneErrs := b.zones.map entryError, st := State.init b.cfg, out := .silent,
                accepted := false }) ∧
  (∀ (b : Builder) (h : cmOk (cmNew b) = true),
 (cmNew b).cfg.ok = true)

end ROSlean.CollisionMonitor.FFI.Spec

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
are handed over. 'Switched on' and 'a scan is stored' are read off the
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
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts claims)

end ROSlean.CollisionMonitor.FFI.Spec
