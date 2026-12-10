import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram
import PROOF.ROSlean.CollisionMonitor.Shapes
import PROOF.ROSlean.CollisionMonitor.Fast
import PROOF.ROSlean.CollisionMonitor.FFI
import PROOF.ROSlean.CollisionMonitor.Requests
import PROOF.ROSlean.CollisionMonitor.Timeout

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorRunningProgram` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.FFI.Proved.running_program_answers_as_described :
    ROSlean.CollisionMonitor.FFI.Spec.running_program_answers_as_described :=
  ⟨@ROSlean.CollisionMonitor.FFI.cm_readBack_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_readBack_noClock_after_requests,
   @ROSlean.CollisionMonitor.FFI.cm_phase_cases_after_requests,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_is_cmOnCmd,
   @ROSlean.CollisionMonitor.FFI.cm_out_codes,
   @ROSlean.CollisionMonitor.FFI.monitor_after_requests⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.request_data_is_read_as_written :
    ROSlean.CollisionMonitor.FFI.Spec.request_data_is_read_as_written :=
  ⟨ROSlean.CollisionMonitor.FFI.events_lifecycle,
   @ROSlean.CollisionMonitor.FFI.events_scan_encoded,
   @ROSlean.CollisionMonitor.FFI.events_shape_encoded,
   @ROSlean.CollisionMonitor.FFI.events_cmd_encoded⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.shape_request_stores_and_reports_the_shape :
    ROSlean.CollisionMonitor.FFI.Spec.shape_request_stores_and_reports_the_shape :=
  ⟨@ROSlean.CollisionMonitor.FFI.shape_request_accepted_iff,
   @ROSlean.CollisionMonitor.FFI.cmOnShape_of_accepted,
   @ROSlean.CollisionMonitor.FFI.cmOnShape_of_refused,
   @ROSlean.CollisionMonitor.FFI.cmShapeUnusable_after,
   @ROSlean.CollisionMonitor.FFI.shape_queries_read⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.settings_are_recorded_as_given :
    ROSlean.CollisionMonitor.FFI.Spec.settings_are_recorded_as_given :=
  ⟨@ROSlean.CollisionMonitor.FFI.builderNew_eq,
   @ROSlean.CollisionMonitor.FFI.builderSetSource_eq,
   @ROSlean.CollisionMonitor.FFI.builderSetStopPubTimeout_eq,
   @ROSlean.CollisionMonitor.FFI.zoneOfRaw_fields,
   @ROSlean.CollisionMonitor.FFI.actionOfRaw_cases,
   @ROSlean.CollisionMonitor.FFI.builderAddCircle_zones,
   @ROSlean.CollisionMonitor.FFI.builderAddTopicPolygon_eq,
   @ROSlean.CollisionMonitor.FFI.foldl_addVertex,
   @ROSlean.CollisionMonitor.FFI.builder_cfg_eq,
   @ROSlean.CollisionMonitor.FFI.cmNew_eq,
   @ROSlean.CollisionMonitor.FFI.state_init_eq,
   @ROSlean.CollisionMonitor.FFI.cmOk_zones_ok⟩

theorem ROSlean.CollisionMonitor.Convert.Proved.accepted_time_limit_is_used_as_given :
    ROSlean.CollisionMonitor.Convert.Spec.accepted_time_limit_is_used_as_given :=
  ⟨@ROSlean.CollisionMonitor.Convert.timeoutNs_value,
   @ROSlean.CollisionMonitor.Convert.sourceTimeoutNs_own,
   @ROSlean.CollisionMonitor.Convert.sourceTimeoutNs_default,
   @ROSlean.CollisionMonitor.Convert.nsViaSeconds_bounds⟩

theorem ROSlean.CollisionMonitor.FFI.Proved.skipping_unneeded_work_changes_nothing :
    ROSlean.CollisionMonitor.FFI.Spec.skipping_unneeded_work_changes_nothing :=
  ⟨@ROSlean.CollisionMonitor.FFI.cmCmdPlan_cases,
   @ROSlean.CollisionMonitor.FFI.cmCmdPlan_three_after_requests,
   @ROSlean.CollisionMonitor.FFI.cmCmdPlan_of_refused,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_of_plan_zero,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_of_plan_one,
   @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_without_points⟩
