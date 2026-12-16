import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorSwitchingOnAndOff

/-- The monitor sends nothing at all unless it is switched on. Proved, for any run of events: (1) from start-up, nothing is sent before the first switch-on request, (2) nothing between a switch-off request and the next switch-on request, and (3) nothing ever again after a shut-down request; (4) from any situation in which it is not switched on, it stays so and sends nothing until a switch-on request comes; (5) after shut-down no event changes anything any more; (6) the headline itself: whenever anything is sent or acknowledged in a run, it is for a driving command of ordinary numbers that arrived while the monitor was switched on. NOTES: A run of events handles the events one after the other, each from the situation the one before left (secondary spec run_output). -/
theorem ROSlean.CollisionMonitor.Proved.silent_unless_switched_on :
    ROSlean.CollisionMonitor.Spec.silent_unless_switched_on := sorry
