import SPEC.ROSleanSpec.Definitions.Mux
import SPEC.ROSleanSpec.Definitions.CollisionMonitor
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.TwistMuxDecision
import SPEC.ROSleanSpec.SECONDARY_SPECS.TwistMuxDecision
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Security.TwistMuxLocks
import SPEC.ROSleanSpec.SECONDARY_SPECS.TwistMuxLocks
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.TwistMuxOverTime
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.TwistMuxCInterface
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.CollisionMonitorOutput
import SPEC.ROSleanSpec.SECONDARY_SPECS.CollisionMonitorOutput
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.CollisionMonitorActionChoice
import SPEC.ROSleanSpec.SECONDARY_SPECS.CollisionMonitorActionChoice
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Correctness.CollisionMonitorStops
import SPEC.ROSleanSpec.SECONDARY_SPECS.CollisionMonitorStops
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Security.CollisionMonitorBadInput
import SPEC.ROSleanSpec.SECONDARY_SPECS.CollisionMonitorBadInput
import SPEC.ROSleanSpec.SPECS_FOR_HUMANS.Stability.CollisionMonitorSpeedLimits
import SPEC.ROSleanSpec.SECONDARY_SPECS.CollisionMonitorSpeedLimits

/-!
# ROSlean specs

The statements of the guarantees about `ROSleanCore`, the code the ROS nodes run.
`SPECS_FOR_HUMANS/<category>/` holds the PRIMARY specs (listed in `specs.csv`),
`SECONDARY_SPECS/` those that other specs' proofs build on, and `Definitions/` the
definitions the statements use. The proofs are in `PROOF/ROSleanProofs/`, under the same names.
-/
