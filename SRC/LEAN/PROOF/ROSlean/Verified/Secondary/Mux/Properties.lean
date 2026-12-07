import SPEC.SECONDARY_SPECS.Mux.Properties
import PROOF.ROSlean.Mux.Properties

/-!
Each secondary spec of `SPEC.SECONDARY_SPECS.Mux.Properties` holds: it is exactly the statement of the
theorem of the same name in the proof library.
-/

theorem ROSlean.Mux.Proved.lockActive_iff :
    ROSlean.Mux.Spec.lockActive_iff :=
  @ROSlean.Mux.lockActive_iff

theorem ROSlean.Mux.Proved.inputLive_iff :
    ROSlean.Mux.Spec.inputLive_iff :=
  @ROSlean.Mux.inputLive_iff
