import Mathlib.Tactic
import ROSleanCore.CollisionMonitor

/-!
# Collision monitor: definitions used to state the specs

Moved here from `PROOF/ROSlean/CollisionMonitor/Bits.lean` (the number a bit
pattern denotes) and `PROOF/ROSlean/CollisionMonitor/Basic.lean` (the source
and the zone that wins), so that the specs can be stated without importing
proofs; the proofs import this file.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-! ## The number a bit pattern denotes -/

/-- The magnitude denoted by a sign-less pattern `m` in a binary format with
`w` fraction bits, in units of the smallest subnormal: exponent field
`m / 2^w`, fraction `m % 2^w`. For the pattern of an infinity this is the
power of two just above every finite magnitude, so the order still holds. -/
def magVal (w m : Nat) : Nat :=
  if m / 2 ^ w = 0 then m % 2 ^ w else (2 ^ w + m % 2 ^ w) * 2 ^ (m / 2 ^ w - 1)

/-- The number a binary32 pattern denotes, in units of 2⁻¹⁴⁹: the magnitude
with the sign applied. Meaningful when the pattern is not NaN. -/
def f32Value (b : Nat) : Int :=
  if F32.neg b then -(magVal 23 (F32.mag b) : Int) else (magVal 23 (F32.mag b) : Int)

/-! ## The points that are tested (R5 to R8, N22, N27) -/

/-- The command carries no coordinates that can be used for the stored scan:
none at all (the transform lookup failed or was not made, N27), or a list
that does not have one pair per reading (`Scan.fits`; never, with a shim that
works as specified). Vacuous if no scan is stored. -/
def NoScanPoints (st : State) (scanPts : Option (List Coords)) : Prop :=
  ∀ s c, st.scan = some s → scanPts = some c → s.fits c = false

/-- **The source is invalid** (R8, N27): it is enabled, its timeout is not
zero, and no scan is stored, or the stored scan's stamp is more than the
timeout before `now`, or the command carries no usable coordinates for it. -/
def SourceInvalid (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords)) : Prop :=
  cfg.sourceEnabled = true ∧ 0 < cfg.sourceTimeout ∧
    (st.scan = none ∨ (∃ s, st.scan = some s ∧ s.stamp + cfg.sourceTimeout < now) ∨
      NoScanPoints st scanPts)

/-! ## The zone that wins (R12, R13, N39) -/

/-- Zone `k` is a triggered stop zone, and no stop zone before it is
triggered. -/
def IsFirstStop (zones : List Zone) (pts : List Point) (k : Nat) : Prop :=
  ∃ z, zones[k]? = some z ∧ z.action = .stop ∧ z.triggered pts = true ∧
    ∀ j z', j < k → zones[j]? = some z' → z'.action = .stop → z'.triggered pts = false

/-- No stop zone is triggered. -/
def NoStop (zones : List Zone) (pts : List Point) : Prop :=
  ∀ z ∈ zones, z.action = .stop → z.triggered pts = false

/-- Zone `k` demands the ratio pattern `r`, below that of 1.0; no zone demands
a smaller one, and none before `k` demands the same. -/
def IsBest (zones : List Zone) (pts : List Point) (k r : Nat) : Prop :=
  ∃ z, zones[k]? = some z ∧ z.demand pts = some r ∧ r < F64.one ∧
    ∀ j z' r', zones[j]? = some z' → z'.demand pts = some r' → r ≤ r' ∧ (j < k → r < r')

/-- Zone `k` is a triggered slowdown zone whose ratio pattern `r` is below
that of 1.0; no zone demands a smaller ratio pattern, and none before `k`
demands the same. -/
def IsBestSlowdown (zones : List Zone) (pts : List Point) (k r : Nat) : Prop :=
  ∃ z, zones[k]? = some z ∧ z.action = .slowdown r ∧ z.triggered pts = true ∧ r < F64.one ∧
    ∀ j z' r', zones[j]? = some z' → z'.demand pts = some r' → r ≤ r' ∧ (j < k → r < r')

/-- Zone `k` is an approach zone that demands the ratio pattern `r`, below
that of 1.0; no zone demands a smaller one, and none before `k` demands the
same. -/
def IsBestApproach (zones : List Zone) (pts : List Point) (k r : Nat) : Prop :=
  ∃ z, zones[k]? = some z ∧ z.isApproach = true ∧ z.demand pts = some r ∧ r < F64.one ∧
    ∀ j z' r', zones[j]? = some z' → z'.demand pts = some r' → r ≤ r' ∧ (j < k → r < r')

/-- No zone demands a ratio pattern below that of 1.0. -/
def NoSlowdown (zones : List Zone) (pts : List Point) : Prop :=
  ∀ z ∈ zones, ∀ r, z.demand pts = some r → F64.one ≤ r

end ROSlean.CollisionMonitor
