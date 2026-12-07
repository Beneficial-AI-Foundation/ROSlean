import SPEC.SECONDARY_SPECS.CollisionMonitor.Basic
import PROOF.ROSlean.CollisionMonitor.Basic

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.Basic` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.triggered_iff :
    ROSlean.CollisionMonitor.Spec.triggered_iff :=
  @ROSlean.CollisionMonitor.triggered_iff

theorem ROSlean.CollisionMonitor.Proved.not_triggered_of_topic :
    ROSlean.CollisionMonitor.Spec.not_triggered_of_topic :=
  @ROSlean.CollisionMonitor.not_triggered_of_topic

theorem ROSlean.CollisionMonitor.Proved.sourcePoints_eq_none_iff :
    ROSlean.CollisionMonitor.Spec.sourcePoints_eq_none_iff :=
  @ROSlean.CollisionMonitor.sourcePoints_eq_none_iff

theorem ROSlean.CollisionMonitor.Proved.sourcePoints_eq_some_iff :
    ROSlean.CollisionMonitor.Spec.sourcePoints_eq_some_iff :=
  @ROSlean.CollisionMonitor.sourcePoints_eq_some_iff

theorem ROSlean.CollisionMonitor.Proved.firstStop_eq_some_iff :
    ROSlean.CollisionMonitor.Spec.firstStop_eq_some_iff :=
  @ROSlean.CollisionMonitor.firstStop_eq_some_iff

theorem ROSlean.CollisionMonitor.Proved.firstStop_eq_none_iff :
    ROSlean.CollisionMonitor.Spec.firstStop_eq_none_iff :=
  @ROSlean.CollisionMonitor.firstStop_eq_none_iff

theorem ROSlean.CollisionMonitor.Proved.bestSlowdown_eq_some_iff :
    ROSlean.CollisionMonitor.Spec.bestSlowdown_eq_some_iff :=
  @ROSlean.CollisionMonitor.bestSlowdown_eq_some_iff

theorem ROSlean.CollisionMonitor.Proved.bestSlowdown_snd_eq_none_iff :
    ROSlean.CollisionMonitor.Spec.bestSlowdown_snd_eq_none_iff :=
  @ROSlean.CollisionMonitor.bestSlowdown_snd_eq_none_iff

theorem ROSlean.CollisionMonitor.Proved.zonesAction_eq_stopZone_iff :
    ROSlean.CollisionMonitor.Spec.zonesAction_eq_stopZone_iff :=
  @ROSlean.CollisionMonitor.zonesAction_eq_stopZone_iff

theorem ROSlean.CollisionMonitor.Proved.zonesAction_eq_slowdown_iff :
    ROSlean.CollisionMonitor.Spec.zonesAction_eq_slowdown_iff :=
  @ROSlean.CollisionMonitor.zonesAction_eq_slowdown_iff

theorem ROSlean.CollisionMonitor.Proved.zonesAction_eq_pass_iff :
    ROSlean.CollisionMonitor.Spec.zonesAction_eq_pass_iff :=
  @ROSlean.CollisionMonitor.zonesAction_eq_pass_iff

theorem ROSlean.CollisionMonitor.Proved.zonesAction_eq_of_map :
    ROSlean.CollisionMonitor.Spec.zonesAction_eq_of_map :=
  @ROSlean.CollisionMonitor.zonesAction_eq_of_map

theorem ROSlean.CollisionMonitor.Proved.zonesAction_congr :
    ROSlean.CollisionMonitor.Spec.zonesAction_congr :=
  @ROSlean.CollisionMonitor.zonesAction_congr

theorem ROSlean.CollisionMonitor.Proved.withShape_fields :
    ROSlean.CollisionMonitor.Spec.withShape_fields :=
  @ROSlean.CollisionMonitor.withShape_fields

theorem ROSlean.CollisionMonitor.Proved.withShape_of_fixed :
    ROSlean.CollisionMonitor.Spec.withShape_of_fixed :=
  @ROSlean.CollisionMonitor.withShape_of_fixed

theorem ROSlean.CollisionMonitor.Proved.withShape_none :
    ROSlean.CollisionMonitor.Spec.withShape_none :=
  @ROSlean.CollisionMonitor.withShape_none

theorem ROSlean.CollisionMonitor.Proved.withShape_of_topic :
    ROSlean.CollisionMonitor.Spec.withShape_of_topic :=
  @ROSlean.CollisionMonitor.withShape_of_topic
