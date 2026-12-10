import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision
import PROOF.ROSlean.CollisionMonitor.Monotone
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Basic
import PROOF.ROSlean.CollisionMonitor.Lifecycle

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

theorem ROSlean.CollisionMonitor.Proved.zone_is_triggered_exactly_when :
    ROSlean.CollisionMonitor.Spec.zone_is_triggered_exactly_when :=
  @ROSlean.CollisionMonitor.triggered_iff_shape

theorem ROSlean.CollisionMonitor.Proved.what_a_zone_demands :
    ROSlean.CollisionMonitor.Spec.what_a_zone_demands :=
  ⟨@ROSlean.CollisionMonitor.demand_eq_none_of_stop,
   @ROSlean.CollisionMonitor.demand_eq_of_slowdown,
   @ROSlean.CollisionMonitor.demand_eq_of_approach_set,
   @ROSlean.CollisionMonitor.demand_eq_none_of_approach_off⟩

theorem ROSlean.CollisionMonitor.Proved.zones_tested_are_the_configured_zones :
    ROSlean.CollisionMonitor.Spec.zones_tested_are_the_configured_zones :=
  ⟨@ROSlean.CollisionMonitor.liveConfig_zones_length,
   @ROSlean.CollisionMonitor.liveConfig_zone_of_fixed,
   @ROSlean.CollisionMonitor.liveConfig_zone_of_topic_none,
   @ROSlean.CollisionMonitor.liveConfig_zone_of_topic_some⟩

theorem ROSlean.CollisionMonitor.Proved.answer_for_one_command :
    ROSlean.CollisionMonitor.Spec.answer_for_one_command :=
  ⟨@ROSlean.CollisionMonitor.velocity_eq_some_iff,
   @ROSlean.CollisionMonitor.velocity_eq_none_iff,
   @ROSlean.CollisionMonitor.report_eq_some_iff,
   @ROSlean.CollisionMonitor.handled_command_state,
   @ROSlean.CollisionMonitor.moved_shapes,
   @ROSlean.CollisionMonitor.zero_speed_called_for,
   @ROSlean.CollisionMonitor.status_of_decision,
   @ROSlean.CollisionMonitor.decision_called_for,
   @ROSlean.CollisionMonitor.command_acknowledged⟩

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
  ⟨@ROSlean.CollisionMonitor.more_points_keep_a_stop,
   @ROSlean.CollisionMonitor.more_points_keep_a_factor,
   @ROSlean.CollisionMonitor.zonesAction_perm,
   @ROSlean.CollisionMonitor.more_readings_more_points⟩

theorem ROSlean.CollisionMonitor.Proved.what_the_zones_decide :
    ROSlean.CollisionMonitor.Spec.what_the_zones_decide :=
  ⟨@ROSlean.CollisionMonitor.zones_decide_stop_iff,
   @ROSlean.CollisionMonitor.zones_decide_slowdown_iff,
   @ROSlean.CollisionMonitor.zones_decide_approach_iff,
   @ROSlean.CollisionMonitor.zones_decide_pass_iff,
   @ROSlean.CollisionMonitor.zones_never_decide_stopSource,
   @ROSlean.CollisionMonitor.has_shape_and_is_approach⟩
