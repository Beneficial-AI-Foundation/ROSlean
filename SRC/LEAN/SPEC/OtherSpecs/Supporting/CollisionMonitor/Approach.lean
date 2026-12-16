import SPEC.DEFS.CollisionMonitor.Approach
import SPEC.DEFS.CollisionMonitor.Basic
import SPEC.DEFS.CollisionMonitor.Bits
import SPEC.DEFS.CollisionMonitor.Convert
import SPEC.DEFS.CollisionMonitor.FFI
import SPEC.DEFS.CollisionMonitor.Fast
import SPEC.DEFS.CollisionMonitor.Geometry
import SPEC.DEFS.CollisionMonitor.Lifecycle
import SPEC.DEFS.CollisionMonitor.Margin
import SPEC.DEFS.CollisionMonitor.NoClock
import SPEC.DEFS.CollisionMonitor.Trace

set_option linter.unusedVariables false
set_option linter.style.longLine false

/-!
# Supporting specs: `CollisionMonitor.Approach`

A *supporting spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the main specs are in
`MainSpecs`. Each statement below is proved in
`ROSlean.CollisionMonitor.Approach` under the same name, and the proof is tied
to this statement in `ROSlean.Verified.OtherSpecs.Supporting.CollisionMonitor.Approach`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SUPPORTING SPEC. Without approach zones, the zones in force are the
configured zones with their shapes, as before approach zones existed. -/
def liveConfig_of_no_approach : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (h : ∀ z ∈ cfg.zones, z.isApproach = false),
    liveConfig cfg st zoneVerts claims =
      cfg.withShapes (refreshShapes cfg st.shapes zoneVerts)

/-- SUPPORTING SPEC. Without approach zones, the action demanded does not
depend on the claims. -/
def evaluate_of_no_approach : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims claims' : List Nat)
      (h : ∀ z ∈ cfg.zones, z.isApproach = false),
    evaluate cfg st now scanPts zoneVerts claims =
      evaluate cfg st now scanPts zoneVerts claims'

end ROSlean.CollisionMonitor.Spec
