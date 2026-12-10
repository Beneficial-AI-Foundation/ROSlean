import ROSleanCore
import Mathlib.Tactic

/-!
# Definitions used by the specs: `CollisionMonitor.Basic`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.Basic`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The command carries no coordinates that can be used for the stored scan:
none at all (the transform lookup failed or was not made), or a list
that does not have one pair per reading (`Scan.fits`; never, with a shim that
works as specified). Vacuous if no scan is stored. -/
def NoScanPoints (st : State) (scanPts : Option (List Coords)) : Prop :=
  ∀ s c, st.scan = some s → scanPts = some c → s.fits c = false

/-- The event is a laser scan or a shape message (the two kinds of data that
arrive between driving commands). -/
def ScanOrShape (e : Event) : Prop :=
  (∃ now s, e = .scan now s) ∨ ∃ k verts foreign, e = .shape k verts foreign

/-- **The source is invalid**: it is enabled, its timeout is not
zero, and no scan is stored, or the stored scan's stamp is more than the
timeout before `now`, or the command carries no usable coordinates for it. -/
def SourceInvalid (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords)) : Prop :=
  cfg.sourceEnabled = true ∧ 0 < cfg.sourceTimeout ∧
    (st.scan = none ∨ (∃ s, st.scan = some s ∧ s.stamp + cfg.sourceTimeout < now) ∨
      NoScanPoints st scanPts)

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
