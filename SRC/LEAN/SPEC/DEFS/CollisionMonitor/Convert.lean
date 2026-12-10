import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Convert`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Convert`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor.Convert

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- The magnitude of a finite binary64 pattern.

This definition reads the pattern with the program's own functions
(`F64.mant`, `F64.shift`, `F64.bias` in `ROSleanCore`). A spec stated with it
follows those functions: that they read a number as IEEE 754 prescribes is
read from the code, not proved. Proved: `F64.mant m * 2 ^ F64.shift m =
2 * magVal 52 m` for a sign-less pattern (primary spec
`ordinary_number_means_neither_infinite_nor_not_a_number`). Not proved: the
scale `F64.bias`. The primary specs that use it say so in their docstrings. -/
noncomputable def val64 (b : Nat) : ℝ :=
  ((F64.mant b * 2 ^ F64.shift b : ℕ) : ℝ) / ((2 ^ F64.bias : ℕ) : ℝ)

/-- The magnitude of a finite binary32 pattern.

Like `val64`, this reads the pattern with the program's own functions
(`F32.mant`, `F32.shift`, `F32.bias`); no part of that reading is proved. -/
noncomputable def val32 (b : Nat) : ℝ :=
  ((F32.mant b * 2 ^ F32.shift b : ℕ) : ℝ) / ((2 ^ F32.bias : ℕ) : ℝ)

end ROSlean.CollisionMonitor.Convert
