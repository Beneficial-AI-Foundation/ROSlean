import PROOF.ROSlean.CollisionMonitor.Margin
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Requests

/-!
# Rounding, stated on the settings as given and on the running monitor

The facts of `Margin.lean`, `Convert.lean` and `Geometry.lean` in the form the
primary specs of `SPECS_FOR_HUMANS/Correctness/CollisionMonitorGeometry.lean`
and `far_away_points_change_nothing` state them:

* a corner of a configured polygon against the number given, sign included
  (`vertexMm_sub_le`), and the edge margin for the polygon the settings
  requests build (`contains_of_shim_settings`);
* the directions of the rounding, under the names the primary spec wraps
  (`coordMm_toward_zero`, `radiusMm_at_least_one_more`);
* what the circle test and the edge margin are, exactly
  (`circle_test_exact`, `margin_is_sqrt5`);
* the zones a command is tested against lie within the coordinate limit after
  any requests (`described_live_zones_bounded`), and what follows for far
  points (`far_point_in_no_bounded_shape`, `bounded_zones_ignore_far_points`).
-/

set_option linter.style.longLine false

namespace ROSlean.CollisionMonitor.Margin

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI
open ROSlean.CollisionMonitor ROSlean.CollisionMonitor.Convert ROSlean.CollisionMonitor.FFI

/-- A configured corner moves by at most half a millimetre, sign included. -/
theorem vertexMm_sub_le_aux (b : Nat) (v : Int) (h : vertexMm b = some v) :
    |sval32 b * 1000 - (v : ℝ)| ≤ 1 / 2 := by
  have habs := vertexMm_abs_sub_le b v h
  have hval : 0 ≤ val32 b := by unfold val32; positivity
  unfold vertexMm at h
  split at h
  · cases h
  · simp only at h
    have hv := Option.some.inj h
    unfold sval32
    cases hn : ROSleanCore.CollisionMonitorFFI.F32.neg b
    · rw [hn] at hv
      simp only [Bool.false_eq_true, ite_false] at hv ⊢
      have hv0 : (0 : ℝ) ≤ (v : ℝ) := by rw [← hv]; positivity
      rw [abs_of_nonneg hv0] at habs
      rw [abs_sub_comm]; exact habs
    · rw [hn] at hv
      simp only [ite_true] at hv ⊢
      have hvz : v ≤ 0 := by
        rw [← hv]; exact neg_nonpos.mpr (Int.natCast_nonneg _)
      have hv0 : (v : ℝ) ≤ 0 := by exact_mod_cast hvz
      rw [abs_of_nonpos hv0] at habs
      have : -val32 b * 1000 - (v : ℝ) = -(v : ℝ) - val32 b * 1000 := by ring
      rw [this]; exact habs

/-- The two coordinates of an accepted configured corner. -/
theorem vertexOfRaw_sub_le_aux (x y : UInt32) (p : Point) (h : vertexOfRaw x y = some p) :
    |sval32 x.toNat * 1000 - (p.x : ℝ)| ≤ 1 / 2 ∧ |sval32 y.toNat * 1000 - (p.y : ℝ)| ≤ 1 / 2 := by
  unfold vertexOfRaw at h
  cases hx : vertexMm x.toNat with
  | none => rw [hx] at h; cases h
  | some xm =>
    cases hy : vertexMm y.toNat with
    | none => rw [hx, hy] at h; cases h
    | some ym =>
      rw [hx, hy] at h
      have hp := Option.some.inj h
      subst hp
      exact ⟨vertexMm_sub_le_aux _ _ hx, vertexMm_sub_le_aux _ _ hy⟩

/-- **The edge of a configured polygon is covered.** `ps` are the corners as
the settings give them (pairs of binary32 patterns) and `vs` the corners the
polygon request built from them. A point of an edge between two corners as
given, in exact arithmetic, whose position the monitor is handed within
`δ ≤ 2/25` mm, is counted as inside. -/
theorem contains_of_shim_settings (δ : ℝ) (hδ0 : 0 ≤ δ) (hδ : δ ≤ 2 / 25)
    (ps : List (UInt32 × UInt32)) (vs : List Point)
    (hvs : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some)
    (c : Coords) (hx : F64.finite c.1 = true) (hy : F64.finite c.2 = true)
    (hsx : (scanPointMm c).x.natAbs < coordLimit) (hsy : (scanPointMm c).y.natAbs < coordLimit)
    (e : (UInt32 × UInt32) × (UInt32 × UInt32)) (he : e ∈ cyclicPairs ps) (q : ℝ × ℝ) (t : ℝ)
    (ht0 : 0 ≤ t) (ht1 : t ≤ 1)
    (hqx : q.1 = sval32 e.1.1.toNat * 1000 +
      t * (sval32 e.2.1.toNat * 1000 - sval32 e.1.1.toNat * 1000))
    (hqy : q.2 = sval32 e.1.2.toNat * 1000 +
      t * (sval32 e.2.2.toNat * 1000 - sval32 e.1.2.toNat * 1000))
    (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ) (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ) :
    (Shape.polygon vs).contains (scanPointMm c) = true := by
  let rnd : UInt32 × UInt32 → Point := fun xy => (vertexOfRaw xy.1 xy.2).getD ⟨0, 0⟩
  let ex : UInt32 × UInt32 → ℝ × ℝ :=
    fun xy => (sval32 xy.1.toNat * 1000, sval32 xy.2.toNat * 1000)
  have hsome : ∀ xy ∈ ps, vertexOfRaw xy.1 xy.2 = some (rnd xy) := by
    intro xy hxy
    have hm : vertexOfRaw xy.1 xy.2 ∈ vs.map some := by
      rw [← hvs]; exact List.mem_map_of_mem (f := fun xy => vertexOfRaw xy.1 xy.2) hxy
    obtain ⟨p, -, hp⟩ := List.mem_map.mp hm
    change vertexOfRaw xy.1 xy.2 = some ((vertexOfRaw xy.1 xy.2).getD ⟨0, 0⟩)
    rw [← hp]; rfl
  have hvs' : vs = ps.map rnd := by
    apply List.map_injective_iff.mpr (Option.some_injective Point)
    rw [← hvs, List.map_map]
    exact List.map_congr_left fun xy hxy => hsome xy hxy
  rw [hvs']
  obtain ⟨px, py⟩ := scanPointMm_sub_lt c hx hy hsx hsy
  refine contains_of_close ps ex rnd (1 / 2) (1 + δ) (by nlinarith)
    (fun xy hxy => vertexOfRaw_sub_le_aux xy.1 xy.2 (rnd xy) (hsome xy hxy)) e he q t ht0 ht1 hqx hqy
    _ ?_ ?_
  · rw [abs_lt] at px
    rw [abs_le] at hcx ⊢
    constructor <;> linarith
  · rw [abs_lt] at py
    rw [abs_le] at hcy ⊢
    constructor <;> linarith

/-- **A configured corner moves by at most half a millimetre, sign
included** (`vertexMm_sub_le_aux`, restated for the spec). -/
theorem vertexMm_sub_le (b : Nat) (v : Int) (h : vertexMm b = some v) :
    |sval32 b * 1000 - (v : ℝ)| ≤ 1 / 2 :=
  vertexMm_sub_le_aux b v h

/-- An accepted configured corner is within half a millimetre of the number
given, sign included, along each axis (`vertexOfRaw_sub_le_aux`, restated for
the spec). -/
theorem vertexOfRaw_sub_le (x y : UInt32) (p : Point) (h : vertexOfRaw x y = some p) :
    |sval32 x.toNat * 1000 - (p.x : ℝ)| ≤ 1 / 2 ∧ |sval32 y.toNat * 1000 - (p.y : ℝ)| ≤ 1 / 2 :=
  vertexOfRaw_sub_le_aux x y p h

/-- The edges the inside test walks are the consecutive pairs of corners,
closed by the pair from the last corner to the first (`edges_eq_cyclicPairs`,
restated for the spec). -/
theorem edges_are_cyclic_pairs (vs : List Point) : edges vs = cyclicPairs vs :=
  edges_eq_cyclicPairs vs

/-- **A position is cut toward zero**: its millimetres are never farther
from zero than the number given. -/
theorem coordMm_toward_zero (b : Nat) (hf : F64.finite b = true) :
    |((coordMm b : ℤ) : ℝ)| ≤ val64 b * 1000 :=
  coordMm_abs_le b hf

/-- **A radius grows by at least 1 mm.** -/
theorem radiusMm_at_least_one_more (b r : Nat) (h : radiusMm b = some r) :
    val64 b * 1000 + 1 ≤ (r : ℝ) :=
  radiusMm_ge b r h

/-- **The circle test, exactly**: the squared distance from the robot is
below the squared radius. -/
theorem circle_test_exact (r : Nat) (p : Point) :
    (Shape.circle r).contains p = true ↔ p.x ^ 2 + p.y ^ 2 < (r : Int) ^ 2 :=
  contains_circle_iff r p

/-- **The edge margin, exactly**: some point of the segment is at squared
distance at most 5 (distance at most √5 mm). -/
theorem margin_is_sqrt5 (p a b : Point) :
    nearSegment p a b = true ↔
      ∃ t : ℝ, 0 ≤ t ∧ t ≤ 1 ∧
        ((p.x : ℝ) - (a.x + t * ((b.x : ℝ) - a.x))) ^ 2 +
          ((p.y : ℝ) - (a.y + t * ((b.y : ℝ) - a.y))) ^ 2 ≤ 5 :=
  nearSegment_iff p a b

/-- A point at or beyond the coordinate limit is in no shape that lies
within it. -/
theorem far_point_in_no_bounded_shape (s : Shape) (p : Point) (hb : ShapeBounded s)
    (hfar : coordLimit ≤ p.x.natAbs ∨ coordLimit ≤ p.y.natAbs) : s.contains p = false :=
  contains_eq_false_of_far' s p hb hfar

/-- **Zones within the coordinate limit ignore the points at or beyond it.**
Each zone is triggered, and demands, the same with those points left out. -/
theorem bounded_zones_ignore_far_points (cfg : Config) (hb : ZonesBounded cfg)
    (pts : List Point) (z : Zone) (hz : z ∈ cfg.zones) :
    z.triggered (pts.filter (·.inRange (coordLimit - 1))) = z.triggered pts ∧
      z.demand (pts.filter (·.inRange (coordLimit - 1))) = z.demand pts := by
  have hc : (pts.filter (·.inRange (coordLimit - 1))).countP z.shape.contains =
      pts.countP z.shape.contains := by
    rw [List.countP_filter]
    apply List.countP_congr
    intro p _
    simp only [Bool.and_eq_true, and_iff_left_iff_imp]
    cases hs : z.shape with
    | topic => simp [ZoneShape.contains]
    | fixed s => exact inRange_of_contains' s p (hb z hz s hs)
  have ht : z.triggered (pts.filter (·.inRange (coordLimit - 1))) = z.triggered pts := by
    unfold Zone.triggered Zone.count
    rw [hc]
  exact ⟨ht, by simp only [Zone.demand, ht]⟩

/-- What `Point.inRange` is: both coordinates are within the limit. -/
theorem inRange_iff (p : Point) (n : Nat) :
    p.inRange n = true ↔ p.x.natAbs ≤ n ∧ p.y.natAbs ≤ n := by
  simp [Point.inRange]

/-- The coordinate limit is one million millimetres. -/
theorem coordLimit_value : coordLimit = 1000000 := rfl

/-- **A corner handed over while running that is small enough is accepted**:
if the number is at most 999997 mm in size, so is its rounded value. -/
theorem vertexCoordMm_small (b : Nat) (h : val64 b * 1000 ≤ 999997) :
    (vertexCoordMm b).natAbs ≤ 999997 := by
  have he : F64.expField b < 1033 := by
    by_contra hc
    have hm : 2 ^ 52 ≤ F64.mant b := by
      unfold F64.mant
      simp only [show ¬ F64.expField b = 0 by omega, ↓reduceIte]
      omega
    have hs : 2 ^ 1033 ≤ 2 ^ F64.shift b := by
      apply Nat.pow_le_pow_right (by norm_num)
      unfold F64.shift
      simp only [show ¬ F64.expField b = 0 by omega, ↓reduceIte]
      omega
    have hprod : 2 ^ 52 * 2 ^ 1033 ≤ F64.mant b * 2 ^ F64.shift b := Nat.mul_le_mul hm hs
    have hv : (1024 : ℝ) ≤ val64 b := by
      unfold val64
      rw [le_div_iff₀ (by positivity)]
      have : (1024 : ℕ) * 2 ^ F64.bias ≤ F64.mant b * 2 ^ F64.shift b := by
        have hb : F64.bias = 1075 := rfl
        rw [hb]
        calc 1024 * 2 ^ 1075 = 2 ^ 52 * 2 ^ 1033 := by
              rw [show (1024 : ℕ) = 2 ^ 10 from rfl, ← pow_add, ← pow_add]
          _ ≤ _ := hprod
      exact_mod_cast this
    linarith
  have hr := round_bounds (F64.mant b * 2 ^ F64.shift b * 1000) (2 ^ F64.bias) (by positivity)
  rw [← vertexMagMm_eq b he, ← val64_mul_1000] at hr
  rw [vertexCoordMm_natAbs]
  by_contra hc
  have hge : (999998 : ℝ) ≤ (vertexMagMm b : ℝ) := by
    have : 999998 ≤ vertexMagMm b := by omega
    exact_mod_cast this
  rw [abs_le] at hr
  linarith [hr.2]

/-- The same for the two coordinates of a corner. -/
theorem vertexPointMm_small (v : Coords) (hx : val64 v.1 * 1000 ≤ 999997)
    (hy : val64 v.2 * 1000 ≤ 999997) :
    (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997 :=
  ⟨vertexCoordMm_small v.1 hx, vertexCoordMm_small v.2 hy⟩

/-- For a rectangle with sides along the axes, a ray from a point strictly
inside crosses an odd number of edges (`insidePolygon_box`, written out). -/
theorem box_crossings_odd (x0 x1 y0 y1 : ℤ) (p : Point) (hx0 : x0 < p.x) (hx1 : p.x < x1)
    (hy0 : y0 < p.y) (hy1 : p.y < y1) :
    (edges [⟨x1, y1⟩, ⟨x1, y0⟩, ⟨x0, y0⟩, ⟨x0, y1⟩]).countP
      (fun e => crosses p e.1 e.2) % 2 = 1 := by
  have h := insidePolygon_box x0 x1 y0 y1 p hx0 hx1 hy0 hy1
  simpa [insidePolygon] using h

/-- The invariants hold in every state the description reaches, clockless
commands included. -/
theorem inv_foldl_mixedStep (cfg : Config) (l : List MixedEvent) (st : State)
    (h : Inv cfg st) : Inv cfg (l.foldl (mixedStep cfg) st) := by
  induction l generalizing st with
  | nil => exact h
  | cons e l ih =>
    rw [List.foldl_cons]
    apply ih
    cases e with
    | ev e => exact inv_step cfg st e h
    | noClock v => exact inv_noClock cfg st v h

/-- **After any requests, the zones a command is tested against lie within
the coordinate limit**, whatever corners and estimates the command hands
over. -/
theorem described_live_zones_bounded (b : Builder) (rs : List Request)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (hok : cmOk (cmNew b) = true) :
    ZonesBounded (liveConfig b.cfg (describedState b.cfg rs) zoneVerts claims) :=
  liveConfig_bounded b.cfg _ zoneVerts claims
    (inv_foldl_mixedStep b.cfg _ _ (inv_init b.cfg)) (cmOk_cfg_ok b hok)

end ROSlean.CollisionMonitor.Margin
