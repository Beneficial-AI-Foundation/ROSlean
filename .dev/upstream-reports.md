# Reports for the upstream maintainers

Written on 2026-12-09. Untracked on purpose: a working list, not a project document.

- Line links are pinned to upstream's head on 2026-12-09: Nav2 `main` at `5417814`, `twist_mux` `rolling` at `a8225e2` (4.5.1).
- "Seen" means seen on the Jazzy binaries: `nav2_collision_monitor` 1.3.12 (macOS, RoboStack) and 1.3.14 (Linux, apt), `twist_mux` 4.5.x. Nothing was built or run on Nav2 `main`; there the code was read only.
- Nav2 does not accept AI-written tickets (maintainer's comment on [#6885](https://github.com/ros-navigation/navigation2/issues/6885); the PR template bans AI-written descriptions). These are fact sheets. Post them in your own words.
- "How found" says what our notes record about the origin of each item.

| # | Package | Kind | Title | How found |
| --- | --- | --- | --- | --- |
| 1 | Nav2 | Bug | A source message with a negative header stamp aborts the node | Random comparison test |
| 2 | Nav2 | Hardening | A `LaserScan` with unusable limits reads as free space | Writing the model for every input |
| 3 | Nav2 | Hardening | A `PolygonStamped` with a NaN vertex gives an arbitrary zone | Writing the model for every input |
| 4 | Nav2 | Hardening | Polygon parameters without range checks | Mixed, see the item |
| 5 | twist_mux | Issue | An input with `timeout: 0.0` that has never published blocks all lower priorities | Reading the source for the specification |
| 6 | twist_mux | Issue | Expiry is computed in floating-point seconds | Integer model compared with the binary |
| 7 | twist_mux | Discussion | Equal priorities, and tests for the arbitration rules | A proof obligation that refused upstream's example |

## Nav2: `ros-navigation/navigation2`, `nav2_collision_monitor`

### 1. Bug: a source message with a negative header stamp aborts the node

- `getData` passes `header.stamp` to `sourceValid(const rclcpp::Time &, ...)` ([`scan.cpp` L82](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/scan.cpp#L82), [`source.cpp` L181-L198](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/source.cpp#L181-L198)).
- The implicit conversion throws `std::runtime_error` ("cannot store a negative time point in rclcpp::Time") for `sec < 0`. Nothing catches it.
- The same call is in [`pointcloud.cpp` L116](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/pointcloud.cpp#L116), [`range.cpp` L86](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/range.cpp#L86) and [`costmap.cpp` L81](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/costmap.cpp#L81). Only the scan source was tried.
- Seen: a `LaserScan` stamped -1 s is accepted silently. The next velocity command ends the process with signal 6. The same with `sec = -1, nanosec = 2e9` and with `sec = -2^31`.
- Fix: check the stamp before the conversion and treat the source as invalid.
- Ours: scenario `negative-stamp` in `ros/roslean_collision_monitor/test/scenario.py`; fault cases `negative-stamp`, `negative-stamp-nanosec`. Difference D8.
- How found: by the random comparison test (`random_diff.py`), not by reading. The conversion that throws is implicit.

### 2. Hardening: a `LaserScan` with unusable limits reads as free space

- A reading is kept only if `range_min <= r <= range_max`. The limits are not checked ([`scan.cpp` L93-L94](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/scan.cpp#L93-L94)).
- With a NaN limit, `range_min > range_max`, both limits 0 (the message default) or empty `ranges`, the scan yields zero points and `getData` returns `true`.
- The node stops only when `getData` returns `false` ([`collision_monitor_node.cpp` L450-L460](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/collision_monitor_node.cpp#L450-L460)). The command passes and nothing is logged.
- Seen: stop circle of 0.5 m, `min_points: 1`, 360 readings at 0.2 m, command 0.5 m/s.

  | Scan | `cmd_vel_out` |
  | --- | --- |
  | limits 0.05 / 30 | 0.0 |
  | `range_max` NaN | 0.5 |
  | `range_min` 30, `range_max` 0.05 | 0.5 |
  | both limits 0 | 0.5 |
  | `ranges` empty | 0.5 |

- How realistic: not very. `rplidar_ros`, `sllidar_ros2` and `urg_node` set sensible limits. The plausible source is a hand-written driver that leaves the limits at 0, or a filter that empties the scan.
- Fix: return `false` when the limits are not finite, when `range_max <= range_min`, or when `ranges` is empty.
- Leave alone: scans whose readings are all NaN or `+inf` (REP 117, `laser_filters`). Rejecting those is what broke the `Range` source in #6669.
- Ours: `.dev/findings/nan_values_issue.md`.
- How found: while writing down what the model does with every scan, including broken ones. Then confirmed on the binary.

### 3. Hardening: a `PolygonStamped` with a NaN vertex gives an arbitrary zone

- `updatePolygon(msg)` rejects fewer than three points and otherwise stores every vertex ([`polygon.cpp` L610-L650](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L610-L650)).
- In the crossing test the two edges at a NaN vertex never toggle the result ([`geometry_utils.hpp` L218-L228](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_util/include/nav2_util/geometry_utils.hpp#L218-L228)). The zone becomes the half-open region of the remaining edges.
- Seen: a stop zone with `polygon_sub_topic`, intended shape the square (1,1), (1,-1), (-1,-1), (-1,1), command 0.5 m/s.

  | NaN vertex | Reading 0.5 m ahead (inside) | Reading 5 m behind (outside) |
  | --- | --- | --- |
  | 4th vertex `(NaN, 1)` | 0.0 | 0.0 |
  | 1st vertex `(NaN, 1)` | 0.5 | 0.0 |
  | none (control) | 0.0 | 0.5 |

- Fix: reject a message with a non-finite coordinate, as for fewer than three points.
- Ours: `.dev/findings/polygon_nan_vertex.md`, scenario `polygon-topic-nan`. Difference ND6.
- How found: the model holds vertices as integers, so it had to say what a NaN vertex means. The first description of upstream ("the zone is blind") was wrong and was corrected by a review that read the crossing test.

### 4. Hardening: polygon parameters without range checks

All are read in `getCommonParameters` ([`polygon.cpp` L447-L488](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L447-L488)).

- **`simulation_time_step <= 0`.** The loop `for (time = 0.0; time <= time_before_collision_; time += simulation_time_step_)` ([L374](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L374)) does not end unless a collision is found. The velocity callback does not return. Read in the source only, not tried.
- **`time_before_collision: 0.0`.** `collision_time / time_before_collision` is `0.0 / 0.0` ([`collision_monitor_node.cpp` L626-L630](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/collision_monitor_node.cpp#L626-L630)). `Velocity::operator<` is false for a NaN ([`types.hpp` L34-L39](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/include/nav2_collision_monitor/types.hpp#L34-L39)). The zone never acts. Seen: 0.5 m/s passes with a reading inside the footprint.
- **`slowdown_ratio < 0`.** `velocity * ratio` ([L573-L576](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/collision_monitor_node.cpp#L573-L576)). Seen: -0.5 reverses the command at half speed.
- **`min_points <= 0`.** Accepted at configuration ([L447](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L447)). Seen: the zone triggers on every usable scan, also one without points. The run-time update clamps to 1 ([L680](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L680)), so the two paths disagree. The clamp was read on `main` only.
- Fix: fail configuration unless both times are finite and positive, the ratio is in [0, 1], and `min_points >= 1`.
- Ours: `.dev/findings/approach_degenerate_parameters.md`; scenarios `approach-zero-horizon`, `approach-negative-horizon`, `ratio-negative`, `min-points-zero`. Differences D5, ND15.
- How found:
  - The two approach times: reading the source when the model needed a bound on the number of simulation steps.
  - The negative ratio: the theorem "the node never amplifies a command" is false with it, which is why our node refuses it.
  - `min_points`: black-box probing of the binary. The disagreement with the run-time clamp: reading `main` on 2026-12-09.

### In passing, not a report of its own

After the `shutdown` transition from `active`, the 1.3.12 binary keeps answering commands. `on_shutdown` on `main` is still only a log line and does not clear `process_active_` ([L202-L207](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/collision_monitor_node.cpp#L202-L207)). Nav2's lifecycle manager never takes that path. Not run on `main`.

## twist_mux: `ros-teleop/twist_mux`

### 5. Issue: an input with `timeout: 0.0` that has never published blocks all lower priorities

- `hasExpired()` is false whenever the timeout is 0, and `stamp_` starts at 0 ([`topic_handle.hpp` L85](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/include/twist_mux/topic_handle.hpp#L85), [L109-L113](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/include/twist_mux/topic_handle.hpp#L109-L113)).
- Such an input is unmasked from start-up, and `hasPriority` selects it over every input of lower priority ([`twist_mux.cpp` L212-L222](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/src/twist_mux.cpp#L212-L222)).
- Nothing from the lower inputs is forwarded, although the higher topic has no publisher.
- Seen on the binary: scenario step "mid suppressed by never-heard sticky (timeout 0)" in `ros/roslean_twist_mux/test/scenario.py`.
- Fix: a "received at least once" flag, or a sentence in the documentation.
- How found: reading the source to write the specification (`.dev/twist_mux/SPEC.md`, R5).

### 6. Issue: expiry is computed in floating-point seconds

- `hasExpired()` computes `now().seconds() - stamp_.seconds() > timeout_.seconds()` ([`topic_handle.hpp` L109-L113](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/include/twist_mux/topic_handle.hpp#L109-L113)).
- At Unix-scale times an input can expire a few hundred nanoseconds early or late.
- Under simulated time with a ticking clock, hits exactly at the boundary are ordinary. With a timeout of 0.1, 0.3 or 0.7 s the strict `>` acts as `>=` for some stamps, and the input expires one tick early. With stamp 0.6 s, clock 1.1 s and timeout 0.5 s it expires as well.
- The clock is also read again for every handle inside one callback.
- Fix: read `now()` once per callback and compare durations: `(now - stamp_) > timeout_`.
- Ours: `docs/twist_mux/differences.md`, D2 and D4, "Extent of D2".
- How found: the model keeps time in integer nanoseconds. The comparison with the binary at exact boundaries disagreed, and the disagreement was reproduced bit for bit by emulating `double(ns) / 1e9`.

### 7. Discussion: equal priorities, and tests for the arbitration rules

- On a tie the first unmasked handle in the list wins, because the comparison is strict ([`twist_mux.cpp` L212-L220](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/src/twist_mux.cpp#L212-L220)).
- The list order comes from `list_parameters` ([L155](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/src/twist_mux.cpp#L155)). In practice that is the byte order of the names, not the order in the YAML file.
- In the shipped [`twist_mux_topics.yaml`](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/config/twist_mux_topics.yaml) `joystick` and `tablet` are both 100, so `joystick` wins while both are live. This is not documented.
- Only `test_joystick_relay.py` is registered ([`CMakeLists.txt` L65-L68](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/CMakeLists.txt#L65-L68)). `system.test.py` is not run.
- Offer: our black-box suite in `ros/roslean_twist_mux/test/` (fixed scenarios with exact boundaries, and a randomised comparison). It fits their open issue #33, "Set up CI".
- How found: an early version of the model carried a proof that priorities are distinct. It refused upstream's own example configuration, which led to reading how ties are decided.

### A comment, not a new issue

A missing or wrongly typed parameter (`timeout: 0`, `priority: 10.0`) throws out of `main` and the process aborts with SIGABRT ([`twist_mux_node.cpp` L39-L52](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/src/twist_mux_node.cpp#L39-L52), [`params_helpers.hpp` L65](https://github.com/ros-teleop/twist_mux/blob/a8225e2d9bf0171aac447c246376f0981defd17b/include/twist_mux/params_helpers.hpp#L65)). Their open issues #16 and #57 cover it.

## Not to report

- **Fixed on Nav2 `main` already.** A topic zone without a shape now stops ([#6680](https://github.com/ros-navigation/navigation2/pull/6680), backported to Lyrical). A footprint whose pose lookup fails is cleared and the robot stops ([`polygon.cpp` L251-L256](https://github.com/ros-navigation/navigation2/blob/541781492dec8552d2ef4cdc0ce3a1df209cbbae/nav2_collision_monitor/src/polygon.cpp#L251-L256)); Jazzy and Kilted still use the untransformed vertices, so a backport request is the only possible ask. Transform age appears to be covered by `transform_staleness_threshold` ([#6320](https://github.com/ros-navigation/navigation2/issues/6320)).
- **Documented or by design.** The node publishes only in answer to a command. `source_timeout: 0` switches off the transform check too. Non-finite commands are ignored. A fixed polygon needs four points.
- **Not theirs.** A negative `/clock` message aborts the process in `rclcpp`'s clock thread.
- **Too small.** Undefined behaviour for NaN or huge timeouts in both packages, the 32-bit read of priorities, the nanosecond lost in the double conversion of `source_timeout`, a zone named `invalid source`.
