import PROOF.ROSlean.CollisionMonitor.Approach
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
# Collision monitor: the zones' decision written out, and what never makes it more permissive

* `zones_decide_stop_iff`, `zones_decide_slowdown_iff`,
  `zones_decide_approach_iff`, `zones_decide_pass_iff`,
  `zones_never_decide_stopSource`: `zonesAction` case by case (restated for
  the primary spec);
* `zonesAction_perm`: the order of the points does not matter;
* `more_points_keep_a_stop`, `more_points_keep_a_factor`: more points, in any
  order, never make the decision more permissive;
* `lower_estimates_lower_factor`: lower estimates never raise the factor of
  the decision for a command.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- The zones decide a stop for zone `k` iff it is the first triggered stop zone. -/
theorem zones_decide_stop_iff (cfg : Config) (pts : List Point) (k : Nat) :
    zonesAction cfg pts = .stopZone k ↔ IsFirstStop cfg.zones pts k :=
  zonesAction_eq_stopZone_iff cfg pts k

/-- The zones decide a slowdown by zone `k` iff no stop zone is triggered and
`k` is the best slowdown zone. -/
theorem zones_decide_slowdown_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    zonesAction cfg pts = .slowdown k r ↔
      NoStop cfg.zones pts ∧ IsBestSlowdown cfg.zones pts k r :=
  zonesAction_eq_slowdown_iff cfg pts k r

/-- The zones decide an approach limit by zone `k` iff no stop zone is
triggered and `k` is the best approach zone. -/
theorem zones_decide_approach_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    zonesAction cfg pts = .approach k r ↔
      NoStop cfg.zones pts ∧ IsBestApproach cfg.zones pts k r :=
  zonesAction_eq_approach_iff cfg pts k r

/-- The zones let the command through iff no stop zone is triggered and no
zone demands a factor below 1. -/
theorem zones_decide_pass_iff (cfg : Config) (pts : List Point) :
    zonesAction cfg pts = .pass ↔ NoStop cfg.zones pts ∧ NoSlowdown cfg.zones pts :=
  zonesAction_eq_pass_iff cfg pts

/-- The zones never decide the stop for unusable scan data. -/
theorem zones_never_decide_stopSource (cfg : Config) (pts : List Point) :
    zonesAction cfg pts ≠ .stopSource :=
  zonesAction_ne_stopSource cfg pts

/-- **The order of the points does not matter.** -/
theorem zonesAction_perm (cfg : Config) {pts pts' : List Point} (h : pts.Perm pts') :
    zonesAction cfg pts = zonesAction cfg pts' := by
  apply zonesAction_congr
  intro z _
  unfold Zone.triggered Zone.count
  rw [h.countP_eq]

/-- **More points never lift a stop**, whatever their order: if the points
`pts` lead to a stop naming zone `k`, any list that contains them (each as
often) leads to a stop naming that zone or an earlier one. -/
theorem more_points_keep_a_stop (cfg : Config) {pts pts' : List Point} (h : pts.Subperm pts')
    (k : Nat) (hk : zonesAction cfg pts = .stopZone k) :
    ∃ k', k' ≤ k ∧ zonesAction cfg pts' = .stopZone k' := by
  obtain ⟨l, hperm, hsub⟩ := h
  rw [← zonesAction_perm cfg hperm] at hk
  exact zonesAction_stop_mono cfg hsub k hk

/-- **More points never raise the factor**, whatever their order. -/
theorem more_points_keep_a_factor (cfg : Config) {pts pts' : List Point} (h : pts.Subperm pts')
    (k r : Nat)
    (hk : zonesAction cfg pts = .slowdown k r ∨ zonesAction cfg pts = .approach k r) :
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r := by
  obtain ⟨l, hperm, hsub⟩ := h
  rw [← zonesAction_perm cfg hperm] at hk
  rcases hk with hk | hk
  · exact zonesAction_slowdown_mono cfg hsub k r hk
  · exact zonesAction_approach_mono cfg hsub k r hk

/-- **Lower estimates never raise the factor** of the decision for a command.
An estimate that is not a pattern from 0 up to that of 1.0 counts as 0. -/
theorem lower_estimates_lower_factor (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (cs cs' : List Nat)
    (h : ∀ k, (cs'.getD k 0 ≤ cs.getD k 0 ∧ cs.getD k 0 ≤ F64.one) ∨
      F64.one < cs'.getD k 0 ∨ cs'.getD k 0 = 0) :
    actionRatio (evaluate cfg st now scanPts zoneVerts cs') ≤
      actionRatio (evaluate cfg st now scanPts zoneVerts cs) := by
  have h' : ∀ k, claimRatio (cs'.getD k 0) ≤ claimRatio (cs.getD k 0) := by
    intro k
    unfold claimRatio
    rcases h k with ⟨h1, h2⟩ | h1 | h1
    · have h3 : cs'.getD k 0 ≤ F64.one := le_trans h1 h2
      simp only [h3, h2, ↓reduceIte]
      exact h1
    · simp only [Nat.not_le.mpr h1, ↓reduceIte]
      exact Nat.zero_le _
    · rw [h1]
      split <;> exact Nat.zero_le _
  unfold evaluate liveConfig
  cases sourcePoints cfg st now scanPts with
  | none => exact le_refl _
  | some pts => exact zonesAction_ratio_claims_mono _ cs cs' pts h'

end ROSlean.CollisionMonitor
