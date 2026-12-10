import PROOF.ROSlean.Mux.Trace
import ROSleanCore.FFI
import SPEC.DEFS.Mux.FFI

/-!
# The C interface computes the model

The ROS node does not call `step` directly: it calls the exported wrappers in
`ROSleanCore.FFI`. These theorems tie the wrappers to the model, so that the
properties proved about `step` and `run` are properties of what the node
executes:

* the configuration the node runs with is exactly the handles it added, in
  order, with priorities clamped (`ofRaw_inputs`, `builderAddInput_inputs`,
  `muxNew_eq`); the order is what decides ties between equal priorities;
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

private theorem foldl_addInput (ins : List (Int64 × Int64)) (b : Builder) :
    (ins.foldl (fun b pt => builderAddInput b pt.1 pt.2) b) =
      { inputs := b.inputs ++ ins.map (fun pt => handleOfRaw pt.1 pt.2), locks := b.locks } := by
  induction ins generalizing b with
  | nil => simp
  | cons x xs ih => rw [List.foldl_cons, ih]; simp [builderAddInput]

private theorem foldl_addLock (locks : List (Int64 × Int64)) (b : Builder) :
    (locks.foldl (fun b pt => builderAddLock b pt.1 pt.2) b) =
      { inputs := b.inputs, locks := b.locks ++ locks.map (fun pt => handleOfRaw pt.1 pt.2) } := by
  induction locks generalizing b with
  | nil => simp
  | cons x xs ih => rw [List.foldl_cons, ih]; simp [builderAddLock]

/-- **The settings, end to end.** The mux built from the node's set-up calls
runs with exactly the given sources and locks, in order: each priority cut to
0–255 and each time limit cut at 0, nothing else changed. -/
theorem muxNew_builderOf_cfg (ins locks : List (Int64 × Int64)) :
    (muxNew (builderOf ins locks)).cfg =
      { inputs := ins.map (fun pt =>
          ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)),
        locks := locks.map (fun pt =>
          ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)) } := by
  simp [builderOf, foldl_addLock, foldl_addInput, builderNew, muxNew, Config.ofRaw, Handle.clamp,
    handleOfRaw, maxPriority, Function.comp_def]

/-- The decision of the program set up with `ins` and `locks`, as the rule on
the configuration `muxNew_builderOf_cfg` gives. -/
private theorem forward_builderOf (ins locks : List (Int64 × Int64)) (cs : List Call)
    (i : UInt32) (t : UInt64) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf ins locks))) i t) =
      (step (muxNew (builderOf ins locks)).cfg
        (run (muxNew (builderOf ins locks)).cfg (State.init (muxNew (builderOf ins locks)).cfg)
          (cs.map Call.event)).1
        (.input i.toNat t.toNat)).2 := muxForward_after ..

/-- A source set up with a priority of zero or less is never passed on. -/
theorem not_forward_of_priority_nonpos (ins locks : List (Int64 × Int64)) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (hi : ins[i.toNat]? = some (p, t))
    (hp : p.toInt ≤ 0) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf ins locks))) i now) = false := by
  rw [forward_builderOf, Bool.eq_false_iff, Ne, run_forward_iff_history, muxNew_builderOf_cfg]
  rintro ⟨h, hg, hpos, -⟩
  simp only [List.getElem?_map, hi, Option.map_some, Option.some.injEq] at hg
  subst hg
  simp only at hpos
  omega

/-- A source set up with a time limit of zero or less never goes stale: it
blocks a source of lower priority at any time. -/
theorem not_forward_of_stronger_unlimited (ins locks : List (Int64 × Int64)) (cs : List Call)
    (i : UInt32) (now : UInt64) (p t : Int64) (k : Nat) (pk tk : Int64)
    (hi : ins[i.toNat]? = some (p, t)) (hk : ins[k]? = some (pk, tk)) (htk : tk.toInt ≤ 0)
    (hlow : p.toInt < pk.toInt) (hcap : p.toInt < 255) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf ins locks))) i now) = false := by
  rw [forward_builderOf, Bool.eq_false_iff, Ne, run_forward_iff_history, muxNew_builderOf_cfg]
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

private theorem lastLockValue_false (j : Nat) (cs : List Call)
    (hoff : ∀ (j : UInt32) (tl : UInt64), Call.lock j true tl ∉ cs) :
    lastLockValue j (cs.map Call.event) false = false := by
  induction cs with
  | nil => rfl
  | cons c cs ih =>
    have ih := ih fun j tl h => hoff j tl (List.mem_cons_of_mem _ h)
    cases c with
    | input i t => simpa [Call.event, lastLockValue] using ih
    | lock j' v t =>
      cases v with
      | true => exact absurd List.mem_cons_self (hoff j' t)
      | false => simpa [Call.event, lastLockValue] using ih

/-- Locks set up with a time limit of zero or less never block by silence: a
lone source with a priority above zero is passed on at any time, as long as no
lock message said 'on'. -/
theorem forward_of_unlimited_locks (locks : List (Int64 × Int64)) (cs : List Call)
    (now : UInt64) (p t : Int64) (hp : 0 < p.toInt) (hlocks : ∀ pt ∈ locks, pt.2.toInt ≤ 0)
    (hoff : ∀ (j : UInt32) (tl : UInt64), Call.lock j true tl ∉ cs) :
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderOf [(p, t)] locks))) 0 now) =
      true := by
  rw [forward_builderOf, run_forward_iff_history, muxNew_builderOf_cfg]
  refine ⟨⟨min p.toInt.toNat 255, t.toInt.toNat⟩, by simp, by simp only; omega, ?_, ?_⟩
  · intro j hj hg hact
    rw [lastLockValue_false j cs hoff] at hact
    simp only [List.getElem?_map, Option.map_eq_some_iff] at hg
    obtain ⟨pt, hpt, rfl⟩ := hg
    have := hlocks pt (List.mem_of_getElem? hpt)
    have h0 : pt.2.toInt.toNat = 0 := Int.toNat_of_nonpos this
    rcases hact with ⟨hact, -⟩ | hact
    · exact absurd hact (by simp [h0])
    · exact absurd hact (by simp)
  · intro k hk hg hne
    have : k = 0 := by
      by_contra h
      have : (0 : UInt32).toNat = 0 := rfl
      simp only [List.map_cons, List.map_nil] at hg
      have hlt := (List.getElem?_eq_some_iff.mp hg).1
      simp at hlt
      omega
    exact absurd this (by simpa using hne)

end ROSlean.Mux
