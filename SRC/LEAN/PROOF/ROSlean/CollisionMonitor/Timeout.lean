import PROOF.ROSlean.CollisionMonitor.Convert

/-!
# The value of an accepted time limit

`timeoutNs` reproduces upstream's `(int64_t)(seconds * 1e9)`: one binary64
multiplication rounded to nearest, then truncation (`nearest`, `truncDyadic`,
`mulE9Trunc` in `ROSleanCore.CollisionMonitorConvert`). This file proves that
the result is the number of nanoseconds the parameter stands for, up to that
rounding (one part in 2⁵³) and the cut to whole nanoseconds, and the same,
with three roundings, for the default path through `nsViaSeconds`.
-/

set_option linter.style.longLine false

namespace ROSlean.CollisionMonitor.Convert

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-- The number `q * 2 ^ k` a pair `(q, k)` stands for. -/
noncomputable def dyadic (x : Nat × Int) : ℝ := (x.1 : ℝ) * (2 : ℝ) ^ x.2

private def sc (n d : Nat) (k : Int) : Nat × Nat :=
  if 0 ≤ k then (n, d * 2 ^ k.toNat) else (n * 2 ^ (-k).toNat, d)

private def kOf (n d : Nat) : Int :=
  if (sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).1 /
      (sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).2 < 2 ^ 53
  then (n.log2 : Int) - (d.log2 : Int) - 53 else (n.log2 : Int) - (d.log2 : Int) - 53 + 1

private def rnd (num den : Nat) : Nat :=
  if den < 2 * (num % den) || (2 * (num % den) == den && num / den % 2 == 1)
  then num / den + 1 else num / den

private theorem nearest_eq (n d : Nat) :
    nearest n d = (rnd (sc n d (kOf n d)).1 (sc n d (kOf n d)).2, kOf n d) := rfl

private theorem sc_val (n d : Nat) (hd : 0 < d) (k : Int) :
    0 < (sc n d k).2 ∧
      ((sc n d k).1 : ℝ) / ((sc n d k).2 : ℝ) = (n : ℝ) / d * (2 : ℝ) ^ (-k) := by
  have hd' : (d : ℝ) ≠ 0 := by exact_mod_cast hd.ne'
  by_cases hk : 0 ≤ k
  · have hs : sc n d k = (n, d * 2 ^ k.toNat) := ite_eq_left hk
    rw [hs]
    refine ⟨by positivity, ?_⟩
    have h2 : (2 : ℝ) ^ (-k) = ((2 : ℝ) ^ k.toNat)⁻¹ := by
      rw [zpow_neg, ← zpow_natCast, Int.toNat_of_nonneg hk]
    rw [h2]; push_cast; field_simp
  · have hs : sc n d k = (n * 2 ^ (-k).toNat, d) := ite_eq_right hk
    rw [hs]
    refine ⟨hd, ?_⟩
    have h2 : (2 : ℝ) ^ (-k) = (2 : ℝ) ^ (-k).toNat := by
      rw [← zpow_natCast, Int.toNat_of_nonneg (by omega)]
    rw [h2]; push_cast; ring

private theorem rnd_half (num den : Nat) (hden : 0 < den) :
    |((rnd num den : ℕ) : ℝ) - (num : ℝ) / den| ≤ 1 / 2 := by
  have hden' : (0 : ℝ) < den := by exact_mod_cast hden
  have hdm := Nat.div_add_mod num den
  have hr : num % den < den := Nat.mod_lt _ hden
  have hcast : (num : ℝ) / den = ((num / den : ℕ) : ℝ) + ((num % den : ℕ) : ℝ) / den := by
    have : (num : ℝ) = (den : ℝ) * ((num / den : ℕ) : ℝ) + ((num % den : ℕ) : ℝ) := by
      exact_mod_cast hdm.symm
    field_simp
    linarith
  have ht0 : (0 : ℝ) ≤ ((num % den : ℕ) : ℝ) / den := by positivity
  have ht1 : ((num % den : ℕ) : ℝ) / den < 1 := by
    rw [div_lt_one hden']; exact_mod_cast hr
  rw [hcast, abs_le]
  unfold rnd
  split
  · rename_i hc
    have hle : den ≤ 2 * (num % den) := by
      simp only [Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq] at hc
      omega
    have : (1 : ℝ) / 2 ≤ ((num % den : ℕ) : ℝ) / den := by
      rw [le_div_iff₀ hden']
      have : (den : ℝ) ≤ 2 * ((num % den : ℕ) : ℝ) := by exact_mod_cast hle
      linarith
    push_cast
    constructor <;> linarith
  · rename_i hc
    have hle : 2 * (num % den) ≤ den := by
      simp only [Bool.or_eq_true, decide_eq_true_eq, Bool.and_eq_true, beq_iff_eq, not_or,
        not_lt] at hc
      omega
    have : ((num % den : ℕ) : ℝ) / den ≤ 1 / 2 := by
      rw [div_le_iff₀ hden']
      have : 2 * ((num % den : ℕ) : ℝ) ≤ (den : ℝ) := by exact_mod_cast hle
      linarith
    constructor <;> linarith

private theorem ratio_ge (n d : Nat) (hn : 0 < n) (hd : 0 < d) :
    (2 : ℝ) ^ 52 ≤ (n : ℝ) / d * (2 : ℝ) ^ (-(kOf n d)) := by
  have hd' : (0 : ℝ) < d := by exact_mod_cast hd
  have hL : (2 : ℝ) ^ n.log2 ≤ n := by exact_mod_cast Nat.log2_self_le hn.ne'
  have hM : (d : ℝ) < (2 : ℝ) ^ (d.log2 + 1) := by exact_mod_cast Nat.lt_log2_self
  have h0 : (2 : ℝ) ^ 52 <
      (n : ℝ) / d * (2 : ℝ) ^ (-((n.log2 : Int) - (d.log2 : Int) - 53)) := by
    have hz : (2 : ℝ) ^ (-((n.log2 : Int) - (d.log2 : Int) - 53)) =
        (2 : ℝ) ^ (d.log2 + 53) / (2 : ℝ) ^ n.log2 := by
      rw [show -((n.log2 : Int) - (d.log2 : Int) - 53) = ((d.log2 + 53 : ℕ) : Int) - (n.log2 : Int) by
        push_cast; ring]
      rw [zpow_sub₀ (by norm_num), zpow_natCast, zpow_natCast]
    rw [hz, div_mul_div_comm, lt_div_iff₀ (by positivity)]
    calc (2 : ℝ) ^ 52 * (d * 2 ^ n.log2) < 2 ^ 52 * (2 ^ (d.log2 + 1) * 2 ^ n.log2) := by
          apply mul_lt_mul_of_pos_left _ (by positivity)
          exact mul_lt_mul_of_pos_right hM (by positivity)
      _ = 2 ^ n.log2 * 2 ^ (d.log2 + 53) := by ring
      _ ≤ n * 2 ^ (d.log2 + 53) := mul_le_mul_of_nonneg_right hL (by positivity)
  unfold kOf
  split
  · exact h0.le
  · rename_i hc
    have hq : (2 : ℕ) ^ 53 ≤ (sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).1 /
        (sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).2 := not_lt.mp hc
    have hs := (sc_val n d hd ((n.log2 : Int) - (d.log2 : Int) - 53)).2
    have hq' : (2 : ℝ) ^ 53 ≤ (n : ℝ) / d * (2 : ℝ) ^ (-((n.log2 : Int) - (d.log2 : Int) - 53)) := by
      rw [← hs]
      calc (2 : ℝ) ^ 53 ≤ ((((sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).1 /
            (sc n d ((n.log2 : Int) - (d.log2 : Int) - 53)).2 : ℕ)) : ℝ) := by exact_mod_cast hq
        _ ≤ _ := Nat.cast_div_le
    rw [neg_add, zpow_add₀ (by norm_num), zpow_neg_one, ← mul_assoc]
    linarith

/-- `nearest n d` is within one part in 2⁵³ of `n / d`, and its first
component is positive. -/
theorem nearest_rel (n d : Nat) (hn : 0 < n) (hd : 0 < d) :
    0 < (nearest n d).1 ∧
      |dyadic (nearest n d) - (n : ℝ) / d| ≤ (n : ℝ) / d * (2 : ℝ)⁻¹ ^ 53 := by
  rw [nearest_eq]
  obtain ⟨hden, hval⟩ := sc_val n d hd (kOf n d)
  have hge := ratio_ge n d hn hd
  have hhalf := rnd_half (sc n d (kOf n d)).1 (sc n d (kOf n d)).2 hden
  rw [hval] at hhalf
  have hp : (0 : ℝ) < (2 : ℝ) ^ (kOf n d) := by positivity
  have hinv : (2 : ℝ) ^ (-(kOf n d)) * (2 : ℝ) ^ (kOf n d) = 1 := by
    rw [← zpow_add₀ (by norm_num)]; simp
  set q : ℝ := ((rnd (sc n d (kOf n d)).1 (sc n d (kOf n d)).2 : ℕ) : ℝ) with hqdef
  set ρ : ℝ := (n : ℝ) / d * (2 : ℝ) ^ (-(kOf n d)) with hρ
  have hnd : (n : ℝ) / d = ρ * (2 : ℝ) ^ (kOf n d) := by
    rw [hρ, mul_assoc, hinv, mul_one]
  rw [abs_le] at hhalf
  refine ⟨?_, ?_⟩
  · have : (0 : ℝ) < q := by
      have : (1 : ℝ) ≤ (2 : ℝ) ^ 52 := by norm_num
      linarith [hhalf.1]
    rw [hqdef] at this
    exact_mod_cast this
  · change |q * (2 : ℝ) ^ (kOf n d) - (n : ℝ) / d| ≤ _
    rw [hnd, ← sub_mul, abs_mul, abs_of_pos hp, mul_right_comm]
    apply mul_le_mul_of_nonneg_right _ hp.le
    have h1 : |q - ρ| ≤ 1 / 2 := abs_le.mpr hhalf
    have h2 : (1 : ℝ) / 2 ≤ ρ * (2 : ℝ)⁻¹ ^ 53 := by
      have : (2 : ℝ) ^ 52 * (2 : ℝ)⁻¹ ^ 53 = 1 / 2 := by norm_num
      rw [← this]
      exact mul_le_mul_of_nonneg_right hge (by positivity)
    linarith

/-- `truncDyadic` cuts `q * 2 ^ k` to a whole number. -/
theorem truncDyadic_bounds (x : Nat × Int) :
    (truncDyadic x : ℝ) ≤ dyadic x ∧ dyadic x < (truncDyadic x : ℝ) + 1 := by
  unfold truncDyadic dyadic
  by_cases hk : 0 ≤ x.2
  · rw [ite_eq_left hk]
    have h2 : (2 : ℝ) ^ x.2 = (2 : ℝ) ^ x.2.toNat := by
      rw [← zpow_natCast, Int.toNat_of_nonneg hk]
    rw [h2]; push_cast
    constructor <;> linarith
  · rw [ite_eq_right hk]
    have h2 : (2 : ℝ) ^ x.2 = ((2 : ℝ) ^ (-x.2).toNat)⁻¹ := by
      rw [← zpow_natCast, Int.toNat_of_nonneg (by omega), zpow_neg, inv_inv]
    rw [h2, ← div_eq_mul_inv]
    have hpos : (0 : ℝ) < (2 : ℝ) ^ (-x.2).toNat := by positivity
    constructor
    · have : ((x.1 / 2 ^ (-x.2).toNat : ℕ) : ℝ) ≤ (x.1 : ℝ) / ((2 ^ (-x.2).toNat : ℕ) : ℝ) :=
        Nat.cast_div_le
      simpa using this
    · rw [div_lt_iff₀ hpos]
      have := Nat.lt_div_mul_add (a := x.1) (b := 2 ^ (-x.2).toNat) (by positivity)
      have h3 : (x.1 : ℝ) < ((x.1 / 2 ^ (-x.2).toNat : ℕ) : ℝ) * (2 : ℝ) ^ (-x.2).toNat +
          (2 : ℝ) ^ (-x.2).toNat := by exact_mod_cast this
      linarith

/-- `mulE9Trunc n d` is `n / d` times 10⁹, up to one part in 2⁵³ and the cut
to a whole number. -/
theorem mulE9Trunc_bounds (n d : Nat) (hd : 0 < d) :
    (mulE9Trunc n d : ℝ) ≤ (n : ℝ) / d * 1000000000 * (1 + (2 : ℝ)⁻¹ ^ 53) ∧
      (n : ℝ) / d * 1000000000 * (1 - (2 : ℝ)⁻¹ ^ 53) < (mulE9Trunc n d : ℝ) + 1 := by
  unfold mulE9Trunc
  by_cases hn : n = 0
  · rw [ite_eq_left hn, hn]; norm_num
  · rw [ite_eq_right hn]
    obtain ⟨-, hrel⟩ := nearest_rel (n * 1000000000) d (by positivity) hd
    obtain ⟨ht1, ht2⟩ := truncDyadic_bounds (nearest (n * 1000000000) d)
    have hx : ((n * 1000000000 : ℕ) : ℝ) / d = (n : ℝ) / d * 1000000000 := by
      push_cast; ring
    rw [hx, abs_le] at hrel
    constructor <;> linarith [hrel.1, hrel.2]

/-- **An accepted time limit is used as given**: the nanoseconds are the
parameter's value times 10⁹, up to one part in 2⁵³ and the cut to whole
nanoseconds. -/
theorem timeoutNs_value (b n : Nat) (h : timeoutNs b = some n) :
    (n : ℝ) ≤ val64 b * 1000000000 * (1 + (2 : ℝ)⁻¹ ^ 53) ∧
      val64 b * 1000000000 * (1 - (2 : ℝ)⁻¹ ^ 53) < (n : ℝ) + 1 := by
  unfold timeoutNs at h
  split at h
  · cases h
  · split at h
    · cases h
    · simp only at h
      split at h
      · cases h
      · have hn := Option.some.inj h
        rw [← hn]
        have := mulE9Trunc_bounds (F64.mant b * 2 ^ F64.shift b) (2 ^ F64.bias) (by positivity)
        unfold val64
        exact this

/-- The default path: `nsViaSeconds ns` is `ns` up to three roundings of one
part in 2⁵³ each and the cut to a whole number. -/
theorem nsViaSeconds_bounds (ns : Nat) :
    (nsViaSeconds ns : ℝ) ≤ (ns : ℝ) * (1 + (2 : ℝ)⁻¹ ^ 53) ^ 3 ∧
      (ns : ℝ) * (1 - (2 : ℝ)⁻¹ ^ 53) ^ 3 < (nsViaSeconds ns : ℝ) + 1 := by
  unfold nsViaSeconds
  by_cases hns : ns = 0
  · rw [ite_eq_left hns, hns]; norm_num
  · rw [ite_eq_right hns]
    simp only
    obtain ⟨ha0, ha⟩ := nearest_rel ns 1 (Nat.pos_of_ne_zero hns) one_pos
    set a := nearest ns 1 with hadef
    have hε0 : (0 : ℝ) < (2 : ℝ)⁻¹ ^ 53 := by positivity
    have hε1 : (2 : ℝ)⁻¹ ^ 53 < 1 := by norm_num
    set ε : ℝ := (2 : ℝ)⁻¹ ^ 53 with hε
    have hnsR : (0 : ℝ) < ns := by exact_mod_cast Nat.pos_of_ne_zero hns
    simp only [Nat.cast_one, div_one] at ha
    rw [abs_le] at ha
    -- the second rounding: `dyadic a / 1e9`
    have hs : ∃ s : Nat × Int, 0 < s.1 ∧
        |dyadic s - dyadic a / 1000000000| ≤ dyadic a / 1000000000 * ε ∧
        (if 0 ≤ a.2 then nearest (a.1 * 2 ^ a.2.toNat) 1000000000
          else nearest a.1 (1000000000 * 2 ^ (-a.2).toNat)) = s := by
      by_cases hk : 0 ≤ a.2
      · rw [ite_eq_left hk]
        obtain ⟨h1, h2⟩ := nearest_rel (a.1 * 2 ^ a.2.toNat) 1000000000 (by positivity) (by norm_num)
        refine ⟨_, h1, ?_, rfl⟩
        have : ((a.1 * 2 ^ a.2.toNat : ℕ) : ℝ) / ((1000000000 : ℕ) : ℝ) = dyadic a / 1000000000 := by
          unfold dyadic
          have h2' : (2 : ℝ) ^ a.2 = (2 : ℝ) ^ a.2.toNat := by
            rw [← zpow_natCast, Int.toNat_of_nonneg hk]
          rw [h2']; push_cast; ring
        rw [this] at h2; exact h2
      · rw [ite_eq_right hk]
        obtain ⟨h1, h2⟩ := nearest_rel a.1 (1000000000 * 2 ^ (-a.2).toNat) ha0 (by positivity)
        refine ⟨_, h1, ?_, rfl⟩
        have : (a.1 : ℝ) / ((1000000000 * 2 ^ (-a.2).toNat : ℕ) : ℝ) = dyadic a / 1000000000 := by
          unfold dyadic
          have h2' : (2 : ℝ) ^ a.2 = ((2 : ℝ) ^ (-a.2).toNat)⁻¹ := by
            rw [← zpow_natCast, Int.toNat_of_nonneg (by omega), zpow_neg, inv_inv]
          rw [h2']; push_cast; field_simp
        rw [this] at h2; exact h2
    obtain ⟨s, hs0, hsrel, hseq⟩ := hs
    rw [hseq]
    rw [abs_le] at hsrel
    -- the third: `dyadic s * 1e9`, truncated
    have hm : ∃ T : Nat, (T : ℝ) ≤ dyadic s * 1000000000 * (1 + ε) ∧
        dyadic s * 1000000000 * (1 - ε) < (T : ℝ) + 1 ∧
        (if 0 ≤ s.2 then mulE9Trunc (s.1 * 2 ^ s.2.toNat) 1
          else mulE9Trunc s.1 (2 ^ (-s.2).toNat)) = T := by
      by_cases hk : 0 ≤ s.2
      · rw [ite_eq_left hk]
        obtain ⟨h1, h2⟩ := mulE9Trunc_bounds (s.1 * 2 ^ s.2.toNat) 1 one_pos
        have : ((s.1 * 2 ^ s.2.toNat : ℕ) : ℝ) / ((1 : ℕ) : ℝ) = dyadic s := by
          unfold dyadic
          have h2' : (2 : ℝ) ^ s.2 = (2 : ℝ) ^ s.2.toNat := by
            rw [← zpow_natCast, Int.toNat_of_nonneg hk]
          rw [h2']; push_cast; ring
        rw [this] at h1 h2
        exact ⟨_, h1, h2, rfl⟩
      · rw [ite_eq_right hk]
        obtain ⟨h1, h2⟩ := mulE9Trunc_bounds s.1 (2 ^ (-s.2).toNat) (by positivity)
        have : (s.1 : ℝ) / ((2 ^ (-s.2).toNat : ℕ) : ℝ) = dyadic s := by
          unfold dyadic
          have h2' : (2 : ℝ) ^ s.2 = ((2 : ℝ) ^ (-s.2).toNat)⁻¹ := by
            rw [← zpow_natCast, Int.toNat_of_nonneg (by omega), zpow_neg, inv_inv]
          rw [h2']; push_cast; ring
        rw [this] at h1 h2
        exact ⟨_, h1, h2, rfl⟩
    obtain ⟨T, hT1, hT2, hTeq⟩ := hm
    rw [hTeq]
    -- chain the three
    have hA1 : dyadic a ≤ ns * (1 + ε) := by linarith [ha.2]
    have hA2 : ns * (1 - ε) ≤ dyadic a := by linarith [ha.1]
    have hApos : 0 < dyadic a := lt_of_lt_of_le (by nlinarith) hA2
    have he : dyadic a / 1000000000 * ε = dyadic a * ε / 1000000000 := by ring
    have he' : dyadic a * ε = dyadic a / 1000000000 * ε * 1000000000 := by ring
    rw [he] at hsrel
    obtain ⟨hs1, hs2⟩ := hsrel
    generalize dyadic a * ε = AE at hs1 hs2 he
    have hS1 : dyadic s * 1000000000 ≤ dyadic a * (1 + ε) := by
      rw [mul_add, mul_one, he', he]; linarith
    have hS2 : dyadic a * (1 - ε) ≤ dyadic s * 1000000000 := by
      rw [mul_sub, mul_one, he', he]; linarith
    have h1ε : (0 : ℝ) < 1 - ε := by linarith
    constructor
    · calc (T : ℝ) ≤ dyadic s * 1000000000 * (1 + ε) := hT1
        _ ≤ dyadic a * (1 + ε) * (1 + ε) := mul_le_mul_of_nonneg_right hS1 (by linarith)
        _ ≤ ns * (1 + ε) * (1 + ε) * (1 + ε) := by
            apply mul_le_mul_of_nonneg_right _ (by linarith)
            exact mul_le_mul_of_nonneg_right hA1 (by linarith)
        _ = ns * (1 + ε) ^ 3 := by ring
    · calc (ns : ℝ) * (1 - ε) ^ 3 = ns * (1 - ε) * (1 - ε) * (1 - ε) := by ring
        _ ≤ dyadic a * (1 - ε) * (1 - ε) := by
            apply mul_le_mul_of_nonneg_right _ h1ε.le
            exact mul_le_mul_of_nonneg_right hA2 h1ε.le
        _ ≤ dyadic s * 1000000000 * (1 - ε) := mul_le_mul_of_nonneg_right hS2 h1ε.le
        _ < (T : ℝ) + 1 := hT2

end ROSlean.CollisionMonitor.Convert
