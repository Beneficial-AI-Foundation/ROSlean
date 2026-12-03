# Stability

For these nodes, *stability* means bounds: the collision monitor never makes the robot faster,
and more obstacles never make it less cautious.

## What is proved here

- **Collision monitor, speed limits (`CollisionMonitorSpeedLimits`).** Whatever the monitor
  publishes is the command unchanged, a stop, or the command scaled by a ratio from 0 up to but not
  including 1; the ratio is at most that of every triggered zone; more sensor points or readings
  never lift a stop or weaken a slowdown.
- The model's functions (`step`, `run`, the point conversions) are total: Lean accepts them without
  `partial` or `unsafe`. This is a property of the definitions, not a named spec.

## Open obligations (wanted, not proved)

- **The published velocity is no larger than the command.** The monitor hands the C++ shim a ratio
  below 1; that the IEEE-754 product `command × ratio` computed in C++ is no larger in magnitude
  than the command is trusted (T1 in `docs/collision_monitor/THEOREMS.md`), not proved.
- **The nodes never crash and never run out of memory.** Not proved: the C++ shims, the Lean
  runtime and ROS are outside the proofs.
- **The prediction of a collision for `approach` zones** is computed in C++ and trusted; what is
  proved is that whatever it claims, the published ratio stays below 1.
- **The C++ shims are not proved.** The ROS nodes are C++ programs that read parameters,
  subscribe to topics, read the clock, look up coordinate transforms, convert numbers and publish.
  The proofs are about the Lean core they call (`ROSleanCore`) and, for the C interface, about the
  exported functions the shims call. Everything the shims do is outside the proofs.
- **Equivalence with upstream is tested, not proved.** That the twist_mux model and the collision
  monitor model behave like upstream `twist_mux` and `nav2_collision_monitor` is checked by
  running both side by side (`docs/BENCHMARK.md`, `docs/collision_monitor/COMPARISON.md`).
