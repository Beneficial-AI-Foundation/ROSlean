import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorGeometry
import PROOF.ROSlean.CollisionMonitor.Convert
import PROOF.ROSlean.CollisionMonitor.Margin
import PROOF.ROSlean.CollisionMonitor.Geometry
import PROOF.ROSlean.CollisionMonitor.Rounding

/-!
Each primary spec of `SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorGeometry` holds. The proofs are the theorems of the
proof library; a merged spec is the conjunction of several of them.
-/

theorem ROSlean.CollisionMonitor.Margin.Proved.circle_never_misses_an_obstacle :
    ROSlean.CollisionMonitor.Margin.Spec.circle_never_misses_an_obstacle :=
  ⟨@ROSlean.CollisionMonitor.Convert.circle_safe,
   @ROSlean.CollisionMonitor.Margin.circle_safe_shim,
   @ROSlean.CollisionMonitor.Margin.circle_test_exact⟩

theorem ROSlean.CollisionMonitor.Margin.Proved.polygon_edge_is_covered_by_a_safety_margin :
    ROSlean.CollisionMonitor.Margin.Spec.polygon_edge_is_covered_by_a_safety_margin :=
  ⟨@ROSlean.CollisionMonitor.Margin.contains_of_shim_mm,
   @ROSlean.CollisionMonitor.Margin.contains_of_shim_settings,
   @ROSlean.CollisionMonitor.Margin.contains_of_rounded⟩

theorem ROSlean.CollisionMonitor.Proved.inside_test_is_the_usual_one_plus_the_margin :
    ROSlean.CollisionMonitor.Spec.inside_test_is_the_usual_one_plus_the_margin :=
  ⟨@ROSlean.CollisionMonitor.contains_polygon_iff,
   @ROSlean.CollisionMonitor.crosses_iff_upstream,
   @ROSlean.CollisionMonitor.Margin.margin_is_sqrt5,
   @ROSlean.CollisionMonitor.Margin.edges_are_cyclic_pairs,
   @ROSlean.CollisionMonitor.Margin.box_crossings_odd⟩

theorem ROSlean.CollisionMonitor.Margin.Proved.rounding_errors_are_small_and_cautious :
    ROSlean.CollisionMonitor.Margin.Spec.rounding_errors_are_small_and_cautious :=
  ⟨@ROSlean.CollisionMonitor.Convert.coordMm_abs_gt,
   @ROSlean.CollisionMonitor.Margin.coordMm_toward_zero,
   @ROSlean.CollisionMonitor.Convert.coordMm_sign,
   @ROSlean.CollisionMonitor.Margin.vertexOfRaw_sub_le,
   @ROSlean.CollisionMonitor.Margin.vertexPointMm_finite_mm,
   @ROSlean.CollisionMonitor.Margin.vertexPointMm_sub_le_mm,
   @ROSlean.CollisionMonitor.Margin.vertexPointMm_small,
   @ROSlean.CollisionMonitor.Margin.scanPointMm_coords,
   @ROSlean.CollisionMonitor.Convert.radiusMm_abs,
   @ROSlean.CollisionMonitor.Convert.radiusMm_le_limit,
   @ROSlean.CollisionMonitor.Margin.radiusMm_at_least_one_more,
   @ROSlean.CollisionMonitor.Convert.radiusMm_lt⟩
