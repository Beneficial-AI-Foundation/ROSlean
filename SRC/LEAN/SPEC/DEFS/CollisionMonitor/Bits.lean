import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Bits`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Bits`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The magnitude denoted by a sign-less pattern `m` in a binary format with
`w` fraction bits, in units of the smallest subnormal: exponent field
`m / 2^w`, fraction `m % 2^w`. For the pattern of an infinity this is the
power of two just above every finite magnitude, so the order still holds. -/
def magVal (w m : Nat) : Nat :=
  if m / 2 ^ w = 0 then m % 2 ^ w else (2 ^ w + m % 2 ^ w) * 2 ^ (m / 2 ^ w - 1)

/-- The number a binary32 pattern denotes, in units of 2⁻¹⁴⁹: the magnitude
with the sign applied. Meaningful when the pattern is not NaN.

The sign and the magnitude are read with the program's own functions
(`F32.neg`, `F32.mag` in `ROSleanCore`). A spec stated with `f32Value` follows
those functions: that they read a number as IEEE 754 prescribes is read from
the code, not proved. The primary spec that uses it says so in its
docstring. -/
def f32Value (b : Nat) : Int :=
  if F32.neg b then -(magVal 23 (F32.mag b) : Int) else (magVal 23 (F32.mag b) : Int)

end ROSlean.CollisionMonitor
