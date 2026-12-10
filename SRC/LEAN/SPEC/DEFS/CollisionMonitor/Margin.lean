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

/-- The number a finite binary64 pattern denotes: `val64` with the sign.

The sign is read with the program's own `F64.neg`, and `val64` with the
program's `F64.mant`, `F64.shift` and `F64.bias`. A spec stated with `sval64`
follows those functions: that the sign test is right is read from the code,
not proved (see `val64`). -/
noncomputable def sval64 (b : Nat) : ℝ := if F64.neg b = true then -val64 b else val64 b

/-- A real number truncated toward zero to an integer and saturated at
`±coordLimit`. -/
noncomputable def truncReal (r : ℝ) : ℤ :=
  if r < 0 then -((min coordLimit ⌊|r|⌋₊ : ℕ) : ℤ) else ((min coordLimit ⌊|r|⌋₊ : ℕ) : ℤ)

end ROSlean.CollisionMonitor.Margin
