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
# Supporting specs: `CollisionMonitor.Convert`

A *supporting spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the main specs are in
`MainSpecs`. Each statement below is proved in
`ROSlean.CollisionMonitor.Convert` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.OtherSpecs.Supporting.CollisionMonitor.Convert`.
-/

namespace ROSlean.CollisionMonitor.Convert.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- SUPPORTING SPEC. A coordinate handed to the model is within `±coordLimit`,
whatever the pattern. -/
def coordMm_natAbs_le : Prop :=
  ∀ (b : Nat),
 (coordMm b).natAbs ≤ coordLimit

/-- SUPPORTING SPEC. **A point never moves away from the origin.** For a finite
coordinate, the magnitude of the model's millimetre value is at most the true
magnitude in millimetres. -/
def coordMm_abs_le : Prop :=
  ∀ (b : Nat) (hf : F64.finite b = true),
    |((coordMm b : ℤ) : ℝ)| ≤ val64 b * 1000

/-- SUPPORTING SPEC. **The model's radius covers the configured one**: it is at
least the true magnitude in millimetres, plus 1. -/
def radiusMm_ge : Prop :=
  ∀ (b r : Nat) (h : radiusMm b = some r),
 val64 b * 1000 + 1 ≤ (r : ℝ)

/-- SUPPORTING SPEC. A vertex coordinate is accepted exactly when it is a
finite number. -/
def vertexMm_isSome_iff : Prop :=
  ∀ (b : Nat),
 (vertexMm b).isSome = true ↔ F32.finite b = true

/-- SUPPORTING SPEC. A timeout that is not a finite number is refused. -/
def timeoutNs_of_not_finite : Prop :=
  ∀ (b : Nat) (h : F64.finite b = false),
 timeoutNs b = none

/-- SUPPORTING SPEC. A negative timeout is refused; only `-0.0` passes, as 0. -/
def timeoutNs_of_neg : Prop :=
  ∀ (b : Nat) (h : F64.neg b = true) (hm : F64.mant b ≠ 0),
    timeoutNs b = none

/-- SUPPORTING SPEC. A timeout of 9.2·10⁹ s or more is refused. -/
def timeoutNs_of_huge : Prop :=
  ∀ (b : Nat) (h : 9200000000 ≤ val64 b),
 timeoutNs b = none

end ROSlean.CollisionMonitor.Convert.Spec
