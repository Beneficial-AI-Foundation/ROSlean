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
data by a surrounding program written in another language (C++). The spec here
ties the two together: what the running program reports is what the description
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
