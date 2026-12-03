# Correctness

## What is proved here

- **twist_mux (`TwistMuxDecision`, `TwistMuxOverTime`, `TwistMuxCInterface`).** Exactly which
  command is passed on, for one message and over any sequence of messages; the decision depends
  only on the message history; the C functions the node calls give exactly the model's decision.
- **Collision monitor (`CollisionMonitorOutput`, `CollisionMonitorActionChoice`,
  `CollisionMonitorStops`).** Exactly when a command is answered, which action (stop, slowdown,
  approach, pass) is demanded, when it is published or withheld under `stop_pub_timeout`, and how
  the state changes.

## Open obligations (wanted, not proved)

- **Only the main theorems are named specs so far.** `SRC/LEAN/PROOF/ROSlean/` holds about 600
  checked theorems; the ones listed in `docs/THEOREMS.md` and `docs/collision_monitor/THEOREMS.md`
  beyond the central results and the property tables (approach zones, the Nav2 extension, the
  lifecycle and reachable-state invariants, traces of the collision monitor, the margin and
  geometry results, the C-interface equivalence of the collision monitor, the no-clock rule D15)
  are proved but not yet packaged as named specs here.
- **The C++ shims are not proved.** The ROS nodes are C++ programs that read parameters,
  subscribe to topics, read the clock, look up coordinate transforms, convert numbers and publish.
  The proofs are about the Lean core they call (`ROSleanCore`) and, for the C interface, about the
  exported functions the shims call. Everything the shims do is outside the proofs.
- **Equivalence with upstream is tested, not proved.** That the twist_mux model and the collision
  monitor model behave like upstream `twist_mux` and `nav2_collision_monitor` is checked by
  running both side by side (`docs/BENCHMARK.md`, `docs/collision_monitor/COMPARISON.md`).
- **Time moving forward is not assumed** by any spec; if the clock jumps back, expired sources can
  become live again (this is a property of the model, stated in `docs/THEOREMS.md`).
