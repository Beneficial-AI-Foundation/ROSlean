import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Approach`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Approach`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The ratio an action applies to the command, as a bit pattern: that of
1.0 for `pass`, that of 0.0 for a stop. -/
def actionRatio : Action → Nat
  | .pass => F64.one
  | .slowdown _ r => r
  | .approach _ r => r
  | .stopZone _ => 0
  | .stopSource => 0

end ROSlean.CollisionMonitor
