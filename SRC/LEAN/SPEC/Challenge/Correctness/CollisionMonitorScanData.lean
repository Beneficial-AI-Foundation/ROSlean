import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorScanData

/-- For one command in any situation, with the monitor switched on and the command made of ordinary numbers: if the scanner is enabled with a time limit above 0, and one of these holds: no scan is stored; the stored scan is older than the time limit (whatever positions the command carries); the command hands over no positions list, or its lengths differs from the number of scan readings stored; then a stop is called for and sent, unless zero speed has already been called for longer than the stop-repeat time. Two details, both as in the original: the time limit counts in whole nanoseconds, so a positive setting below one nanosecond counts as 0 and switches the check off; and a scan stamped in the future is not too old until its stamp plus the time limit has passed. -/
theorem ROSlean.CollisionMonitor.Proved.unusable_scan_data_for_one_command :
    ROSlean.CollisionMonitor.Spec.unusable_scan_data_for_one_command := sorry
