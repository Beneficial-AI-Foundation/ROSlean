# Stability

Broken or unreasonable input never makes the software misbehave.

## What is proved here

- **Twist mux settings (`TwistMuxSettings`).** Priorities and time limits that make no sense
  (zero or negative) are made harmless, and no priority in use is ever above 255.
- **Collision monitor bad input (`CollisionMonitorBadInput`).** Unusable settings are refused as a
  whole, and a monitor whose settings were refused only ever answers with a stop. Faulty laser
  readings, driving commands that are not numbers, points far away and malformed raw data never
  change a decision.
- The model's functions are total: Lean accepts them without `partial` or `unsafe`. This is a
  property of the definitions, not a named spec.

`non_numeric_command_is_dropped` (section "One command at a time, in any situation") is one of the
promoted specs: `faulty_readings_are_ignored` and `non_numeric_command_leaves_no_trace` are proved
from it, but they speak of whole runs, and it is the simplest statement of what happens to one
command ([`SRC/LEAN/README.md`](../../../README.md)).

## Not proved here (open obligations)

- **The nodes never crash and never run out of memory.** The C++ nodes, the Lean runtime and ROS
  are outside the proofs; what is proved is that the Lean core is total.
- **The published velocity is no larger than the command.** The core hands the C++ node a ratio
  below 1, which is proved; the multiplication of the command by it in `double` is trusted (T1 in
  [`docs/collision_monitor/SPEC.md`](../../../../../docs/collision_monitor/SPEC.md)).
- **One event at a time.** The proofs take events in order; that no two callbacks are in the Lean
  core at once is ensured by the node's executor or callback group, not proved (T10).

## What the proofs trust

The Lean compiler and runtime; the C++ nodes around the core (`ros/`), which read parameters, the
clock and transforms and publish what the core decides; the declared C signatures of the exported
functions; ROS, tf2 and the middleware. No `@[extern]`, `@[implemented_by]`, `unsafe` or `opaque`
code, no `native_decide`, and no axioms beyond Lean's `propext`, `Classical.choice` and
`Quot.sound`. The full list of trusted parts, T1 to T11, is in
[`docs/collision_monitor/SPEC.md`](../../../../../docs/collision_monitor/SPEC.md); a summary is in
[PROVED.md](../../../../../PROVED.md).
