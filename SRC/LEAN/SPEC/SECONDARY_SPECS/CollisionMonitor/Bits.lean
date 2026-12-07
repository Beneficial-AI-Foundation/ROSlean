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
# Secondary specs: `CollisionMonitor.Bits`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Bits` under the same name, and the proof is tied to
this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Bits`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. Magnitudes are ordered as their patterns. -/
def magVal_strictMono : Prop :=
  ∀ (w : Nat),
 StrictMono (magVal w)

/-- SECONDARY SPEC. Two patterns with the sign bit clear, neither NaN, compare
as their magnitude patterns. -/
def le_iff_of_nonneg : Prop :=
  ∀ (a b : Nat)
      (ha : F32.isNaN a = false)
      (hb : F32.isNaN b = false)
      (hna : F32.neg a = false)
      (hnb : F32.neg b = false),
    F32.le a b = true ↔ F32.mag a ≤ F32.mag b

/-- SECONDARY SPEC. **`F32.le` is `≤` on the denoted numbers.** For two
patterns that are not NaN, `F32.le a b` holds iff the number denoted by `a` is
at most the number denoted by `b`. This includes `-0 <= +0` and `+0 <= -0`
(both denote 0) and the infinities (which `f32Value` places beyond every
finite number). -/
def le_iff_value : Prop :=
  ∀ (a b : Nat) (ha : F32.isNaN a = false) (hb : F32.isNaN b = false),
    F32.le a b = true ↔ f32Value a ≤ f32Value b

/-- SECONDARY SPEC. A pattern is finite iff, without its sign bit, it lies
below the pattern of +∞. Bits above the 64th are ignored. -/
def isFinite_iff : Prop :=
  ∀ (b : Nat),
    F64.isFinite b = true ↔ b % 0x8000000000000000 < 0x7FF0000000000000

/-- SECONDARY SPEC. The pattern `F64.one` denotes 1.0: 2¹⁰⁷⁴ units of 2⁻¹⁰⁷⁴. -/
def magVal_one : Prop :=
 magVal 52 F64.one = 2 ^ 1074

/-- SECONDARY SPEC. **A ratio pattern below `F64.one` denotes a number in `[0,
1)`**, and conversely: `r < F64.one` iff the sign bit of `r` is clear (and no
higher bit is set) and the magnitude `r` denotes is below that of 1.0. -/
def lt_one_iff : Prop :=
  ∀ (r : Nat),
    r < F64.one ↔ r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074

end ROSlean.CollisionMonitor.Spec
