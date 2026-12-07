import ROSleanCore
import Mathlib.Tactic
import SPEC.DEFS.CollisionMonitor.Convert

/-!
# Definitions used by the specs: `CollisionMonitor.Margin`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Margin`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor.Margin

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI
open ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert

/-- The number a finite binary64 pattern denotes. -/
noncomputable def sval64 (b : Nat) : ℝ := if F64.neg b = true then -val64 b else val64 b

/-- A real number truncated toward zero to an integer and saturated at
`±coordLimit`. -/
noncomputable def truncReal (r : ℝ) : ℤ :=
  if r < 0 then -((min coordLimit ⌊|r|⌋₊ : ℕ) : ℤ) else ((min coordLimit ⌊|r|⌋₊ : ℕ) : ℤ)

end ROSlean.CollisionMonitor.Margin
