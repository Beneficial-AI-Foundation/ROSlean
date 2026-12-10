import PROOF.ROSlean.CollisionMonitor.Trace

/-!
# Collision monitor: what a command leaves in memory, and the first command after switching on

* `handled_command_state`: the whole state after a handled command;
* `lifecycle_steps`: what each of the five stage requests does;
* `first_zero_is_sent`: with no zero on record the answer is sent;
* `run_first_command`: after switching on, and any scans and shape messages,
  the next command gets its answer;
* `no_points_when_limit_zero`: with the scanner enabled, a time limit of 0 and
  no usable positions the zones are tested against no points;
* `state_filter_validBeam`: deleting the faulty readings leaves the state
  after a command the same, apart from the stored scan itself.
-/

namespace ROSlean.CollisionMonitor

open ROSleanCore.CollisionMonitor

/-- **What a handled command leaves in memory.** The stage and the stored
scan stay. The shapes are refreshed if the scan data is usable. The zero
record says whether zero speed was called for; the stop stamp becomes this
command's time if zero is called for and was not on record; the remembered
report is this command's. -/
theorem handled_command_state (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (hp : st.phase = .active) (hf : v.finite = true) :
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1 =
      { st with
        shapes :=
          if (sourcePoints cfg st now scanPts).isSome = true then
            refreshShapes cfg st.shapes zoneVerts
          else st.shapes
        prevZero := (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v
        stopStamp :=
          if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧
              st.prevZero = false then now
          else st.stopStamp
        prevReport := (evaluate cfg st now scanPts zoneVerts claims).report v } := by
  rw [step_cmd _ _ _ _ _ _ _ hp hf]
  have hsh : shapesAfter cfg st now scanPts zoneVerts =
      if (sourcePoints cfg st now scanPts).isSome = true then
        refreshShapes cfg st.shapes zoneVerts
      else st.shapes := by
    unfold shapesAfter
    cases sourcePoints cfg st now scanPts <;> rfl
  have hst : (if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v && !st.prevZero then now
      else st.stopStamp) =
      if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧
          st.prevZero = false then now
      else st.stopStamp := by
    simp
  simp only [hsh, hst]

/-- **The shapes after a command with usable scan data.** There is one per
zone as before. The shape of a zone that is switched on and takes its shape
from messages is refreshed with the positions handed over for that zone (none
if the command hands over no entry for it); every other entry stays. -/
theorem moved_shapes (cfg : Config) (shapes : List (Option TopicShape))
    (zoneVerts : List (Option (List Coords))) :
    (refreshShapes cfg shapes zoneVerts).length = shapes.length ∧
      (∀ (k : Nat) (z : Zone), cfg.zones[k]? = some z →
        (refreshShapes cfg shapes zoneVerts)[k]? =
          shapes[k]?.map (fun o =>
            match z.shape with
            | .topic => if z.enabled = true then o.map (·.refresh (zoneVerts.getD k none)) else o
            | .fixed _ => o)) ∧
      ∀ (k : Nat), cfg.zones[k]? = none →
        (refreshShapes cfg shapes zoneVerts)[k]? = shapes[k]? := by
  refine ⟨refreshShapes_length cfg shapes zoneVerts, ?_, ?_⟩
  · intro k z hz
    rw [refreshShapes_getElem?]
    cases hs : z.shape <;> cases shapes[k]? <;>
      simp [Config.refreshes, hz, hs, ZoneShape.isTopic]
  · intro k hz
    rw [refreshShapes_getElem?]
    cases shapes[k]? <;> simp [Config.refreshes, hz]

/-- **When zero speed is called for.** Exactly when the decision is a stop,
or the command's own three planar speeds are zero, or the decision is a
slowdown or an approach limit whose factor is zero. -/
theorem zero_speed_called_for (a : Action) (v : Twist) :
    a.yieldsZero v = true ↔
      (a = .stopSource ∨ ∃ k, a = .stopZone k) ∨ v.planarZero = true ∨
        ∃ k r, (a = .slowdown k r ∨ a = .approach k r) ∧ F64.isZero r = true := by
  cases a <;> simp [Action.yieldsZero]

/-- **The status of a decision** (`report_eq`, restated for the spec). -/
theorem status_of_decision (a : Action) (v : Twist) :
    a.report v =
      match a with
      | .stopSource => .source
      | .stopZone k => .stop k
      | .slowdown k _ => if v.planarZero = true then .normal else .slowdown k
      | .approach k _ => if v.planarZero = true then .normal else .approach k
      | .pass => .normal :=
  report_eq a v

/-- **The five stage requests.** Each changes the stage if it is allowed in
the current one and changes nothing otherwise; switching off also clears the
zero record and the remembered report, cleaning up also discards the scan and
every shape, and shutting down is allowed in every stage. Nothing is sent. -/
theorem lifecycle_steps (cfg : Config) (st : State) :
    step cfg st .configure =
        (if st.phase = .unconfigured then { st with phase := .inactive } else st, .silent) ∧
      step cfg st .activate =
        (if st.phase = .inactive then { st with phase := .active } else st, .silent) ∧
      step cfg st .deactivate =
        (if st.phase = .active then
            { st with phase := .inactive, prevZero := false, prevReport := .normal }
          else st, .silent) ∧
      step cfg st .cleanup =
        (if st.phase = .inactive then
            { st with phase := .unconfigured, scan := none,
                      shapes := st.shapes.map (fun _ => none) }
          else st, .silent) ∧
      step cfg st .shutdown = ({ st with phase := .finalized }, .silent) :=
  ⟨rfl, rfl, rfl, rfl, rfl⟩

/-- **The first zero is sent.** With no zero on record, a handled command
gets its answer, whatever it is. -/
theorem first_zero_is_sent (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (hp : st.phase = .active) (hf : v.finite = true) (hz : st.prevZero = false) :
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims) :=
  velocity_of_not_prevZero cfg st now v scanPts zoneVerts claims hp hf hz

/-- A scan or a shape message leaves the stage, the zero record and the
remembered report as they are. -/
theorem step_scan_or_shape_keeps (cfg : Config) (st : State) (e : Event) (h : ScanOrShape e) :
    (step cfg st e).1.phase = st.phase ∧ (step cfg st e).1.prevZero = st.prevZero ∧
      (step cfg st e).1.prevReport = st.prevReport := by
  rcases h with ⟨now, s, rfl⟩ | ⟨k, verts, foreign, rfl⟩
  · rw [step_scan]
    split <;> exact ⟨rfl, rfl, rfl⟩
  · rw [step_shape]
    cases acceptShape cfg st k verts foreign <;> exact ⟨rfl, rfl, rfl⟩

/-- The same for a sequence of scans and shape messages. -/
theorem run_scans_shapes_keep (cfg : Config) (mid : List Event) (st : State)
    (h : ∀ e ∈ mid, ScanOrShape e) :
    (run cfg st mid).1.phase = st.phase ∧ (run cfg st mid).1.prevZero = st.prevZero ∧
      (run cfg st mid).1.prevReport = st.prevReport := by
  induction mid generalizing st with
  | nil => exact ⟨rfl, rfl, rfl⟩
  | cons e es ih =>
    rw [run_cons]
    obtain ⟨h1, h2, h3⟩ := step_scan_or_shape_keeps cfg st e (h e (by simp))
    obtain ⟨i1, i2, i3⟩ := ih (step cfg st e).1 (fun e' he' => h e' (by simp [he']))
    exact ⟨i1.trans h1, i2.trans h2, i3.trans h3⟩

/-- **The first command after switching on.** From start-up, take any events
that leave the monitor set up but not switched on, then switch it on, then let
any number of scans and shape messages arrive. The monitor is then switched
on, the next command made of ordinary numbers gets its answer (a stop
included), and its report is sent unless it is `normal`. -/
theorem run_first_command (cfg : Config) (es mid : List Event) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (hin : phaseAfter .unconfigured es = .inactive) (hmid : ∀ e ∈ mid, ScanOrShape e)
    (hf : v.finite = true) :
    (run cfg (State.init cfg) (es ++ .activate :: mid)).1.phase = .active ∧
      (step cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1
          (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
          zoneVerts claims) ∧
      (step cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1
          (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
            zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
          zoneVerts claims).report v) := by
  have hph : (run cfg (State.init cfg) es).1.phase = .inactive := by rw [run_phase]; exact hin
  obtain ⟨hq, hr⟩ := (reachable_inv cfg es).quiet (Or.inr hph)
  have hrun : (run cfg (State.init cfg) (es ++ .activate :: mid)).1 =
      (run cfg { (run cfg (State.init cfg) es).1 with phase := .active } mid).1 := by
    rw [run_append, run_cons, step_activate]
    simp only [hph, ↓reduceIte]
  obtain ⟨k1, k2, k3⟩ :=
    run_scans_shapes_keep cfg mid { (run cfg (State.init cfg) es).1 with phase := .active } hmid
  rw [hrun]
  have hact : (run cfg { (run cfg (State.init cfg) es).1 with phase := .active } mid).1.phase =
      .active := k1
  refine ⟨hact, ?_, ?_⟩
  · exact velocity_of_not_prevZero _ _ _ _ _ _ _ hact hf (k2.trans hq)
  · rw [report_cmd _ _ _ _ _ _ _ hact hf, k3]
    simp only [hr]

/-- **No points when the time limit is 0.** With the scanner enabled, a time
limit of 0 and no usable positions (no scan stored, no positions handed over,
or positions that do not fit the scan), the zones are tested against no
points at all. -/
theorem no_points_when_limit_zero (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
    (he : cfg.sourceEnabled = true) (h0 : cfg.sourceTimeout = 0) (hn : NoScanPoints st scanPts) :
    sourcePoints cfg st now scanPts = some [] ∧
      evaluate cfg st now scanPts zoneVerts claims =
        zonesAction (liveConfig cfg st zoneVerts claims) [] := by
  have hsp : sourcePoints cfg st now scanPts = some [] := by
    unfold sourcePoints
    simp only [he, h0]
    cases hs : st.scan with
    | none => simp
    | some s =>
      cases hc : scanPts with
      | none => simp
      | some c => simp [hn s c hs hc]
  exact ⟨hsp, evaluate_of_sourcePoints zoneVerts claims hsp⟩

/-- **Faulty readings leave no trace.** Deleting the faulty readings from the
stored scan, together with their positions, gives the same state after a
command, apart from the stored scan itself. -/
theorem state_filter_validBeam (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) (s : Scan) (c : List Coords) (h : s.fits c = true) :
    { (step cfg
        { st with scan := some { s with
            beams := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.fst } }
        (.cmd now v
          (some (((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.snd))
          zoneVerts claims)).1 with scan := some s } =
      (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).1 := by
  generalize hL : (s.beams.zip c).filter (fun bc => s.validBeam bc.1) = L
  have hzip : (L.map Prod.fst).zip (L.map Prod.snd) = L := by
    clear hL
    induction L with
    | nil => rfl
    | cons a L ih => simp [ih]
  have hfilt : L.filter (fun bc => s.validBeam bc.1) = L := by
    rw [← hL, List.filter_filter]
    simp
  have hpts : Scan.points { s with beams := L.map Prod.fst } (L.map Prod.snd) = s.points c := by
    change (((L.map Prod.fst).zip (L.map Prod.snd)).filter (fun bc => s.validBeam bc.1)).map _ = _
    rw [hzip, hfilt, points_eq, hL]
  have hfit : Scan.fits { s with beams := L.map Prod.fst } (L.map Prod.snd) = true := by
    simp [Scan.fits]
  have hsp : sourcePoints cfg { st with scan := some { s with beams := L.map Prod.fst } } now
      (some (L.map Prod.snd)) = sourcePoints cfg { st with scan := some s } now (some c) := by
    simp only [sourcePoints, hfit, hpts, h]
  have hev : evaluate cfg { st with scan := some { s with beams := L.map Prod.fst } } now
      (some (L.map Prod.snd)) zoneVerts claims =
      evaluate cfg { st with scan := some s } now (some c) zoneVerts claims := by
    simp only [evaluate, sourcePoints, liveConfig, hfit, hpts, h]
  by_cases hp : st.phase = .active
  · cases hf : v.finite
    · rw [step_cmd_of_not_finite _ _ _ _ _ _ _ hf, step_cmd_of_not_finite _ _ _ _ _ _ _ hf]
    · rw [step_cmd _ _ _ _ _ _ _ (by exact hp) hf, step_cmd _ _ _ _ _ _ _ (by exact hp) hf]
      simp only [shapesAfter, hsp, hev]
  · rw [step_cmd_of_not_active _ _ _ _ _ _ _ (by exact hp),
      step_cmd_of_not_active _ _ _ _ _ _ _ (by exact hp)]

/-- **The decision the zones and the scan call for**: the stop for unusable
scan data if the scan gives no list of points, and otherwise the zones'
decision for those points. -/
theorem decision_called_for (cfg : Config) (st : State) (now : Nat)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) :
    evaluate cfg st now scanPts zoneVerts claims =
      match sourcePoints cfg st now scanPts with
      | none => .stopSource
      | some pts => zonesAction (liveConfig cfg st zoneVerts claims) pts := rfl

/-- **A command is acknowledged exactly when it is handled**: the output is
other than `silent` iff the monitor is active and the command is finite. -/
theorem command_acknowledged (cfg : Config) (st : State) (now : Nat) (v : Twist)
    (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
    (claims : List Nat) :
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 ≠ .silent ↔
      st.phase = .active ∧ v.finite = true := by
  constructor
  · intro h
    obtain ⟨_, _, _, _, _, he, hp, hf⟩ := (processed_iff cfg st _).mp h
    cases he
    exact ⟨hp, hf⟩
  · rintro ⟨hp, hf⟩
    rw [step_cmd _ _ _ _ _ _ _ hp hf]
    intro h
    cases h

/-- **Whatever is sent is for a handled command**: an output other than
`silent` in a run belongs to a finite command that arrived while the monitor
was active (`run_processed`, restated). -/
theorem sent_only_when_switched_on (cfg : Config) (st : State) (es : List Event) (n : Nat)
    (o : Output) (h : (run cfg st es).2[n]? = some o) (ho : o ≠ .silent) :
    ∃ now v scanPts zoneVerts claims, es[n]? = some (.cmd now v scanPts zoneVerts claims) ∧
      (run cfg st (es.take n)).1.phase = .active ∧ v.finite = true :=
  run_processed cfg st es n o h ho

/-- **The stage after a run** is worked out from the stage before it and the
events in it (`run_phase`, restated). -/
theorem stage_after_run (cfg : Config) (st : State) (es : List Event) :
    (run cfg st es).1.phase = phaseAfter st.phase es ∧
      phaseAfter st.phase [] = st.phase ∧
      ∀ e es', phaseAfter st.phase (e :: es') = phaseAfter (step cfg st e).1.phase es' := by
  refine ⟨run_phase cfg st es, rfl, ?_⟩
  intro e es'
  rw [phaseAfter_cons, step_phase]

end ROSlean.CollisionMonitor
