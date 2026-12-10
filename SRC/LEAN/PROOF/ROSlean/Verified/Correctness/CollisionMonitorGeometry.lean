import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorGeometry
import PROOF.ROSlean.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.Margin
import PROOF.ROSlean.CollisionMonitor.Geometry

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorGeometry` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Margin.Proved.circle_never_misses_an_obstacle :
    ROSlean.CollisionMonitor.Margin.Spec.circle_never_misses_an_obstacle :=
  ⟨@ROSlean.CollisionMonitor.Convert.circle_safe,
   @ROSlean.CollisionMonitor.Margin.circle_safe_shim⟩

theorem ROSlean.CollisionMonitor.Margin.Proved.polygon_edge_is_covered_by_a_safety_margin :
    ROSlean.CollisionMonitor.Margin.Spec.polygon_edge_is_covered_by_a_safety_margin :=
  ⟨@ROSlean.CollisionMonitor.Margin.contains_of_shim_mm,
   @ROSlean.CollisionMonitor.Margin.contains_of_shim_fixed,
   @ROSlean.CollisionMonitor.Margin.contains_of_rounded,
   @ROSlean.CollisionMonitor.nearBoundary_of_rounded⟩

theorem ROSlean.CollisionMonitor.Proved.inside_test_is_the_usual_one_plus_the_margin :
    ROSlean.CollisionMonitor.Spec.inside_test_is_the_usual_one_plus_the_margin :=
  ⟨@ROSlean.CollisionMonitor.contains_polygon_iff,
   @ROSlean.CollisionMonitor.crosses_iff_upstream,
   @ROSlean.CollisionMonitor.insidePolygon_box⟩

theorem ROSlean.CollisionMonitor.Margin.Proved.rounding_errors_are_small_and_cautious :
    ROSlean.CollisionMonitor.Margin.Spec.rounding_errors_are_small_and_cautious :=
  ⟨@ROSlean.CollisionMonitor.Convert.coordMm_abs_gt,
   @ROSlean.CollisionMonitor.Convert.coordMm_sign,
   @ROSlean.CollisionMonitor.Convert.vertexMm_abs_sub_le,
   @ROSlean.CollisionMonitor.Margin.vertexPointMm_finite_mm,
   @ROSlean.CollisionMonitor.Margin.vertexPointMm_sub_le_mm,
   @ROSlean.CollisionMonitor.Margin.scanPointMm_coords,
   @ROSlean.CollisionMonitor.Convert.radiusMm_abs,
   @ROSlean.CollisionMonitor.Convert.radiusMm_le_limit,
   @ROSlean.CollisionMonitor.Convert.radiusMm_lt⟩
