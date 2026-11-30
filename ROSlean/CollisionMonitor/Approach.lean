import ROSlean.CollisionMonitor.Lifecycle

/-!
# Collision monitor: the claims of approach zones (E10)

An approach zone scales the command by the time before a predicted
collision, as a fraction of the horizon (N38, N39). The prediction is the
shim's (SPEC, T11): it hands the core one *claim* per zone before each
command (`Event.approach`). The theorems of `Properties.lean` say what the
core does with a claim for one command (`approach_static_stop`,
`approach_bad_claim_stop`, `approach_claim_bound`, `no_amplification`).
This file is about the claims as part of the state:

* **The event** (`step_approach_silent`, `step_approach_keeps`,
  `step_cmd_claims`): claims publish nothing, change nothing else, and are
  discarded by the command that uses them.
* **Conservative extension** (`step_claims_irrelevant`): for a configuration
  without approach zones no output depends on the claims. Every statement
  about `stop` and `slowdown` zones means what it meant before approach
  zones existed.
* **Monotone in the claims** (`zonesAction_ratio_claims_mono`): claims that
  demand no more never give a larger ratio.

What is **not** proved, here or anywhere: that a claim is the collision time
upstream's simulation would compute.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-! ## The event -/

/-- Claims are not answered: nothing is published, on any topic. -/
theorem step_approach_silent (cfg : Config) (st : State) (cs : List Nat) :
    (step cfg st (.approach cs)).2 = .silent := rfl

/-- Claims change nothing but the claims. -/
theorem step_approach_keeps (cfg : Config) (st : State) (cs : List Nat) :
    (step cfg st (.approach cs)).1.phase = st.phase ∧
      (step cfg st (.approach cs)).1.scan = st.scan ∧
      (step cfg st (.approach cs)).1.shapes = st.shapes ∧
      (step cfg st (.approach cs)).1.prevZero = st.prevZero ∧
      (step cfg st (.approach cs)).1.stopStamp = st.stopStamp ∧
      (step cfg st (.approach cs)).1.prevReport = st.prevReport := by
  rw [step_approach]
  split <;> exact ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- In the active phase the claims are stored as they are. -/
theorem step_approach_claims (cfg : Config) (st : State) (cs : List Nat)
    (hp : st.phase = .active) : (step cfg st (.approach cs)).1.claims = cs := by
  simp [step_approach, hp]

/-- **Used once.** A processed command discards the claims: the next command
finds none unless the shim hands over new ones, and an approach zone without
a claim demands zero (`approach_bad_claim_stop`, with the claim 0). -/
theorem step_cmd_claims (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (hp : st.phase = .active) (hf : v.finite = true) :
    (step cfg st (.cmd now v scanPts zoneVerts)).1.claims = [] := by
  rw [step_cmd _ _ _ _ _ _ hp hf]

/-! ## Conservative extension -/

/-- Without approach zones, the zones in force are the configured zones with
their shapes, as before approach zones existed. -/
theorem liveConfig_of_no_approach (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    liveConfig cfg st zoneVerts = cfg.withShapes (refreshShapes cfg st.shapes zoneVerts) := by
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
theorem evaluate_of_no_approach (cfg : Config) (st : State) (cs : List Nat) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    evaluate cfg { st with claims := cs } now scanPts zoneVerts =
      evaluate cfg st now scanPts zoneVerts := by
  simp only [evaluate, liveConfig_of_no_approach _ _ _ h]
  rfl

/-- **Conservative extension.** For a configuration without approach zones,
the output for every event is the same whatever claims the state holds. So
for such a configuration the node behaves as if approach zones and claims
did not exist, and every theorem about its outputs can be read without
them. -/
theorem step_claims_irrelevant (cfg : Config) (st : State) (cs : List Nat) (e : Event)
    (h : ∀ z ∈ cfg.zones, z.isApproach = false) :
    (step cfg { st with claims := cs } e).2 = (step cfg st e).2 := by
  by_cases hc : ∃ now v scanPts zoneVerts, e = .cmd now v scanPts zoneVerts
  · obtain ⟨now, v, scanPts, zoneVerts, rfl⟩ := hc
    by_cases hp : st.phase = .active
    · cases hf : v.finite
      · rw [step_cmd_of_not_finite _ _ _ _ _ _ hf, step_cmd_of_not_finite _ _ _ _ _ _ hf]
      · rw [step_cmd _ _ _ _ _ _ hp hf, step_cmd _ _ _ _ _ _ (by exact hp) hf]
        simp only [evaluate_of_no_approach cfg st cs now scanPts zoneVerts h]
    · rw [step_cmd_of_not_active _ _ _ _ _ _ hp, step_cmd_of_not_active _ _ _ _ _ _ (by exact hp)]
  · have hc' : ∀ now v scanPts zoneVerts, e ≠ .cmd now v scanPts zoneVerts :=
      fun now v scanPts zoneVerts he => hc ⟨now, v, scanPts, zoneVerts, he⟩
    rw [output_of_not_cmd _ _ _ hc', output_of_not_cmd _ _ _ hc']

/-! ## Monotone in the claims -/

/-- The ratio an action applies to the command, as a bit pattern: that of
1.0 for `pass`, that of 0.0 for a stop. -/
def actionRatio : Action → Nat
  | .pass => F64.one
  | .slowdown _ r => r
  | .approach _ r => r
  | .stopZone _ => 0
  | .stopSource => 0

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

end ROSlean.CollisionMonitor
