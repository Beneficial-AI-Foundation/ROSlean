import SPEC.SPECS_FOR_HUMANS.Correctness.TwistMux

/-- After any history since start-up, a command from a source is passed on to the motors exactly when three things hold. (1) The source is one of the configured sources and its priority is above zero. (2) No engaged lock has a priority above the source's. (A lock is engaged if its latest message said 'on', or if it has a time limit and has been silent for longer than that.) (3) Every other source that is still fresh has a lower priority, or the same priority and a later place in the list of sources. (A source is fresh if it has no time limit, or its latest command is no older than its time limit.) NOTES: Priorities are those in use: one set above 255 counts as 255, a negative one as 0 (settings_are_kept_as_given_within_limits). A source or lock that has not sent anything yet counts as having last spoken at clock time 0, and such a lock's latest message as 'off'. So on a clock that shows the date, a lock with a time limit of, say, a few seconds is engaged from start-up until its first message arrives. -/
theorem ROSlean.Mux.Proved.forwarding_rule :
    ROSlean.Mux.Spec.forwarding_rule := sorry

/-- A lock blocks every source whose priority (as in use, capped at 255) is below the lock's, in two cases: when the lock's latest message said 'on', however long ago that was; and when the lock has a time limit and has been silent for longer than that (so a lock whose sender has died blocks too). No lock blocks a source set to 255 or more (out_of_range_settings_behavior). -/
theorem ROSlean.Mux.Proved.lock_blocks_weaker_sources :
    ROSlean.Mux.Spec.lock_blocks_weaker_sources := sorry

/-- If the latest message of a lock said 'on', and every source was set up with a priority below that lock's and below 255, the running program passes nothing at all on to the motors. NOTE: Unlike other properties, this one is not on the function `step`, but on a lower-level `muxForward`. While in principle every property could be stated on the level of `muxForward`, we decided against it for readability. The connection between `step` and `muxForward` is established in `running_program_follows_the_rule`. -/
theorem ROSlean.Mux.Proved.emergency_lock_blocks_everything :
    ROSlean.Mux.Spec.emergency_lock_blocks_everything := sorry

/-- A command is not passed on while another source with a higher priority is still fresh, or while a source with the same priority that comes earlier in the list of sources (the set-up order, see settings_are_kept_as_given_within_limits) is still fresh. NOTES: Priorities are those in use, capped at 255: two sources set to 255 or more count as having the same priority, and the one later in the list is not passed on while the earlier one is fresh. -/
theorem ROSlean.Mux.Proved.stronger_fresh_source_wins :
    ROSlean.Mux.Spec.stronger_fresh_source_wins := sorry

/-- Set the twist mux up with any set-up calls, then let it receive any messages. The decision the running program reports for a command is exactly the decision of the rule (forwarding_rule). -/
theorem ROSlean.Mux.Proved.running_program_follows_the_rule :
    ROSlean.Mux.Spec.running_program_follows_the_rule := sorry
