import SPEC.FURTHER_SPECS.Correctness.CollisionMonitorDecision
import PROOF.ROSlean.CollisionMonitor.Monotone
import PROOF.ROSlean.CollisionMonitor.StopRepeat
import PROOF.ROSlean.CollisionMonitor.Properties
import PROOF.ROSlean.CollisionMonitor.Trace
import PROOF.ROSlean.CollisionMonitor.Basic
import PROOF.ROSlean.CollisionMonitor.Lifecycle

/-!
Each further spec of `SPEC.FURTHER_SPECS.Correctness.CollisionMonitorDecision` holds. The proofs are
the theorems of the proof library; a merged spec is the conjunction of several of them.
-/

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

theorem ROSlean.CollisionMonitor.Proved.every_demand_is_met_for_one_command :
    ROSlean.CollisionMonitor.Spec.every_demand_is_met_for_one_command :=
  @ROSlean.CollisionMonitor.demand_bound
