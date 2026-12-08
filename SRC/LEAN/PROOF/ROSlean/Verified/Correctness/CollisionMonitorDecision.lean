import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Basic

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Proved.answer_rule :
    ROSlean.CollisionMonitor.Spec.answer_rule :=
  ⟨@ROSlean.CollisionMonitor.velocity_eq_pass_iff,
   @ROSlean.CollisionMonitor.velocity_eq_slowdown_iff,
   @ROSlean.CollisionMonitor.velocity_eq_approach_iff,
   @ROSlean.CollisionMonitor.velocity_eq_stopZone_iff,
   @ROSlean.CollisionMonitor.velocity_eq_stopSource_iff⟩

theorem ROSlean.CollisionMonitor.Proved.obstacle_in_stop_zone_means_stop :
    ROSlean.CollisionMonitor.Spec.obstacle_in_stop_zone_means_stop :=
  @ROSlean.CollisionMonitor.run_stop

theorem ROSlean.CollisionMonitor.Proved.stop_beats_slowdown :
    ROSlean.CollisionMonitor.Spec.stop_beats_slowdown :=
  @ROSlean.CollisionMonitor.stop_not_pass_or_slowdown

theorem ROSlean.CollisionMonitor.Proved.clear_surroundings_mean_unchanged_command :
    ROSlean.CollisionMonitor.Spec.clear_surroundings_mean_unchanged_command :=
  @ROSlean.CollisionMonitor.run_pass_through

theorem ROSlean.CollisionMonitor.Proved.monitor_never_speeds_the_robot_up :
    ROSlean.CollisionMonitor.Spec.monitor_never_speeds_the_robot_up :=
  ⟨@ROSlean.CollisionMonitor.run_no_amplification,
   @ROSlean.CollisionMonitor.published_ratio_in_unit_interval,
   @ROSlean.CollisionMonitor.published_approach_ratio_in_unit_interval⟩

theorem ROSlean.CollisionMonitor.Proved.slowdown_is_strong_enough_for_every_zone :
    ROSlean.CollisionMonitor.Spec.slowdown_is_strong_enough_for_every_zone :=
  ⟨@ROSlean.CollisionMonitor.evaluate_slowdown_le,
   @ROSlean.CollisionMonitor.run_slowdown_bound⟩

theorem ROSlean.CollisionMonitor.Proved.more_obstacles_never_relax_the_answer :
    ROSlean.CollisionMonitor.Spec.more_obstacles_never_relax_the_answer :=
  ⟨@ROSlean.CollisionMonitor.zonesAction_slowdown_mono,
   @ROSlean.CollisionMonitor.evaluate_isStop_mono⟩

theorem ROSlean.CollisionMonitor.Proved.zone_named_in_the_answer_is_unique :
    ROSlean.CollisionMonitor.Spec.zone_named_in_the_answer_is_unique :=
  ⟨@ROSlean.CollisionMonitor.IsFirstStop.unique,
   @ROSlean.CollisionMonitor.IsBestSlowdown.unique⟩

theorem ROSlean.CollisionMonitor.Proved.answer_depends_only_on_obstacle_points :
    ROSlean.CollisionMonitor.Spec.answer_depends_only_on_obstacle_points :=
  @ROSlean.CollisionMonitor.output_congr_scan

theorem ROSlean.CollisionMonitor.Proved.zone_that_needs_no_points :
    ROSlean.CollisionMonitor.Spec.zone_that_needs_no_points :=
  @ROSlean.CollisionMonitor.triggered_nil_iff

theorem ROSlean.CollisionMonitor.Proved.answer_has_a_speed_part_and_a_status_part :
    ROSlean.CollisionMonitor.Spec.answer_has_a_speed_part_and_a_status_part :=
  ⟨@ROSlean.CollisionMonitor.output_cmd,
   @ROSlean.CollisionMonitor.step_cmd_prevReport⟩

theorem ROSlean.CollisionMonitor.Proved.answer_for_one_command :
    ROSlean.CollisionMonitor.Spec.answer_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.velocity_eq_some_iff,
   @ROSlean.CollisionMonitor.velocity_eq_none_iff,
   @ROSlean.CollisionMonitor.report_eq_some_iff⟩

theorem ROSlean.CollisionMonitor.Proved.stop_for_one_command :
    ROSlean.CollisionMonitor.Spec.stop_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.stop,
   @ROSlean.CollisionMonitor.velocity_of_isStop⟩

theorem ROSlean.CollisionMonitor.Proved.never_speeds_up_for_one_event :
    ROSlean.CollisionMonitor.Spec.never_speeds_up_for_one_event :=
  @ROSlean.CollisionMonitor.no_amplification

theorem ROSlean.CollisionMonitor.Proved.slowdown_is_strong_enough_for_one_command :
    ROSlean.CollisionMonitor.Spec.slowdown_is_strong_enough_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.slowdown_bound,
   @ROSlean.CollisionMonitor.demand_bound⟩

theorem ROSlean.CollisionMonitor.Proved.clear_surroundings_for_one_command :
    ROSlean.CollisionMonitor.Spec.clear_surroundings_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.pass_through,
   @ROSlean.CollisionMonitor.pass_through_of_nonzero⟩

theorem ROSlean.CollisionMonitor.Proved.more_obstacle_points_never_lift_a_stop :
    ROSlean.CollisionMonitor.Spec.more_obstacle_points_never_lift_a_stop :=
  ⟨@ROSlean.CollisionMonitor.zonesAction_stop_mono,
   @ROSlean.CollisionMonitor.zonesAction_ratio_mono⟩
