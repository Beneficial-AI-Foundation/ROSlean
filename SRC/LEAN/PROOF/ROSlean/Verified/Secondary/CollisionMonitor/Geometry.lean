import SPEC.SECONDARY_SPECS.CollisionMonitor.Geometry
import PROOF.ROSlean.CollisionMonitor.Geometry

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.Geometry` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.contains_circle_iff :
    ROSlean.CollisionMonitor.Spec.contains_circle_iff :=
  @ROSlean.CollisionMonitor.contains_circle_iff

theorem ROSlean.CollisionMonitor.Proved.contains_circle_of_truncated :
    ROSlean.CollisionMonitor.Spec.contains_circle_of_truncated :=
  @ROSlean.CollisionMonitor.contains_circle_of_truncated

theorem ROSlean.CollisionMonitor.Proved.nearSegment_iff :
    ROSlean.CollisionMonitor.Spec.nearSegment_iff :=
  @ROSlean.CollisionMonitor.nearSegment_iff

theorem ROSlean.CollisionMonitor.Proved.nearSegment_of_close :
    ROSlean.CollisionMonitor.Spec.nearSegment_of_close :=
  @ROSlean.CollisionMonitor.nearSegment_of_close

theorem ROSlean.CollisionMonitor.Proved.contains_polygon_eq_false_of_beyond :
    ROSlean.CollisionMonitor.Spec.contains_polygon_eq_false_of_beyond :=
  @ROSlean.CollisionMonitor.contains_polygon_eq_false_of_beyond

theorem ROSlean.CollisionMonitor.Proved.shape_ok_iff :
    ROSlean.CollisionMonitor.Spec.shape_ok_iff :=
  @ROSlean.CollisionMonitor.shape_ok_iff

theorem ROSlean.CollisionMonitor.Proved.config_ok_iff :
    ROSlean.CollisionMonitor.Spec.config_ok_iff :=
  @ROSlean.CollisionMonitor.config_ok_iff

theorem ROSlean.CollisionMonitor.Proved.contains_eq_false_of_far' :
    ROSlean.CollisionMonitor.Spec.contains_eq_false_of_far' :=
  @ROSlean.CollisionMonitor.contains_eq_false_of_far'

theorem ROSlean.CollisionMonitor.Proved.zonesAction_filter_inRange' :
    ROSlean.CollisionMonitor.Spec.zonesAction_filter_inRange' :=
  @ROSlean.CollisionMonitor.zonesAction_filter_inRange'
