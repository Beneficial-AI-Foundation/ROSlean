import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorApproachZones

/-- Provided the scan gives a list of obstacle points to test: if an approach zone is triggered by them (it is switched on, has a shape, and at least its set number of the points lie inside it), zero speed is called for, whatever estimate was handed over, and whatever the command's own speeds. NOTES: The inside test is the monitor's own and does not rely on the estimate. The zone is one of the zones as they are for this command: zones_tested_are_the_configured_zones. Triggered: zone_is_triggered_exactly_when. -/
theorem ROSlean.CollisionMonitor.Proved.obstacle_inside_approach_zone_means_stop :
    ROSlean.CollisionMonitor.Spec.obstacle_inside_approach_zone_means_stop := sorry

/-- Provided the scan gives a list of obstacle points to test: if the estimate for a switched-on approach zone that has a shape is not a factor between 0 and 1 (it is above 1, negative, infinite or 'not a number'), or is zero, zero speed is called for. NOTES: An estimate that the command does not hand over for the zone counts as zero (zones_tested_are_the_configured_zones). Read from the code, not proved: the number an estimate stands for is taken with the program's own functions (sval64, F64.isFinite). -/
theorem ROSlean.CollisionMonitor.Proved.nonsense_estimate_means_stop :
    ROSlean.CollisionMonitor.Spec.nonsense_estimate_means_stop := sorry
