import SPEC.SPECS_FOR_HUMANS.Correctness.CollisionMonitorDecision

/-- The monitor's answer to a driving command follows one exact rule. The setup has the monitor switched on, the command consisting of ordinary numbers, and the scan data as a list of obstacle points (also an empty one). (1) It lets the command through unchanged exactly when no stop zone is triggered and no zone demands a factor below 1. (2) It slows the command by a zone's factor exactly when no stop zone is triggered, that zone is a triggered slowdown zone whose factor is below 1, no zone of either kind (slowdown or approach) demands a smaller factor, and no earlier zone demands the same. (3) It limits the command by an approach zone's factor exactly when no stop zone is triggered, that approach zone demands that factor, the factor is below 1, no zone of either kind demands a smaller one, and no earlier zone demands the same. (4) It orders a stop on behalf of a zone exactly when \ that zone is the first triggered stop zone in the list. (5) It orders a stop for unusable scan data exactly when the scanner is enabled with a time limit above 0, and there is no scan, the scan is too old, or the command hands over no positions, or not exactly one for each reading of the stored scan. The one exception to all five: an answer that amounts to zero speed is held back (no speed decision is sent; a status message may still be: answer_for_one_command (3)) once zero speed has been called for continuously for longer than the configured stop-repeat time. -/
theorem ROSlean.CollisionMonitor.Proved.answer_rule :
    ROSlean.CollisionMonitor.Spec.answer_rule := sorry

/-- A zone is triggered by a list of points exactly when it is switched on, has a shape, and at least its set number of the points lie inside that shape. -/
theorem ROSlean.CollisionMonitor.Proved.zone_is_triggered_exactly_when :
    ROSlean.CollisionMonitor.Spec.zone_is_triggered_exactly_when := sorry

/-- For one command in any situation: if the monitor is switched on, the command consists of ordinary numbers, the scan data is usable and a stop zone is triggered, then a stop is called for, naming the first triggered stop zone. While the monitor is switched on and the command consists of ordinary numbers, any stop that is called for, whether by a zone or for unusable scan data, is sent, unless zero speed has already been called for longer than the stop-repeat time; then, and only then, it is held back. -/
theorem ROSlean.CollisionMonitor.Proved.stop_for_one_command :
    ROSlean.CollisionMonitor.Spec.stop_for_one_command := sorry

/-- For any single event in any situation: whatever speed decision the monitor sends is the unchanged command, a stop, a slowdown by the factor configured for the zone it names, or an approach limit belonging to an approach zone, and every such factor is strictly below 1. -/
theorem ROSlean.CollisionMonitor.Proved.never_speeds_up_for_one_event :
    ROSlean.CollisionMonitor.Spec.never_speeds_up_for_one_event := sorry

/-- For one command in any situation with usable scan data: if a slowdown zone with a factor below 1 is triggered, the decision is a stop, or a slowdown or approach limit with a factor no larger than that; the factor chosen is then the smallest demanded by any zone, named after the first zone that demands it. -/
theorem ROSlean.CollisionMonitor.Proved.slowdown_is_strong_enough_for_one_command :
    ROSlean.CollisionMonitor.Spec.slowdown_is_strong_enough_for_one_command := sorry

/-- For one command in any situation: if the monitor is switched on, the command consists of ordinary numbers, the scan data is usable, no zone is triggered and every approach zone is told 'no collision expected', then the decision is to let the command through. A command that is not zero is then always sent unchanged ('unchanged' here means: its forward, sideways and turning speeds); a command that is itself zero is sent too, unless zero speed has already been called for longer than the stop-repeat time. A command is zero when its forward, sideways and turning speeds are all zero (zero_means_plus_or_minus_zero); its other three components do not count. -/
theorem ROSlean.CollisionMonitor.Proved.clear_surroundings_for_one_command :
    ROSlean.CollisionMonitor.Spec.clear_surroundings_for_one_command := sorry
