# Stability

Broken or unreasonable input never makes the software misbehave.

## What is proved here

- **Collision monitor bad input (`CollisionMonitorBadInput`).** A monitor whose settings were
  refused only ever answers with a stop, and a driving command that is not made of numbers is
  dropped.
- Proved too, as further specs ([`SPEC/FURTHER_SPECS/Stability`](../../FURTHER_SPECS/Stability)):
  what the twist mux does with priorities and time limits that are out of range
  (`TwistMuxSettings`); that unusable settings are refused as a whole, and exactly which values
  are refused; that faulty laser readings and points far away never change a decision.
- The model's functions are total: Lean accepts them without `partial` or `unsafe`. This is a
  property of the definitions, not a named spec.

`non_numeric_command_is_dropped` is one of the promoted specs: the further spec
`faulty_readings_are_ignored` is proved from it, and it is the simplest statement of what happens to one command ([`SRC/LEAN/README.md`](../../../README.md)).

## Not proved here (open obligations)

- **The nodes never crash and never run out of memory.** The C++ nodes, the Lean runtime and ROS
  are outside the proofs; what is proved is that the Lean core is total.
- **The published velocity is no larger than the command.** The core hands the C++ node a ratio
  below 1, which is proved; the multiplication of the command by it in `double` is trusted
  ([`docs/collision_monitor/differences.md`](../../../../../docs/collision_monitor/differences.md), "What is trusted").
- **One event at a time.** The proofs take events in order; that no two callbacks are in the Lean
  core at once is ensured by the node's executor or callback group, not proved.

## What the proofs trust

The Lean compiler and runtime; the C++ nodes around the core (`ros/`), which read parameters, the
clock and transforms and publish what the core decides; the declared C signatures of the exported
functions; ROS, tf2 and the middleware. No `@[extern]`, `@[implemented_by]`, `unsafe` or `opaque`
code, no `native_decide`, and no axioms beyond Lean's `propext`, `Classical.choice` and
`Quot.sound`. The full list of trusted parts is in
[`docs/collision_monitor/differences.md`](../../../../../docs/collision_monitor/differences.md)
("What is trusted"); a summary is in [PROVED.md](../../../../../PROVED.md).
