import SPEC.SECONDARY_SPECS.CollisionMonitor.Fast
import PROOF.ROSlean.CollisionMonitor.Fast

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.CollisionMonitor.Fast` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.CollisionMonitor.Proved.pointsBy_toList :
    ROSlean.CollisionMonitor.Spec.pointsBy_toList :=
  @ROSlean.CollisionMonitor.pointsBy_toList

theorem ROSlean.CollisionMonitor.Proved.sourcePointsBy_eq :
    ROSlean.CollisionMonitor.Spec.sourcePointsBy_eq :=
  @ROSlean.CollisionMonitor.sourcePointsBy_eq

theorem ROSlean.CollisionMonitor.Proved.nearSegment_box :
    ROSlean.CollisionMonitor.Spec.nearSegment_box :=
  @ROSlean.CollisionMonitor.nearSegment_box

theorem ROSlean.CollisionMonitor.Proved.boxOf_spec :
    ROSlean.CollisionMonitor.Spec.boxOf_spec :=
  @ROSlean.CollisionMonitor.boxOf_spec

theorem ROSlean.CollisionMonitor.Proved.mem_of_mem_edges :
    ROSlean.CollisionMonitor.Spec.mem_of_mem_edges :=
  @ROSlean.CollisionMonitor.mem_of_mem_edges

theorem ROSlean.CollisionMonitor.Proved.nearBoundary_near :
    ROSlean.CollisionMonitor.Spec.nearBoundary_near :=
  @ROSlean.CollisionMonitor.nearBoundary_near

theorem ROSlean.CollisionMonitor.Proved.crossings_even_of_not_has :
    ROSlean.CollisionMonitor.Spec.crossings_even_of_not_has :=
  @ROSlean.CollisionMonitor.crossings_even_of_not_has

theorem ROSlean.CollisionMonitor.Proved.containsEdges_eq :
    ROSlean.CollisionMonitor.Spec.containsEdges_eq :=
  @ROSlean.CollisionMonitor.containsEdges_eq

theorem ROSlean.CollisionMonitor.Proved.countIn_eq :
    ROSlean.CollisionMonitor.Spec.countIn_eq :=
  @ROSlean.CollisionMonitor.countIn_eq

theorem ROSlean.CollisionMonitor.Proved.countFast_eq :
    ROSlean.CollisionMonitor.Spec.countFast_eq :=
  @ROSlean.CollisionMonitor.countFast_eq

theorem ROSlean.CollisionMonitor.Proved.triggeredFast_eq :
    ROSlean.CollisionMonitor.Spec.triggeredFast_eq :=
  @ROSlean.CollisionMonitor.triggeredFast_eq

theorem ROSlean.CollisionMonitor.Proved.firstStopFast_eq :
    ROSlean.CollisionMonitor.Spec.firstStopFast_eq :=
  @ROSlean.CollisionMonitor.firstStopFast_eq

theorem ROSlean.CollisionMonitor.Proved.bestSlowdownFast_eq :
    ROSlean.CollisionMonitor.Spec.bestSlowdownFast_eq :=
  @ROSlean.CollisionMonitor.bestSlowdownFast_eq

theorem ROSlean.CollisionMonitor.Proved.zonesActionFast_eq :
    ROSlean.CollisionMonitor.Spec.zonesActionFast_eq :=
  @ROSlean.CollisionMonitor.zonesActionFast_eq

theorem ROSlean.CollisionMonitor.Proved.stepCmdFast_eq :
    ROSlean.CollisionMonitor.Spec.stepCmdFast_eq :=
  @ROSlean.CollisionMonitor.stepCmdFast_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.word64At_toNat :
    ROSlean.CollisionMonitor.FFI.Spec.word64At_toNat :=
  @ROSlean.CollisionMonitor.FFI.word64At_toNat

theorem ROSlean.CollisionMonitor.FFI.Proved.coordMagMm64_toNat :
    ROSlean.CollisionMonitor.FFI.Spec.coordMagMm64_toNat :=
  @ROSlean.CollisionMonitor.FFI.coordMagMm64_toNat

theorem ROSlean.CollisionMonitor.FFI.Proved.coordMm64_eq :
    ROSlean.CollisionMonitor.FFI.Spec.coordMm64_eq :=
  @ROSlean.CollisionMonitor.FFI.coordMm64_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.coordMmAt_eq :
    ROSlean.CollisionMonitor.FFI.Spec.coordMmAt_eq :=
  @ROSlean.CollisionMonitor.FFI.coordMmAt_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.pointAt_eq :
    ROSlean.CollisionMonitor.FFI.Spec.pointAt_eq :=
  @ROSlean.CollisionMonitor.FFI.pointAt_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.applyCmdFast_eq :
    ROSlean.CollisionMonitor.FFI.Spec.applyCmdFast_eq :=
  @ROSlean.CollisionMonitor.FFI.applyCmdFast_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.cmOnCmdFast_eq :
    ROSlean.CollisionMonitor.FFI.Spec.cmOnCmdFast_eq :=
  @ROSlean.CollisionMonitor.FFI.cmOnCmdFast_eq

theorem ROSlean.CollisionMonitor.FFI.Proved.execFast_eq_exec :
    ROSlean.CollisionMonitor.FFI.Spec.execFast_eq_exec :=
  @ROSlean.CollisionMonitor.FFI.execFast_eq_exec

theorem ROSlean.CollisionMonitor.FFI.Proved.execFast_eq :
    ROSlean.CollisionMonitor.FFI.Spec.execFast_eq :=
  @ROSlean.CollisionMonitor.FFI.execFast_eq
