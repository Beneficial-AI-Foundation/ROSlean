import PROOF.ROSlean.CollisionMonitor.Rounding
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.FFI

/-!
# Collision monitor: zones whose shape arrives while running

* `shape_message_step`, `shape_message_accepted_iff`: what a shape message
  does, and exactly when it is accepted and what is stored;
* `shapeless_zone_output`, `run_shapeless_zone`: a zone that has received no
  shape is named in no answer and no report; ignored messages do not count;
* `run_stop_after_unusable'`: the mark of an unusable message stays until a
  message for the zone is accepted or a cleanup takes effect;
* `cmOnShape_of_accepted`, `cmOnShape_of_refused`: the exported shape call,
  as whole-monitor equations.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- **What a shape message does**: an accepted one replaces the shape of its
zone, any other changes nothing; nothing is sent. -/
theorem shape_message_step (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords))
    (foreign : Bool) :
    step cfg st (.shape k verts foreign) =
      match acceptShape cfg st k verts foreign with
      | some sh => ({ st with shapes := st.shapes.set k (some sh) }, .silent)
      | none => (st, .silent) := rfl

/-- **Exactly when a shape message is accepted, and what is stored.** The
monitor is set up or switched on, the zone takes its shape from messages, the
message could be placed in the robot's frame and has at least three corners.
Stored is the message's frame flag with the corners rounded to millimetres,
or, if a rounded corner is more than 999997 mm from the robot along an axis,
the mark of an unusable message. -/
theorem shape_message_accepted_iff (cfg : Config) (st : State) (k : Nat)
    (verts : Option (List Coords)) (foreign : Bool) (sh : TopicShape) :
    acceptShape cfg st k verts foreign = some sh ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        (((∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997) ∧
            sh = ⟨foreign, vs.map vertexPointMm, false⟩) ∨
          ((∃ v ∈ vs, 999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs) ∧
            sh = ⟨false, [], true⟩)) := by
  rw [acceptShape_eq_some_iff]
  have hin : ∀ v : Coords, (vertexPointMm v).inRange (coordLimit - 3) = true ↔
      (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997 := by
    intro v
    have h3 : coordLimit - 3 = 999997 := rfl
    rw [h3]
    simp [Point.inRange]
  have hall : ∀ vs : List Coords, (∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true) ↔
      ∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997 :=
    fun vs => forall₂_congr (fun v _ => hin v)
  have hex : ∀ vs : List Coords,
      (¬ ∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997) ↔
      ∃ v ∈ vs, 999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs := by
    intro vs
    constructor
    · intro h
      by_contra hc
      apply h
      intro v hv
      by_contra hv'
      exact hc ⟨v, hv, by omega⟩
    · rintro ⟨v, hv, hlt⟩ h
      have := h v hv
      omega
  simp only [hall, hex, TopicShape.unusableMark]

/-- A zone that takes its shape from messages and has none is named in no
answer and in no status report. -/
theorem shapeless_zone_output (cfg : Config) (st : State) (e : Event) (k : Nat) (z0 : Zone)
    (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hn : st.shapes.getD k none = none) :
    (step cfg st e).2.velocity ≠ some (.stopZone k) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.approach k r)) ∧
      (step cfg st e).2.report ≠ some (.stop k) ∧
      (step cfg st e).2.report ≠ some (.slowdown k) ∧
      (step cfg st e).2.report ≠ some (.approach k) := by
  obtain ⟨h1, h2, h3, h4⟩ := output_of_no_shape cfg st e k z0 h0 ht hn
  refine ⟨h1, h2, ?_, h3, h4, ?_⟩
  · intro r h
    by_cases hproc : (step cfg st e).2 = .silent
    · rw [hproc] at h
      simp [Output.velocity] at h
    · obtain ⟨now, v, scanPts, zoneVerts, claims, rfl, -, -⟩ := (processed_iff cfg st e).mp hproc
      exact evaluate_approach_of_no_shape cfg st now scanPts zoneVerts claims k z0 h0 ht hn r
        ((velocity_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1
  · intro h
    by_cases hproc : (step cfg st e).2 = .silent
    · rw [hproc] at h
      simp [Output.report] at h
    · obtain ⟨now, v, scanPts, zoneVerts, claims, rfl, -, -⟩ := (processed_iff cfg st e).mp hproc
      have hr := ((report_eq_some_iff _ _ _ _ _ _ _ _).mp h).2.2.1
      rw [report_eq] at hr
      cases hev : evaluate cfg st now scanPts zoneVerts claims with
      | pass => rw [hev] at hr; cases hr
      | stopSource => rw [hev] at hr; cases hr
      | stopZone j => rw [hev] at hr; cases hr
      | slowdown j r =>
        rw [hev] at hr
        dsimp only at hr
        split at hr <;> cases hr
      | approach j r =>
        rw [hev] at hr
        dsimp only at hr
        split at hr
        · cases hr
        · have hjk : j = k := by injection hr
          rw [hjk] at hev
          exact evaluate_approach_of_no_shape cfg st now scanPts zoneVerts claims k z0 h0 ht hn r
            hev

/-- The decision the zones and the scan call for never names an approach
zone that has no shape (`evaluate_approach_of_no_shape`, restated so that one
further spec wraps it). -/
theorem approach_decision_without_shape (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (k : Nat) (z0 : Zone) (h0 : cfg.zones[k]? = some z0)
    (ht : z0.shape = .topic) (hn : st.shapes.getD k none = none) (r : Nat) :
    evaluate cfg st now scanPts zoneVerts claims ≠ .approach k r :=
  evaluate_approach_of_no_shape cfg st now scanPts zoneVerts claims k z0 h0 ht hn r

/-- **A zone without a shape is named nowhere**, for any event in any
situation (`shapeless_zone_output`, restated so that one further spec wraps
it). -/
theorem named_nowhere_without_shape (cfg : Config) (st : State) (e : Event) (k : Nat)
    (z0 : Zone) (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hn : st.shapes.getD k none = none) :
    (step cfg st e).2.velocity ≠ some (.stopZone k) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, (step cfg st e).2.velocity ≠ some (.approach k r)) ∧
      (step cfg st e).2.report ≠ some (.stop k) ∧
      (step cfg st e).2.report ≠ some (.slowdown k) ∧
      (step cfg st e).2.report ≠ some (.approach k) :=
  shapeless_zone_output cfg st e k z0 h0 ht hn

/-- **One slot per zone.** In every run from start-up the list of stored
shapes has one entry per configured zone. -/
theorem run_shapes_length (cfg : Config) (es : List Event) :
    (run cfg (State.init cfg) es).1.shapes.length = cfg.zones.length :=
  (reachable_inv cfg es).len

/-- A message for zone `k` that is not accepted, like any event that is not a
message for zone `k`, leaves a zone without shape without shape. -/
theorem step_no_shape' (cfg : Config) (st : State) (e : Event) (k : Nat)
    (hn : st.shapes.getD k none = none)
    (he : ∀ verts foreign, e = .shape k verts foreign → acceptShape cfg st k verts foreign = none) :
    (step cfg st e).1.shapes.getD k none = none := by
  by_cases hs : ∃ verts foreign, e = .shape k verts foreign
  · obtain ⟨verts, foreign, rfl⟩ := hs
    rw [step_shape_of_refused _ _ _ _ _ (he verts foreign rfl)]
    exact hn
  · exact step_no_shape cfg st e k hn (fun verts foreign h => hs ⟨verts, foreign, h⟩)

/-- The same over a sequence of events in which no message for zone `k` is
accepted. -/
theorem run_no_shape' (cfg : Config) (st : State) (es : List Event) (k : Nat)
    (hn : st.shapes.getD k none = none)
    (he : ∀ (j : Nat) verts foreign, es[j]? = some (.shape k verts foreign) →
      acceptShape cfg (run cfg st (es.take j)).1 k verts foreign = none) :
    (run cfg st es).1.shapes.getD k none = none := by
  induction es generalizing st with
  | nil => exact hn
  | cons e es ih =>
    rw [run_cons]
    apply ih
    · apply step_no_shape' cfg st e k hn
      intro verts foreign heq
      exact he 0 verts foreign (by simp [heq])
    · intro j verts foreign hj
      have := he (j + 1) verts foreign (by simpa using hj)
      rwa [List.take_succ_cons, run_cons] at this

/-- **A zone that has received no shape never acts**, over a run. From
start-up, take events after which the monitor is not set up (`pre`), then
any events among which no shape message for zone `k` is accepted (`mid`).
Zone `k` is then named in no answer and in no report for the next event. -/
theorem run_shapeless_zone (cfg : Config) (pre mid : List Event) (e : Event) (k : Nat)
    (z0 : Zone) (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
    (hpre : phaseAfter .unconfigured pre = .unconfigured)
    (hmid : ∀ (j : Nat) verts foreign, mid[j]? = some (.shape k verts foreign) →
      acceptShape cfg (run cfg (State.init cfg) (pre ++ mid.take j)).1 k verts foreign = none) :
    let o := (step cfg (run cfg (State.init cfg) (pre ++ mid)).1 e).2
    o.velocity ≠ some (.stopZone k) ∧ (∀ r, o.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, o.velocity ≠ some (.approach k r)) ∧
      o.report ≠ some (.stop k) ∧ o.report ≠ some (.slowdown k) ∧
      o.report ≠ some (.approach k) := by
  intro o
  apply shapeless_zone_output cfg _ e k z0 h0 ht
  rw [run_append]
  apply run_no_shape'
  · exact no_shape_of_unconfigured cfg _ k (reachable_inv cfg pre) (by rw [run_phase]; exact hpre)
  · intro j verts foreign hj
    have := hmid j verts foreign hj
    rwa [run_append] at this

/-- Under the hypotheses of `run_shapeless_zone`, no shape is stored for
zone `k` after the run. -/
theorem run_shapeless_state (cfg : Config) (pre mid : List Event) (k : Nat)
    (hpre : phaseAfter .unconfigured pre = .unconfigured)
    (hmid : ∀ (j : Nat) verts foreign, mid[j]? = some (.shape k verts foreign) →
      acceptShape cfg (run cfg (State.init cfg) (pre ++ mid.take j)).1 k verts foreign = none) :
    (run cfg (State.init cfg) (pre ++ mid)).1.shapes.getD k none = none := by
  rw [run_append]
  apply run_no_shape'
  · exact no_shape_of_unconfigured cfg _ k (reachable_inv cfg pre) (by rw [run_phase]; exact hpre)
  · intro j verts foreign hj
    have := hmid j verts foreign hj
    rwa [run_append] at this

/-- The mark of an unusable message for zone `k` stays through an event that
is neither an accepted message for zone `k` nor a cleanup that takes effect. -/
theorem step_keeps_unusable' (cfg : Config) (st : State) (e : Event) (k : Nat)
    (hs : ∀ verts foreign, e = .shape k verts foreign → acceptShape cfg st k verts foreign = none)
    (hc : e = .cleanup → st.phase ≠ .inactive) :
    shapeUnusable (step cfg st e).1.shapes k = shapeUnusable st.shapes k := by
  by_cases h1 : ∃ verts foreign, e = .shape k verts foreign
  · obtain ⟨verts, foreign, rfl⟩ := h1
    rw [step_shape_of_refused _ _ _ _ _ (hs verts foreign rfl)]
  · by_cases h2 : e = .cleanup
    · subst h2
      rw [step_cleanup]
      simp only [hc rfl, ↓reduceIte]
    · exact step_keeps_unusable cfg st e k (fun verts foreign h => h1 ⟨verts, foreign, h⟩) h2

/-- The same over a sequence of events. -/
theorem run_keeps_unusable' (cfg : Config) (st : State) (es : List Event) (k : Nat)
    (he : ∀ (j : Nat) (e' : Event), es[j]? = some e' →
      (∀ verts foreign, e' = .shape k verts foreign →
        acceptShape cfg (run cfg st (es.take j)).1 k verts foreign = none) ∧
      (e' = .cleanup → (run cfg st (es.take j)).1.phase ≠ .inactive)) :
    shapeUnusable (run cfg st es).1.shapes k = shapeUnusable st.shapes k := by
  induction es generalizing st with
  | nil => rfl
  | cons e es ih =>
    rw [run_cons]
    have h0 := he 0 e (by simp)
    rw [ih (step cfg st e).1 ?_]
    · exact step_keeps_unusable' cfg st e k h0.1 h0.2
    · intro j e' hj
      have := he (j + 1) e' (by simpa using hj)
      rwa [List.take_succ_cons, run_cons] at this

/-- **After an unusable message, over a run.** Zone `k` is a switched-on stop
zone that takes its shape from messages. After any events since start-up
(`pre`), a message for zone `k` installs the mark of an unusable message.
Then follow any events (`mid`) among which no message for zone `k` is
accepted and no cleanup takes effect. Whatever speed decision the monitor
sends for the next event is a stop. -/
theorem run_stop_after_unusable' (cfg : Config) (pre mid : List Event) (e : Event) (k : Nat)
    (z0 : Zone) (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic) (ha : z0.action = .stop)
    (hen : z0.enabled = true) (verts : Option (List Coords)) (foreign : Bool) (sh : TopicShape)
    (hacc : acceptShape cfg (run cfg (State.init cfg) pre).1 k verts foreign = some sh)
    (hu : sh.unusable = true)
    (hmid : ∀ (j : Nat) (e' : Event), mid[j]? = some e' →
      (∀ verts' foreign', e' = .shape k verts' foreign' →
        acceptShape cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1
          k verts' foreign' = none) ∧
      (e' = .cleanup →
        (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1.phase ≠
          .inactive))
    (a : Action)
    (h : (step cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid)).1 e).2.velocity
      = some a) : a = .stopSource ∨ ∃ k', a = .stopZone k' := by
  have hstop : a.isStop = true → (a = .stopSource ∨ ∃ k', a = .stopZone k') := by
    intro hs
    cases a with
    | stopSource => exact Or.inl rfl
    | stopZone k' => exact Or.inr ⟨k', rfl⟩
    | pass => simp [Action.isStop] at hs
    | slowdown _ _ => simp [Action.isStop] at hs
    | approach _ _ => simp [Action.isStop] at hs
  apply hstop
  apply output_of_unusable cfg _ e k z0 h0 ht ha hen _ a h
  rw [run_append, run_cons, run_keeps_unusable']
  · have hk : k < (run cfg (State.init cfg) pre).1.shapes.length := by
      rw [(reachable_inv cfg pre).len]
      exact (List.getElem?_eq_some_iff.mp h0).1
    rw [step_shape_unusable _ _ _ _ _ sh hacc hk]
    exact hu
  · intro j e' hj
    have := hmid j e' hj
    rwa [run_append, run_cons] at this

end ROSlean.CollisionMonitor

namespace ROSlean.CollisionMonitor.FFI

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor

/-- **The shape request reports truthfully.** 'Accepted' is reported exactly
when the settings were accepted and the message is accepted. -/
theorem shape_request_accepted_iff (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8)
    (verts : ByteArray) :
    cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true ↔
      m.ok = true ∧ ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts)
        (foreign != 0) = some sh :=
  cmShapeAccepted_iff m zone foreign hasVerts verts

/-- **An accepted shape request** replaces that zone's shape, sends nothing,
records 'accepted', and changes nothing else of the monitor. -/
theorem cmOnShape_of_accepted (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8)
    (verts : ByteArray) (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true) :
    ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
      cmOnShape m zone foreign hasVerts verts =
        { m with st := { m.st with shapes := m.st.shapes.set zone.toNat (some sh) },
                 out := .silent, accepted := true } := by
  obtain ⟨hok, sh, hsh⟩ := (cmShapeAccepted_iff m zone foreign hasVerts verts).mp h
  refine ⟨sh, hsh, ?_⟩
  unfold cmOnShape Monitor.apply
  simp only [hok, ↓reduceIte, shapeEvent, step_shape_of_accepted _ _ _ _ _ sh hsh, hsh,
    Option.isSome_some, Bool.and_self]

/-- **A shape request that is not accepted** sends nothing, records 'not
accepted', and changes nothing else of the monitor. -/
theorem cmOnShape_of_refused (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8)
    (verts : ByteArray) (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = false) :
    cmOnShape m zone foreign hasVerts verts = { m with out := .silent, accepted := false } := by
  cases hok : m.ok with
  | false =>
    unfold cmOnShape Monitor.apply
    simp [hok, shapeEvent]
  | true =>
    have hn : acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) =
        none := by
      by_contra hc
      obtain ⟨sh, hsh⟩ := Option.ne_none_iff_exists'.mp hc
      have := (cmShapeAccepted_iff m zone foreign hasVerts verts).mpr ⟨hok, sh, hsh⟩
      rw [h] at this
      cases this
    unfold cmOnShape Monitor.apply
    simp only [hok, ↓reduceIte, shapeEvent, step_shape_of_refused _ _ _ _ _ hn, hn,
      Option.isSome_none, Bool.and_false]

/-- **What the two shape queries read**: the 'accepted' note of the monitor,
and whether the stored entry of the zone carries the mark. -/
theorem shape_queries_read (m : Monitor) (zone : UInt32) :
    cmShapeAccepted m = m.accepted ∧
      (cmShapeUnusable m zone = true ↔
        ∃ sh, m.st.shapes.getD zone.toNat none = some sh ∧ sh.unusable = true) := by
  refine ⟨rfl, ?_⟩
  rw [cmShapeUnusable_eq]
  unfold shapeUnusable
  cases h : m.st.shapes.getD zone.toNat none with
  | none => simp
  | some t => simp

/-- **The monitor after any requests**, for accepted settings: the settings
are the recorded ones, what it remembers is the described state, and there is
one shape slot per zone. -/
theorem monitor_after_requests (b : Builder) (rs : List Request) (hok : cmOk (cmNew b) = true) :
    (rs.foldl Request.exec (cmNew b)).cfg = b.cfg ∧
      (rs.foldl Request.exec (cmNew b)).st = describedState b.cfg rs ∧
      (describedState b.cfg rs).shapes.length = b.cfg.zones.length := by
  obtain ⟨h1, -, h3⟩ := foldl_request_run (cmNew b) rs hok
  exact ⟨h1, h3, (Margin.inv_foldl_mixedStep b.cfg _ _ (inv_init b.cfg)).len⟩

end ROSlean.CollisionMonitor.FFI
