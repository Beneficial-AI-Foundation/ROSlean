import ROSleanCore
import Mathlib.Tactic
import SPEC.DEFS.CollisionMonitor.FFI
import SPEC.DEFS.CollisionMonitor.NoClock

/-!
# Definitions used by the specs: `CollisionMonitor.Fast`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Fast`; the names and namespaces are the same.
`Request` and what follows it were written for the specs (review 2, group 4).
-/

namespace ROSlean.CollisionMonitor.FFI

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- A call as C makes it: the command call is the exported one. -/
def Call.execFast (m : Monitor) : Call → Monitor
  | .lifecycle t => cmOnLifecycle m t
  | .scan now stamp rmin rmax a => cmOnScan m now stamp rmin rmax a
  | .shape zone foreign hasVerts verts => cmOnShape m zone foreign hasVerts verts
  | .cmd now lx ly lz ax ay az hasPoints points zoneVerts claims =>
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims

/-- One request the node makes of a running monitor: one of the four calls
of `Call`, or a driving command that arrives while the clock cannot be read
(`roslean_cm_on_cmd_no_clock`). These are all the exported calls the node makes
that change a monitor (the plain command call, `roslean_cm_on_cmd_reference`,
is made by tests only). -/
inductive Request where
  | call (c : Call)
  | cmdNoClock (linX linY linZ angX angY angZ : UInt64)

/-- Performs the request with the function exported to C. -/
def Request.exec (m : Monitor) : Request → Monitor
  | .call c => c.execFast m
  | .cmdNoClock lx ly lz ax ay az => cmOnCmdNoClock m lx ly lz ax ay az

/-- What the description is told for a request: the events of the call, or
a command without a clock reading that carries the six numbers of the
request, in the order linear x, y, z, angular x, y, z. -/
def Request.told : Request → List MixedEvent
  | .call c => c.events.map .ev
  | .cmdNoClock lx ly lz ax ay az =>
    [.noClock ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩]

/-- The state of the description after the requests `rs`, from start-up:
`step` for every event of a call and `stepNoClock` for every command without
a clock reading, in order. Not code of the program. -/
def describedState (cfg : Config) (rs : List Request) : State :=
  (rs.flatMap Request.told).foldl (mixedStep cfg) (State.init cfg)

end ROSlean.CollisionMonitor.FFI
