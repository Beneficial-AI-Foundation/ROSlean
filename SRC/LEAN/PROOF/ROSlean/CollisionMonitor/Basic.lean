import Mathlib.Tactic
import ROSleanCore.CollisionMonitor
import SPEC.DEFS.CollisionMonitor.Basic

/-!
# Collision monitor: the selection of the action

Characterisations of the parts `evaluate` is built from
(`ROSleanCore.CollisionMonitor`): which points are tested (`sourcePoints`),
which stop zone is named (`firstStop`), which slowdown zone wins
(`bestSlowdown`), and from these the action for given points (`zonesAction`).

The specifications are stated as predicates on the zone list that do not
mention the loops of the model:

* `IsFirstStop zones pts k`: zone `k` is a triggered stop zone and no stop
  zone before it is triggered;
* `IsBestSlowdown zones pts k r`: zone `k` is a triggered slowdown zone with
  ratio pattern `r < F64.one`, no triggered slowdown zone has a smaller
  ratio, and none before `k` has the same ratio.

A zone list is always that of some configuration. For a command it is the
configuration with the shapes of the topic zones filled in
(`Config.withShapes`, `liveConfig`); the lemmas at the end of this file say
what that configuration is, zone by zone.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-! ## Reading the zone definitions -/

theorem isStop_iff (z : Zone) : z.isStop = true ↔ z.action = .stop := by
  unfold Zone.isStop
  cases z.action <;> simp

theorem isStop_eq_false_iff (z : Zone) :
    z.isStop = false ↔ (∃ r, z.action = .slowdown r) ∨ ∃ c, z.action = .approach c := by
  unfold Zone.isStop
  cases z.action <;> simp

/-- A zone triggers iff it is enabled, has a shape, and at least
`minPoints` of the points are inside its shape. -/
theorem triggered_iff (z : Zone) (pts : List Point) :
    z.triggered pts = true ↔
      z.enabled = true ∧ z.shape.isSet = true ∧ z.minPoints ≤ pts.countP z.shape.contains := by
  unfold Zone.triggered Zone.count
  rw [Bool.and_eq_true, Bool.and_eq_true, decide_eq_true_iff, and_assoc]

/-- A disabled zone never triggers. -/
theorem not_triggered_of_disabled (z : Zone) (pts : List Point) (h : z.enabled = false) :
    z.triggered pts = false := by
  simp [Zone.triggered, h]

/-- A zone without shape never triggers, whatever `minPoints` is. -/
theorem not_triggered_of_topic (z : Zone) (pts : List Point) (h : z.shape = .topic) :
    z.triggered pts = false := by
  simp [Zone.triggered, h, ZoneShape.isSet]

/-- An enabled zone that has a shape and `minPoints = 0` triggers on any
points, also on none. -/
theorem triggered_of_minPoints_zero (z : Zone) (pts : List Point) (he : z.enabled = true)
    (hs : z.shape.isSet = true) (h0 : z.minPoints = 0) : z.triggered pts = true := by
  simp [Zone.triggered, he, hs, h0]

/-- Without points, only a zone with `minPoints = 0` triggers. -/
theorem triggered_nil_iff (z : Zone) :
    z.triggered [] = true ↔ z.enabled = true ∧ z.shape.isSet = true ∧ z.minPoints = 0 := by
  simp [Zone.triggered, Zone.count, and_assoc]

/-! ## The points that are tested -/

theorem noScanPoints_none (st : State) : NoScanPoints st none := fun _ _ _ h => by cases h

theorem noScanPoints_of_no_scan (st : State) (scanPts : Option (List Coords))
    (h : st.scan = none) : NoScanPoints st scanPts := fun s _ hs _ => by rw [h] at hs; cases hs

theorem noScanPoints_some_iff (st : State) (s : Scan) (c : List Coords) (hs : st.scan = some s) :
    NoScanPoints st (some c) ↔ s.fits c = false := by
  simp [NoScanPoints, hs]

/-- The coordinates fit the scan iff there is one pair per reading. -/
theorem fits_iff (s : Scan) (c : List Coords) : s.fits c = true ↔ c.length = s.beams.length := by
  simp [Scan.fits]

/-- The robot must stop for its source iff the source is invalid. -/
theorem sourcePoints_eq_none_iff (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) :
    sourcePoints cfg st now scanPts = none ↔ SourceInvalid cfg st now scanPts := by
  unfold sourcePoints SourceInvalid
  cases he : cfg.sourceEnabled <;> cases hs : st.scan with
  | none => simp
  | some s =>
    by_cases hstale : 0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now
    · simp [hstale.1, hstale.2]
    · cases scanPts with
      | none =>
        have hn : NoScanPoints st none := noScanPoints_none st
        by_cases h0 : cfg.sourceTimeout = 0
        · simp [h0]
        · have hpos : 0 < cfg.sourceTimeout := by omega
          simp only [not_and] at hstale
          simp [h0, hpos, hstale hpos, hn]
      | some c =>
        have hn := noScanPoints_some_iff st s c hs
        by_cases h0 : cfg.sourceTimeout = 0
        · cases hu : s.fits c <;> simp [h0, hu]
        · have hpos : 0 < cfg.sourceTimeout := by omega
          simp only [not_and] at hstale
          cases hu : s.fits c <;> simp [h0, hpos, hstale hpos, hu, hn]

/-- The zones are tested against `pts` iff one of

* the source is disabled and `pts = []`;
* the timeout is 0, no scan is stored and `pts = []`;
* a scan is stored and is not too old, and either the command carries
  coordinates `c` that fit it and `pts` are the scan's valid points under
  `c`, or it carries none that fit, the timeout is 0 and `pts = []`. -/
theorem sourcePoints_eq_some_iff (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (pts : List Point) :
    sourcePoints cfg st now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ s.fits c = true ∧ pts = s.points c) ∨
          (NoScanPoints st scanPts ∧ cfg.sourceTimeout = 0 ∧ pts = []))) := by
  unfold sourcePoints
  cases he : cfg.sourceEnabled
  · simp [eq_comm (b := pts)]
  cases hs : st.scan with
  | none => simp [eq_comm (b := pts)]
  | some s =>
    by_cases hstale : 0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now
    · simp [hstale.1, hstale.2]
    · have hst : (decide (0 < cfg.sourceTimeout) && decide (s.stamp + cfg.sourceTimeout < now))
          = false := by simpa using hstale
      have hfresh : 0 < cfg.sourceTimeout → now ≤ s.stamp + cfg.sourceTimeout := by
        intro hp; omega
      cases scanPts with
      | none =>
        have hn : NoScanPoints st none := noScanPoints_none st
        by_cases h0 : cfg.sourceTimeout = 0
        · simp [h0, hn, eq_comm (b := pts)]
        · simp [h0, hst]
      | some c =>
        have hn := noScanPoints_some_iff st s c hs
        by_cases h0 : cfg.sourceTimeout = 0
        · cases hu : s.fits c <;> simp [h0, hu, hn, eq_comm (b := pts)]
        · cases hu : s.fits c
          · simp [h0, hst, hu]
          · simpa [h0, hst, hu, hn, eq_comm (b := pts)] using
              fun (_ : pts = s.points c) => hfresh

/-- `sourcePoints` reads the state only through the stored scan. -/
theorem sourcePoints_congr (cfg : Config) (st st' : State) (now : Nat)
    (scanPts : Option (List Coords)) (h : st.scan = st'.scan) :
    sourcePoints cfg st now scanPts = sourcePoints cfg st' now scanPts := by
  simp [sourcePoints, h]

/-! ## The first triggered stop zone -/

theorem IsFirstStop.unique {zones : List Zone} {pts : List Point} {k k' : Nat}
    (h : IsFirstStop zones pts k) (h' : IsFirstStop zones pts k') : k = k' := by
  obtain ⟨z, hz, hs, ht, hmin⟩ := h
  obtain ⟨z', hz', hs', ht', hmin'⟩ := h'
  rcases lt_trichotomy k k' with hlt | heq | hgt
  · have := hmin' k z hlt hz hs
    simp [ht] at this
  · exact heq
  · have := hmin k' z' hgt hz' hs'
    simp [ht'] at this

private theorem find?_zipIdx_map {α : Type} (p : α → Bool) (l : List α) (n : Nat) :
    ((l.zipIdx n).find? (fun zi => p zi.1)).map (·.2) = (l.findIdx? p).map (· + n) := by
  induction l generalizing n with
  | nil => simp
  | cons a l ih =>
    rw [List.zipIdx_cons, List.find?_cons, List.findIdx?_cons]
    by_cases ha : p a = true
    · simp [ha]
    · simp only [ha, Bool.false_eq_true, ↓reduceIte, ih, Option.map_map]
      congr 1
      funext i
      simp only [Function.comp_apply]
      omega

theorem firstStop_eq_findIdx? (cfg : Config) (pts : List Point) :
    firstStop cfg pts = cfg.zones.findIdx? (fun z => z.isStop && z.triggered pts) := by
  unfold firstStop
  have := find?_zipIdx_map (fun z => z.isStop && z.triggered pts) cfg.zones 0
  simpa using this

/-- `firstStop` returns the index of the first triggered stop zone. -/
theorem firstStop_eq_some_iff (cfg : Config) (pts : List Point) (k : Nat) :
    firstStop cfg pts = some k ↔ IsFirstStop cfg.zones pts k := by
  rw [firstStop_eq_findIdx?, List.findIdx?_eq_some_iff_getElem]
  constructor
  · rintro ⟨hk, hp, hmin⟩
    simp only [Bool.and_eq_true, isStop_iff] at hp
    refine ⟨cfg.zones[k], by simp, hp.1, hp.2, ?_⟩
    intro j z' hj hz' hs'
    obtain ⟨hj', rfl⟩ := List.getElem?_eq_some_iff.mp hz'
    have := hmin j hj
    simp only [Bool.and_eq_true, isStop_iff, not_and, Bool.not_eq_true] at this
    exact this hs'
  · rintro ⟨z, hz, hs, ht, hmin⟩
    obtain ⟨hk, rfl⟩ := List.getElem?_eq_some_iff.mp hz
    refine ⟨hk, by simp [isStop_iff, hs, ht], ?_⟩
    intro j hj
    simp only [Bool.and_eq_true, isStop_iff, not_and, Bool.not_eq_true]
    exact hmin j _ hj (by simp [Nat.lt_trans hj hk])

/-- `firstStop` returns nothing iff no stop zone is triggered. -/
theorem firstStop_eq_none_iff (cfg : Config) (pts : List Point) :
    firstStop cfg pts = none ↔ NoStop cfg.zones pts := by
  rw [firstStop_eq_findIdx?, List.findIdx?_eq_none_iff]
  simp [NoStop, isStop_iff]

/-- If some stop zone is triggered, there is a first one. -/
theorem exists_isFirstStop {zones : List Zone} {pts : List Point} {z : Zone} (hz : z ∈ zones)
    (hs : z.action = .stop) (ht : z.triggered pts = true) : ∃ k, IsFirstStop zones pts k := by
  cases h : firstStop ⟨zones, true, 0, 0⟩ pts with
  | none =>
    have := (firstStop_eq_none_iff _ _).mp h z hz hs
    simp [ht] at this
  | some k => exact ⟨k, (firstStop_eq_some_iff ⟨zones, true, 0, 0⟩ pts k).mp h⟩

/-! ## What a zone demands -/

theorem isApproach_iff (z : Zone) : z.isApproach = true ↔ ∃ c, z.action = .approach c := by
  unfold Zone.isApproach
  cases z.action <;> simp

/-- A stop zone demands no ratio. -/
theorem demand_of_stop {z : Zone} (pts : List Point) (h : z.action = .stop) :
    z.demand pts = none := by
  simp [Zone.demand, h]

/-- A slowdown zone demands its ratio iff it is triggered, and no other
ratio. -/
theorem demand_slowdown_iff {z : Zone} {r : Nat} (pts : List Point) (r' : Nat)
    (h : z.action = .slowdown r) : z.demand pts = some r' ↔ r' = r ∧ z.triggered pts = true := by
  simp only [Zone.demand, h]
  by_cases ht : z.triggered pts = true
  · simp only [ht, ↓reduceIte, Option.some.injEq, and_true]
    exact eq_comm
  · simp [ht]

theorem demand_of_slowdown {z : Zone} {r : Nat} {pts : List Point} (h : z.action = .slowdown r)
    (ht : z.triggered pts = true) : z.demand pts = some r :=
  (demand_slowdown_iff pts r h).mpr ⟨rfl, ht⟩

/-- What an approach zone demands. -/
theorem demand_of_approach {z : Zone} {c : Nat} (pts : List Point) (h : z.action = .approach c) :
    z.demand pts =
      if z.enabled && z.shape.isSet then some (if z.triggered pts then 0 else claimRatio c)
      else none := by
  simp [Zone.demand, h]

/-- The coordinate limit for vertices, written out: both coordinates are at
most 999,997 mm in size. -/
theorem inRange_vertex_limit_iff (p : Point) :
    p.inRange (coordLimit - 3) = true ↔ p.x.natAbs ≤ 999997 ∧ p.y.natAbs ≤ 999997 := by
  have hc : coordLimit - 3 = 999997 := rfl
  rw [hc]
  unfold Point.inRange
  rw [Bool.and_eq_true]
  exact ⟨fun h => ⟨of_decide_eq_true h.1, of_decide_eq_true h.2⟩,
    fun h => ⟨decide_eq_true h.1, decide_eq_true h.2⟩⟩

/-- Beyond the coordinate limit for vertices, written out. -/
theorem inRange_vertex_limit_eq_false_iff (p : Point) :
    p.inRange (coordLimit - 3) = false ↔ 999997 < p.x.natAbs ∨ 999997 < p.y.natAbs := by
  rw [← Bool.not_eq_true, inRange_vertex_limit_iff]
  omega

/-- What a stop zone demands, in the form of the primary spec
`what_a_zone_demands`: nothing. -/
theorem demand_eq_none_of_stop (z : Zone) (pts : List Point) (ha : z.action = .stop) :
    z.demand pts = none := by
  simp [Zone.demand, ha]

/-- What a slowdown zone demands, as one equation. -/
theorem demand_eq_of_slowdown (z : Zone) (pts : List Point) (r : Nat)
    (ha : z.action = .slowdown r) :
    z.demand pts = if z.triggered pts = true then some r else none := by
  simp [Zone.demand, ha]

/-- An enabled approach zone that has a shape always demands a ratio: 0 if it
is triggered, otherwise its claim if that is at most the pattern of 1.0, and 0
if not. -/
theorem demand_eq_of_approach_set (z : Zone) (pts : List Point) (c : Nat) (s : Shape)
    (ha : z.action = .approach c) (he : z.enabled = true) (hs : z.shape = .fixed s) :
    z.demand pts =
      some (if z.triggered pts = true then 0 else if c ≤ F64.one then c else 0) := by
  simp [Zone.demand, ha, he, hs, ZoneShape.isSet, claimRatio]

/-- An approach zone that is disabled or has no shape demands nothing. -/
theorem demand_eq_none_of_approach_off (z : Zone) (pts : List Point) (c : Nat)
    (ha : z.action = .approach c) (hoff : z.enabled = false ∨ z.shape = .topic) :
    z.demand pts = none := by
  rcases hoff with h | h <;> simp [Zone.demand, ha, h, ZoneShape.isSet]

/-- The ratio of a claim is a pattern of a number in `[0, 1]`. -/
theorem claimRatio_le_one (c : Nat) : claimRatio c ≤ F64.one := by
  unfold claimRatio
  split
  · assumption
  · exact Nat.zero_le _

/-- A claim whose pattern is that of a number in `[0, 1]` is taken as it
is. -/
theorem claimRatio_of_le {c : Nat} (h : c ≤ F64.one) : claimRatio c = c := by
  simp [claimRatio, h]

/-- Any other claim counts as 0.0. -/
theorem claimRatio_of_lt {c : Nat} (h : F64.one < c) : claimRatio c = 0 := by
  simp [claimRatio, Nat.not_le.mpr h]

/-! ## The zone that wins among those that demand a ratio -/

theorem IsBest.unique {zones : List Zone} {pts : List Point} {k k' r r' : Nat}
    (h : IsBest zones pts k r) (h' : IsBest zones pts k' r') :
    k = k' ∧ r = r' := by
  obtain ⟨z, hz, hd, -, hmin⟩ := h
  obtain ⟨z', hz', hd', -, hmin'⟩ := h'
  have h1 := hmin k' z' r' hz' hd'
  have h2 := hmin' k z r hz hd
  have hr : r = r' := le_antisymm h1.1 h2.1
  refine ⟨?_, hr⟩
  rcases lt_trichotomy k k' with hlt | heq | hgt
  · have := h2.2 hlt
    omega
  · exact heq
  · have := h1.2 hgt
    omega

theorem IsBest.not_noSlowdown {zones : List Zone} {pts : List Point} {k r : Nat}
    (h : IsBest zones pts k r) : ¬ NoSlowdown zones pts := by
  obtain ⟨z, hz, hd, hlt, -⟩ := h
  intro hn
  have := hn z (List.mem_of_getElem? hz) r hd
  omega

theorem IsBestSlowdown.isBest {zones : List Zone} {pts : List Point} {k r : Nat}
    (h : IsBestSlowdown zones pts k r) : IsBest zones pts k r := by
  obtain ⟨z, hz, ha, ht, hlt, hmin⟩ := h
  exact ⟨z, hz, demand_of_slowdown ha ht, hlt, hmin⟩

theorem IsBestApproach.isBest {zones : List Zone} {pts : List Point} {k r : Nat}
    (h : IsBestApproach zones pts k r) : IsBest zones pts k r := by
  obtain ⟨z, hz, -, hd, hlt, hmin⟩ := h
  exact ⟨z, hz, hd, hlt, hmin⟩

theorem IsBestSlowdown.unique {zones : List Zone} {pts : List Point} {k k' r r' : Nat}
    (h : IsBestSlowdown zones pts k r) (h' : IsBestSlowdown zones pts k' r') :
    k = k' ∧ r = r' := h.isBest.unique h'.isBest

theorem IsBestSlowdown.not_noSlowdown {zones : List Zone} {pts : List Point} {k r : Nat}
    (h : IsBestSlowdown zones pts k r) : ¬ NoSlowdown zones pts := h.isBest.not_noSlowdown

/-- The best zone is a slowdown zone or an approach zone. -/
theorem isBest_iff (zones : List Zone) (pts : List Point) (k r : Nat) :
    IsBest zones pts k r ↔ IsBestSlowdown zones pts k r ∨ IsBestApproach zones pts k r := by
  constructor
  · rintro ⟨z, hz, hd, hlt, hmin⟩
    cases ha : z.action with
    | stop => rw [demand_of_stop pts ha] at hd; cases hd
    | slowdown r0 =>
      obtain ⟨rfl, ht⟩ := (demand_slowdown_iff pts r ha).mp hd
      exact Or.inl ⟨z, hz, ha, ht, hlt, hmin⟩
    | approach c => exact Or.inr ⟨z, hz, (isApproach_iff z).mpr ⟨c, ha⟩, hd, hlt, hmin⟩
  · rintro (h | h)
    · exact h.isBest
    · exact h.isBest

/-- The best zone is a slowdown zone iff it is not an approach zone. -/
theorem isBestSlowdown_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    IsBestSlowdown cfg.zones pts k r ↔ IsBest cfg.zones pts k r ∧ cfg.approachAt k = false := by
  constructor
  · intro h
    refine ⟨h.isBest, ?_⟩
    obtain ⟨z, hz, ha, -⟩ := h
    simp [Config.approachAt, hz, Zone.isApproach, ha]
  · rintro ⟨hb, hk⟩
    rcases (isBest_iff _ _ _ _).mp hb with h | ⟨z, hz, hap, -⟩
    · exact h
    · simp [Config.approachAt, hz, hap] at hk

theorem isBestApproach_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    IsBestApproach cfg.zones pts k r ↔ IsBest cfg.zones pts k r ∧ cfg.approachAt k = true := by
  constructor
  · intro h
    refine ⟨h.isBest, ?_⟩
    obtain ⟨z, hz, hap, -⟩ := h
    simp [Config.approachAt, hz, hap]
  · rintro ⟨hb, hk⟩
    rcases (isBest_iff _ _ _ _).mp hb with ⟨z, hz, ha, -⟩ | h
    · simp [Config.approachAt, hz, Zone.isApproach, ha] at hk
    · exact h

/-- The selection loop over a zone list, as in `bestSlowdown`. -/
private def bestOf (zones : List Zone) (pts : List Point) : Nat × Option Nat :=
  zones.zipIdx.foldl (slowdownStep pts) (F64.one, none)

private theorem bestOf_spec (zones : List Zone) (pts : List Point) :
    (bestOf zones pts = (F64.one, none) ∧ NoSlowdown zones pts) ∨
    ∃ k r, bestOf zones pts = (r, some k) ∧ IsBest zones pts k r := by
  induction zones using List.reverseRecOn with
  | nil => left; simp [bestOf, NoSlowdown]
  | append_singleton zs z ih =>
    have hfold : bestOf (zs ++ [z]) pts = slowdownStep pts (bestOf zs pts) (z, zs.length) := by
      simp [bestOf, List.zipIdx_append, List.foldl_append]
    rw [hfold]
    -- what the new zone contributes
    cases hd : z.demand pts with
    | none =>
      have hstep : ∀ b, slowdownStep pts b (z, zs.length) = b := by
        intro b; simp [slowdownStep, hd]
      rw [hstep]
      rcases ih with ⟨hb, hn⟩ | ⟨k, r, hb, z0, hz0, hd0, hlt0, hmin⟩
      · left
        refine ⟨hb, ?_⟩
        intro z' hz' r' hd'
        rcases List.mem_append.mp hz' with h | h
        · exact hn z' h r' hd'
        · simp only [List.mem_singleton] at h
          subst h
          simp [hd] at hd'
      · right
        refine ⟨k, r, hb, z0, ?_, hd0, hlt0, ?_⟩
        · have hk := (List.getElem?_eq_some_iff.mp hz0).1
          simp [List.getElem?_append_left hk, hz0]
        · intro j z' r' hz' hd'
          by_cases hj : j < zs.length
          · rw [List.getElem?_append_left hj] at hz'
            exact hmin j z' r' hz' hd'
          · have hj' := (List.getElem?_eq_some_iff.mp hz').1
            simp only [List.length_append, List.length_singleton] at hj'
            have : j = zs.length := by omega
            subst this
            simp only [List.getElem?_concat_length, Option.some.injEq] at hz'
            subst hz'
            simp [hd] at hd'
    | some rz =>
      by_cases hsel : rz < (bestOf zs pts).1
      · -- the new zone replaces the best so far
        have hstep : slowdownStep pts (bestOf zs pts) (z, zs.length) = (rz, some zs.length) := by
          simp [slowdownStep, hd, hsel]
        rw [hstep]
        right
        refine ⟨zs.length, rz, rfl, z, by simp, hd, ?_, ?_⟩
        · rcases ih with ⟨hb, -⟩ | ⟨k, r, hb, z0, -, -, hlt0, -⟩
          · have := hsel; rw [hb] at this; exact this
          · have := hsel; rw [hb] at this; exact lt_trans this hlt0
        · intro j z' r' hz' hd'
          by_cases hj : j < zs.length
          · rw [List.getElem?_append_left hj] at hz'
            rcases ih with ⟨hb, hn⟩ | ⟨k, r, hb, z0, -, -, -, hmin⟩
            · have h1 := hn z' (List.mem_of_getElem? hz') r' hd'
              have := hsel; rw [hb] at this
              simp only at this
              omega
            · have h1 := (hmin j z' r' hz' hd').1
              have := hsel; rw [hb] at this
              simp only at this
              omega
          · have hj' := (List.getElem?_eq_some_iff.mp hz').1
            simp only [List.length_append, List.length_singleton] at hj'
            have : j = zs.length := by omega
            subst this
            simp only [List.getElem?_concat_length, Option.some.injEq] at hz'
            subst hz'
            rw [hd] at hd'
            cases hd'
            simp
      · -- the best so far is kept
        have hstep : slowdownStep pts (bestOf zs pts) (z, zs.length) = bestOf zs pts := by
          simp [slowdownStep, hd, hsel]
        rw [hstep]
        rcases ih with ⟨hb, hn⟩ | ⟨k, r, hb, z0, hz0, hd0, hlt0, hmin⟩
        · left
          refine ⟨hb, ?_⟩
          intro z' hz' r' hd'
          rcases List.mem_append.mp hz' with h | h
          · exact hn z' h r' hd'
          · simp only [List.mem_singleton] at h
            subst h
            rw [hd] at hd'
            cases hd'
            rw [hb] at hsel
            simpa using hsel
        · right
          have hk := (List.getElem?_eq_some_iff.mp hz0).1
          refine ⟨k, r, hb, z0, ?_, hd0, hlt0, ?_⟩
          · simp [List.getElem?_append_left hk, hz0]
          · intro j z' r' hz' hd'
            by_cases hj : j < zs.length
            · rw [List.getElem?_append_left hj] at hz'
              exact hmin j z' r' hz' hd'
            · have hj' := (List.getElem?_eq_some_iff.mp hz').1
              simp only [List.length_append, List.length_singleton] at hj'
              have : j = zs.length := by omega
              subst this
              simp only [List.getElem?_concat_length, Option.some.injEq] at hz'
              subst hz'
              rw [hd] at hd'
              cases hd'
              rw [hb] at hsel
              simp only [not_lt] at hsel
              exact ⟨hsel, fun h => by omega⟩

/-- `bestSlowdown` either selects nothing and returns the ratio 1, with no
zone demanding a ratio below 1, or selects the best zone. -/
theorem bestSlowdown_spec (cfg : Config) (pts : List Point) :
    (bestSlowdown cfg pts = (F64.one, none) ∧ NoSlowdown cfg.zones pts) ∨
    ∃ k r, bestSlowdown cfg pts = (r, some k) ∧ IsBest cfg.zones pts k r :=
  bestOf_spec cfg.zones pts

/-- `bestSlowdown` selects zone `k` with ratio `r` iff `k` is the
first zone that demands the smallest ratio pattern, and that is below the
pattern of 1.0. -/
theorem bestSlowdown_eq_some_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    bestSlowdown cfg pts = (r, some k) ↔ IsBest cfg.zones pts k r := by
  rcases bestSlowdown_spec cfg pts with ⟨hb, hn⟩ | ⟨k', r', hb, hbest⟩
  · rw [hb]
    constructor
    · intro h; simp at h
    · intro h; exact absurd hn h.not_noSlowdown
  · rw [hb]
    constructor
    · intro h
      simp only [Prod.mk.injEq, Option.some.injEq] at h
      rw [← h.1, ← h.2]; exact hbest
    · intro h
      obtain ⟨rfl, rfl⟩ := hbest.unique h
      rfl

/-- `bestSlowdown` selects nothing iff no zone demands a ratio
below 1. -/
theorem bestSlowdown_snd_eq_none_iff (cfg : Config) (pts : List Point) :
    (bestSlowdown cfg pts).2 = none ↔ NoSlowdown cfg.zones pts := by
  rcases bestSlowdown_spec cfg pts with ⟨hb, hn⟩ | ⟨k', r', hb, hbest⟩
  · simp [hb, hn]
  · simp only [hb, reduceCtorEq, false_iff]
    exact hbest.not_noSlowdown

/-- If a zone demands a ratio below 1, there is a best one, and its ratio is
at most that zone's. -/
theorem exists_isBest {zones : List Zone} {pts : List Point} {z : Zone} {rz : Nat}
    (hz : z ∈ zones) (hd : z.demand pts = some rz) (hlt : rz < F64.one) :
    ∃ k r, IsBest zones pts k r ∧ r ≤ rz := by
  rcases bestSlowdown_spec ⟨zones, true, 0, 0⟩ pts with ⟨-, hn⟩ | ⟨k, r, -, hbest⟩
  · have := hn z hz rz hd
    omega
  · refine ⟨k, r, hbest, ?_⟩
    obtain ⟨j, hj⟩ := List.mem_iff_getElem?.mp hz
    obtain ⟨z0, -, -, -, hmin⟩ := hbest
    exact (hmin j z rz hj hd).1

/-! ## The action for given points -/

/-- The zones demand a stop named after zone `k` iff `k` is the first
triggered stop zone. -/
theorem zonesAction_eq_stopZone_iff (cfg : Config) (pts : List Point) (k : Nat) :
    zonesAction cfg pts = .stopZone k ↔ IsFirstStop cfg.zones pts k := by
  rw [← firstStop_eq_some_iff]
  unfold zonesAction
  cases h : firstStop cfg pts with
  | some k' => simp
  | none =>
    rcases hb : bestSlowdown cfg pts with ⟨r, _ | k'⟩
    · simp
    · by_cases hk : cfg.approachAt k' = true <;> simp [hk]

/-- The zones demand a slowdown by `r`, named after zone `k`, iff no
stop zone is triggered and `k` is the best zone, a slowdown zone, with ratio
`r`. -/
theorem zonesAction_eq_slowdown_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    zonesAction cfg pts = .slowdown k r ↔
      NoStop cfg.zones pts ∧ IsBestSlowdown cfg.zones pts k r := by
  rw [← firstStop_eq_none_iff, isBestSlowdown_iff, ← bestSlowdown_eq_some_iff]
  unfold zonesAction
  cases h : firstStop cfg pts with
  | some k' => simp
  | none =>
    rcases hb : bestSlowdown cfg pts with ⟨r', _ | k'⟩
    · simp
    · cases hk : cfg.approachAt k'
      · simp only [hk, Bool.false_eq_true, ↓reduceIte, Action.slowdown.injEq, true_and,
          Prod.mk.injEq, Option.some.injEq]
        constructor
        · rintro ⟨rfl, rfl⟩; exact ⟨⟨rfl, rfl⟩, hk⟩
        · rintro ⟨⟨rfl, rfl⟩, -⟩; exact ⟨rfl, rfl⟩
      · simp only [hk, ↓reduceIte, reduceCtorEq, true_and, Prod.mk.injEq, Option.some.injEq,
          false_iff]
        rintro ⟨⟨-, rfl⟩, hk'⟩
        rw [hk] at hk'; cases hk'

/-- The zones demand an approach by `r`, named after zone `k`, iff
no stop zone is triggered and `k` is the best zone, an approach zone, with
ratio `r`. -/
theorem zonesAction_eq_approach_iff (cfg : Config) (pts : List Point) (k r : Nat) :
    zonesAction cfg pts = .approach k r ↔
      NoStop cfg.zones pts ∧ IsBestApproach cfg.zones pts k r := by
  rw [← firstStop_eq_none_iff, isBestApproach_iff, ← bestSlowdown_eq_some_iff]
  unfold zonesAction
  cases h : firstStop cfg pts with
  | some k' => simp
  | none =>
    rcases hb : bestSlowdown cfg pts with ⟨r', _ | k'⟩
    · simp
    · cases hk : cfg.approachAt k'
      · simp only [hk, Bool.false_eq_true, ↓reduceIte, reduceCtorEq, true_and, Prod.mk.injEq,
          Option.some.injEq, false_iff]
        rintro ⟨⟨-, rfl⟩, hk'⟩
        rw [hk] at hk'; cases hk'
      · simp only [hk, ↓reduceIte, Action.approach.injEq, true_and, Prod.mk.injEq,
          Option.some.injEq]
        constructor
        · rintro ⟨rfl, rfl⟩; exact ⟨⟨rfl, rfl⟩, hk⟩
        · rintro ⟨⟨rfl, rfl⟩, -⟩; exact ⟨rfl, rfl⟩

/-- The zones leave the command alone iff no stop zone is triggered and
no zone demands a ratio below 1. -/
theorem zonesAction_eq_pass_iff (cfg : Config) (pts : List Point) :
    zonesAction cfg pts = .pass ↔ NoStop cfg.zones pts ∧ NoSlowdown cfg.zones pts := by
  rw [← firstStop_eq_none_iff, ← bestSlowdown_snd_eq_none_iff]
  unfold zonesAction
  cases h : firstStop cfg pts with
  | some k' => simp
  | none =>
    rcases hb : bestSlowdown cfg pts with ⟨r', _ | k'⟩
    · simp
    · by_cases hk : cfg.approachAt k' = true <;> simp [hk]

/-- `stopSource` is never the answer of the zones; it is reserved for an
invalid source. -/
theorem zonesAction_ne_stopSource (cfg : Config) (pts : List Point) :
    zonesAction cfg pts ≠ .stopSource := by
  unfold zonesAction
  cases h : firstStop cfg pts with
  | some k' => simp
  | none =>
    rcases hb : bestSlowdown cfg pts with ⟨r', _ | k'⟩
    · simp
    · by_cases hk : cfg.approachAt k' = true <;> simp [hk]

/-- The action depends on the zones and the points only through, for each
zone in order: whether it is a triggered stop zone, the ratio it demands, and
whether it is an approach zone. -/
theorem zonesAction_eq_of_map (cfg cfg' : Config) (pts pts' : List Point)
    (h : cfg.zones.map (fun z => (z.isStop && z.triggered pts, z.demand pts, z.isApproach)) =
      cfg'.zones.map (fun z => (z.isStop && z.triggered pts', z.demand pts', z.isApproach))) :
    zonesAction cfg pts = zonesAction cfg' pts' := by
  have hfirst : firstStop cfg pts = firstStop cfg' pts' := by
    rw [firstStop_eq_findIdx?, firstStop_eq_findIdx?]
    have key : ∀ (zs : List Zone) (q : List Point),
        zs.findIdx? (fun z => z.isStop && z.triggered q) =
          (zs.map (fun z => (z.isStop && z.triggered q, z.demand q, z.isApproach))).findIdx?
            (fun a => a.1) := by
      intro zs q
      rw [List.findIdx?_map]
      rfl
    rw [key, key, h]
  have hbest : bestSlowdown cfg pts = bestSlowdown cfg' pts' := by
    have key : ∀ (zs : List Zone) (q : List Point),
        zs.zipIdx.foldl (slowdownStep q) (F64.one, none) =
          (zs.map (fun z => (z.isStop && z.triggered q, z.demand q, z.isApproach))).zipIdx.foldl
            (fun (best : Nat × Option Nat) (ai : (Bool × Option Nat × Bool) × Nat) =>
              match ai.1.2.1 with
              | some r => if r < best.1 then (r, some ai.2) else best
              | none => best)
            (F64.one, none) := by
      intro zs q
      rw [List.zipIdx_map, List.foldl_map]
      rfl
    unfold bestSlowdown
    rw [key, key, h]
  have happ : ∀ k, cfg.approachAt k = cfg'.approachAt k := by
    intro k
    have hk := congrArg (fun l => l[k]?.map (fun a => a.2.2)) h
    simp only [List.getElem?_map, Option.map_map] at hk
    unfold Config.approachAt
    cases h1 : cfg.zones[k]? <;> cases h2 : cfg'.zones[k]? <;> simp_all
  unfold zonesAction
  rw [hfirst, hbest]
  simp only [happ]

/-- The action depends on the points only through which zones they trigger. -/
theorem zonesAction_congr (cfg : Config) (pts pts' : List Point)
    (h : ∀ z ∈ cfg.zones, z.triggered pts = z.triggered pts') :
    zonesAction cfg pts = zonesAction cfg pts' := by
  apply zonesAction_eq_of_map
  apply List.map_congr_left
  intro z hz
  simp only [Zone.demand, h z hz]

/-! ## The zones with their shapes filled in -/

/-- Filling in a shape changes neither the action nor the flag. The
threshold is the configured one, except for a topic zone whose entry is the
mark of an unusable message (ND6), where it is 0. -/
theorem withShape_fields (z : Zone) (sh : Option TopicShape) :
    (z.withShape sh).action = z.action ∧
      ((z.withShape sh).minPoints = z.minPoints ∨
        (z.shape = .topic ∧ (∃ t, sh = some t ∧ t.unusable = true) ∧
          (z.withShape sh).minPoints = 0)) ∧
      (z.withShape sh).enabled = z.enabled := by
  unfold Zone.withShape
  split
  · rename_i t hz
    refine ⟨rfl, ?_, rfl⟩
    cases hu : t.unusable
    · left; simp
    · right; exact ⟨hz, ⟨t, rfl, hu⟩, by simp⟩
  · exact ⟨rfl, Or.inl rfl, rfl⟩

/-- A fixed zone is not affected by the state. -/
theorem withShape_of_fixed (z : Zone) (sh : Option TopicShape) (s : Shape)
    (h : z.shape = .fixed s) : z.withShape sh = z := by
  unfold Zone.withShape
  split
  · rename_i h'; rw [h] at h'; cases h'
  · rfl

/-- A topic zone without shape stays without one. -/
theorem withShape_none (z : Zone) : z.withShape none = z := by
  unfold Zone.withShape
  split
  · rename_i h; cases h
  · rfl

/-- A topic zone with an entry is the polygon of the entry's current
vertices; its threshold is the configured one, or 0 if the entry is the mark
of an unusable message (ND6). -/
theorem withShape_of_topic (z : Zone) (sh : TopicShape) (h : z.shape = .topic) :
    z.withShape (some sh) =
      { z with shape := .fixed (.polygon sh.current),
               minPoints := if sh.unusable then 0 else z.minPoints } := by
  simp [Zone.withShape, h]

theorem withShapes_length (cfg : Config) (shapes : List (Option TopicShape)) :
    (cfg.withShapes shapes).zones.length = cfg.zones.length := by
  simp [Config.withShapes]

/-- `sourcePoints_eq_some_iff` with nothing left to look up: the points are
the stored scan's valid readings, in order, at the positions handed over. -/
theorem sourcePoints_eq_some_iff_readings (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (pts : List Point) :
    sourcePoints cfg st now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ c.length = s.beams.length ∧
            pts = ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map
              (fun bc => scanPointMm bc.2)) ∨
          ((∀ c, scanPts = some c → c.length ≠ s.beams.length) ∧
            cfg.sourceTimeout = 0 ∧ pts = []))) := by
  rw [sourcePoints_eq_some_iff]
  refine or_congr Iff.rfl (or_congr Iff.rfl (and_congr_right fun _ => exists_congr fun s =>
    and_congr_right fun hs => and_congr_right fun _ => ?_))
  have key : NoScanPoints st scanPts ↔ ∀ c, scanPts = some c → c.length ≠ s.beams.length := by
    simp only [NoScanPoints, hs, Option.some.injEq, Scan.fits, beq_eq_false_iff_ne]
    exact ⟨fun h c hc => h s c rfl hc, fun h s1 c e hc => e ▸ h c hc⟩
  rw [key]
  simp [Scan.fits, Scan.points]

/-- A zone is triggered exactly when it is enabled, has a shape, and at least
`minPoints` of the points are inside that shape. -/
theorem triggered_iff_shape (z : Zone) (pts : List Point) :
    z.triggered pts = true ↔
      z.enabled = true ∧ ∃ s, z.shape = .fixed s ∧ z.minPoints ≤ pts.countP s.contains := by
  rw [triggered_iff]
  cases hs : z.shape with
  | topic => simp [ZoneShape.isSet]
  | fixed s =>
    have : (ZoneShape.fixed s).contains = s.contains := by funext p; rfl
    simp [ZoneShape.isSet, this]

/-- Zone `k` of the configuration with shapes is zone `k` with entry `k` of
the shapes. -/
theorem withShapes_getElem? (cfg : Config) (shapes : List (Option TopicShape)) (k : Nat) :
    (cfg.withShapes shapes).zones[k]? =
      cfg.zones[k]?.map (fun z => z.withShape (shapes.getD k none)) := by
  simp only [Config.withShapes, List.getElem?_map, List.getElem?_zipIdx]
  cases cfg.zones[k]? <;> simp

theorem withShapes_fields (cfg : Config) (shapes : List (Option TopicShape)) :
    (cfg.withShapes shapes).sourceEnabled = cfg.sourceEnabled ∧
      (cfg.withShapes shapes).sourceTimeout = cfg.sourceTimeout ∧
      (cfg.withShapes shapes).stopPubTimeout = cfg.stopPubTimeout := ⟨rfl, rfl, rfl⟩

/-- A configured zone with its action, as it stands in the configuration with
shapes. -/
theorem withShapes_action (cfg : Config) (shapes : List (Option TopicShape)) (k : Nat) (z : Zone)
    (h : (cfg.withShapes shapes).zones[k]? = some z) :
    ∃ z0, cfg.zones[k]? = some z0 ∧ z = z0.withShape (shapes.getD k none) ∧
      z.action = z0.action ∧
      (z.minPoints = z0.minPoints ∨
        (z0.shape = .topic ∧ shapeUnusable shapes k = true ∧ z.minPoints = 0)) ∧
      z.enabled = z0.enabled := by
  rw [withShapes_getElem?] at h
  cases h0 : cfg.zones[k]? with
  | none => simp [h0] at h
  | some z0 =>
    simp only [h0, Option.map_some, Option.some.injEq] at h
    subst h
    refine ⟨z0, rfl, rfl, (withShape_fields z0 _).1, ?_, (withShape_fields z0 _).2.2⟩
    rcases (withShape_fields z0 (shapes.getD k none)).2.1 with h | ⟨h1, ⟨t, ht, hu⟩, h2⟩
    · exact Or.inl h
    · exact Or.inr ⟨h1, by unfold shapeUnusable; rw [ht]; exact hu, h2⟩

/-! ## The zones with their claims filled in -/

/-- A claim changes nothing of a zone that is not an approach zone. -/
theorem withClaim_of_not_approach (z : Zone) (c : Nat) (h : z.isApproach = false) :
    z.withClaim c = z := by
  unfold Zone.withClaim
  unfold Zone.isApproach at h
  cases ha : z.action <;> simp_all

/-- An approach zone takes the claim; nothing else of it changes. -/
theorem withClaim_of_approach (z : Zone) (c c0 : Nat) (h : z.action = .approach c0) :
    z.withClaim c = { z with action := .approach c } := by
  simp [Zone.withClaim, h]

/-- A claim changes neither the shape, the threshold nor the flag of a zone,
nor what kind of zone it is. -/
theorem withClaim_fields (z : Zone) (c : Nat) :
    (z.withClaim c).shape = z.shape ∧ (z.withClaim c).minPoints = z.minPoints ∧
      (z.withClaim c).enabled = z.enabled ∧ (z.withClaim c).isStop = z.isStop ∧
      (z.withClaim c).isApproach = z.isApproach := by
  unfold Zone.withClaim
  cases ha : z.action <;> simp [Zone.isStop, Zone.isApproach, ha]

/-- A claim does not change whether a zone is triggered. -/
theorem withClaim_triggered (z : Zone) (c : Nat) (pts : List Point) :
    (z.withClaim c).triggered pts = z.triggered pts := by
  obtain ⟨h1, h2, h3, -, -⟩ := withClaim_fields z c
  unfold Zone.triggered Zone.count
  rw [h1, h2, h3]

/-- A claim does not change the action of a stop zone or a slowdown zone. -/
theorem withClaim_action_of_not_approach (z : Zone) (c : Nat) (h : z.isApproach = false) :
    (z.withClaim c).action = z.action := by
  rw [withClaim_of_not_approach z c h]

theorem withClaims_length (cfg : Config) (claims : List Nat) :
    (cfg.withClaims claims).zones.length = cfg.zones.length := by
  simp [Config.withClaims]

/-- Zone `k` of the configuration with claims is zone `k` with entry `k` of
the claims, or with the pattern 0 if there is no such entry. -/
theorem withClaims_getElem? (cfg : Config) (claims : List Nat) (k : Nat) :
    (cfg.withClaims claims).zones[k]? =
      cfg.zones[k]?.map (fun z => z.withClaim (claims.getD k 0)) := by
  simp only [Config.withClaims, List.getElem?_map, List.getElem?_zipIdx]
  cases cfg.zones[k]? <;> simp

theorem withClaims_fields (cfg : Config) (claims : List Nat) :
    (cfg.withClaims claims).sourceEnabled = cfg.sourceEnabled ∧
      (cfg.withClaims claims).sourceTimeout = cfg.sourceTimeout ∧
      (cfg.withClaims claims).stopPubTimeout = cfg.stopPubTimeout := ⟨rfl, rfl, rfl⟩

theorem withClaims_approachAt (cfg : Config) (claims : List Nat) (k : Nat) :
    (cfg.withClaims claims).approachAt k = cfg.approachAt k := by
  unfold Config.approachAt
  rw [withClaims_getElem?]
  cases cfg.zones[k]? with
  | none => rfl
  | some z => simp [(withClaim_fields z _).2.2.2.2]

/-- A configuration without approach zones is not changed by claims. -/
theorem withClaims_of_no_approach (cfg : Config) (claims : List Nat)
    (h : ∀ z ∈ cfg.zones, z.isApproach = false) : cfg.withClaims claims = cfg := by
  have hz : (cfg.withClaims claims).zones = cfg.zones := by
    apply List.ext_getElem?
    intro k
    rw [withClaims_getElem?]
    cases hk : cfg.zones[k]? with
    | none => rfl
    | some z =>
      simp only [Option.map_some, Option.some.injEq]
      exact withClaim_of_not_approach z _ (h z (List.mem_of_getElem? hk))
  cases cfg
  rw [Config.withClaims, Config.mk.injEq]
  exact ⟨hz, rfl, rfl, rfl⟩

end ROSlean.CollisionMonitor
