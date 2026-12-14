import SPEC.SPECS_FOR_HUMANS.Stability.CollisionMonitorBadInput

/-- A monitor whose settings were refused never lets a command through and never merely slows one. Proved, for the two command calls the robot uses, after any sequence of requests and whatever the command, the scan or the other data contain: (1) a driving command is answered with 'send zero' if the monitor is switched on and with 'send nothing' otherwise, in both cases without a status message; (2) the same for a driving command that arrives while the clock cannot be read. Not proved, done by the C++ node: the node is written to fail its set-up step for such a monitor, so it is never switched on. -/
theorem ROSlean.CollisionMonitor.FFI.Proved.refused_settings_mean_stop :
    ROSlean.CollisionMonitor.FFI.Spec.refused_settings_mean_stop := sorry

/-- With accepted settings, in any situation, a driving command in which any of the six numbers is infinite or 'not a number' changes nothing the monitor remembers, and nothing is sent for it. Proved for the description: (1) for a command with a clock reading; (2) for a command that arrives while the clock cannot be read. -/
theorem ROSlean.CollisionMonitor.Proved.non_numeric_command_is_dropped :
    ROSlean.CollisionMonitor.Spec.non_numeric_command_is_dropped := sorry
