import SPEC.OtherSpecs.Supporting.Mux.Basic
import PROOF.ROSlean.Mux.Basic

/-!
Each supporting spec of `SPEC.OtherSpecs.Supporting.Mux.Basic` holds: it is exactly the statement of
the theorem of the same name in the proof library.
-/

theorem ROSlean.Mux.Proved.getD_setPad :
    ROSlean.Mux.Spec.getD_setPad :=
  @ROSlean.Mux.getD_setPad

theorem ROSlean.Mux.Proved.lockPriority_le_iff :
    ROSlean.Mux.Spec.lockPriority_le_iff :=
  @ROSlean.Mux.lockPriority_le_iff

theorem ROSlean.Mux.Proved.select_eq_some_iff :
    ROSlean.Mux.Spec.select_eq_some_iff :=
  @ROSlean.Mux.select_eq_some_iff
