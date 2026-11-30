# Collision monitor: an `approach` footprint whose pose lookup fails is used in the wrong frame

A note on a hardening opportunity in `nav2_collision_monitor`. It concerns zones with `action_type: approach` and `footprint_topic`, which is the one zone of Nav2's default configuration.

**Status: read in the source, not yet seen on the binary.** Read at tag `1.3.12` (`6be3614`, Jazzy) on 2026-11-30. The probe is listed in `docs/collision_monitor/SPEC_NAV2.md`, section 14.5.

## What happens

At each command `Polygon::updatePolygon` asks the footprint subscriber for the footprint in the robot's frame and stores what comes back as the zone's shape, without reading the return value ([`polygon.cpp` L179-L198](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/polygon.cpp#L179-L198)).

`FootprintSubscriber::getFootprintInRobotFrame` first copies the newest message's vertices into the output vector, then looks up the robot's pose in the message's frame at the message's stamp, and returns `false` if that fails ([`footprint_subscriber.cpp` L77-L106](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_costmap_2d/src/footprint_subscriber.cpp#L77-L106)). On that path the vector already holds the vertices **as published, in the message's frame**.

So when the lookup fails, the zone's shape for that command is the footprint at the robot's position in `odom` (the frame of `local_costmap/published_footprint`), read as if it were in the base frame: a polygon the size of the robot, somewhere else. Points next to the robot are then outside it, and the simulation finds no collision.

Before the first message the vector stays empty, the zone has no shape and proposes nothing. That case is different and is not this note's subject.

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

Decided on 2026-11-30, to be discussed further: the zone keeps its last shape that could be placed, and demands zero velocity if there has never been one (`SPEC_NAV2.md`, ND16). Not built yet.
