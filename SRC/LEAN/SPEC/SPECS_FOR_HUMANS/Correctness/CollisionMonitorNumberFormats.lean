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
# Collision monitor: reading numbers correctly

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. Computers store a number with a
fractional part as a pattern of bits (ones and zeros) in a standard format.
That format has special cases: two zeros (+0 and -0), infinity, and 'not a
number' (the result of a failed measurement or calculation). The monitor works
on the bit patterns directly; these specs say it reads them as the standard
prescribes.
-/

/-!
## Special values are read as the standard prescribes

Zero, infinity and 'not a number'.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A stored number is treated as zero exactly when it is +0 or
-0, that is, when its size is 0. A driving command counts as 'zero' exactly
when the three speeds that are passed on to the motors (forwards, sideways and
turning) are each +0 or -0. -/
def zero_means_plus_or_minus_zero : Prop :=
  (∀ (b : Nat) (h : b < 0x10000000000000000),
    F64.isZero b = true ↔ b = 0 ∨ b = 0x8000000000000000) ∧
  (∀ (b : Nat),
    F64.isZero b = true ↔ magVal 52 (b % 0x8000000000000000) = 0) ∧
  (∀ (v : Twist),
    v.planarZero = true ↔
      v.linX % 0x8000000000000000 = 0 ∧ v.linY % 0x8000000000000000 = 0 ∧
      v.angZ % 0x8000000000000000 = 0)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A slowdown or approach factor is stored as a bit pattern,
and the specs say 'below 1' by comparing patterns. A pattern compares below
the pattern of 1 exactly when its sign bit is clear and its size is below
that of 1.0, that is, when it stands for a number from plus zero up to, but
not including, 1. Minus zero, whose sign bit is set, does not count as below
1, and neither does any other negative number, an infinity or 'not a
number'. -/
def below_one_means_from_zero_up_to_one : Prop :=
  ∀ (r : Nat),
    r < F64.one ↔ r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Convert.Spec
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- PRIMARY SPEC: A driving command counts as made of ordinary numbers exactly
when none of its six numbers is infinite or 'not a number'. (Also proved here:
the two ways the proofs read the size of a stored number agree.) -/
def ordinary_number_means_neither_infinite_nor_not_a_number : Prop :=
  (∀ (v : Twist),
    v.finite = true ↔
      v.linX % 0x8000000000000000 < 0x7FF0000000000000 ∧
      v.linY % 0x8000000000000000 < 0x7FF0000000000000 ∧
      v.linZ % 0x8000000000000000 < 0x7FF0000000000000 ∧
      v.angX % 0x8000000000000000 < 0x7FF0000000000000 ∧
      v.angY % 0x8000000000000000 < 0x7FF0000000000000 ∧
      v.angZ % 0x8000000000000000 < 0x7FF0000000000000) ∧
  (∀ (m : Nat) (h : m < 0x8000000000000000),
    F64.mant m * 2 ^ F64.shift m = 2 * magVal 52 m)

end ROSlean.CollisionMonitor.Convert.Spec
