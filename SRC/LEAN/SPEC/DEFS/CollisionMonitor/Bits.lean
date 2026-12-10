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
(the pattern without its sign bit, `b % 2³¹`) with the sign applied (the sign
bit is `b / 2³¹`). Meaningful when the pattern is not NaN. Written out on the
pattern, so that it does not depend on any function of the program. -/
def f32Value (b : Nat) : Int :=
  if (b / 0x80000000) % 2 == 1 then -(magVal 23 (b % 0x80000000) : Int)
  else (magVal 23 (b % 0x80000000) : Int)

end ROSlean.CollisionMonitor
