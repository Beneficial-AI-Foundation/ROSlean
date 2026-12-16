import PROOF.ROSlean.CollisionMonitor.Lifecycle
import PROOF.ROSlean.CollisionMonitor.Margin
import SPEC.DEFS.CollisionMonitor.Approach

/-!
# Collision monitor: the claims of approach zones

An approach zone scales the command by the time before a predicted
collision, as a fraction of the horizon. The prediction is the shim's and is
trusted (`docs/collision_monitor/differences.md`, "What is trusted"): each
command carries one *claim* per zone (`Event.cmd`, last argument). The
theorems of `Properties.lean` say what the core does with a claim
(`approach_static_stop`, `approach_bad_claim_stop`, `approach_claim_bound`,
`no_amplification`). This file is about the claims
as an input:

* **Conservative extension** (`step_claims_irrelevant`): for a configuration
  without approach zones, the state after a command and its output do not
  depend on the claims the command carries. Every statement about `stop` and
  `slowdown` zones means what it meant before approach zones existed.
* **Monotone in the claims** (`zonesAction_ratio_claims_mono`): claims that
  demand no more never give a larger ratio.

What is **not** proved, here or anywhere: that a claim is the collision time
upstream's simulation would compute.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-! ## Conservative extension -/

/-- Without approach zones, the zones in force are the configured zones with
their shapes, as before approach zones existed. -/
theorem liveConfig_of_no_approach (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    liveConfig cfg st zoneVerts claims =
      cfg.withShapes (refreshShapes cfg st.shapes zoneVerts) := by
  unfold liveConfig
  apply withClaims_of_no_approach
  intro z hz
  obtain ⟨k, hk⟩ := List.mem_iff_getElem?.mp hz
  obtain ⟨z0, h0, -, ha, -⟩ := withShapes_action cfg _ k z hk
  have := h z0 (List.mem_of_getElem? h0)
  unfold Zone.isApproach at this ⊢
  rw [ha]
  exact this

/-- Without approach zones, the action demanded does not depend on the
claims. -/
theorem evaluate_of_no_approach (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims claims' : List Nat) (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    evaluate cfg st now scanPts zoneVerts claims =
      evaluate cfg st now scanPts zoneVerts claims' := by
  simp only [evaluate, liveConfig_of_no_approach _ _ _ _ h]

/-- **Conservative extension.** For a configuration without approach zones,
a command is answered alike, and leaves the same state, whatever claims it
carries. So for such a configuration the node behaves as if approach zones
and claims did not exist, and every theorem about it can be read without
them. -/
theorem step_claims_irrelevant (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims claims' : List Nat) (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    step cfg st (.cmd now v scanPts zoneVerts claims) =
      step cfg st (.cmd now v scanPts zoneVerts claims') := by
  by_cases hp : st.phase = .active
  · cases hf : v.finite
    · rw [step_cmd_of_not_finite _ _ _ _ _ _ _ hf, step_cmd_of_not_finite _ _ _ _ _ _ _ hf]
    · rw [step_cmd _ _ _ _ _ _ _ hp hf, step_cmd _ _ _ _ _ _ _ hp hf,
        evaluate_of_no_approach cfg st now scanPts zoneVerts claims claims' h]
  · rw [step_cmd_of_not_active _ _ _ _ _ _ _ hp, step_cmd_of_not_active _ _ _ _ _ _ _ hp]

/-! ## Monotone in the claims -/

/-- The ratio of the zones' action is never above that of 1.0. -/
theorem actionRatio_zonesAction_le_one (cfg : Config) (pts : List Point) :
    actionRatio (zonesAction cfg pts) ≤ F64.one := by
  cases hact : zonesAction cfg pts with
  | pass => exact Nat.le_refl _
  | stopZone k => exact Nat.zero_le _
  | stopSource => exact Nat.zero_le _
  | slowdown k r =>
    obtain ⟨-, z, -, -, -, hlt, -⟩ := (zonesAction_eq_slowdown_iff cfg pts k r).mp hact
    exact Nat.le_of_lt hlt
  | approach k r =>
    obtain ⟨-, z, -, -, -, hlt, -⟩ := (zonesAction_eq_approach_iff cfg pts k r).mp hact
    exact Nat.le_of_lt hlt

/-- **Demanding no less never gives a larger ratio.** Let two configurations
be such that, zone by zone, a triggered stop zone of the first is a
triggered stop zone of the second, and a ratio demanded in the first is
matched by one at most as large in the second. Then the ratio of the second
one's action is at most that of the first one's. -/
theorem actionRatio_zonesAction_mono (cfg cfg' : Config) (pts : List Point)
    (hstop : ∀ (k : Nat) (z : Zone), cfg.zones[k]? = some z → z.action = .stop →
      z.triggered pts = true →
      ∃ z' : Zone, cfg'.zones[k]? = some z' ∧ z'.action = .stop ∧ z'.triggered pts = true)
    (hd : ∀ (k : Nat) (z : Zone) (r : Nat), cfg.zones[k]? = some z → z.demand pts = some r →
      ∃ (z' : Zone) (r' : Nat), cfg'.zones[k]? = some z' ∧ z'.demand pts = some r' ∧ r' ≤ r) :
    actionRatio (zonesAction cfg' pts) ≤ actionRatio (zonesAction cfg pts) := by
  have key : ∀ k r, IsBest cfg.zones pts k r → actionRatio (zonesAction cfg' pts) ≤ r := by
    rintro k r ⟨z, hz, hdz, hlt, -⟩
    obtain ⟨z', r', hz', hd', hle⟩ := hd k z r hz hdz
    cases hact : zonesAction cfg' pts with
    | pass =>
      have := ((zonesAction_eq_pass_iff cfg' pts).mp hact).2 z' (List.mem_of_getElem? hz') r' hd'
      omega
    | stopZone k' => exact Nat.zero_le _
    | stopSource => exact Nat.zero_le _
    | slowdown k' r'' =>
      obtain ⟨-, z0, -, -, -, -, hmin⟩ := (zonesAction_eq_slowdown_iff cfg' pts k' r'').mp hact
      exact le_trans (hmin k z' r' hz' hd').1 hle
    | approach k' r'' =>
      obtain ⟨-, z0, -, -, -, -, hmin⟩ := (zonesAction_eq_approach_iff cfg' pts k' r'').mp hact
      exact le_trans (hmin k z' r' hz' hd').1 hle
  cases hact : zonesAction cfg pts with
  | pass => exact actionRatio_zonesAction_le_one cfg' pts
  | stopSource => exact absurd hact (zonesAction_ne_stopSource cfg pts)
  | stopZone k =>
    obtain ⟨z, hz, ha, ht, -⟩ := (zonesAction_eq_stopZone_iff cfg pts k).mp hact
    obtain ⟨z', hz', ha', ht'⟩ := hstop k z hz ha ht
    obtain ⟨k', hk'⟩ := exists_isFirstStop (List.mem_of_getElem? hz') ha' ht'
    rw [(zonesAction_eq_stopZone_iff cfg' pts k').mpr hk']
    exact Nat.le_refl _
  | slowdown k r => exact key k r ((zonesAction_eq_slowdown_iff cfg pts k r).mp hact).2.isBest
  | approach k r => exact key k r ((zonesAction_eq_approach_iff cfg pts k r).mp hact).2.isBest

/-- A zone with a claim whose ratio is no larger demands no more. -/
theorem demand_withClaim_mono (z : Zone) (c c' : Nat) (pts : List Point)
    (h : claimRatio c' ≤ claimRatio c) (r : Nat) (hd : (z.withClaim c).demand pts = some r) :
    ∃ r', (z.withClaim c').demand pts = some r' ∧ r' ≤ r := by
  cases ha : z.action with
  | stop =>
    have hna : z.isApproach = false := by simp [Zone.isApproach, ha]
    rw [withClaim_of_not_approach z c hna] at hd
    rw [withClaim_of_not_approach z c' hna]
    exact ⟨r, hd, Nat.le_refl _⟩
  | slowdown r0 =>
    have hna : z.isApproach = false := by simp [Zone.isApproach, ha]
    rw [withClaim_of_not_approach z c hna] at hd
    rw [withClaim_of_not_approach z c' hna]
    exact ⟨r, hd, Nat.le_refl _⟩
  | approach c0 =>
    have e1 : (z.withClaim c).action = .approach c := by rw [withClaim_of_approach z c c0 ha]
    have e2 : (z.withClaim c').action = .approach c' := by rw [withClaim_of_approach z c' c0 ha]
    rw [demand_of_approach pts e1, (withClaim_fields z c).1, (withClaim_fields z c).2.2.1,
      withClaim_triggered] at hd
    rw [demand_of_approach pts e2, (withClaim_fields z c').1, (withClaim_fields z c').2.2.1,
      withClaim_triggered]
    split at hd
    · rename_i hes
      simp only [hes, ↓reduceIte, Option.some.injEq, exists_eq_left']
      simp only [Option.some.injEq] at hd
      by_cases ht : z.triggered pts = true
      · simp [ht]
      · simp only [ht, Bool.false_eq_true, ↓reduceIte] at hd ⊢
        omega
    · cases hd

/-- **Monotone in the claims.** For the same zones, shapes and points: if
every claim of the second list has a ratio at most that of the first list's
claim for the same zone (`claimRatio`: the claim itself for a number in
`[0, 1]`, zero for anything else), the ratio of the action under the second
list is at most that under the first. A shim that claims an earlier
collision never makes the robot faster. -/
theorem zonesAction_ratio_claims_mono (cfg : Config) (cs cs' : List Nat) (pts : List Point)
    (h : ∀ k, claimRatio (cs'.getD k 0) ≤ claimRatio (cs.getD k 0)) :
    actionRatio (zonesAction (cfg.withClaims cs') pts) ≤
      actionRatio (zonesAction (cfg.withClaims cs) pts) := by
  apply actionRatio_zonesAction_mono
  · intro k z hz ha ht
    rw [withClaims_getElem?] at hz
    cases h0 : cfg.zones[k]? with
    | none => simp [h0] at hz
    | some z0 =>
      simp only [h0, Option.map_some, Option.some.injEq] at hz
      subst hz
      have hna : z0.isApproach = false := by
        cases hap : z0.isApproach
        · rfl
        · obtain ⟨c0, hc0⟩ := (isApproach_iff z0).mp hap
          rw [withClaim_of_approach z0 _ c0 hc0] at ha
          cases ha
      rw [withClaim_of_not_approach z0 _ hna] at ha ht
      refine ⟨z0, ?_, ha, ht⟩
      rw [withClaims_getElem?, h0]
      simp [withClaim_of_not_approach z0 _ hna]
  · intro k z r hz hdz
    rw [withClaims_getElem?] at hz
    cases h0 : cfg.zones[k]? with
    | none => simp [h0] at hz
    | some z0 =>
      simp only [h0, Option.map_some, Option.some.injEq] at hz
      subst hz
      obtain ⟨r', hd', hle⟩ := demand_withClaim_mono z0 _ (cs'.getD k 0) pts (h k) r hdz
      exact ⟨_, r', by rw [withClaims_getElem?, h0]; rfl, hd', hle⟩

/-! ## A claim that is no factor, as a number -/

/-- **Fail-safe, in numbers.** `approach_bad_claim_stop` with its condition on
the claim's pattern replaced by a condition on the number the pattern denotes
(`Margin.one_lt_or_zero_iff`): if the source is valid and an enabled approach
zone that has a shape carries a claim that is above 1, below 0, not finite
(an infinity or NaN) or zero, the velocity demanded is zero. -/
theorem approach_nonsense_claim_stop (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (pts : List Point) (z : Zone) (c : Nat) (hpts : sourcePoints cfg st now scanPts = some pts)
    (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones) (ha : z.action = .approach c)
    (he : z.enabled = true) (hs : z.shape.isSet = true)
    (hc : 1 < Margin.sval64 c ∨ Margin.sval64 c < 0 ∨ F64.isFinite c = false ∨
      Margin.sval64 c = 0) :
    (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true :=
  approach_bad_claim_stop cfg st now v scanPts zoneVerts claims pts z c hpts hz ha he hs
    (Margin.one_lt_or_zero_iff.1 c hc)

end ROSlean.CollisionMonitor
