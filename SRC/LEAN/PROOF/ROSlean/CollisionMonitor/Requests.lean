import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.NoClock
import PROOF.ROSlean.CollisionMonitor.Fast

/-!
# Collision monitor: every request the node makes

`FFI.lean` ties the four calls that deliver an event of the model to `step`
(`Call`), `NoClock.lean` the command without a clock reading to
`stepNoClock`. Here the two are put together: any sequence of the five
exported calls that change a monitor (`Request`), in any order, against the
description run on what each call tells it (`describedState`).

Also here: the facts about the exported command calls that the specs state on
them directly (the plan query, a refused monitor, the output kinds of the
clockless call), and the round trips of the byte decoders.
-/

namespace ROSlean.CollisionMonitor.FFI

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI

/-! ## Any sequence of requests -/

/-- Events of the model, run as mixed events, are `run`. -/
theorem foldl_mixedStep_ev (cfg : Config) (st : State) (es : List Event) :
    (es.map MixedEvent.ev).foldl (mixedStep cfg) st = (run cfg st es).1 := by
  induction es generalizing st with
  | nil => rfl
  | cons e es ih => rw [List.map_cons, List.foldl_cons, run_cons, ih]; rfl

/-- No request changes the configuration or whether the monitor is ok. -/
theorem request_cfg (m : Monitor) (r : Request) :
    (r.exec m).cfg = m.cfg ∧ (r.exec m).ok = m.ok := by
  cases r with
  | call c =>
    simp only [Request.exec, execFast_eq_exec]
    exact exec_cfg m c
  | cmdNoClock lx ly lz ax ay az =>
    exact ⟨(cmOnCmdNoClock_keeps m lx ly lz ax ay az).1,
      (cmOnCmdNoClock_keeps m lx ly lz ax ay az).2.1⟩

theorem foldl_request_cfg (m : Monitor) (rs : List Request) :
    (rs.foldl Request.exec m).cfg = m.cfg ∧ (rs.foldl Request.exec m).ok = m.ok := by
  induction rs generalizing m with
  | nil => exact ⟨rfl, rfl⟩
  | cons r rs ih =>
    rw [List.foldl_cons, (ih _).1, (ih _).2, (request_cfg m r).1, (request_cfg m r).2]
    exact ⟨rfl, rfl⟩

/-- Every request takes an ok monitor to the state the description reaches
on what the request tells it. -/
theorem request_st (m : Monitor) (r : Request) (h : m.ok = true) :
    (r.exec m).st = r.told.foldl (mixedStep m.cfg) m.st := by
  cases r with
  | call c =>
    simp only [Request.exec, Request.told, execFast_eq_exec]
    rw [exec_st m c h, foldl_mixedStep_ev]
  | cmdNoClock lx ly lz ax ay az =>
    simp only [Request.exec, Request.told, List.foldl_cons, List.foldl_nil, mixedStep]
    rw [cmOnCmdNoClock_eq]
    exact (applyNoClock_of_ok m _ h).1

/-- **Any sequence of requests is the description run on what they tell
it.** After any sequence of lifecycle, scan, shape and command calls and
commands without a clock reading, an ok monitor has the same configuration
and the state the description reaches. -/
theorem foldl_request_run (m : Monitor) (rs : List Request) (h : m.ok = true) :
    (rs.foldl Request.exec m).cfg = m.cfg ∧ (rs.foldl Request.exec m).ok = true ∧
    (rs.foldl Request.exec m).st = (rs.flatMap Request.told).foldl (mixedStep m.cfg) m.st := by
  induction rs generalizing m with
  | nil => exact ⟨rfl, h, rfl⟩
  | cons r rs ih =>
    obtain ⟨h1, h2, h3⟩ := ih (r.exec m) (by rw [(request_cfg m r).2]; exact h)
    rw [List.foldl_cons, h1, h3, (request_cfg m r).1, request_st m r h]
    refine ⟨rfl, h2, ?_⟩
    rw [List.flatMap_cons, List.foldl_append]

/-- The command call the node makes returns what the plain one returns. -/
theorem cmOnCmdFast_is_cmOnCmd (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray) :
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims :=
  cmOnCmdFast_eq m now lx ly lz ax ay az hasPoints points zoneVerts claims

/-- The numbers read back after a command without a clock reading determine
the output of `stepNoClock`. -/
theorem readBack_noClock (m : Monitor) (v : Twist) (hok : m.ok = true) :
    outputOfCodes (cmOutKind (m.applyNoClock v)) (cmOutReport (m.applyNoClock v))
      (cmOutZone (m.applyNoClock v)).toNat (cmOutRatio (m.applyNoClock v)).toNat
      (cmOutReportZone (m.applyNoClock v)).toNat = (stepNoClock m.st v).2 := by
  simp only [cmOutKind, cmOutZone, cmOutRatio, cmOutReport, cmOutReportZone,
    (applyNoClock_of_ok m v hok).2]
  have hz : zoneOf (stepNoClock m.st v).2 = 0 := by
    unfold stepNoClock zoneOf; split_ifs <;> rfl
  have hr : ratioOf (stepNoClock m.st v).2 = 0 := by
    unfold stepNoClock ratioOf; split_ifs <;> rfl
  have hrz : reportZoneOf (stepNoClock m.st v).2 = 0 := by
    unfold stepNoClock reportZoneOf; split_ifs <;> rfl
  rw [hz, hr, hrz]
  have := outputOfCodes_codes (stepNoClock m.st v).2
  rw [hz, hr, hrz] at this
  exact this

/-- **End to end, a command with a clock reading.** After any requests, the
five numbers read after the exported command call determine the output of
`step` for its event in the state the description is in. -/
theorem cm_readBack_after_requests (b : Builder) (rs : List Request)
    (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8) (points zoneVerts claims : ByteArray)
    (hok : cmOk (cmNew b) = true) (hz : b.zones.length ≤ 2 ^ 32) :
    let m := cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
      zoneVerts claims
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (step b.cfg (describedState b.cfg rs)
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2 := by
  intro m
  obtain ⟨h1, h2, h3⟩ := foldl_request_run (cmNew b) rs hok
  have h := readBack_eq (rs.foldl Request.exec (cmNew b))
    (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims) h2
    (by rw [h1]; simpa [cmNew, Builder.cfg] using hz)
  have hm : m = (rs.foldl Request.exec (cmNew b)).apply
      (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims) := by
    change cmOnCmdFast _ _ _ _ _ _ _ _ _ _ _ _ = _
    rw [cmOnCmdFast_eq]; rfl
  rw [hm, h, h1, h3]
  rfl

/-- **End to end, a command without a clock reading.** After any requests,
the five numbers read after the exported clockless call determine the output
of `stepNoClock` in the state the description is in. -/
theorem cm_readBack_noClock_after_requests (b : Builder) (rs : List Request)
    (lx ly lz ax ay az : UInt64) (hok : cmOk (cmNew b) = true) :
    let m := cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (stepNoClock (describedState b.cfg rs)
        ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩).2 := by
  intro m
  obtain ⟨h1, h2, h3⟩ := foldl_request_run (cmNew b) rs hok
  have h := readBack_noClock (rs.foldl Request.exec (cmNew b))
    ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ h2
  have hm : m = (rs.foldl Request.exec (cmNew b)).applyNoClock
      ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ := rfl
  rw [hm, h, h3]
  rfl

/-- **End to end: the stage.** After any requests the phase of an ok monitor
is the phase of the description. -/
theorem cm_phase_after_requests (b : Builder) (rs : List Request) (hok : cmOk (cmNew b) = true) :
    cmPhase (rs.foldl Request.exec (cmNew b)) = phaseCode (describedState b.cfg rs).phase := by
  obtain ⟨-, -, h3⟩ := foldl_request_run (cmNew b) rs hok
  unfold cmPhase
  rw [h3]
  rfl

/-! ## The stage of any monitor, accepted or not -/

/-- The phase of any monitor, ok or not, follows the lifecycle events. -/
theorem apply_phase (m : Monitor) (e : Event) : (m.apply e).st.phase = nextPhase m.st.phase e := by
  cases hok : m.ok
  · unfold Monitor.apply
    rw [if_neg (by simp [hok])]
    cases e <;> first | rfl | exact step_phase _ _ _
  · rw [(apply_of_ok m e hok).1, step_phase]

/-- A request changes the phase of any monitor as the description says,
whatever configuration and state the description has, if the phases agree
before. -/
theorem request_phase (m : Monitor) (r : Request) (cfg : Config) (st : State)
    (h : m.st.phase = st.phase) :
    (r.exec m).st.phase = (r.told.foldl (mixedStep cfg) st).phase := by
  cases r with
  | call c =>
    simp only [Request.exec, Request.told, execFast_eq_exec]
    rw [foldl_mixedStep_ev]
    cases c with
    | lifecycle t =>
      simp only [Call.exec, cmOnLifecycle, Call.events]
      cases lifecycleEvent t with
      | none => exact h
      | some e =>
        simp only [Option.toList_some, run_cons, run_nil]
        rw [apply_phase, step_phase, h]
    | scan now stamp rmin rmax a =>
      simp only [Call.exec, cmOnScan, Call.events, run_cons, run_nil]
      rw [apply_phase, step_phase, h]
    | shape zone foreign hasVerts verts =>
      simp only [Call.exec, cmOnShape, Call.events, run_cons, run_nil]
      rw [apply_phase, step_phase, h]
    | cmd now lx ly lz ax ay az hasPoints points zoneVerts claims =>
      simp only [Call.exec, cmOnCmd, Call.events, run_cons, run_nil]
      rw [apply_phase, step_phase, h]
  | cmdNoClock lx ly lz ax ay az =>
    simp only [Request.exec, Request.told, List.foldl_cons, List.foldl_nil, mixedStep]
    rw [(noClock_keeps st _).1, cmOnCmdNoClock_eq]
    unfold Monitor.applyNoClock
    split
    · exact (noClock_keeps m.st _).1.trans h
    · exact h

theorem foldl_request_phase (m : Monitor) (rs : List Request) (cfg : Config) (st : State)
    (h : m.st.phase = st.phase) :
    (rs.foldl Request.exec m).st.phase =
      ((rs.flatMap Request.told).foldl (mixedStep cfg) st).phase := by
  induction rs generalizing m st with
  | nil => exact h
  | cons r rs ih =>
    rw [List.foldl_cons, List.flatMap_cons, List.foldl_append]
    exact ih _ _ (request_phase m r cfg st h)

/-! ## A monitor whose settings were refused -/

/-- **Refused settings, the command call the node makes.** After any
requests, the answer to a command is kind 4 (stop) if the description is in
the active phase and kind 0 (nothing) otherwise. -/
theorem cm_not_ok_after_requests (b : Builder) (rs : List Request)
    (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8) (points zoneVerts claims : ByteArray)
    (hok : cmOk (cmNew b) = false) :
    cmOutKind (cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints
        points zoneVerts claims) =
      (if (describedState b.cfg rs).phase = .active then 4 else 0) ∧
    cmOutReport (cmOnCmdFast (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az hasPoints
        points zoneVerts claims) = 0 := by
  have hok' : (rs.foldl Request.exec (cmNew b)).ok = false := by
    rw [(foldl_request_cfg (cmNew b) rs).2]; exact hok
  have hp : (rs.foldl Request.exec (cmNew b)).st.phase = (describedState b.cfg rs).phase :=
    foldl_request_phase (cmNew b) rs b.cfg (State.init b.cfg) rfl
  rw [cmOnCmdFast_eq, ← hp]
  unfold cmOutKind cmOutReport cmOnCmd cmdEvent Monitor.apply
  simp only [hok', Bool.false_eq_true, ite_false]
  constructor <;> split <;> rfl

/-- **Refused settings, the command without a clock reading.** The same
answer. -/
theorem cm_not_ok_noClock_after_requests (b : Builder) (rs : List Request)
    (lx ly lz ax ay az : UInt64) (hok : cmOk (cmNew b) = false) :
    cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) =
      (if (describedState b.cfg rs).phase = .active then 4 else 0) ∧
    cmOutReport (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 0 := by
  have hok' : (rs.foldl Request.exec (cmNew b)).ok = false := by
    rw [(foldl_request_cfg (cmNew b) rs).2]; exact hok
  have hp : (rs.foldl Request.exec (cmNew b)).st.phase = (describedState b.cfg rs).phase :=
    foldl_request_phase (cmNew b) rs b.cfg (State.init b.cfg) rfl
  rw [cmOnCmdNoClock_eq, ← hp]
  unfold cmOutKind cmOutReport Monitor.applyNoClock
  simp only [hok', Bool.false_eq_true, ite_false]
  constructor <;> split <;> rfl

/-! ## The command without a clock reading, with accepted settings -/

/-- **Exactly when a stop is reported.** With accepted settings, after any
requests, the clockless call reports kind 4 exactly when the description is
in the active phase and the command is finite, and kind 0 exactly
otherwise. -/
theorem cm_noClock_kind_after_requests (b : Builder) (rs : List Request)
    (lx ly lz ax ay az : UInt64) (hok : cmOk (cmNew b) = true) :
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 4 ↔
      (describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true) ∧
    (cmOutKind (cmOnCmdNoClock (rs.foldl Request.exec (cmNew b)) lx ly lz ax ay az) = 0 ↔
      ¬ ((describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true)) := by
  obtain ⟨-, h2, h3⟩ := foldl_request_run (cmNew b) rs hok
  have hst : (rs.foldl Request.exec (cmNew b)).st = describedState b.cfg rs := h3
  rw [cmOnCmdNoClock_eq]
  simp only [cmOutKind, (applyNoClock_of_ok _ _ h2).2, hst, stepNoClock]
  by_cases hp : (describedState b.cfg rs).phase = .active
  · cases hf : Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ <;>
      simp [hp, kindOf]
  · simp [hp, kindOf]

/-- What a handled command without a clock reading changes. -/
theorem noClock_handled (st : State) (v : Twist) (hp : st.phase = .active)
    (hf : v.finite = true) :
    (stepNoClock st v).1 = { st with prevZero := false, prevReport := .source } :=
  noClock_state st v hp hf

/-- A command without a clock reading that is not handled changes nothing
and nothing is sent. -/
theorem noClock_not_handled (st : State) (v : Twist)
    (h : ¬ (st.phase = .active ∧ v.finite = true)) : stepNoClock st v = (st, .silent) := by
  by_cases hp : st.phase = .active
  · have hf : v.finite = false := by
      cases hv : v.finite
      · rfl
      · exact absurd ⟨hp, hv⟩ h
    exact noClock_of_not_finite st v hf
  · exact noClock_of_not_active st v hp

/-- A non-finite command without a clock reading is dropped. -/
theorem noClock_drops_non_numeric (st : State) (v : Twist) (h : v.finite = false) :
    stepNoClock st v = (st, .silent) :=
  noClock_not_handled st v (by simp [h])

/-! ## The plan query on the exported calls -/

theorem cmCmdPlan_cases (m : Monitor) (now lx ly lz ax ay az : UInt64) :
    cmCmdPlan m now lx ly lz ax ay az = 0 ∨ cmCmdPlan m now lx ly lz ax ay az = 1 ∨
      cmCmdPlan m now lx ly lz ax ay az = 3 := by
  unfold cmCmdPlan
  split
  · exact cmdPlan_cases _ _ _ _
  · exact Or.inl rfl

/-- A monitor whose settings were refused never asks for data. -/
theorem cmCmdPlan_of_refused (m : Monitor) (now lx ly lz ax ay az : UInt64)
    (h : cmOk m = false) : cmCmdPlan m now lx ly lz ax ay az = 0 := by
  have h' : m.ok = false := h
  simp [cmCmdPlan, h']

/-- **When everything is asked for.** With accepted settings, after any
requests: exactly when the description is in the active phase, the command
is finite, the scanner is enabled and a scan is stored that is not too
old. -/
theorem cmCmdPlan_three_after_requests (b : Builder) (rs : List Request)
    (now lx ly lz ax ay az : UInt64) (hok : cmOk (cmNew b) = true) :
    cmCmdPlan (rs.foldl Request.exec (cmNew b)) now lx ly lz ax ay az = 3 ↔
      (describedState b.cfg rs).phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true ∧
        b.cfg.sourceEnabled = true ∧
        ∃ s, (describedState b.cfg rs).scan = some s ∧
          ¬ (0 < b.cfg.sourceTimeout ∧ s.stamp + b.cfg.sourceTimeout < now.toNat) := by
  obtain ⟨h1, h2, h3⟩ := foldl_request_run (cmNew b) rs hok
  have hst : (rs.foldl Request.exec (cmNew b)).st = describedState b.cfg rs := h3
  have hcfg : (rs.foldl Request.exec (cmNew b)).cfg = b.cfg := h1
  rw [cmCmdPlan_of_ok _ _ _ _ _ _ _ _ h2, hst, hcfg, cmdPlan_eq_three_iff]
  rfl

theorem cmOnCmdFast_of_plan_zero (m : Monitor) (now lx ly lz ax ay az : UInt64)
    (hasPoints hasPoints' : UInt8) (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
    (h : cmCmdPlan m now lx ly lz ax ay az = 0) :
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts' claims' := by
  rw [cmOnCmdFast_eq, cmOnCmdFast_eq]
  exact cmOnCmd_of_plan_zero m now lx ly lz ax ay az hasPoints hasPoints' points points' zoneVerts
    zoneVerts' claims claims' h

theorem cmOnCmdFast_of_plan_one (m : Monitor) (now lx ly lz ax ay az : UInt64)
    (hasPoints hasPoints' : UInt8) (points points' zoneVerts claims : ByteArray)
    (h : cmCmdPlan m now lx ly lz ax ay az = 1) :
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts claims := by
  rw [cmOnCmdFast_eq, cmOnCmdFast_eq]
  exact cmOnCmd_of_plan_one m now lx ly lz ax ay az hasPoints hasPoints' points points' zoneVerts
    claims h

/-! ## What each call tells the description, for bytes written the agreed way -/

theorem encodeClaims_size (cs : List Nat) : (encodeClaims cs).size = 8 * cs.length := by
  simpa [encodeClaims, ByteArray.size] using
    flatMap_length_const (leBytes 8) 8 (fun r => leBytes_length 8 r) cs

/-- Estimate `i` of an encoded list of estimates. -/
theorem u64At_encodeClaims (cs : List Nat) (h : ∀ c ∈ cs, c < 2 ^ 64) (i : Nat)
    (h2 : i < cs.length) : u64At (encodeClaims cs) (8 * i) = cs[i] := by
  have hr := h cs[i] (List.getElem_mem h2)
  have hb : cs[i]? = some cs[i] := List.getElem?_eq_getElem h2
  have key : ∀ j, j < 8 → byteAt (encodeClaims cs) (8 * i + j) =
      (((leBytes 8 cs[i])[j]?).map UInt8.toNat).getD 0 := by
    intro j hj
    rw [encodeClaims, byteAt_mk,
      getElem?_flatMap_const (leBytes 8) 8 (fun r => leBytes_length 8 r) cs i j hj, hb]
    rfl
  have k0 := key 0 (by omega)
  have k1 := key 1 (by omega)
  have k2 := key 2 (by omega)
  have k3 := key 3 (by omega)
  have k4 := key 4 (by omega)
  have k5 := key 5 (by omega)
  have k6 := key 6 (by omega)
  have k7 := key 7 (by omega)
  simp only [leBytes, List.getElem?_cons_zero, List.getElem?_cons_succ, Option.map_some,
    Option.getD_some, Nat.add_zero, toNat_toUInt8_mod] at k0 k1 k2 k3 k4 k5 k6 k7
  simp only [u64At, u32At, Nat.add_assoc, Nat.reduceAdd, k0, k1, k2, k3, k4, k5, k6, k7]
  omega

/-- **Decoding inverts the encoding (estimates).** -/
theorem decodeClaims_encodeClaims (cs : List Nat) (h : ∀ c ∈ cs, c < 2 ^ 64) :
    decodeClaims (encodeClaims cs) = cs := by
  apply List.ext_getElem
  · simp only [decodeClaims, List.length_map, List.length_range, encodeClaims_size]; omega
  · intro i h1 h2
    simp only [decodeClaims, List.getElem_map, List.getElem_range]
    exact u64At_encodeClaims cs h i h2

/-- What the lifecycle call tells the description, code by code. -/
theorem events_lifecycle :
    Call.events (.lifecycle 0) = [.configure] ∧ Call.events (.lifecycle 1) = [.activate] ∧
      Call.events (.lifecycle 2) = [.deactivate] ∧ Call.events (.lifecycle 3) = [.cleanup] ∧
      Call.events (.lifecycle 4) = [.shutdown] ∧
      ∀ t : UInt8, 4 < t → Call.events (.lifecycle t) = [] := by
  refine ⟨rfl, rfl, rfl, rfl, rfl, ?_⟩
  intro t h
  simp [Call.events, lifecycleEvent_eq_none t h]

/-- What a scan call tells the description, for ranges written 4 bytes
each. -/
theorem events_scan_encoded (now : UInt64) (stamp : Int64) (rmin rmax : UInt32) (rs : List Nat)
    (h : ∀ r ∈ rs, r < 2 ^ 32) :
    Call.events (.scan now stamp rmin rmax (encodeRanges rs)) =
      [.scan now.toNat
        { stamp := stamp.toInt.toNat, rangeMin := rmin.toNat, rangeMax := rmax.toNat,
          beams := rs.map (fun r => { range := r }) }] := by
  simp only [Call.events, scanOfRaw, decodeBeams_encodeRanges rs h]

/-- What a shape call tells the description, for corners written 16 bytes
each. -/
theorem events_shape_encoded (zone : UInt32) (foreign hasVerts : UInt8) (cs : List Coords)
    (h : ∀ c ∈ cs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64) :
    Call.events (.shape zone foreign hasVerts (encodePairs cs)) =
      [.shape zone.toNat (if hasVerts ≠ 0 then some cs else none) (foreign != 0)] := by
  simp only [Call.events, shapeEvent, vertsOfRaw, decodePairs_encodePairs cs h]
  by_cases hv : hasVerts = 0 <;> simp [hv]

/-- What a command call tells the description, for positions, zone corners
and estimates written the agreed way. -/
theorem events_cmd_encoded (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (pts : List Coords) (zs : List (Option (List Coords))) (cl : List Nat)
    (hp : ∀ c ∈ pts, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64) (hz : ∀ z ∈ zs, ZoneEntryFits z)
    (hc : ∀ c ∈ cl, c < 2 ^ 64) :
    Call.events (.cmd now lx ly lz ax ay az hasPoints (encodePairs pts) (encodeZoneVerts zs)
        (encodeClaims cl)) =
      [.cmd now.toNat ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩
        (if hasPoints ≠ 0 then some pts else none) zs cl] := by
  simp only [Call.events, cmdEvent, pointsOfRaw, twistOfRaw, decodePairs_encodePairs pts hp,
    decodeZoneVerts_encodeZoneVerts zs hz, decodeClaims_encodeClaims cl hc]
  by_cases hv : hasPoints = 0 <;> simp [hv]

/-! ## Additions after the independent review of group 4 -/

/-- **The whole answer to a handled command without a clock reading**: the
stop for unusable scan data, with the status 'source' unless that was the
status reported last. -/
theorem noClock_answer (st : State) (v : Twist) (hp : st.phase = .active)
    (hf : v.finite = true) :
    (stepNoClock st v).2 =
      .answer (some .stopSource) (if st.prevReport = .source then none else some .source) := by
  rw [ROSlean.CollisionMonitor.noClock_output st v hp hf]
  by_cases h : st.prevReport = .source
  · simp [h]
  · have h' : ¬ Report.source = st.prevReport := fun e => h e.symm
    simp [h, h']

/-- **The codes of an answer are from the table**: the kind is at most 6, the
status code at most 5, and an answer of kind 0 (nothing) carries status code
0. So `outputOfCodes` loses nothing that the node reads. -/
theorem cm_out_codes (m : Monitor) :
    cmOutKind m ≤ 6 ∧ cmOutReport m ≤ 5 ∧ (cmOutKind m = 0 → cmOutReport m = 0) := by
  unfold cmOutKind cmOutReport
  rcases m.out with _ | ⟨_ | a, _ | r⟩ <;> try cases a
  all_goals (try cases r)
  all_goals simp [kindOf, reportOf, Output.report]
  all_goals decide

/-- **The stage codes, spelled out**: after any requests the stage query
returns 0, 1, 2 or 3 exactly when the description is unconfigured, inactive,
active or finalized. -/
theorem cm_phase_cases_after_requests (b : Builder) (rs : List Request)
    (hok : cmOk (cmNew b) = true) :
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 0 ↔
      (describedState b.cfg rs).phase = .unconfigured) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 1 ↔
      (describedState b.cfg rs).phase = .inactive) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 2 ↔
      (describedState b.cfg rs).phase = .active) ∧
    (cmPhase (rs.foldl Request.exec (cmNew b)) = 3 ↔
      (describedState b.cfg rs).phase = .finalized) := by
  rw [cm_phase_after_requests b rs hok]
  cases (describedState b.cfg rs).phase <;> simp [phaseCode]

/-- With the source enabled and a time limit that is not 0, a command without
coordinates has no points to judge by. -/
theorem sourcePoints_none_of_timeout (cfg : Config) (st : State) (now : Nat)
    (he : cfg.sourceEnabled = true) (ht : cfg.sourceTimeout ≠ 0) :
    sourcePoints cfg st now none = none := by
  unfold sourcePoints
  simp only [he, Bool.not_true, Bool.false_eq_true, if_false, ht]
  cases st.scan with
  | none => rfl
  | some s => simp

/-- **The node's third skip.** With the source enabled and a time limit that
is not 0, a command handed over without scan coordinates gets the same result
whatever zone vertices and claims come with it. -/
theorem cmOnCmdFast_without_points (m : Monitor) (now lx ly lz ax ay az : UInt64)
    (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
    (he : m.cfg.sourceEnabled = true) (ht : m.cfg.sourceTimeout ≠ 0) :
    cmOnCmdFast m now lx ly lz ax ay az 0 points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az 0 points' zoneVerts' claims' := by
  rw [cmOnCmdFast_eq, cmOnCmdFast_eq]
  unfold cmOnCmd cmdEvent Monitor.apply pointsOfRaw
  have hs := sourcePoints_none_of_timeout m.cfg m.st now.toNat he ht
  cases hok : m.ok
  · simp
  · simp [step, evaluate, shapesAfter, hs]

end ROSlean.CollisionMonitor.FFI
