import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram
import PROOF.ROSlean.CollisionMonitor.Fast
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Requests

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.FFI.Proved.running_program_answers_as_described :
    ROSlean.CollisionMonitor.FFI.Spec.running_program_answers_as_described :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_readBack_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_readBack_noClock_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_phase_after_requests,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_is_cmOnCmd⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.request_data_is_read_as_written :
    ROSlean.CollisionMonitor.FFI.Spec.request_data_is_read_as_written :=
  ⟨ROSlean.CollisionMonitor.FFI.events_lifecycle,
   @ROSlean.CollisionMonitor.FFI.events_scan_encoded,
   @ROSlean.CollisionMonitor.FFI.events_shape_encoded,
   @ROSlean.CollisionMonitor.FFI.events_cmd_encoded⟩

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

theorem ROSlean.CollisionMonitor.FFI.Proved.skipping_unneeded_work_changes_nothing :
    ROSlean.CollisionMonitor.FFI.Spec.skipping_unneeded_work_changes_nothing :=
  ⟨@ROSlean.CollisionMonitor.FFI.cmCmdPlan_cases,
   @ROSlean.CollisionMonitor.FFI.cmCmdPlan_three_after_requests,
   @ROSlean.CollisionMonitor.FFI.cmCmdPlan_of_refused,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_of_plan_zero,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_of_plan_one⟩
