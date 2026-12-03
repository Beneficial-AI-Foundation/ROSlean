import DEFS.CollisionMonitor.Approach
import DEFS.CollisionMonitor.Basic
import DEFS.CollisionMonitor.Bits
import DEFS.CollisionMonitor.Convert
import DEFS.CollisionMonitor.FFI
import DEFS.CollisionMonitor.Fast
import DEFS.CollisionMonitor.Geometry
import DEFS.CollisionMonitor.Lifecycle
import DEFS.CollisionMonitor.Margin
import DEFS.CollisionMonitor.NoClock
import DEFS.CollisionMonitor.Trace

set_option linter.unusedVariables false
set_option linter.style.longLine false

/-!
# Secondary specs: `CollisionMonitor.Convert`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Convert` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Convert`.
-/

namespace ROSlean.CollisionMonitor.Convert.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- SECONDARY SPEC. A coordinate handed to the model is within `±coordLimit`,
whatever the pattern. -/
def coordMm_natAbs_le : Prop :=
  ∀ (b : Nat),
 (coordMm b).natAbs ≤ coordLimit

/-- SECONDARY SPEC. **A point never moves away from the origin.** For a finite
coordinate, the magnitude of the model's millimetre value is at most the true
magnitude in millimetres. -/
def coordMm_abs_le : Prop :=
  ∀ (b : Nat) (hf : F64.finite b = true),
    |((coordMm b : ℤ) : ℝ)| ≤ val64 b * 1000

/-- SECONDARY SPEC. **The model's radius covers the configured one**: it is at
least the true magnitude in millimetres, plus 1. -/
def radiusMm_ge : Prop :=
  ∀ (b r : Nat) (h : radiusMm b = some r),
 val64 b * 1000 + 1 ≤ (r : ℝ)

/-- SECONDARY SPEC. A vertex coordinate is accepted exactly when it is a
finite number. -/
def vertexMm_isSome_iff : Prop :=
  ∀ (b : Nat),
 (vertexMm b).isSome = true ↔ F32.finite b = true

/-- SECONDARY SPEC. A timeout that is not a finite number is refused. -/
def timeoutNs_of_not_finite : Prop :=
  ∀ (b : Nat) (h : F64.finite b = false),
 timeoutNs b = none

/-- SECONDARY SPEC. A negative timeout is refused; only `-0.0` passes, as 0. -/
def timeoutNs_of_neg : Prop :=
  ∀ (b : Nat) (h : F64.neg b = true) (hm : F64.mant b ≠ 0),
    timeoutNs b = none

/-- SECONDARY SPEC. A timeout of 9.2·10⁹ s or more is refused. -/
def timeoutNs_of_huge : Prop :=
  ∀ (b : Nat) (h : 9200000000 ≤ val64 b),
 timeoutNs b = none

end ROSlean.CollisionMonitor.Convert.Spec
