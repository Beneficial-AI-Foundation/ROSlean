# Collision monitor: an `approach` footprint whose pose lookup fails is used in the wrong frame

A note on a hardening opportunity in `nav2_collision_monitor`. It concerns zones with `action_type: approach` and `footprint_topic`, which is the one zone of Nav2's default configuration.

**Status: read in the source and seen on the binary.** Read at tag `1.3.12` (`6be3614`, Jazzy) on 2026-11-30; observed on `nav2_collision_monitor` 1.3.12 (Jazzy, RoboStack, macOS arm64) on 2026-12-01, section "Seen on the binary" below.

## What happens

At each command `Polygon::updatePolygon` asks the footprint subscriber for the footprint in the robot's frame and stores what comes back as the zone's shape, without reading the return value ([`polygon.cpp` L179-L198](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/polygon.cpp#L179-L198)).

`FootprintSubscriber::getFootprintInRobotFrame` first copies the newest message's vertices into the output vector, then looks up the robot's pose in the message's frame at the message's stamp, and returns `false` if that fails ([`footprint_subscriber.cpp` L77-L106](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_costmap_2d/src/footprint_subscriber.cpp#L77-L106)). On that path the vector already holds the vertices **as published, in the message's frame**.

So when the lookup fails, the zone's shape for that command is the footprint at the robot's position in `odom` (the frame of `local_costmap/published_footprint`), read as if it were in the base frame: a polygon the size of the robot, somewhere else. Points next to the robot are then outside it, and the simulation finds no collision.

Before the first message the vector stays empty, the zone has no shape and proposes nothing. That case is different and is not this note's subject.

## Seen on the binary

`nav2_collision_monitor` 1.3.12 (Jazzy, macOS arm64). One approach zone `ApproachFoot` with `footprint_topic`, `min_points: 1`, `time_before_collision: 1.2`, `simulation_time_step: 0.1`, `transform_tolerance: 0.0`; the base at (5, 3) in `odom`, with odom samples at 100 s and 101 s; one reading 0.125 m ahead of the base, that is inside the robot; command 0.5 m/s forward. The footprint is the square of 0.4 m.

| Footprint message | `cmd_vel_out` | State |
| --- | --- | --- |
| around (5, 3), frame `odom`, stamp 100 s (pose known) | 0.0 | (`ApproachFoot`, APPROACH) |
| the same vertices, in a frame that has no transform | 0.5 | (`""`, DO_NOTHING) |
| around (0, 0), in a frame that has no transform | 0.0 | (`ApproachFoot`, APPROACH) |
| around (5, 3), frame `odom`, stamp 100 s again | 0.0 | none |
| around (5, 3), frame `odom`, stamp 104 s (3 s after the newest odom sample) | 0.5 | (`""`, DO_NOTHING) |

Rows 2 and 5: the pose lookup fails and the vertices are used as they are, 5 m from the robot; the reading inside the robot passes at full speed. Row 3 shows the same from the other side: vertices that happen to be right when read as base-frame coordinates act, although their frame is unknown.

Scenario `approach-footprint-no-pose` in `ros/roslean_collision_monitor/test/scenario_nav2.py`; the random test `random_nav2.py --raw-footprints` models the rule and agrees with the binary (see `SPEC_NAV2.md`, 14).

Not tried: `transform_tolerance` above 0, where the lookup first waits inside the callback.

## How realistic it is

Not established. The lookup fails when the transform between the footprint's frame and the base frame is not available at the footprint's stamp within `transform_tolerance`: odometry that has stopped, a stamp older than the buffer, a clock jump. In each of these something else is already wrong; the point is that the monitor is the node meant to hold the robot when something else is wrong.

## Why it is worth handling

- The outcome is less protective than the intended shape, by an amount that depends on how far the robot is from the origin of `odom`.
- It is silent: `getCurrentPose` logs the failed lookup, but nothing says the zone's shape is unusable.
- A working system never takes the path, so a check costs it nothing.

## A narrow fix

In `Polygon::updatePolygon`, read the return value and leave `poly_` as it was when it is `false`.

A stricter variant: a zone that has never had a footprint it could place demands zero velocity.

## What our node does

Decided on 2026-11-30, to be discussed further: the zone keeps its last shape that could be placed, and demands zero velocity if there has never been one (`SPEC_NAV2.md`, ND16, ND18). The first half is built (a message that cannot be placed is ignored); the second is not. The node's expected answers for the scenario above are in `ros/roslean_collision_monitor/test/profile_roslean_nav2.py`; they had not been run against the node when this was written.

## A related observation: the footprint is placed by yaw alone

Upstream takes the vertices back by the position and the **yaw** of the base (`tf2::getYaw`), not by the full transform. With the base pitched by 0.5 rad about its y axis the square of 0.4 m stays 0.4 m long in the base frame; a full transform would shorten it to 0.351 m. Seen on the binary: a reading 0.19 m ahead, command 0.5 m/s backwards, is answered with zero (inside the footprint); a reading 0.25 m ahead passes (scenario `approach-footprint-tilted`). This is not a defect: for a robot on a slope the footprint on the ground plane of the base is the sensible one. It is recorded because a node that applies the full transform decides differently between 0.176 m and 0.2 m. Our node did so until 2026-12-02 (`SPEC_NAV2.md`, ND17, now closed). Since then it places the footprint as upstream does, by the position and the yaw of the base's pose at the message's stamp, in upstream's order of operations (`footprint_vertices` in `transforms.hpp`), and gives upstream's answers in `approach-footprint-tilted`.
