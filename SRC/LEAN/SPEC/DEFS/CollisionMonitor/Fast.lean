import ROSleanCore
import Mathlib.Tactic
import SPEC.DEFS.CollisionMonitor.FFI

/-!
# Definitions used by the specs: `CollisionMonitor.Fast`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Fast`; the names and namespaces are the same.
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

end ROSlean.CollisionMonitor.FFI
