# Upstream's own tests, run on the ROSlean nodes

The two upstream packages come with tests of their own. This document lists
every one of them and says what became of it here: rewritten and run on the
ROSlean node, rewritten with a change, or not rewritten, with the reason.

Versions: twist_mux 4.5.0 and nav2_collision_monitor 1.3.12 (Nav2, Jazzy),
the versions of the binaries the other comparisons use. Both are under the
Apache License 2.0. No upstream test file is copied; the parameters, the
messages, the expected values and the tolerances are taken from them.

## How they are run

| Test (ctest name) | File | Runs on | Time |
| --- | --- | --- | --- |
| `upstream_units` | `ros/roslean_collision_monitor/test/upstream_units.cpp` | the shim's headers and the Lean core, no ROS | under a second |
| `upstream_own_tests` | `ros/roslean_collision_monitor/test/upstream_node_tests.py` | upstream's binary | 2 min, `long` |
| `roslean_upstream_own_tests` | the same file, `--roslean` | the ROSlean node | 2 min, `long` |
| `upstream_system_test` | `ros/roslean_twist_mux/test/upstream_system_test.py` | both multiplexers, side by side | 15 s |

```sh
pixi run upstream-tests            # all four
```

**Why the rewritten tests also run on upstream.** A rewritten test is only
worth something if it still says what upstream's test said. Upstream's binary
passing the rewritten test is the check of that. A test that had to be
changed (a scan in place of a range sensor, say) is run in its changed form
on both nodes, so the changed expectations are confirmed by upstream too.

## Why none could be taken as it is

- **nav2_collision_monitor.** Its tests are gtest programs linked against the
  package's library. They construct `CollisionMonitor`, `Polygon`, `Circle`,
  `Scan` in the test process and read their members (`getPolygon`,
  `getMinPoints`, `getData`, `sources_`). The ROSlean node has none of these
  classes: the decisions are in Lean behind a C interface, and the node is
  one file. So a test that reads a member checks instead what that member
  makes the node do (the polygon it publishes, its answer to a command, the
  state message), and a test of a pure function is run on the function that
  computes the same here.
- **Wall clock.** Upstream's tests sleep and poll. The rewritten ones run
  under simulated time like the rest of the harness: where upstream sleeps,
  the clock is advanced.
- **twist_mux.** The only test upstream registers is of a helper script (see
  below). Its system test is not registered and cannot pass as written.

## twist_mux

| Upstream test | Here |
| --- | --- |
| `system.test.py`: `test_empty` | `upstream_system_test`, `test_empty` |
| `system.test.py`: `test_basic` | `upstream_system_test`, `test_basic` |
| `system.test.py`: `test_basic_with_priorities` (commented out; live in the ROS 1 original `system_blackbox.py`) | `upstream_system_test`, `test_basic_with_priorities` |
| `test_joystick_relay.py` (8 tests; the only file upstream's CMakeLists registers) | **Not rewritten.** It tests `joystick_relay.py`, a helper script that ROSlean does not reimplement: the overlay package installs a forwarder that starts upstream's script unchanged |
| `rate_publishers.py`, `system_config.yaml`, `system.test` | Support files. The configuration is used as it is |

`system.test.py` as it stands does not test the node: its subscriber is in
the namespace `ns`, where the node does not publish; it sends `Twist` while
the node expects `TwistStamped` unless `use_stamped` is false; `test_empty`
catches its own failure; `tearDown` shuts the context down after the first
test. Taken from it: what each test sends and what it expects. Every decision
of both nodes is checked (25 in the priority test), not a sample of the
output.

## nav2_collision_monitor

76 upstream tests in six files. 44 are rewritten: 31 unchanged in substance,
8 with a change that is stated, and 5 (the source tests) for the laser scan
only. 32 are not rewritten.

"Unit" is `upstream_units`; "node" is `upstream_node_tests.py`. The reasons
refer to docs/collision_monitor/SPEC.md, "Excluded features" and "Deliberate
differences".

### `kinematics_test.cpp` (2)

| Upstream test | Here |
| --- | --- |
| `testTransformPoints` | Unit, on `approach.hpp` (`transform_points`). As upstream |
| `testProjectState` | Unit, on `approach.hpp` (`project_state`). As upstream |

### `collision_monitor_node_test.cpp` (20)

| Upstream test | Here |
| --- | --- |
| `testProcessStopSlowdownLimit` | Node. **Changed:** the `limit` zone is left out; the command of step 2 passes. The slowdown, stop and release steps are upstream's |
| `testProcessApproach` | Node. As upstream |
| `testProcessApproachRotation` | Node. **Changed:** the arc of points of upstream's range sensor comes from a laser scan |
| `testCrossOver` | Node. **Changed:** one laser scan in place of a point cloud and a range sensor |
| `testSourceTimeout` | Node. **Changed:** the one source is the silent one (upstream: one of two) |
| `testSourceTimeoutOverride` | Node. **Changed** likewise: with `source_timeout: 0` the silent source does not stop the robot; then the scan arrives and the answer is upstream's |
| `testCeasePublishZeroVel` | Node. As upstream |
| `testPolygonNotEnabled`, `testSourceNotEnabled` | Node. **Changed, and a difference:** upstream switches `enabled` off while the node runs. The ROSlean node rejects that (ND8) and keeps stopping; this is checked. The same switch made in the parameter file is checked on both |
| `testProcessNonActive` | Node. As upstream |
| `testIncorrectPolygonType`, `testIncorrectSourceType`, `testPolygonsNotSet`, `testSourcesNotSet` | Node. As upstream: `configure` fails |
| `testToggleService` | **Not rewritten:** no `~/toggle` (ND8). Checked instead: the service is absent |
| `testPolygonSource` | **Not rewritten:** a source of type `polygon` |
| `testCollisionPointsMarkers` | **Not rewritten:** no collision point markers (ND9) |
| `testVelocityPolygonStop`, `testVelocityPolygonStopGlobalHeight` | **Not rewritten:** velocity polygons; point cloud |
| `testSourceAssociatedToPolygon` | **Not rewritten:** several sources, `sources_names` |

### `polygons_test.cpp` (27)

| Upstream test | Here |
| --- | --- |
| `testPolygonGetStopParameters` | Node. The getters become: the published polygon, the state message, one point does not trigger and two do |
| `testPolygonGetSlowdownParameters`, `testPolygonGetApproachParameters`, `testCircleGetParameters` | Node. The getters become the answer to a command |
| `testPolygonUndeclaredActionType`, `testPolygonUndeclaredPoints`, `testPolygonIncorrectActionType`, `testPolygonIncorrectPoints1`, `testPolygonIncorrectPoints2`, `testPolygonInvalidPointsString`, `testCircleUndeclaredRadius` | Node. As upstream: `configure` fails |
| `testPolygonMaxPoints` | Node, upstream only. **A difference:** the ROSlean node refuses `max_points` (D10); the refusal is checked |
| `testPolygonTopicUpdate`, `testPolygonTopicUpdateIncorrectFrame`, `testPolygonFootprintUpdate` | Node. Whether the shape is set is seen in whether the zone acts |
| `testPolygonTopicUpdateDifferentFrame` | Node. The vertices after each transform are located by points 5 cm inside and outside an edge (the node publishes such a zone in the message's frame, so the published polygon does not show them) |
| `testPolygonPublish`, `testPolygonDefaultVisualize` | Node. As upstream |
| `testPolygonGetPointsInside`, `testPolygonGetPointsInsideEdge`, `testCircleGetPointsInside` | Unit, twice each: on `approach.hpp` (`points_inside`, the simulation's test in `double`) and on the Lean core, whose count is read off its decisions |
| `testPolygonGetCollisionTime` | Unit, on `approach.hpp` (`collision_time`). As upstream, including the expected value `45 / 180 * M_PI`, which is 0 |
| `testPolygonSourceInvalidAssociation` | Node. **Changed:** one source and a `sources_names` that names a second (upstream: three and a fourth) |
| `testPolygonGetLimitParameters` | **Not rewritten:** the `limit` action |
| `testCircleTopicUpdate` | **Not rewritten:** a radius that arrives on a topic (ND12) |
| `testPolygonSourceDefaultAssociation`, `testPolygonSourceAssociation` | **Not rewritten:** several sources |

### `sources_test.cpp` (6)

Each upstream test exercises four source types at once. The scan's part is
rewritten; the point cloud's, the range sensor's and the polygon source's are
not (those source types are not provided).

| Upstream test | Here |
| --- | --- |
| `testGetData` | Unit: the four points, on `transforms.hpp` (`scan_points`). Node: the node acts on a point where upstream expects point 0 and not where it would be without the transform |
| `testGetOutdatedData` | Node: a scan older than the timeout stops the robot, "invalid source" |
| `testIncorrectFrameData` | Node: no transform at the scan's time, the same |
| `testIncorrectData` | Unit (the core's range check) and node |
| `testIgnoreTimeShift` | Node: `base_shift_correction: false` |
| `testPointCloudMinRange` | **Not rewritten:** point cloud |

### `velocity_polygons_test.cpp` (7)

**None rewritten:** velocity polygons are not provided
(`testVelocityPolygonGetStopParameters`,
`testVelocityPolygonGetSlowdownParameters`, `testVelocityPolygonParameters`,
`testHolonomicVelocityPolygonParameters`,
`testVelocityPolygonOutOfRangeVelocity`,
`testVelocityPolygonVelocitySwitching`,
`testVelocityPolygonHolonomicVelocitySwitching`).

### `collision_detector_node_test.cpp` (14)

**None rewritten:** they test another node of the package, the collision
detector, which only reports and does not change the velocity. ROSlean has no
counterpart.

### What stands in for the tests that are not rewritten

For each excluded feature the configuration of the upstream tests that need
it is run on both nodes (`config-...` in `upstream_node_tests.py`): upstream
must configure and activate, the ROSlean node must fail `configure`. That is
the property the SPEC promises for an excluded feature: refused at
configuration, never silently ignored. Eight configurations: `limit`, the
three source types, two sources, a velocity polygon, `sources_names`, a
dynamic radius. Not covered this way: the toggle service and the markers
(nothing to configure), and the collision detector.

## Results

On macOS (arm64), 2026-12-04:

- `upstream_units`: 29 checks, all pass.
- `upstream_own_tests` (upstream's binary): 111 checks, all pass.
- `roslean_upstream_own_tests`: 117 checks, all pass. 12 of them are the
  expected differences: D1 (the eight configurations), D10 (`max_points`),
  ND8 (run-time parameters twice, the toggle service).
- `upstream_system_test`: 3 tests, both nodes give the expected decisions.

No test showed a difference from upstream that the SPEC does not already
state.

## What this adds, and what it does not

Upstream's tests are few and coarse next to the scenario suites and the
random differential tests of this repository: tolerances of 10⁻⁵, or of a
whole simulation step for `approach`; no point near a zone boundary; no
timeout boundary. They add no precision. What they add is independence: the
expectations were written by upstream's authors, not derived from reading
upstream's source or from observing its binary, as everything else here is.
