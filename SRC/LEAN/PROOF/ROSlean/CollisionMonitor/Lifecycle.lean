import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Geometry
import SPEC.DEFS.CollisionMonitor.Lifecycle

/-!
# Collision monitor: lifecycle, shape messages, invariants

The properties of the model that concern events other than a processed
command, as theorems about one `step` from an arbitrary state.
`ROSlean.CollisionMonitor.Trace` lifts them to runs.

* **Processed, Inactive** (`processed_iff`, `output_of_not_active`,
  `step_of_finalized`): only a finite command in the active phase has an
  output other than `silent`; after `shutdown` nothing changes any more.
* **The lifecycle** (`step_phase`, `nextPhase`): the phase after an event is
  a function of the phase before it and the lifecycle event; what each
  transition does to the rest of the state (`step_configure` …).
* **Shape accepted** (`acceptShape_eq_some_iff`, `step_shape_of_accepted`,
  `step_shape_of_refused`, `step_shape_changes`): when a polygon message is
  taken, and that it replaces the shape of its zone and nothing else.
* **No shape** (`not_triggered_of_no_shape`, `evaluate_of_no_shape`,
  `output_of_no_shape`): a topic zone without shape is never triggered and
  never named. This is upstream's behaviour and it is not fail-safe: a
  stop zone without shape does not stop.
* **Replacing a shape affects that zone only**
  (`withShapes_getElem?_congr`, `zonesAction_withShapes_congr`).
* **Lifecycle invariants** (`Inv`, `inv_init`, `inv_step`).
* **After activation** (`after_activation`).
* **Saturated points and topic zones** (`liveConfig_bounded`).
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-! ## Which events are answered -/

/-- Only a command is answered: lifecycle transitions, scans and shape
messages publish nothing. -/
theorem output_of_not_cmd (cfg : Config) (st : State) (e : Event)
    (h : ∀ now v scanPts zoneVerts claims, e ≠ .cmd now v scanPts zoneVerts claims) :
    (step cfg st e).2 = .silent := by
  cases e with
  | cmd now v scanPts zoneVerts claims => exact absurd rfl (h now v scanPts zoneVerts claims)
  | shape k verts foreign =>
    simp only [step]
    split <;> rfl
  | _ => rfl

/-- **Processed (iff).** The output of an event is not `silent` iff the
event is a command, the node is active and the command is finite. The output
is then the `answer` of `output_cmd`, with the velocity of `velocity_cmd` and
the report of `report_cmd`. -/
theorem processed_iff (cfg : Config) (st : State) (e : Event) :
    (step cfg st e).2 ≠ .silent ↔
      ∃ now v scanPts zoneVerts claims, e = .cmd now v scanPts zoneVerts claims ∧ st.phase =
          .active ∧
        v.finite = true := by
  constructor
  · intro h
    cases e with
    | cmd now v scanPts zoneVerts claims =>
      rw [Ne, output_eq_silent_iff] at h
      simp only [not_or, not_not, Bool.not_eq_false] at h
      exact ⟨now, v, scanPts, zoneVerts, claims, rfl, h.1, h.2⟩
    | shape k verts foreign =>
      exact absurd (output_of_not_cmd cfg st _ (fun _ _ _ _ => by simp)) h
    | _ => exact absurd rfl h
  · rintro ⟨now, v, scanPts, zoneVerts, claims, rfl, hp, hf⟩
    rw [Ne, output_eq_silent_iff]
    simp [hp, hf]

/-- **Inactive.** While the node is not active the output of every event is
`silent`. (A command then also leaves the state unchanged:
`step_cmd_of_not_active`.) -/
theorem output_of_not_active (cfg : Config) (st : State) (e : Event) (h : st.phase ≠ .active) :
    (step cfg st e).2 = .silent := by
  by_contra hn
  obtain ⟨_, _, _, _, _, -, hp, -⟩ := (processed_iff cfg st e).mp hn
  exact h hp

/-! ## The lifecycle -/

/-- The phase follows the lifecycle events alone: not scans, not shapes, not
commands, not the configuration. -/
theorem step_phase (cfg : Config) (st : State) (e : Event) :
    (step cfg st e).1.phase = nextPhase st.phase e := by
  cases e with
  | cmd now v scanPts zoneVerts claims => exact (step_cmd_scan cfg st now v scanPts zoneVerts
      claims).2
  | shape k verts foreign =>
    simp only [step, nextPhase]
    split <;> rfl
  | scan now s =>
    simp only [step, nextPhase]
    split <;> rfl
  | shutdown => rfl
  | _ =>
    simp only [step, nextPhase]
    split <;> simp_all

/-- `configure` takes an unconfigured node to the inactive phase and does
nothing else. -/
theorem step_configure (cfg : Config) (st : State) :
    step cfg st .configure =
      (if st.phase = .unconfigured then { st with phase := .inactive } else st, .silent) := rfl

/-- Activation publishes nothing and changes nothing but the
phase. -/
theorem step_activate (cfg : Config) (st : State) :
    step cfg st .activate =
      (if st.phase = .inactive then { st with phase := .active } else st, .silent) := rfl

/-- Deactivation resets the record of published zeros and the
previous report; the stored scan, the shapes and the stop stamp stay. -/
theorem step_deactivate (cfg : Config) (st : State) :
    step cfg st .deactivate =
      (if st.phase = .active then
          { st with phase := .inactive, prevZero := false, prevReport := .normal }
        else st, .silent) := rfl

/-- Cleanup discards the stored scan and every shape. -/
theorem step_cleanup (cfg : Config) (st : State) :
    step cfg st .cleanup =
      (if st.phase = .inactive then
          { st with phase := .unconfigured, scan := none,
                    shapes := st.shapes.map (fun _ => none) }
        else st, .silent) := rfl

/-- `shutdown` takes the node to the finalized phase from any phase. -/
theorem step_shutdown (cfg : Config) (st : State) :
    step cfg st .shutdown = ({ st with phase := .finalized }, .silent) := rfl

/-- A scan is stored while the node is inactive or active, and
nothing else changes; nothing is published. -/
theorem step_scan (cfg : Config) (st : State) (now : Nat) (s : Scan) :
    step cfg st (.scan now s) =
      (if st.phase = .inactive ∨ st.phase = .active then { st with scan := some s } else st,
        .silent) := rfl

/-- **After shutdown nothing happens (ND4).** In the finalized phase no
event changes the state, and every output is `silent`. -/
theorem step_of_finalized (cfg : Config) (st : State) (e : Event) (h : st.phase = .finalized) :
    step cfg st e = (st, .silent) := by
  cases e with
  | cmd now v scanPts zoneVerts claims => exact step_cmd_of_not_active _ _ _ _ _ _ _ (by simp [h])
  | shape k verts foreign => simp [step, acceptShape, h]
  | shutdown =>
    cases st
    simp only at h
    subst h
    rfl
  | _ => simp [step, h]

/-! ## Shape messages -/

theorem step_shape (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) :
    step cfg st (.shape k verts foreign) =
      match acceptShape cfg st k verts foreign with
      | some sh => ({ st with shapes := st.shapes.set k (some sh) }, .silent)
      | none => (st, .silent) := rfl

/-- What `placeVerts` accepts: every vertex, rounded to the millimetre, lies
within the coordinate limit of `Shape.ok`; the result is the rounded
vertices, in order. -/
theorem placeVerts_eq_some_iff (verts : List Coords) (ps : List Point) :
    placeVerts verts = some ps ↔
      (∀ v ∈ verts, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
        ps = verts.map vertexPointMm := by
  unfold placeVerts
  simp only [List.all_map]
  split
  · rename_i h
    simp only [List.all_eq_true, Function.comp_apply] at h
    simp only [Option.some.injEq]
    exact ⟨fun h' => ⟨h, h'.symm⟩, fun h' => h'.2.symm⟩
  · rename_i h
    simp only [List.all_eq_true, Function.comp_apply] at h
    simp only [reduceCtorEq, false_iff, not_and]
    exact fun h' => absurd h' h

/-- **Shape accepted (iff), the decision.** A polygon message for zone `k`
installs the entry `sh` iff

* the node is inactive or active;
* zone `k` exists and is a topic zone;
* the shim handed over the vertices in the base frame: `verts = some vs`
  (if the message is in another frame, its transform was found);
* there are at least three of them;

and `sh` is

* the shape (whether the frame is foreign, and the rounded vertices), if
  every vertex, rounded to the millimetre, lies within the coordinate limit
  of `Shape.ok`, which a coordinate that is not finite never does
  (`vertexCoordMm_finite_of_lt` in `Margin.lean`);
* the mark of an unusable message otherwise (ND6, `TopicShape.unusableMark`:
  no vertices; the zone then demands its action,
  `triggered_of_unusable`). -/
theorem acceptShape_eq_some_iff (cfg : Config) (st : State) (k : Nat)
    (verts : Option (List Coords)) (foreign : Bool) (sh : TopicShape) :
    acceptShape cfg st k verts foreign = some sh ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        (((∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
            sh = ⟨foreign, vs.map vertexPointMm, false⟩) ∨
          ((¬ ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) ∧
            sh = TopicShape.unusableMark)) := by
  unfold acceptShape
  by_cases hp : st.phase = .inactive ∨ st.phase = .active
  swap
  · simp [hp]
  rw [ite_eq_left hp]
  cases hz : cfg.zones[k]? with
  | none => simp
  | some z =>
    cases hs : z.shape with
    | fixed s => simp [hs]
    | topic =>
      simp only [Option.some.injEq, exists_eq_left', hp, true_and, hs]
      unfold TopicShape.ofMessage
      cases verts with
      | none => simp
      | some vs =>
        simp only [Option.some.injEq, exists_eq_left']
        by_cases hl : 3 ≤ vs.length
        · rw [ite_eq_left hl]
          cases hpv : placeVerts vs with
          | none =>
            have hn : ¬ ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true := by
              intro h1
              have := (placeVerts_eq_some_iff vs _).mpr ⟨h1, rfl⟩
              rw [hpv] at this
              cases this
            simp only [Option.some.injEq]
            constructor
            · intro h; exact ⟨hl, Or.inr ⟨hn, h.symm⟩⟩
            · rintro ⟨-, ⟨h1, -⟩ | ⟨-, h⟩⟩
              · exact absurd h1 hn
              · exact h.symm
          | some ps =>
            obtain ⟨h1, rfl⟩ := (placeVerts_eq_some_iff vs ps).mp hpv
            simp only [Option.some.injEq]
            constructor
            · intro h; exact ⟨hl, Or.inl ⟨h1, h.symm⟩⟩
            · rintro ⟨-, ⟨-, h⟩ | ⟨hn, -⟩⟩
              · exact h.symm
              · exact absurd h1 hn
        · rw [ite_eq_right hl]
          simp only [reduceCtorEq, false_iff]
          rintro ⟨h, -⟩
          exact hl h

/-- **Shape accepted: the state.** An accepted message replaces entry `k` of
the shapes by the new shape; nothing else changes: not the other entries,
not the scan, the record of zeros, the stop stamp, the previous report, the
phase. Nothing is published. -/
theorem step_shape_of_accepted (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh) :
    step cfg st (.shape k verts foreign) =
      ({ st with shapes := st.shapes.set k (some sh) }, .silent) := by
  rw [step_shape, h]

/-- A message that is not accepted changes nothing. -/
theorem step_shape_of_refused (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (h : acceptShape cfg st k verts foreign = none) :
    step cfg st (.shape k verts foreign) = (st, .silent) := by
  rw [step_shape, h]

/-- **Shape accepted (only if).** A shape message changes the state only if
it is accepted. The converse does not hold: an accepted message that carries
the shape the zone already has leaves the state as it is
(`step_shape_same`). -/
theorem step_shape_changes (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (h : (step cfg st (.shape k verts foreign)).1 ≠ st) :
    ∃ sh, acceptShape cfg st k verts foreign = some sh := by
  cases ha : acceptShape cfg st k verts foreign with
  | some sh => exact ⟨sh, rfl⟩
  | none => rw [step_shape_of_refused _ _ _ _ _ ha] at h; exact absurd rfl h

/-- An accepted message that carries the shape the zone already has does not
change the state: "accepted" and "the state changes" are not the same. -/
theorem step_shape_same (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh)
    (hs : st.shapes[k]? = some (some sh)) : (step cfg st (.shape k verts foreign)).1 = st := by
  rw [step_shape_of_accepted _ _ _ _ _ _ h]
  have : st.shapes.set k (some sh) = st.shapes := by
    apply List.ext_getElem?
    intro i
    by_cases hi : k = i
    · subst hi
      rw [hs, List.getElem?_set_self (List.getElem?_eq_some_iff.mp hs).1]
    · rw [List.getElem?_set_ne hi]
  simp only
  rw [this]

/-- After an accepted message, entry `k` is the new shape (if the state has
an entry for zone `k`, as every reachable state has: `Inv.len`), and every
other entry is what it was. -/
theorem shapes_after_accepted (st : State) (k : Nat) (sh : TopicShape) :
    (k < st.shapes.length → (st.shapes.set k (some sh))[k]? = some (some sh)) ∧
      ∀ j, j ≠ k → (st.shapes.set k (some sh))[j]? = st.shapes[j]? := by
  constructor
  · intro hk
    exact List.getElem?_set_self hk
  · intro j hj
    exact List.getElem?_set_ne (Ne.symm hj)

/-! ## The shapes at a command -/

theorem refreshShapes_length (cfg : Config) (shapes : List (Option TopicShape))
    (zoneVerts : List (Option (List Coords))) :
    (refreshShapes cfg shapes zoneVerts).length = shapes.length := by
  simp [refreshShapes]

/-- Entry `k` after the refresh: refreshed with entry `k` of the vertices
if zone `k` is an enabled topic zone, unchanged otherwise. -/
theorem refreshShapes_getElem? (cfg : Config) (shapes : List (Option TopicShape))
    (zoneVerts : List (Option (List Coords))) (k : Nat) :
    (refreshShapes cfg shapes zoneVerts)[k]? =
      shapes[k]?.map (fun o =>
        if cfg.refreshes k then o.map (·.refresh (zoneVerts.getD k none)) else o) := by
  simp only [refreshShapes, List.getElem?_map, List.getElem?_zipIdx]
  cases shapes[k]? <;> simp

/-- The refresh neither gives a zone a shape nor takes one away. -/
theorem refreshShapes_getD_eq_none_iff (cfg : Config) (shapes : List (Option TopicShape))
    (zoneVerts : List (Option (List Coords))) (k : Nat) :
    (refreshShapes cfg shapes zoneVerts).getD k none = none ↔ shapes.getD k none = none := by
  simp only [List.getD_eq_getElem?_getD, refreshShapes_getElem?]
  cases h : shapes[k]? with
  | none => simp
  | some o =>
    cases o with
    | none => simp
    | some sh => by_cases hr : cfg.refreshes k = true <;> simp [hr]

/-- What `placeVerts` gives has one point per vertex handed over. -/
theorem placeVerts_length (verts : List Coords) (ps : List Point) (h : placeVerts verts = some ps) :
    ps.length = verts.length := by
  obtain ⟨-, rfl⟩ := (placeVerts_eq_some_iff verts ps).mp h
  simp

/-- A shape received in the base frame is never moved. -/
theorem refresh_of_base (sh : TopicShape) (verts : Option (List Coords))
    (h : sh.foreign = false) : sh.refresh verts = sh := by
  simp [TopicShape.refresh, h]

/-- Without a transform (the command carries no vertices for the zone)
the vertices stay where they were. -/
theorem refresh_of_no_transform (sh : TopicShape) : sh.refresh none = sh := by
  unfold TopicShape.refresh
  split <;> rfl

/-- A shape received in another frame follows that frame: when the
command carries as many vertices as the shape has, all within the coordinate
limit, they become its current vertices, rounded to the millimetre. -/
theorem refresh_of_foreign (sh : TopicShape) (vs : List Coords) (h : sh.foreign = true)
    (hlen : vs.length = sh.current.length)
    (hr : ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) :
    (sh.refresh (some vs)).current = vs.map vertexPointMm := by
  have hp : placeVerts vs = some (vs.map vertexPointMm) :=
    (placeVerts_eq_some_iff _ _).mpr ⟨hr, rfl⟩
  simp [TopicShape.refresh, h, hp, hlen]

/-- Vertices that are refused (one of them is not within the coordinate
limit, or they are not as many as the shape has) leave the shape as it is. -/
theorem refresh_of_refused (sh : TopicShape) (vs : List Coords)
    (h : placeVerts vs = none ∨ vs.length ≠ sh.current.length) : sh.refresh (some vs) = sh := by
  unfold TopicShape.refresh
  by_cases hf : sh.foreign = true
  swap
  · rw [ite_eq_right hf]
  rw [ite_eq_left hf]
  cases hp : placeVerts vs with
  | none => simp [hp]
  | some ps =>
    have hl := placeVerts_length vs ps hp
    rcases h with h | h
    · rw [hp] at h; cases h
    · simp [hp, hl, h]

/-- **The refresh moves vertices; it does nothing else.** The frame flag and
the number of vertices are what they were, whatever the command carries. -/
theorem refresh_foreign (sh : TopicShape) (verts : Option (List Coords)) :
    (sh.refresh verts).foreign = sh.foreign ∧
      (sh.refresh verts).current.length = sh.current.length := by
  by_cases hf : sh.foreign = true
  swap
  · rw [refresh_of_base sh verts (by simpa using hf)]; exact ⟨rfl, rfl⟩
  cases verts with
  | none => rw [refresh_of_no_transform]; exact ⟨rfl, rfl⟩
  | some vs =>
    cases hp : placeVerts vs with
    | none => rw [refresh_of_refused sh vs (Or.inl hp)]; exact ⟨rfl, rfl⟩
    | some ps =>
      by_cases hlen : vs.length = sh.current.length
      · obtain ⟨h1, rfl⟩ := (placeVerts_eq_some_iff vs ps).mp hp
        refine ⟨?_, ?_⟩
        · simp [TopicShape.refresh, hf, hp, hlen]
        · rw [refresh_of_foreign sh vs hf hlen h1]; simpa using hlen
      · rw [refresh_of_refused sh vs (Or.inr hlen)]; exact ⟨rfl, rfl⟩

/-! ## No shape -/

/-- **No shape: not triggered.** A topic zone for which the shapes hold no
entry is not triggered by any points, whatever its `minPoints`. -/
theorem not_triggered_of_no_shape (cfg : Config) (shapes : List (Option TopicShape)) (k : Nat)
    (z0 z : Zone) (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hn : shapes.getD k none = none) (hz : (cfg.withShapes shapes).zones[k]? = some z)
    (pts : List Point) : z.triggered pts = false := by
  rw [withShapes_getElem?, h0, hn] at hz
  simp only [Option.map_some, Option.some.injEq] at hz
  rw [withShape_none] at hz
  subst hz
  exact not_triggered_of_topic _ pts ht

/-- **No shape: no action names the zone.** If zone `k` is a topic zone and
the state holds no shape for it, no command, whatever it carries, is
answered with a stop or a slowdown by zone `k`. This is upstream's behaviour
and it is **not** fail-safe: a stop zone without shape does not stop. -/
theorem evaluate_of_no_shape (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (k : Nat) (z0 : Zone) (h0 : cfg.zones[k]? = some z0)
    (ht : z0.shape = .topic) (hn : st.shapes.getD k none = none) :
    evaluate cfg st now scanPts zoneVerts claims ≠ .stopZone k ∧
      ∀ r, evaluate cfg st now scanPts zoneVerts claims ≠ .slowdown k r := by
  have hn' : (refreshShapes cfg st.shapes zoneVerts).getD k none = none :=
    (refreshShapes_getD_eq_none_iff cfg st.shapes zoneVerts k).mpr hn
  constructor
  · intro h
    obtain ⟨pts, hpts, z, hz, -, htr, -⟩ :=
      (evaluate_eq_stopZone_iff cfg st now scanPts zoneVerts claims k).mp h
    obtain ⟨z1, hz1, rfl⟩ := liveConfig_zone cfg st zoneVerts claims k z hz
    rw [withClaim_triggered, not_triggered_of_no_shape cfg _ k z0 z1 h0 ht hn' hz1 pts] at htr
    exact Bool.false_ne_true htr
  · intro r h
    obtain ⟨pts, hpts, -, z, hz, -, htr, -⟩ :=
      (evaluate_eq_slowdown_iff cfg st now scanPts zoneVerts claims k r).mp h
    obtain ⟨z1, hz1, rfl⟩ := liveConfig_zone cfg st zoneVerts claims k z hz
    rw [withClaim_triggered, not_triggered_of_no_shape cfg _ k z0 z1 h0 ht hn' hz1 pts] at htr
    exact Bool.false_ne_true htr

/-- **No shape: no approach names the zone.** If zone `k` is a
topic zone and the state holds no shape for it (for an approach zone fed by
the footprint topic: no footprint has been placed yet), no command is
answered with an approach by zone `k`, whatever its claim. -/
theorem evaluate_approach_of_no_shape (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (k : Nat) (z0 : Zone) (h0 : cfg.zones[k]? = some z0)
    (ht : z0.shape = .topic) (hn : st.shapes.getD k none = none) (r : Nat) :
    evaluate cfg st now scanPts zoneVerts claims ≠ .approach k r := by
  have hn' : (refreshShapes cfg st.shapes zoneVerts).getD k none = none :=
    (refreshShapes_getD_eq_none_iff cfg st.shapes zoneVerts k).mpr hn
  intro h
  obtain ⟨pts, hpts, -, z, hz, hap, hd, -⟩ :=
    (evaluate_eq_approach_iff cfg st now scanPts zoneVerts claims k r).mp h
  obtain ⟨z1, hz1, rfl⟩ := liveConfig_zone cfg st zoneVerts claims k z hz
  rw [withShapes_getElem?, h0, hn'] at hz1
  simp only [Option.map_some, Option.some.injEq] at hz1
  rw [withShape_none] at hz1
  subst hz1
  obtain ⟨c, hc⟩ := (isApproach_iff _).mp hap
  rw [demand_of_approach pts hc, (withClaim_fields z0 _).1, ht] at hd
  simp [ZoneShape.isSet] at hd

/-- An action reports a stop by zone `k` only if it is that stop, and a
slowdown by zone `k` only if it is a slowdown by that zone. -/
theorem report_names (a : Action) (v : Twist) (k : Nat) :
    (a.report v = .stop k → a = .stopZone k) ∧
      (a.report v = .slowdown k → ∃ r, a = .slowdown k r) := by
  cases a with
  | pass => simp [Action.report]
  | stopSource => simp [Action.report]
  | stopZone j => simp [Action.report]
  | slowdown j r =>
    simp only [Action.report]
    split <;> simp
  | approach j r =>
    simp only [Action.report]
    split <;> simp

/-- **No shape: no output names the zone.** If zone `k` is a topic zone and
the state holds no shape for it, the output for any event carries neither a
velocity action nor a report that names zone `k`. -/
theorem output_of_no_shape (cfg : Config) (st : State) (e : Event) (k : Nat) (z0 : Zone)
    (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hn : st.shapes.getD k none = none) :
    (step cfg st e).2.velocity ≠ some (.stopZone k) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.slowdown k r)) ∧
      (step cfg st e).2.report ≠ some (.stop k) ∧
      (step cfg st e).2.report ≠ some (.slowdown k) := by
  by_cases hproc : (step cfg st e).2 = .silent
  · rw [hproc]
    simp [Output.velocity, Output.report]
  · obtain ⟨now, v, scanPts, zoneVerts, claims, rfl, hp, hf⟩ := (processed_iff cfg st e).mp hproc
    obtain ⟨h1, h2⟩ := evaluate_of_no_shape cfg st now scanPts zoneVerts claims k z0 h0 ht hn
    refine ⟨?_, ?_, ?_, ?_⟩
    · intro h
      exact h1 ((velocity_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1
    · intro r h
      exact h2 r ((velocity_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1
    · intro h
      exact h1 ((report_names _ v k).1 ((report_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1)
    · intro h
      obtain ⟨r, hr⟩ := (report_names _ v k).2 ((report_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1
      exact h2 r hr

/-! ## A message with an unusable vertex (ND6)

Upstream stores a polygon message whatever its
coordinates, and its crossing test still counts the edges that do not touch
a NaN vertex, so its zone can be triggered. Ignoring such a message and
keeping what the zone had could let a command pass where upstream stops.
So the message installs a mark, and a zone with the mark is triggered by
every command while it is enabled. -/

/-- **Unusable message (iff).** A polygon message for zone `k` installs the
mark of an unusable message iff the node is inactive or active, zone `k`
exists and is a topic zone, the shim handed over the vertices, there are at
least three of them, and one of them, rounded to the millimetre, is not
within the coordinate limit of `Shape.ok` (as every coordinate that is not
finite, `vertexCoordMm_finite_of_lt`). The entry installed is then
`TopicShape.unusableMark`. -/
theorem acceptShape_unusable_iff (cfg : Config) (st : State) (k : Nat)
    (verts : Option (List Coords)) (foreign : Bool) :
    (∃ sh, acceptShape cfg st k verts foreign = some sh ∧ sh.unusable = true) ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        ∃ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = false := by
  constructor
  · rintro ⟨sh, h, hu⟩
    obtain ⟨hp, hz, vs, hv, hl, ⟨-, rfl⟩ | ⟨hn, -⟩⟩ :=
      (acceptShape_eq_some_iff cfg st k verts foreign sh).mp h
    · cases hu
    · refine ⟨hp, hz, vs, hv, hl, ?_⟩
      by_contra hc
      apply hn
      intro v hv'
      by_contra hf
      exact hc ⟨v, hv', by simpa using hf⟩
  · rintro ⟨hp, hz, vs, hv, hl, v, hv', hf⟩
    refine ⟨TopicShape.unusableMark, ?_, rfl⟩
    refine (acceptShape_eq_some_iff cfg st k verts foreign _).mpr
      ⟨hp, hz, vs, hv, hl, Or.inr ⟨fun hall => ?_, rfl⟩⟩
    rw [hall v hv'] at hf
    cases hf

/-- After a message that installed the mark, the state holds it for zone `k`
(if the state has an entry for zone `k`, as every reachable state has:
`Inv.len`). -/
theorem step_shape_unusable (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh)
    (hk : k < st.shapes.length) :
    shapeUnusable (step cfg st (.shape k verts foreign)).1.shapes k = sh.unusable := by
  rw [step_shape_of_accepted _ _ _ _ _ _ h]
  simp only [shapeUnusable, List.getD_eq_getElem?_getD, List.getElem?_set_self hk,
    Option.getD_some]

/-- **What a topic zone with an entry does (iff).** It is triggered iff it
is enabled and either the entry is the mark of an unusable message, or at
least `minPoints` of the points are inside the polygon of the entry's
vertices (with the margin of D4). -/
theorem triggered_withShape_iff (z0 : Zone) (t : TopicShape) (pts : List Point)
    (h : z0.shape = .topic) :
    (z0.withShape (some t)).triggered pts = true ↔
      z0.enabled = true ∧
        (t.unusable = true ∨ z0.minPoints ≤ pts.countP (Shape.polygon t.current).contains) := by
  rw [withShape_of_topic z0 t h, triggered_iff]
  have hc : (ZoneShape.fixed (Shape.polygon t.current)).contains =
      (Shape.polygon t.current).contains := rfl
  cases hu : t.unusable <;> simp [ZoneShape.isSet, hc]

/-- **A zone with the mark is triggered exactly while it is enabled**,
whatever the points (also with none) and whatever `minPoints`. -/
theorem triggered_of_unusable (z0 : Zone) (t : TopicShape) (pts : List Point)
    (h : z0.shape = .topic) (hu : t.unusable = true) :
    (z0.withShape (some t)).triggered pts = z0.enabled := by
  cases he : z0.enabled
  · exact not_triggered_of_disabled _ pts (by rw [(withShape_fields z0 _).2.2, he])
  · exact (triggered_withShape_iff z0 t pts h).mpr ⟨he, Or.inl hu⟩

/-- **Never less restrictive for that zone.** Whatever else the state could
hold for a topic zone (no shape, or any shape, in particular the one the
zone had before the unusable message, which is what the node kept before
this rule): if the zone is triggered by some points with that, it is
triggered by them with the mark. -/
theorem triggered_unusable_of_triggered (z0 : Zone) (o : Option TopicShape) (t : TopicShape)
    (pts : List Point) (h : z0.shape = .topic) (hu : t.unusable = true)
    (ht : (z0.withShape o).triggered pts = true) :
    (z0.withShape (some t)).triggered pts = true := by
  rw [triggered_of_unusable z0 t pts h hu, ← (withShape_fields z0 o).2.2]
  exact ((triggered_iff _ pts).mp ht).1

/-- The zone in force for a topic zone whose entry in the state is the mark:
triggered exactly while the zone is enabled. The refresh at a command does
not change this (`shapeUnusable_refreshShapes`). -/
theorem liveZone_triggered_of_unusable (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 z : Zone)
    (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hu : shapeUnusable st.shapes k = true)
    (hz : (liveConfig cfg st zoneVerts claims).zones[k]? = some z) (pts : List Point) :
    z.triggered pts = z0.enabled := by
  obtain ⟨z1, hz1, rfl⟩ := liveConfig_zone cfg st zoneVerts claims k z hz
  clear hz
  rename' hz1 => hz
  rw [withClaim_triggered]
  rw [withShapes_getElem?, h0] at hz
  simp only [Option.map_some, Option.some.injEq] at hz
  have hu' := hu
  rw [← shapeUnusable_refreshShapes cfg st.shapes zoneVerts k] at hu'
  unfold shapeUnusable at hu'
  cases hg : (refreshShapes cfg st.shapes zoneVerts).getD k none with
  | none => rw [hg] at hu'; cases hu'
  | some t =>
    rw [hg] at hu' hz
    subst hz
    exact triggered_of_unusable z0 t pts ht hu'

/-- **An enabled stop zone with the mark stops every command.** If zone `k`
is an enabled stop zone fed by a topic and the state holds the mark of an
unusable message for it, the action demanded for any command is a stop: by
a stop zone (zone `k` or an earlier triggered one), or for an invalid
source. No hypothesis on the scan, the coordinates, the clock or
`source_timeout`. -/
theorem evaluate_isStop_of_unusable (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (k : Nat)
    (z0 : Zone) (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (ha : z0.action = .stop) (he : z0.enabled = true)
    (hu : shapeUnusable st.shapes k = true) :
    (evaluate cfg st now scanPts zoneVerts claims).isStop = true := by
  rw [evaluate_isStop_iff]
  cases hsp : sourcePoints cfg st now scanPts with
  | none => exact Or.inl rfl
  | some pts =>
    right
    have hz : (liveConfig cfg st zoneVerts claims).zones[k]? =
        some (z0.withShape ((refreshShapes cfg st.shapes zoneVerts).getD k none)) := by
      rw [liveConfig_getElem?, withShapes_getElem?, h0]
      simp only [Option.map_some, Option.some.injEq]
      apply withClaim_of_not_approach
      simp [Zone.isApproach, (withShape_fields z0 _).1, ha]
    refine ⟨pts, rfl, _, List.mem_of_getElem? hz, ?_, ?_⟩
    · rw [(withShape_fields z0 _).1]; exact ha
    · rw [liveZone_triggered_of_unusable cfg st zoneVerts claims k z0 _ h0 ht hu hz pts]; exact he

/-- **… and every velocity published is zero.** Under the same hypotheses,
whatever event comes next: if a velocity is published for it, it is a
stop. (A repeated zero may be withheld after `stop_pub_timeout`, as any
stop.) -/
theorem output_of_unusable (cfg : Config) (st : State) (e : Event) (k : Nat) (z0 : Zone)
    (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic) (ha : z0.action = .stop)
    (he : z0.enabled = true) (hu : shapeUnusable st.shapes k = true) (a : Action)
    (h : (step cfg st e).2.velocity = some a) : a.isStop = true := by
  by_cases hproc : (step cfg st e).2 = .silent
  · rw [hproc] at h
    simp [Output.velocity] at h
  · obtain ⟨now, v, scanPts, zoneVerts, claims, rfl, -, -⟩ := (processed_iff cfg st e).mp hproc
    rw [← ((velocity_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1]
    exact evaluate_isStop_of_unusable cfg st now scanPts zoneVerts claims k z0 h0 ht ha he hu

/-- **The mark stays** until a polygon message for that zone or a cleanup:
no other event sets or removes it. (A message for zone `k` that is ignored,
for instance one with two points, leaves it too: `step_shape_of_refused`.) -/
theorem step_keeps_unusable (cfg : Config) (st : State) (e : Event) (k : Nat)
    (hs : ∀ verts foreign, e ≠ .shape k verts foreign) (hc : e ≠ .cleanup) :
    shapeUnusable (step cfg st e).1.shapes k = shapeUnusable st.shapes k := by
  cases e with
  | configure => rw [step_configure]; split <;> rfl
  | activate => rw [step_activate]; split <;> rfl
  | deactivate => rw [step_deactivate]; split <;> rfl
  | cleanup => exact absurd rfl hc
  | shutdown => rw [step_shutdown]
  | scan now s => rw [step_scan]; split <;> rfl
  | shape j verts foreign =>
    have hjk : j ≠ k := fun hjk => hs verts foreign (by rw [hjk])
    cases ha : acceptShape cfg st j verts foreign with
    | none => rw [step_shape_of_refused _ _ _ _ _ ha]
    | some sh =>
      rw [step_shape_of_accepted _ _ _ _ _ _ ha]
      simp only [shapeUnusable, List.getD_eq_getElem?_getD, List.getElem?_set_ne hjk]
  | cmd now v scanPts zoneVerts claims =>
    by_cases hp : st.phase = .active
    · cases hf : v.finite
      · rw [step_cmd_of_not_finite _ _ _ _ _ _ _ hf]
      · rw [step_cmd _ _ _ _ _ _ _ hp hf]
        simp only
        unfold shapesAfter
        split
        · rfl
        · exact shapeUnusable_refreshShapes cfg st.shapes zoneVerts k
    · rw [step_cmd_of_not_active _ _ _ _ _ _ _ hp]

/-! ## Replacing a shape affects that zone only -/

/-- A zone as it stands depends on the shapes only through its own entry. -/
theorem withShapes_getElem?_congr (cfg : Config) (shapes shapes' : List (Option TopicShape))
    (j : Nat) (h : shapes.getD j none = shapes'.getD j none) :
    (cfg.withShapes shapes).zones[j]? = (cfg.withShapes shapes').zones[j]? := by
  rw [withShapes_getElem?, withShapes_getElem?, h]

/-- **Replacing a shape affects that zone only.** For two lists of shapes
that agree on every zone but `k`, every zone other than `k` is the same zone,
hence triggered by the same points; and the actions for any points are the
same unless zone `k` is triggered under the one and not under the other, or
demands a different ratio. -/
theorem zonesAction_withShapes_congr (cfg : Config) (shapes shapes' : List (Option TopicShape))
    (k : Nat) (pts : List Point)
    (hother : ∀ j, j ≠ k → shapes.getD j none = shapes'.getD j none)
    (hk : ∀ z z', (cfg.withShapes shapes).zones[k]? = some z →
      (cfg.withShapes shapes').zones[k]? = some z' →
      z.triggered pts = z'.triggered pts ∧ z.demand pts = z'.demand pts) :
    zonesAction (cfg.withShapes shapes) pts = zonesAction (cfg.withShapes shapes') pts := by
  apply zonesAction_eq_of_map
  apply List.ext_getElem?
  intro j
  rw [List.getElem?_map, List.getElem?_map]
  by_cases hj : j = k
  · subst hj
    have h1 := withShapes_getElem? cfg shapes j
    have h2 := withShapes_getElem? cfg shapes' j
    cases h0 : cfg.zones[j]? with
    | none => rw [h1, h2, h0]; rfl
    | some z0 =>
      rw [h0] at h1 h2
      simp only [Option.map_some] at h1 h2
      rw [h1, h2]
      simp only [Option.map_some, Option.some.injEq, Prod.mk.injEq]
      have hA : (z0.withShape (shapes.getD j none)).action =
          (z0.withShape (shapes'.getD j none)).action := by
        rw [(withShape_fields z0 _).1, (withShape_fields z0 _).1]
      refine ⟨?_, (hk _ _ h1 h2).2, ?_⟩
      · rw [(hk _ _ h1 h2).1]
        unfold Zone.isStop
        rw [hA]
      · unfold Zone.isApproach
        rw [hA]
  · rw [withShapes_getElem?_congr cfg shapes shapes' j (hother j hj)]

/-! ## Invariants of reachable states -/

theorem inv_init (cfg : Config) : Inv cfg (State.init cfg) where
  quiet := fun _ => ⟨rfl, rfl⟩
  empty := fun _ => ⟨rfl, by simp [State.init]⟩
  len := by simp [State.init]
  topic := by
    intro k sh h
    simp only [State.init, List.getElem?_map] at h
    cases hz : cfg.zones[k]? <;> simp [hz] at h
  ok := by
    intro k sh h
    simp only [State.init, List.getElem?_map] at h
    cases hz : cfg.zones[k]? <;> simp [hz] at h

theorem shapeOk_of_accept (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh) :
    ShapeOk sh := by
  obtain ⟨-, -, vs, -, hlen, ⟨h1, rfl⟩ | ⟨-, rfl⟩⟩ :=
    (acceptShape_eq_some_iff cfg st k verts foreign sh).mp h
  · refine ⟨fun _ => by simpa using hlen, ?_⟩
    simpa [List.all_eq_true] using h1
  · exact ⟨fun h => by simp [TopicShape.unusableMark] at h, by simp [TopicShape.unusableMark]⟩

theorem shapeOk_refresh (sh : TopicShape) (verts : Option (List Coords)) (h : ShapeOk sh) :
    ShapeOk (sh.refresh verts) := by
  by_cases hf : sh.foreign = true
  swap
  · rw [refresh_of_base sh verts (by simpa using hf)]; exact h
  cases verts with
  | none => rw [refresh_of_no_transform]; exact h
  | some vs =>
    cases hp : placeVerts vs with
    | none => rw [refresh_of_refused sh vs (Or.inl hp)]; exact h
    | some ps =>
      obtain ⟨h1, rfl⟩ := (placeVerts_eq_some_iff vs ps).mp hp
      by_cases hlen : vs.length = sh.current.length
      · have hc := refresh_of_foreign sh vs hf hlen h1
        refine ⟨?_, ?_⟩
        · intro hu
          rw [refresh_unusable] at hu
          rw [hc]; simpa [hlen] using h.1 hu
        · rw [hc]; simpa [List.all_eq_true] using h1
      · rw [refresh_of_refused sh vs (Or.inr hlen)]; exact h

/-- **The invariants are kept by every event.** -/
theorem inv_step (cfg : Config) (st : State) (e : Event) (h : Inv cfg st) :
    Inv cfg (step cfg st e).1 := by
  cases e with
  | configure =>
    rw [step_configure]
    by_cases hp : st.phase = .unconfigured
    · rw [ite_eq_left hp]
      exact ⟨fun _ => h.quiet (Or.inl hp), fun hc => by simp at hc, h.len, h.topic, h.ok⟩
    · rw [ite_eq_right hp]; exact h
  | activate =>
    rw [step_activate]
    by_cases hp : st.phase = .inactive
    · rw [ite_eq_left hp]
      exact ⟨fun hc => by simp at hc, fun hc => by simp at hc, h.len, h.topic, h.ok⟩
    · rw [ite_eq_right hp]; exact h
  | deactivate =>
    rw [step_deactivate]
    by_cases hp : st.phase = .active
    · rw [ite_eq_left hp]
      exact ⟨fun _ => ⟨rfl, rfl⟩, fun hc => by simp at hc, h.len, h.topic, h.ok⟩
    · rw [ite_eq_right hp]; exact h
  | cleanup =>
    rw [step_cleanup]
    by_cases hp : st.phase = .inactive
    · rw [ite_eq_left hp]
      refine ⟨fun _ => h.quiet (Or.inr hp), fun _ => ⟨rfl, by simp⟩, by simpa using h.len, ?_, ?_⟩
      · intro k sh hk
        simp only [List.getElem?_map] at hk
        cases hs : st.shapes[k]? <;> simp [hs] at hk
      · intro k sh hk
        simp only [List.getElem?_map] at hk
        cases hs : st.shapes[k]? <;> simp [hs] at hk
    · rw [ite_eq_right hp]; exact h
  | shutdown =>
    rw [step_shutdown]
    exact ⟨fun hc => by simp at hc, fun hc => by simp at hc, h.len, h.topic, h.ok⟩
  | scan now s =>
    rw [step_scan]
    by_cases hp : st.phase = .inactive ∨ st.phase = .active
    · rw [ite_eq_left hp]
      refine ⟨h.quiet, fun hc => ?_, h.len, h.topic, h.ok⟩
      simp only at hc
      rcases hp with hp | hp <;> rw [hp] at hc <;> cases hc
    · rw [ite_eq_right hp]; exact h
  | shape k verts foreign =>
    cases ha : acceptShape cfg st k verts foreign with
    | none => rw [step_shape_of_refused _ _ _ _ _ ha]; exact h
    | some sh =>
      rw [step_shape_of_accepted _ _ _ _ _ _ ha]
      obtain ⟨hp, ⟨z, hz, hzt⟩, -⟩ := (acceptShape_eq_some_iff cfg st k verts foreign sh).mp ha
      refine ⟨h.quiet, fun hc => ?_, by simpa using h.len, ?_, ?_⟩
      · simp only at hc
        rcases hp with hp | hp <;> rw [hp] at hc <;> cases hc
      · intro j sh' hj
        simp only at hj
        by_cases hjk : k = j
        · subst hjk; exact ⟨z, hz, hzt⟩
        · rw [List.getElem?_set_ne hjk] at hj
          exact h.topic j sh' hj
      · intro j sh' hj
        simp only at hj
        by_cases hjk : k = j
        · subst hjk
          have hlt : k < st.shapes.length := by
            by_contra hc
            rw [List.getElem?_eq_none (by simpa using hc)] at hj
            cases hj
          rw [List.getElem?_set_self hlt] at hj
          simp only [Option.some.injEq] at hj
          subst hj
          exact shapeOk_of_accept cfg st k verts foreign sh ha
        · rw [List.getElem?_set_ne hjk] at hj
          exact h.ok j sh' hj
  | cmd now v scanPts zoneVerts claims =>
    by_cases hp : st.phase = .active
    · cases hf : v.finite
      · rw [step_cmd_of_not_finite _ _ _ _ _ _ _ hf]; exact h
      · rw [step_cmd _ _ _ _ _ _ _ hp hf]
        have key : ∀ (k : Nat) (sh : TopicShape),
            (shapesAfter cfg st now scanPts zoneVerts)[k]? = some (some sh) →
            ∃ sh0, st.shapes[k]? = some (some sh0) ∧ (ShapeOk sh0 → ShapeOk sh) := by
          intro k sh hk
          unfold shapesAfter at hk
          split at hk
          · exact ⟨sh, hk, id⟩
          · rw [refreshShapes_getElem?] at hk
            cases hs : st.shapes[k]? with
            | none => simp [hs] at hk
            | some o =>
              cases o with
              | none =>
                rw [hs] at hk
                by_cases hr : cfg.refreshes k = true <;> simp [hr] at hk
              | some sh0 =>
                refine ⟨sh0, rfl, fun hok => ?_⟩
                rw [hs] at hk
                by_cases hr : cfg.refreshes k = true
                · simp only [Option.map_some, hr, ↓reduceIte, Option.some.injEq] at hk
                  rw [← hk]
                  exact shapeOk_refresh sh0 _ hok
                · simp only [Option.map_some, hr, Bool.false_eq_true, ↓reduceIte,
                    Option.some.injEq] at hk
                  rw [← hk]
                  exact hok
        refine ⟨fun hc => ?_, fun hc => ?_, ?_, ?_, ?_⟩
        · simp only at hc
          rcases hc with hc | hc <;> rw [hp] at hc <;> cases hc
        · simp only at hc
          rw [hp] at hc
          cases hc
        · simp only
          unfold shapesAfter
          split
          · exact h.len
          · rw [refreshShapes_length]; exact h.len
        · intro k sh hk
          obtain ⟨sh0, h0, -⟩ := key k sh hk
          exact h.topic k sh0 h0
        · intro k sh hk
          obtain ⟨sh0, h0, hok⟩ := key k sh hk
          exact hok (h.ok k sh0 h0)
    · rw [step_cmd_of_not_active _ _ _ _ _ _ _ hp]; exact h

/-! ## After activation -/

/-- **After activation.** If the node is inactive, with no zero on record and
the previous report `normal` (as in every reachable inactive state:
`Inv.quiet`), then after `activate` it is active, and a finite command that
comes next is answered with a velocity, also when that velocity is zero: a
stop is never withheld right after an activation. Its report is published
unless it is `normal`. -/
theorem after_activation (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (hp : st.phase = .inactive)
    (hq : st.prevZero = false) (hr : st.prevReport = .normal) (hf : v.finite = true) :
    (step cfg st .activate).1.phase = .active ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims) ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg st now scanPts zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg st now scanPts zoneVerts claims).report v) := by
  have hst : (step cfg st .activate).1 = { st with phase := .active } := by
    rw [step_activate, ite_eq_left hp]
  have he : evaluate cfg { st with phase := .active } now scanPts zoneVerts claims =
      evaluate cfg st now scanPts zoneVerts claims := evaluate_congr _ _ _ _ _ _ _ rfl rfl
  rw [hst]
  refine ⟨rfl, ?_, ?_⟩
  · rw [velocity_of_not_prevZero _ _ _ _ _ _ _ rfl hf (by exact hq), he]
  · rw [report_cmd _ _ _ _ _ _ _ rfl hf, he]
    simp only [hr]

/-- The same for a reachable state: the invariant supplies the two
hypotheses on the record. -/
theorem after_activation_of_inv (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (hinv : Inv cfg st)
    (hp : st.phase = .inactive) (hf : v.finite = true) :
    (step cfg st .activate).1.phase = .active ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims) ∧
      (step cfg (step cfg st .activate).1 (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg st now scanPts zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg st now scanPts zoneVerts claims).report v) :=
  after_activation cfg st now v scanPts zoneVerts claims hp (hinv.quiet (Or.inr hp)).1
    (hinv.quiet (Or.inr hp)).2 hf

/-! ## Saturated points and topic zones (D12) -/

/-- **Every zone in force lies within the coordinate limit.** In a state
that satisfies the invariants, with an accepted configuration, every zone
that is tested for a command (a fixed one, or a topic zone with its shape,
refreshed) lies within the coordinate limit. Hence a saturated point is in
none of them (`contains_eq_false_of_far'`), and such points do not change
the action (`zonesAction_filter_inRange'`). -/
theorem liveConfig_bounded (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat)
    (hinv : Inv cfg st) (hok : cfg.ok = true) : ZonesBounded (liveConfig cfg st zoneVerts claims)
        := by
  intro z hz s hs
  obtain ⟨k, hk⟩ := List.mem_iff_getElem?.mp hz
  obtain ⟨z1, hk1, rfl⟩ := liveConfig_zone cfg st zoneVerts claims k z hk
  rw [(withClaim_fields z1 _).1] at hs
  obtain ⟨z0, h0, hzz, -⟩ := withShapes_action cfg _ k z1 hk1
  cases hs0 : z0.shape with
  | fixed s0 =>
    rw [withShape_of_fixed z0 _ s0 hs0] at hzz
    subst hzz
    exact zonesBounded_of_ok cfg hok _ (List.mem_of_getElem? h0) s hs
  | topic =>
    cases hsh : (refreshShapes cfg st.shapes zoneVerts).getD k none with
    | none =>
      rw [hsh, withShape_none] at hzz
      subst hzz
      rw [hs0] at hs
      cases hs
    | some sh =>
      rw [hsh, withShape_of_topic z0 sh hs0] at hzz
      subst hzz
      simp only [ZoneShape.fixed.injEq] at hs
      subst hs
      -- `sh` is a refreshed stored shape
      have hget : (refreshShapes cfg st.shapes zoneVerts)[k]? = some (some sh) := by
        rw [List.getD_eq_getElem?_getD] at hsh
        cases hg : (refreshShapes cfg st.shapes zoneVerts)[k]? with
        | none => simp [hg] at hsh
        | some o => simp only [hg, Option.getD_some] at hsh; rw [hsh]
      rw [refreshShapes_getElem?] at hget
      cases hst : st.shapes[k]? with
      | none => simp [hst] at hget
      | some o =>
        cases o with
        | none =>
          rw [hst] at hget
          by_cases hr : cfg.refreshes k = true <;> simp [hr] at hget
        | some sh0 =>
          have hok0 := hinv.ok k sh0 hst
          rw [hst] at hget
          have hsok : ShapeOk sh := by
            by_cases hr : cfg.refreshes k = true
            · simp only [Option.map_some, hr, ↓reduceIte, Option.some.injEq] at hget
              rw [← hget]
              exact shapeOk_refresh sh0 _ hok0
            · simp only [Option.map_some, hr, Bool.false_eq_true, ↓reduceIte,
                Option.some.injEq] at hget
              rw [← hget]
              exact hok0
          exact shapeBounded_polygon_of_all _ hsok.2

/-! ## The zones a command is tested against -/

/-- There are as many zones in force as configured zones. -/
theorem liveConfig_zones_length (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) :
    (liveConfig cfg st zoneVerts claims).zones.length = cfg.zones.length := by
  simp [liveConfig, Config.withClaims, Config.withShapes]

/-- Zone `k` in force, written out. -/
theorem liveConfig_getElem?_of (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone)
    (hk : cfg.zones[k]? = some z0) :
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some ((z0.withShape ((refreshShapes cfg st.shapes zoneVerts).getD k none)).withClaim
        (claims.getD k 0)) := by
  rw [liveConfig_getElem?, withShapes_getElem?, hk]
  rfl

/-- A zone with a configured shape is tested as configured, an approach zone
with the estimate of the command. -/
theorem liveConfig_zone_of_fixed (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone) (s : Shape)
    (hk : cfg.zones[k]? = some z0) (hs : z0.shape = .fixed s) :
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a } := by
  rw [liveConfig_getElem?_of _ _ _ _ _ _ hk]
  obtain ⟨sh, act, mp, en⟩ := z0
  subst hs
  cases act <;> simp [Zone.withShape, Zone.withClaim]

/-- A topic zone that has no stored shape is tested without a shape. -/
theorem liveConfig_zone_of_topic_none (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone)
    (hk : cfg.zones[k]? = some z0) (hs : z0.shape = .topic)
    (hnone : st.shapes.getD k none = none) :
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a } := by
  rw [liveConfig_getElem?_of _ _ _ _ _ _ hk,
    (refreshShapes_getD_eq_none_iff cfg st.shapes zoneVerts k).mpr hnone]
  obtain ⟨sh, act, mp, en⟩ := z0
  subst hs
  cases act <;> simp [Zone.withShape, Zone.withClaim]

/-- A topic zone that has a stored shape is tested with the stored polygon,
refreshed if the zone is enabled; its threshold is 0 if the shape is marked
unusable. -/
theorem liveConfig_zone_of_topic_some (cfg : Config) (st : State)
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone)
    (t0 : TopicShape) (hk : cfg.zones[k]? = some z0) (hs : z0.shape = .topic)
    (hsome : st.shapes.getD k none = some t0) :
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        shape := .fixed (.polygon
          (if z0.enabled then (t0.refresh (zoneVerts.getD k none)).current else t0.current)),
        minPoints := if t0.unusable then 0 else z0.minPoints,
        action := match z0.action with
            | .approach _ => .approach (claims.getD k 0)
            | a => a } := by
  have hget : (refreshShapes cfg st.shapes zoneVerts).getD k none =
      some (if z0.enabled then t0.refresh (zoneVerts.getD k none) else t0) := by
    rw [List.getD_eq_getElem?_getD] at hsome ⊢
    rw [refreshShapes_getElem?]
    cases h : st.shapes[k]? with
    | none => simp [h] at hsome
    | some o =>
      simp only [h, Option.getD_some] at hsome
      subst hsome
      cases he : z0.enabled <;> simp [Config.refreshes, hk, hs, he, ZoneShape.isTopic]
  rw [liveConfig_getElem?_of _ _ _ _ _ _ hk, hget]
  obtain ⟨sh, act, mp, en⟩ := z0
  subst hs
  cases en <;> cases act <;> simp [Zone.withShape, Zone.withClaim, refresh_unusable]

/-! ## What the refresh gives -/

/-- A shape received in another frame takes the vertices the command carries,
when there are as many as it has and all are within the coordinate limit;
nothing else about it changes. -/
theorem refresh_eq_of_foreign (sh : TopicShape) (vs : List Coords) (hf : sh.foreign = true)
    (hlen : vs.length = sh.current.length)
    (hr : ∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997) :
    sh.refresh (some vs) = { sh with current := vs.map vertexPointMm } := by
  have hp : placeVerts vs = some (vs.map vertexPointMm) :=
    (placeVerts_eq_some_iff _ _).mpr
      ⟨fun v hv => (inRange_vertex_limit_iff _).mpr (hr v hv), rfl⟩
  simp [TopicShape.refresh, hf, hp, hlen]

/-- In every other case the refresh leaves the shape as it is. -/
theorem refresh_eq_self (sh : TopicShape) (verts : Option (List Coords))
    (h : sh.foreign = false ∨ verts = none ∨
      ∃ vs, verts = some vs ∧
        (vs.length ≠ sh.current.length ∨
          ∃ v ∈ vs,
            (999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs))) :
    sh.refresh verts = sh := by
  rcases h with h | rfl | ⟨vs, rfl, h | ⟨v, hv, hout⟩⟩
  · exact refresh_of_base sh verts h
  · exact refresh_of_no_transform sh
  · exact refresh_of_refused sh vs (Or.inr h)
  · refine refresh_of_refused sh vs (Or.inl ?_)
    cases hp : placeVerts vs with
    | none => rfl
    | some ps =>
      have := ((placeVerts_eq_some_iff vs ps).mp hp).1 v hv
      rw [(inRange_vertex_limit_eq_false_iff _).mpr hout] at this
      cases this

/-- `acceptShape_unusable_iff` with the coordinate limit written out. -/
theorem acceptShape_unusable_iff_mm (cfg : Config) (st : State) (k : Nat)
    (verts : Option (List Coords)) (foreign : Bool) :
    (∃ sh, acceptShape cfg st k verts foreign = some sh ∧ sh.unusable = true) ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        ∃ v ∈ vs,
              (999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs) := by
  rw [acceptShape_unusable_iff]
  simp only [inRange_vertex_limit_eq_false_iff]

end ROSlean.CollisionMonitor
