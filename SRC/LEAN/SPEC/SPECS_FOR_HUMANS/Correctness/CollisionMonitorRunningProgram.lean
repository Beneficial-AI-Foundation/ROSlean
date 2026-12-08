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

/-- PRIMARY SPEC: Create the monitor with accepted settings, then feed it any
sequence of requests (switch on or off, a new scan, a new zone shape, a
driving command) in any order. The answer the running program reports for the
next driving command, and the stage it reports being in, are exactly those of
the mathematical description for the same sequence of events. This holds for
the fast command path the robot actually uses (for up to about four billion
zones) as well as for the plain one. -/
def running_program_answers_as_described : Prop :=
  (∀ (b : Builder)
      (cs : List Call)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = true)
      (hz : b.zones.length ≤ 2 ^ 32),
    let m := cmOnCmdFast (cs.foldl Call.execFast (cmNew b)) now lx ly lz ax ay az hasPoints points
      zoneVerts claims
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (step b.cfg (run b.cfg (State.init b.cfg) (events cs)).1
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2) ∧
  (∀ (b : Builder)
      (cs : List Call)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = true),
    (cmOnCmd (cs.foldl Call.exec (cmNew b)) now lx ly lz ax ay az hasPoints points zoneVerts
        claims).out =
      (step b.cfg (run b.cfg (State.init b.cfg) (events cs)).1
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2) ∧
  (∀ (b : Builder) (cs : List Call) (hok : cmOk (cmNew b) = true),
    cmPhase (cs.foldl Call.exec (cmNew b)) =
      phaseCode (run b.cfg (State.init b.cfg) (events cs)).1.phase)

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
will need: none, zone shapes only, or everything. When it says 'none', the
answer is the same whatever data is handed over; when it says 'zone shapes
only', the answer does not depend on the scan positions. It asks for
everything exactly when the monitor is switched on, the command consists of
ordinary numbers, the scanner is enabled and a scan is stored that is not too
old. -/
def skipping_unneeded_work_changes_nothing : Prop :=
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist),
    cmdPlan cfg st now v = 0 ∨ cmdPlan cfg st now v = 1 ∨ cmdPlan cfg st now v = 3) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist),
    cmdPlan cfg st now v = 3 ↔
      st.phase = .active ∧ v.finite = true ∧ cfg.sourceEnabled = true ∧
        ∃ s, st.scan = some s ∧ ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now)) ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 0),
    cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints' points' zoneVerts' claims') ∧
  (∀ (m : Monitor)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts claims : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 1),
    cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints' points' zoneVerts claims)

end ROSlean.CollisionMonitor.FFI.Spec
