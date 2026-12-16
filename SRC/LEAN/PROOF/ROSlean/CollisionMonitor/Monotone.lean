import PROOF.ROSlean.CollisionMonitor.Approach
import PROOF.ROSlean.CollisionMonitor.Properties

/-!
# Collision monitor: the zones' decision written out, and what never makes it more permissive

* `zones_decide_stop_iff`, `zones_decide_slowdown_iff`,
  `zones_decide_approach_iff`, `zones_decide_pass_iff`,
  `zones_never_decide_stopSource`: `zonesAction` case by case (restated for
  the further spec `what_the_zones_decide`);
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

/-- **More readings, more points.** Adding readings to a scan, each with its
position and with the same range limits, gives a list of points that contains
the old ones, each at least as often (`points_sublist`, as `List.Subperm`).
The two lists are written out as `points_tested_are_the_scans_valid_readings`
writes the points a command is tested against (they are `Scan.points`, by
definition), so that the two specs meet on the same term. -/
theorem more_readings_more_points (stamp stamp' rangeMin rangeMax : Nat) {bs bs' : List Beam}
    {c c' : List Coords} (h : (bs.zip c).Sublist (bs'.zip c')) :
    (((bs.zip c).filter (fun bc => (Scan.mk stamp rangeMin rangeMax bs).validBeam bc.1)).map
        (fun bc => scanPointMm bc.2)).Subperm
      (((bs'.zip c').filter (fun bc => (Scan.mk stamp' rangeMin rangeMax bs').validBeam bc.1)).map
        (fun bc => scanPointMm bc.2)) :=
  (points_sublist stamp stamp' rangeMin rangeMax h).subperm

/-- **Lower estimates never raise the factor** of the decision for a command.
An estimate that is not a pattern from 0 up to that of 1.0 counts as 0. -/
theorem lower_estimates_lower_factor_aux (cfg : Config) (st : State) (now : Nat)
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

/-- A zone "has a shape" (`ZoneShape.isSet`) iff its shape is a fixed one, and
"is an approach zone" (`Zone.isApproach`) iff its action is an approach. -/
theorem has_shape_and_is_approach_aux (z : Zone) :
    (z.shape.isSet = true ↔ ∃ s, z.shape = .fixed s) ∧
      (z.isApproach = true ↔ ∃ c, z.action = .approach c) := by
  constructor
  · cases z.shape <;> simp [ZoneShape.isSet]
  · unfold Zone.isApproach
    cases z.action <;> simp

/-- The same, restated for the further spec `what_the_zones_decide`. -/
theorem has_shape_and_is_approach (z : Zone) :
    (z.shape.isSet = true ↔ ∃ s, z.shape = .fixed s) ∧
      (z.isApproach = true ↔ ∃ c, z.action = .approach c) :=
  has_shape_and_is_approach_aux z

theorem withShape_isApproach (z : Zone) (s : Option TopicShape) :
    (z.withShape s).isApproach = z.isApproach := by
  unfold Zone.withShape
  split <;> rfl

/-- The zones of a command depend only on the estimates of the approach zones. -/
theorem liveConfig_claims_congr (cfg : Config) (st : State) (zv : List (Option (List Coords)))
    (cs ds : List Nat)
    (h : ∀ k z, cfg.zones[k]? = some z → z.isApproach = true → cs.getD k 0 = ds.getD k 0) :
    liveConfig cfg st zv cs = liveConfig cfg st zv ds := by
  have hz : (liveConfig cfg st zv cs).zones = (liveConfig cfg st zv ds).zones := by
    apply List.ext_getElem?
    intro k
    cases hk : cfg.zones[k]? with
    | none =>
      have a : (liveConfig cfg st zv cs).zones.length = cfg.zones.length := by
        simp [liveConfig, Config.withClaims, Config.withShapes]
      have b : (liveConfig cfg st zv ds).zones.length = cfg.zones.length := by
        simp [liveConfig, Config.withClaims, Config.withShapes]
      have c := List.getElem?_eq_none_iff.mp hk
      rw [List.getElem?_eq_none_iff.mpr (by omega), List.getElem?_eq_none_iff.mpr (by omega)]
    | some z0 =>
      rw [liveConfig_getElem?_of cfg st zv cs k z0 hk, liveConfig_getElem?_of cfg st zv ds k z0 hk]
      cases hap : z0.isApproach with
      | true => rw [h k z0 hk hap]
      | false =>
        have := withShape_isApproach z0 ((refreshShapes cfg st.shapes zv).getD k none)
        rw [hap] at this
        rw [withClaim_of_not_approach _ _ this, withClaim_of_not_approach _ _ this]
  unfold liveConfig Config.withClaims at hz ⊢
  simp only at hz ⊢
  rw [hz]

/-- **Lower estimates never raise the factor**, with the comparison asked
only of the estimates of the approach zones. -/
theorem lower_estimates_lower_factor (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (cs cs' : List Nat)
    (h : ∀ k z c, cfg.zones[k]? = some z → z.action = .approach c →
      (cs'.getD k 0 ≤ cs.getD k 0 ∧ cs.getD k 0 ≤ F64.one) ∨
        F64.one < cs'.getD k 0 ∨ cs'.getD k 0 = 0) :
    actionRatio (evaluate cfg st now scanPts zoneVerts cs') ≤
      actionRatio (evaluate cfg st now scanPts zoneVerts cs) := by
  let f : List Nat → List Nat := fun l =>
    (List.range cfg.zones.length).map (fun k => if cfg.approachAt k = true then l.getD k 0 else 0)
  have hf : ∀ l k, (f l).getD k 0 = if cfg.approachAt k = true then l.getD k 0 else 0 := by
    intro l k
    by_cases hk : k < cfg.zones.length
    · simp [f, List.getD, hk]
    · have : cfg.approachAt k = false := by
        unfold Config.approachAt; rw [List.getElem?_eq_none_iff.mpr (by omega)]
      simp [f, List.getD, hk, this]
  have hc : ∀ l, liveConfig cfg st zoneVerts l = liveConfig cfg st zoneVerts (f l) := by
    intro l
    apply liveConfig_claims_congr
    intro k z hk hap
    rw [hf]; simp [Config.approachAt, hk, hap]
  have key := lower_estimates_lower_factor_aux cfg st now scanPts zoneVerts (f cs) (f cs') (by
    intro k
    rw [hf, hf]
    cases hap : cfg.approachAt k with
    | false => right; right; simp
    | true =>
      simp only [ite_true]
      unfold Config.approachAt at hap
      cases hk : cfg.zones[k]? with
      | none => simp [hk] at hap
      | some z =>
        rw [hk] at hap
        obtain ⟨c, hc'⟩ := (has_shape_and_is_approach_aux z).2.mp hap
        exact h k z c hk hc')
  have e : ∀ l, evaluate cfg st now scanPts zoneVerts l =
      evaluate cfg st now scanPts zoneVerts (f l) := by
    intro l; unfold evaluate; rw [hc l]
  rw [e cs, e cs']; exact key

end ROSlean.CollisionMonitor
