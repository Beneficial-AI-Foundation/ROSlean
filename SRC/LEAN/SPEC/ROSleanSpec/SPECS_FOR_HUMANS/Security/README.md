# Security

For these ROS nodes, *security* means that missing, stale, malformed or out-of-range input can
not make a node let through a command it should block.

## What is proved here

- **twist_mux locks (`TwistMuxLocks`).** A lock (such as an emergency stop) cannot be bypassed by a
  lower-priority source, and a lock whose sender has gone silent for longer than its timeout
  counts as locked (fails safe).
- **Collision monitor, bad input (`CollisionMonitorBadInput`).** No scan, a scan older than the
  timeout, missing coordinate transforms, or a wrong number of positions make the monitor demand a
  stop; a command with an infinite or "not a number" value gets no answer and changes nothing;
  invalid laser readings never change a decision; which readings count is decided by the stored
  scan alone.

## Open obligations (wanted, not proved)

- **Nobody can connect to the node from outside, and it talks to nothing but ROS topics.** Not
  stated, not proved. The nodes use ROS 2 (DDS) networking by design; the C++ shims decide what
  is subscribed and published.
- **A source that is disabled or has timeout 0 is fail-open** (upstream's behaviour, kept): then a
  missing transform does not stop the robot (`evaluate_ne_stopSource_of_off`,
  `sourcePoints_of_no_transform_timeout_zero`, which state exactly this).
- **The C++ shims are not proved.** The ROS nodes are C++ programs that read parameters,
  subscribe to topics, read the clock, look up coordinate transforms, convert numbers and publish.
  The proofs are about the Lean core they call (`ROSleanCore`) and, for the C interface, about the
  exported functions the shims call. Everything the shims do is outside the proofs.
- **Equivalence with upstream is tested, not proved.** That the twist_mux model and the collision
  monitor model behave like upstream `twist_mux` and `nav2_collision_monitor` is checked by
  running both side by side (`docs/BENCHMARK.md`, `docs/collision_monitor/COMPARISON.md`).
