# Collision monitor: `approach` with a zero horizon never acts, and with a non-positive step never returns

A note on a hardening opportunity in `nav2_collision_monitor`. It needs a mistake in the parameter file: Nav2's own parameters (`time_before_collision: 1.2`, `simulation_time_step: 0.1`) and the defaults (2.0, 0.1) do not trigger it.

**Status: read in the source, not yet seen on the binary.** Read at tag `1.3.12` (`6be3614`, Jazzy) on 2026-11-30. The second case cannot be probed without hanging the node.

## What happens

`time_before_collision` and `simulation_time_step` are read without a range check ([`polygon.cpp` L387-L396](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/polygon.cpp#L387-L396)).

**A horizon of zero.** `processApproach` scales the command by `collision_time / time_before_collision` ([`collision_monitor_node.cpp` L593-L607](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/collision_monitor_node.cpp#L593-L607)). `getCollisionTime` returns 0 when enough points are already inside the shape ([`polygon.cpp` L277-L280](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/polygon.cpp#L277-L280)). With a horizon of 0 the ratio is `0.0 / 0.0`, a NaN; the proposed velocity is NaN in every component; and the comparison that decides whether it replaces the command (`Velocity::operator<`, [`types.hpp` L30-L36](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/include/nav2_collision_monitor/types.hpp#L30-L36)) is false for a NaN. The zone takes no action **with obstacle points inside the robot's footprint**, and the command passes unchanged.

A negative horizon: the static case gives `0.0 / negative`, which is `-0.0`, and the robot is stopped; the simulation loop does not run, so nothing is predicted. A NaN horizon behaves as zero does.

**A step of zero or less.** The loop is `for (double time = 0.0; time <= time_before_collision_; time += simulation_time_step_)` ([`polygon.cpp` L283](https://github.com/ros-navigation/navigation2/blob/6be3614013ec586051b86c97b919b293281490fe/nav2_collision_monitor/src/polygon.cpp#L283)). With a step of 0, or a negative one, `time` never passes a positive horizon. Unless a collision is found, the velocity callback does not return: no further command is answered and none is published. (With a negative step and a command that moves, the simulated robot moves backwards for ever.)

A very small positive step has the same effect in practice.

## Why it is worth handling

- A zero horizon turns the monitor off for that zone without a message. A user who meant "stop only on contact" gets no protection at all.
- A non-positive step silences the node at the first command with points in view.
- A check at configuration costs working systems nothing.

## A narrow fix

In `Polygon::getCommonParameters`, refuse an `approach` zone unless both values are finite and positive, with an error, as other unusable parameters are refused.

## What our node does

Decided on 2026-11-30: both values must be finite and positive, and the number of steps (`time_before_collision / simulation_time_step`) is bounded; otherwise the node does not configure (`SPEC_NAV2.md`, ND15). The bound is to be fixed with the cost measurement. Not built yet.
