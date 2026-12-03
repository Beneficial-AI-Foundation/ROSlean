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

/-- The magnitude of a finite binary64 pattern. -/
noncomputable def val64 (b : Nat) : ℝ :=
  ((F64.mant b * 2 ^ F64.shift b : ℕ) : ℝ) / ((2 ^ F64.bias : ℕ) : ℝ)

/-- The magnitude of a finite binary32 pattern. -/
noncomputable def val32 (b : Nat) : ℝ :=
  ((F32.mant b * 2 ^ F32.shift b : ℕ) : ℝ) / ((2 ^ F32.bias : ℕ) : ℝ)

end ROSlean.CollisionMonitor.Convert
