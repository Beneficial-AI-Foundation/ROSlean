import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram
import PROOF.ROSlean.CollisionMonitor.Fast
import PROOF.ROSlean.CollisionMonitor.FFI

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.FFI.Proved.running_program_answers_as_described :
    ROSlean.CollisionMonitor.FFI.Spec.running_program_answers_as_described :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_readBack_after_fast,
   @ROSlean.CollisionMonitor.FFI.cm_out_after,
   @ROSlean.CollisionMonitor.FFI.cm_phase_after⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.each_request_is_one_described_event :
    ROSlean.CollisionMonitor.FFI.Spec.each_request_is_one_described_event :=
  ⟨@ROSlean.CollisionMonitor.FFI.cmOnLifecycle_eq,
   @ROSlean.CollisionMonitor.FFI.cmOnScan_eq,
   @ROSlean.CollisionMonitor.FFI.cmOnShape_eq,
   @ROSlean.CollisionMonitor.FFI.cmOnCmd_eq,
   @ROSlean.CollisionMonitor.FFI.foldl_apply,
   @ROSlean.CollisionMonitor.FFI.lifecycleEvent_codes,
   @ROSlean.CollisionMonitor.FFI.cmPhase_eq,
   @ROSlean.CollisionMonitor.FFI.kindOf_eq_zero_iff,
   @ROSlean.CollisionMonitor.FFI.kindOf_eq_five_iff⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.shape_request_reports_what_happened :
    ROSlean.CollisionMonitor.FFI.Spec.shape_request_reports_what_happened :=
  ⟨@ROSlean.CollisionMonitor.FFI.cmOnShape_st_of_accepted,
   @ROSlean.CollisionMonitor.FFI.cmOnShape_st_of_refused,
   @ROSlean.CollisionMonitor.FFI.cmShapeUnusable_after⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.settings_are_recorded_as_given :
    ROSlean.CollisionMonitor.FFI.Spec.settings_are_recorded_as_given :=
  ⟨@ROSlean.CollisionMonitor.FFI.builderNew_eq,
   @ROSlean.CollisionMonitor.FFI.builderSetSource_cfg,
   @ROSlean.CollisionMonitor.FFI.builderSetStopPubTimeout_cfg,
   @ROSlean.CollisionMonitor.FFI.zoneOfRaw_fields,
   @ROSlean.CollisionMonitor.FFI.builderAddCircle_zones,
   @ROSlean.CollisionMonitor.FFI.builderAddTopicPolygon_zones,
   @ROSlean.CollisionMonitor.FFI.foldl_addVertex,
   @ROSlean.CollisionMonitor.FFI.cmNew_eq,
   @ROSlean.CollisionMonitor.FFI.cmOk_cfg_ok⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.data_survives_the_handover :
    ROSlean.CollisionMonitor.FFI.Spec.data_survives_the_handover :=
  ⟨@ROSlean.CollisionMonitor.FFI.decodeBeams_encodeRanges,
   @ROSlean.CollisionMonitor.FFI.decodePairs_encodePairs,
   @ROSlean.CollisionMonitor.FFI.decodeZoneVerts_encodeZoneVerts⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.positions_are_matched_to_readings_one_to_one :
    ROSlean.CollisionMonitor.FFI.Spec.positions_are_matched_to_readings_one_to_one :=
  ⟨@ROSlean.CollisionMonitor.FFI.fits_decode,
   @ROSlean.CollisionMonitor.FFI.points_decode⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.skipping_unneeded_work_changes_nothing :
    ROSlean.CollisionMonitor.FFI.Spec.skipping_unneeded_work_changes_nothing :=
  ⟨@ROSlean.CollisionMonitor.FFI.cmdPlan_cases,
   @ROSlean.CollisionMonitor.FFI.cmdPlan_eq_three_iff,
   @ROSlean.CollisionMonitor.FFI.cmOnCmd_of_plan_zero,
   @ROSlean.CollisionMonitor.FFI.cmOnCmd_of_plan_one⟩
