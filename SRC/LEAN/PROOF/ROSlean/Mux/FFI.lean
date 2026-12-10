import PROOF.ROSlean.Mux.Trace
import ROSleanCore.FFI
import SPEC.DEFS.Mux.FFI

/-!
# The C interface computes the model

The ROS node does not call `step` directly: it calls the exported wrappers in
`ROSleanCore.FFI`. These theorems tie the wrappers to the model, so that the
properties proved about `step` and `run` are properties of what the node
executes:

* the configuration the node runs with is exactly the one its set-up calls
  stand for: the handles it added, in order, with priorities cut to 0–255 and
  time limits cut at 0 (`muxForward_after_setup`, `muxNew_builderAfter_cfg`);
  the order is what decides ties between equal priorities;
* the decision returned for an input message is `step`'s, and the state after
  any sequence of calls to the exported functions is `run`'s
  (`muxForward_onInput`, `foldl_exec`, `foldl_apply`).

What remains outside Lean is the C++ shim: mapping subscriptions to indices,
reading the clock, and acting on the returned decision.
-/

namespace ROSlean.Mux

open ROSleanCore.Mux ROSleanCore.FFI

/-! ## Configuration -/

/-- Building a config neither reorders nor drops handles: it is the given
lists with priorities clamped. -/
theorem ofRaw_inputs (ins locks : List Handle) :
    (Config.ofRaw ins locks).inputs = ins.map Handle.clamp ∧
    (Config.ofRaw ins locks).locks = locks.map Handle.clamp := ⟨rfl, rfl⟩

/-- Clamping leaves priorities up to 255 unchanged. -/
theorem clamp_of_le (h : Handle) (hp : h.priority ≤ maxPriority) : h.clamp = h := by
  cases h; simp_all [Handle.clamp]

/-- Every priority in a built config is at most 255. -/
theorem ofRaw_priority_le (ins locks : List Handle) :
    (∀ hi ∈ (Config.ofRaw ins locks).inputs, hi.priority ≤ maxPriority) ∧
    (∀ hj ∈ (Config.ofRaw ins locks).locks, hj.priority ≤ maxPriority) := by
  constructor <;>
  · intro x hx
    obtain ⟨y, -, rfl⟩ := List.mem_map.mp hx
    exact Nat.min_le_right ..

/-- A raw priority that is zero or negative becomes 0, so the input is never
selected. -/
theorem handleOfRaw_priority_of_nonpos (p t : Int64) (h : p.toInt ≤ 0) :
    (handleOfRaw p t).priority = 0 := Int.toNat_of_nonpos h

/-- A raw timeout that is zero or negative becomes 0: expiry is disabled. -/
theorem handleOfRaw_timeout_of_nonpos (p t : Int64) (h : t.toInt ≤ 0) :
    (handleOfRaw p t).timeout = 0 := Int.toNat_of_nonpos h

/-- Non-negative raw values are passed through unchanged. -/
theorem handleOfRaw_of_nonneg (p t : Int64) (hp : 0 ≤ p.toInt) (ht : 0 ≤ t.toInt) :
    ((handleOfRaw p t).priority : Int) = p.toInt ∧ ((handleOfRaw p t).timeout : Int) = t.toInt :=
  ⟨Int.toNat_of_nonneg hp, Int.toNat_of_nonneg ht⟩

/-- Inputs are indexed in the order they are added. -/
theorem builderAddInput_inputs (b : Builder) (p t : Int64) :
    (builderAddInput b p t).inputs = b.inputs ++ [handleOfRaw p t] ∧
    (builderAddInput b p t).locks = b.locks := ⟨rfl, rfl⟩

/-- Locks are indexed in the order they are added. -/
theorem builderAddLock_locks (b : Builder) (p t : Int64) :
    (builderAddLock b p t).locks = b.locks ++ [handleOfRaw p t] ∧
    (builderAddLock b p t).inputs = b.inputs := ⟨rfl, rfl⟩

/-- A mux starts in the initial state of the config built from its handles. -/
theorem muxNew_eq (b : Builder) :
    muxNew b = { cfg := Config.ofRaw b.inputs b.locks,
                 st := State.init (Config.ofRaw b.inputs b.locks), forward := false } := rfl

/-! ## Events -/

theorem apply_cfg (m : Mux) (e : Event) : (m.apply e).cfg = m.cfg := rfl

theorem apply_st (m : Mux) (e : Event) : (m.apply e).st = (step m.cfg m.st e).1 := rfl

/-- The decision the node reads after an input message is `step`'s decision. -/
theorem muxForward_onInput (m : Mux) (i : UInt32) (t : UInt64) :
    muxForward (muxOnInput m i t) = (step m.cfg m.st (.input i.toNat t.toNat)).2 := rfl

theorem muxOnInput_eq (m : Mux) (i : UInt32) (t : UInt64) :
    muxOnInput m i t = m.apply (.input i.toNat t.toNat) := rfl

theorem muxOnLock_eq (m : Mux) (j : UInt32) (v : Bool) (t : UInt64) :
    muxOnLock m j v t = m.apply (.lock j.toNat v t.toNat) := rfl

/-- After any sequence of calls the config is unchanged and the state is the
one `run` reaches. -/
theorem foldl_apply (m : Mux) (es : List Event) :
    (es.foldl Mux.apply m).cfg = m.cfg ∧ (es.foldl Mux.apply m).st = (run m.cfg m.st es).1 := by
  induction es generalizing m with
  | nil => exact ⟨rfl, rfl⟩
  | cons e es ih =>
    obtain ⟨h1, h2⟩ := ih (m.apply e)
    simp only [List.foldl_cons, h1, h2, run_cons]
    exact ⟨rfl, rfl⟩

/-- A call of the C interface applies the event it delivers. -/
theorem exec_eq (m : Mux) (c : Call) : c.exec m = m.apply c.event := by
  cases c <;> rfl

/-- A sequence of calls of the C interface applies the events it delivers. -/
theorem foldl_exec (m : Mux) (cs : List Call) :
    cs.foldl Call.exec m = (cs.map Call.event).foldl Mux.apply m := by
  induction cs generalizing m with
  | nil => rfl
  | cons c cs ih => simp only [List.foldl_cons, List.map_cons, ih, exec_eq]

/-- **End to end.** Create a mux from a builder, make any sequence of calls
to the exported functions `muxOnInput` and `muxOnLock`, then deliver a message
on input `i` at time `t`. The decision the node reads is the one characterised
by `run_forward_iff_history` for the config built from the builder's handles
and the events those calls delivered. -/
theorem muxForward_after (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew b)) i t) =
      (step (Config.ofRaw b.inputs b.locks)
        (run (Config.ofRaw b.inputs b.locks) (State.init (Config.ofRaw b.inputs b.locks))
          (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2 := by
  rw [foldl_exec, muxForward_onInput, (foldl_apply ..).1, (foldl_apply ..).2, muxNew_eq]

/-! ## Settings, end to end -/

private theorem foldl_setup (s : List SetupCall) (b : Builder) :
    s.foldl SetupCall.exec b =
      { inputs := b.inputs ++ (sourcesOf s).map (fun pt => handleOfRaw pt.1 pt.2),
        locks := b.locks ++ (locksOf s).map (fun pt => handleOfRaw pt.1 pt.2) } := by
  induction s generalizing b with
  | nil => simp [sourcesOf, locksOf]
  | cons c s ih =>
    cases c <;>
      simp [List.foldl_cons, ih, SetupCall.exec, builderAddInput, builderAddLock, sourcesOf,
        locksOf]

/-- The raw handles of the set-up calls, clamped, are the configuration the
calls stand for. -/
theorem ofRaw_builderAfter (s : List SetupCall) :
    Config.ofRaw (builderAfter s).inputs (builderAfter s).locks =
      configOf (sourcesOf s) (locksOf s) := by
  simp [builderAfter, foldl_setup, builderNew, Config.ofRaw, Handle.clamp, handleOfRaw,
    maxPriority, configOf, Function.comp_def]

/-- **The settings, end to end.** After any set-up calls the mux holds exactly
the configuration those calls stand for. -/
theorem muxNew_builderAfter_cfg (s : List SetupCall) :
    (muxNew (builderAfter s)).cfg = configOf (sourcesOf s) (locksOf s) :=
  ofRaw_builderAfter s

private theorem sourcesOf_append (s₁ s₂ : List SetupCall) :
    sourcesOf (s₁ ++ s₂) = sourcesOf s₁ ++ sourcesOf s₂ := by
  induction s₁ with
  | nil => rfl
  | cons c s ih => cases c <;> simp [sourcesOf, ih]

private theorem locksOf_append (s₁ s₂ : List SetupCall) :
    locksOf (s₁ ++ s₂) = locksOf s₁ ++ locksOf s₂ := by
  induction s₁ with
  | nil => rfl
  | cons c s ih => cases c <;> simp [locksOf, ih]

/-- With no set-up call the configuration has no source and no lock. -/
theorem configOf_nil : configOf (sourcesOf []) (locksOf []) = { inputs := [], locks := [] } := rfl

/-- A call that adds a source appends exactly one source to the configuration
and changes nothing else; its priority is the raw one cut to 0–255 and its
time limit the raw one cut at 0. -/
theorem configOf_addInput (s : List SetupCall) (p t : Int64) :
    ∃ h : Handle,
      (configOf (sourcesOf (s ++ [.addInput p t])) (locksOf (s ++ [.addInput p t]))).inputs =
        (configOf (sourcesOf s) (locksOf s)).inputs ++ [h] ∧
      (configOf (sourcesOf (s ++ [.addInput p t])) (locksOf (s ++ [.addInput p t]))).locks =
        (configOf (sourcesOf s) (locksOf s)).locks ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt) := by
  refine ⟨⟨min p.toInt.toNat 255, t.toInt.toNat⟩, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · simp [sourcesOf_append, sourcesOf, configOf]
  · simp [locksOf_append, locksOf, configOf]
  all_goals (intros; dsimp only; omega)

/-- A call that adds a lock appends exactly one lock to the configuration and
changes nothing else; its priority is the raw one cut to 0–255 and its time
limit the raw one cut at 0. -/
theorem configOf_addLock (s : List SetupCall) (p t : Int64) :
    ∃ h : Handle,
      (configOf (sourcesOf (s ++ [.addLock p t])) (locksOf (s ++ [.addLock p t]))).locks =
        (configOf (sourcesOf s) (locksOf s)).locks ++ [h] ∧
      (configOf (sourcesOf (s ++ [.addLock p t])) (locksOf (s ++ [.addLock p t]))).inputs =
        (configOf (sourcesOf s) (locksOf s)).inputs ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt) := by
  refine ⟨⟨min p.toInt.toNat 255, t.toInt.toNat⟩, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · simp [locksOf_append, locksOf, configOf]
  · simp [sourcesOf_append, sourcesOf, configOf]
  all_goals (intros; dsimp only; omega)

/-- **End to end, from the raw settings.** The decision the node reads after
any set-up calls and any message calls is the model's, for the configuration
the set-up calls stand for. -/
theorem muxForward_after_setup (s : List SetupCall) (cs : List Call) (i : UInt32) (t : UInt64) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i t) =
      (step (configOf (sourcesOf s) (locksOf s))
        (run (configOf (sourcesOf s) (locksOf s))
          (State.init (configOf (sourcesOf s) (locksOf s))) (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2 := by
  rw [muxForward_after, ofRaw_builderAfter]

/-- No priority of the configuration that raw settings stand for is above 255. -/
theorem configOf_priority_le (s : List SetupCall) :
    (∀ h ∈ (configOf (sourcesOf s) (locksOf s)).inputs, h.priority ≤ 255) ∧
    (∀ h ∈ (configOf (sourcesOf s) (locksOf s)).locks, h.priority ≤ 255) := by
  constructor <;>
  · intro x hx
    obtain ⟨y, -, rfl⟩ := List.mem_map.mp hx
    exact Nat.min_le_right ..

/-- A source set up with a priority of zero or less is never passed on. -/
theorem not_forward_of_priority_nonpos (s : List SetupCall) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (hi : (sourcesOf s)[i.toNat]? = some (p, t))
    (hp : p.toInt ≤ 0) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false := by
  rw [muxForward_after_setup, Bool.eq_false_iff, Ne, run_forward_iff_history, configOf]
  rintro ⟨h, hg, hpos, -⟩
  simp only [List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  simp only at hpos
  omega

/-- A source set up with a time limit of zero or less never goes stale: it
blocks a source of lower priority at any time. -/
theorem not_forward_of_stronger_unlimited (s : List SetupCall) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (k : Nat) (pk tk : Int64)
    (hi : (sourcesOf s)[i.toNat]? = some (p, t)) (hk : (sourcesOf s)[k]? = some (pk, tk))
    (htk : tk.toInt ≤ 0) (hlow : p.toInt < pk.toInt) (hcap : p.toInt < 255) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false := by
  rw [muxForward_after_setup, Bool.eq_false_iff, Ne, run_forward_iff_history, configOf]
  rintro ⟨h, hg, hpos, -, hothers⟩
  simp only [List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  have hne : k ≠ i.toNat := by
    rintro rfl
    rw [hi] at hk
    simp only [Option.some.injEq, Prod.mk.injEq] at hk
    obtain ⟨rfl, rfl⟩ := hk
    omega
  have := hothers k ⟨min pk.toInt.toNat 255, tk.toInt.toNat⟩
    (by simp [List.getElem?_map, hk]) hne (Or.inl (Int.toNat_of_nonpos htk))
  simp only at this hpos
  omega

/-- A lock set up with a time limit of zero or less, whose latest message did
not say 'on', changes no decision: the set-up that differs only in giving that
lock the priority 0 decides every command the same way. -/
theorem forward_eq_of_unlimited_lock_off (s s' : List SetupCall) (cs : List Call)
    (i : UInt32) (now : UInt64) (j : Nat) (p t : Int64)
    (hsrc : sourcesOf s' = sourcesOf s) (hj : (locksOf s)[j]? = some (p, t))
    (hlocks : locksOf s' = (locksOf s).set j (0, t)) (ht : t.toInt ≤ 0)
    (hoff : lastLockValue j (cs.map Call.event) false = false) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) =
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now) := by
  rw [Bool.eq_iff_iff, muxForward_after_setup, muxForward_after_setup, run_forward_iff_history,
    run_forward_iff_history, hsrc, hlocks]
  have h0 : t.toInt.toNat = 0 := Int.toNat_of_nonpos ht
  refine exists_congr fun hi => and_congr_right fun _ => and_congr_right fun _ => and_congr ?_
    Iff.rfl
  refine forall_congr' fun j' => ?_
  by_cases hjj : j' = j
  · subst hjj
    obtain ⟨hlt, he⟩ := List.getElem?_eq_some_iff.mp hj
    have h0' : ¬ (0 < t) := fun h => by
      have := Int64.lt_iff_toInt_lt.mp h
      simp at this; omega
    simp [configOf, hlt, he, h0', hoff]
  · simp [configOf, Ne.symm hjj]

/-- No lock blocks a source set up with a priority of 255 or more: the set-up
with the same sources and no locks decides its commands the same way. -/
theorem forward_eq_without_locks_of_top_priority (s s' : List SetupCall) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (hsrc : sourcesOf s' = sourcesOf s)
    (hnolocks : locksOf s' = []) (hi : (sourcesOf s)[i.toNat]? = some (p, t))
    (hp : 255 ≤ p.toInt) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) =
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now) := by
  rw [Bool.eq_iff_iff, muxForward_after_setup, muxForward_after_setup, run_forward_iff_history,
    run_forward_iff_history, hsrc, hnolocks]
  refine exists_congr fun h => and_congr_right fun hg => and_congr_right fun _ => and_congr ?_
    Iff.rfl
  simp only [configOf, List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  refine iff_of_true ?_ (by simp [configOf])
  intro j hj hgj _
  simp only [configOf, List.getElem?_map, Option.map_eq_some_iff] at hgj
  obtain ⟨pt, -, rfl⟩ := hgj
  dsimp only
  omega

/-- A source added after one that was set to 255 or more and has no time limit
is never passed on, however high its own priority was set. -/
theorem not_forward_of_earlier_top_unlimited (s : List SetupCall) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (k : Nat) (pk tk : Int64)
    (hi : (sourcesOf s)[i.toNat]? = some (p, t)) (hk : (sourcesOf s)[k]? = some (pk, tk))
    (hearlier : k < i.toNat) (htk : tk.toInt ≤ 0) (hpk : 255 ≤ pk.toInt) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false := by
  rw [muxForward_after_setup, Bool.eq_false_iff, Ne, run_forward_iff_history, configOf]
  rintro ⟨h, hg, hpos, -, hothers⟩
  simp only [List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  have := hothers k ⟨min pk.toInt.toNat 255, tk.toInt.toNat⟩
    (by simp [List.getElem?_map, hk]) (by omega) (Or.inl (Int.toNat_of_nonpos htk))
  simp only at this
  omega

/-- **Emergency lock.** If the latest message of a lock said 'on' and every
source was set up with a priority below the lock's and below 255, the running
program passes nothing on. -/
theorem not_forward_of_top_lock_on (s : List SetupCall) (cs : List Call) (i : UInt32)
    (now : UInt64) (j : Nat) (pj tj : Int64) (hj : (locksOf s)[j]? = some (pj, tj))
    (hon : lastLockValue j (cs.map Call.event) false = true)
    (htop : ∀ pt ∈ sourcesOf s, pt.1.toInt < pj.toInt ∧ pt.1.toInt < 255) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false := by
  rw [muxForward_after_setup, Bool.eq_false_iff, Ne, run_forward_iff_history]
  rintro ⟨h, hg, hpos, hlocks, -⟩
  simp only [configOf, List.getElem?_map, Option.map_eq_some_iff] at hg
  obtain ⟨pt, hpt, rfl⟩ := hg
  have hlt := htop pt (List.mem_of_getElem? hpt)
  have := hlocks j ⟨min pj.toInt.toNat 255, tj.toInt.toNat⟩
    (by simp [configOf, List.getElem?_map, hj]) (Or.inr hon)
  simp only at this hpos
  omega

/-- A lock never blocks a source whose priority is the same as the lock's or
higher (after the cap at 255): the set-up that differs only in giving the lock
the priority 0 decides that source's commands the same way. -/
theorem forward_eq_of_lock_not_above (s s' : List SetupCall) (cs : List Call) (i : UInt32)
    (now : UInt64) (j : Nat) (pj tj p t : Int64) (hsrc : sourcesOf s' = sourcesOf s)
    (hj : (locksOf s)[j]? = some (pj, tj)) (hlocks : locksOf s' = (locksOf s).set j (0, tj))
    (hi : (sourcesOf s)[i.toNat]? = some (p, t)) (hnotbelow : pj.toInt ≤ p.toInt ∨ 255 ≤ p.toInt) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) =
      muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s'))) i now) := by
  rw [Bool.eq_iff_iff, muxForward_after_setup, muxForward_after_setup, run_forward_iff_history,
    run_forward_iff_history, hsrc, hlocks]
  refine exists_congr fun h => and_congr_right fun hg => and_congr_right fun hpos => and_congr ?_
    Iff.rfl
  simp only [configOf, List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  simp only at hpos
  refine forall_congr' fun j' => ?_
  by_cases hjj : j' = j
  · subst hjj
    obtain ⟨hlt, he⟩ := List.getElem?_eq_some_iff.mp hj
    refine iff_of_true ?_ ?_
    · intro hj' hg _
      simp only [configOf, List.getElem?_map, hj, Option.map_some, Option.some.injEq] at hg
      subst hg
      dsimp only
      omega
    · intro hj' hg _
      simp [configOf, hlt] at hg
      subst hg
      simp
  · simp [configOf, Ne.symm hjj]

end ROSlean.Mux
