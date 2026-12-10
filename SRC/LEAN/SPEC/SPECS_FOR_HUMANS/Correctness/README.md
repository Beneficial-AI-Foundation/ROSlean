# Correctness

The two nodes decide what their descriptions say.

## What is proved here

- **Twist mux (`TwistMux`).** Exactly which command is passed on to the motors after any history
  of messages, its consequences (locks, fresher and stronger sources), and that the program that
  runs on the robot decides as the description does.
- **Collision monitor.**
  - `CollisionMonitorDecision`: when a command is let through, slowed down or stopped; when a
    zone is triggered, what a zone demands and which zones a command is tested against; and what follows for one command in any situation: a stop, a slowdown that is strong enough,
    never faster, and never more permissive with more obstacle points.
  - `CollisionMonitorScanData`: what happens with old, missing or unusable scan data, which
    obstacle points the zones are tested against, and what a new scan changes.
  - `CollisionMonitorApproachZones`: an approach zone's estimate can never make the monitor less
    safe.
  - `CollisionMonitorSwitchingOnAndOff`: switched off means silent; zones whose shape arrives
    while running.
  - `CollisionMonitorRepeatedStops`: how long a stop is repeated, and commands without a clock.
  - `CollisionMonitorGeometry`: rounding to millimetres does not lose an obstacle inside a circle
    or on a polygon's edge, what the inside test is, and how far rounding moves things.
  - `CollisionMonitorNumberFormats`: special values in the standard number formats are read as
    the standard prescribes.
  - `CollisionMonitorRunningProgram`: the compiled program fed raw data does what the description
    says after any sequence of requests, bytes laid out the agreed way are read as written,
    settings arrive intact, and an accepted time limit is the nanoseconds it stands for, up to
    rounding.

Eight specs here are promoted (a ninth is in Stability): the proofs of other specs use them, so
by the dependency graph alone they would be secondary. Six are `answer_for_one_command`,
`stop_for_one_command`, `slowdown_is_strong_enough_for_one_command`,
`command_while_switched_off_is_dropped`, `scan_changes_only_the_stored_scan` and
`after_the_clock_returns`, kept with the primary specs because they are the
simplest statements of what happens to one message. Two are the twist mux's `forwarding_rule`
and `running_program_follows_the_rule`, which the proofs of
`out_of_range_settings_behavior` and `emergency_lock_blocks_everything` use
([`SRC/LEAN/README.md`](../../../README.md), [`DEPENDENCY_GRAPH.md`](../../DEPENDENCY_GRAPH.md)).

## Not proved here (open obligations)

- **That the models behave like upstream `twist_mux` and `nav2_collision_monitor`.** The models
  are readings of the C++ sources, checked by running both nodes side by side, not proved
  ([`docs/twist_mux/BENCHMARK.md`](../../../../../docs/twist_mux/BENCHMARK.md),
  [`docs/collision_monitor/COMPARISON.md`](../../../../../docs/collision_monitor/COMPARISON.md)).
- **The approach simulation.** The time before a predicted collision is computed in C++ and
  handed to the core as a claim; what is proved is that no claim can make the monitor less safe,
  not that an approach zone slows the robot early enough.
- **The C++ nodes.** Reading parameters, the clock and transforms, converting numbers, calling the
  core once per message in order and publishing its decision are tested, not proved.
- **The clock.** No spec assumes that time runs forwards; if the clock jumps back, an expired
  source can become fresh again.

## What the proofs trust

The Lean compiler and runtime; the C++ nodes around the core (`ros/`); the declared C signatures of
the exported functions (checked against Lean's generated C at build time, except signedness of
`Int64`); the formula for the number an IEEE-754 bit pattern denotes; ROS, tf2 and the
middleware. No `@[extern]`, `@[implemented_by]`, `unsafe` or `opaque` code, no `native_decide`,
and no axioms beyond Lean's `propext`, `Classical.choice` and `Quot.sound`. The trusted parts
are listed in [`docs/collision_monitor/differences.md`](../../../../../docs/collision_monitor/differences.md)
("What is trusted") and summarized in [PROVED.md](../../../../../PROVED.md).
