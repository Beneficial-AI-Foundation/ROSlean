# Correctness

The two nodes decide what their descriptions say.

## What is proved here

- **Twist mux (`TwistMux`).** Exactly which command is passed on to the motors after any history
  of messages, its consequences (locks, fresher and stronger sources), and that the program that
  runs on the robot decides as the description does.
- **Collision monitor.**
  - `CollisionMonitorDecision`: when a command is let through, slowed down or stopped, and
    what follows for one command in any situation: a stop, a slowdown that is strong enough,
    never faster, and never more permissive with more obstacle points.
  - `CollisionMonitorScanData`: what happens with old, missing or unusable scan data.
  - `CollisionMonitorApproachZones`: an approach zone's estimate can never make the monitor less
    safe.
  - `CollisionMonitorSwitchingOnAndOff`: switched off means silent; zones whose shape arrives
    while running.
  - `CollisionMonitorRepeatedStops`: how long a stop is repeated, and commands without a clock.
  - `CollisionMonitorGeometry`: rounding to millimetres never loses an obstacle, and how far it
    moves things.
  - `CollisionMonitorNumberFormats`: special values in the standard number formats are read as
    the standard prescribes.
  - `CollisionMonitorRunningProgram`: the compiled program fed raw data does what the description
    says, and settings arrive intact.

Four specs here are promoted (a fifth is in Stability): `answer_for_one_command`,
`stop_for_one_command`, `slowdown_is_strong_enough_for_one_command` and
`command_while_switched_off_is_dropped`. The proofs of other specs use them, so by the dependency
graph alone they would be secondary. They are kept with the primary specs because they are the
simplest statements of what happens to one message
([`SRC/LEAN/README.md`](../../../README.md), [`DEPENDENCY_GRAPH.md`](../../DEPENDENCY_GRAPH.md)).

## Not proved here (open obligations)

- **That the models behave like upstream `twist_mux` and `nav2_collision_monitor`.** The models
  are readings of the C++ sources, checked by running both nodes side by side, not proved
  ([`docs/twist_mux/BENCHMARK.md`](../../../../../docs/twist_mux/BENCHMARK.md),
  [`docs/collision_monitor/COMPARISON.md`](../../../../../docs/collision_monitor/COMPARISON.md)).
- **The approach simulation** (T11). The time before a predicted collision is computed in C++ and
  handed to the core as a claim; what is proved is that no claim can make the monitor less safe,
  not that an approach zone slows the robot early enough.
- **The C++ nodes.** Reading parameters, the clock and transforms, converting numbers, calling the
  core once per message in order and publishing its decision are tested, not proved (T2 to T9).
- **The clock.** No spec assumes that time runs forwards; if the clock jumps back, an expired
  source can become fresh again.

## What the proofs trust

The Lean compiler and runtime; the C++ nodes around the core (`ros/`); the declared C signatures of
the exported functions (checked against Lean's generated C at build time, except signedness of
`Int64`); the formula for the number an IEEE-754 bit pattern denotes (T4); ROS, tf2 and the
middleware. No `@[extern]`, `@[implemented_by]`, `unsafe` or `opaque` code, no `native_decide`,
and no axioms beyond Lean's `propext`, `Classical.choice` and `Quot.sound`. The trusted parts T1
to T11 are listed in [`docs/collision_monitor/SPEC.md`](../../../../../docs/collision_monitor/SPEC.md)
("Where the velocity is computed") and summarized in [PROVED.md](../../../../../PROVED.md).
