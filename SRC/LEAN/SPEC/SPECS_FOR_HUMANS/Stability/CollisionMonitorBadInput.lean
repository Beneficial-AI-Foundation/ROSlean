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
settings that make no sense and commands that are not numbers. In each case
the monitor ignores the broken part or falls back to stopping the robot.
(Laser readings that are not numbers, points far away and the exact rules for
refusing settings are in `SPEC/FURTHER_SPECS/Stability/CollisionMonitorBadInput.lean`.) One caveat, kept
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
