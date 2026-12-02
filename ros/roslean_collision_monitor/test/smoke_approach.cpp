// Unit tests of the simulation behind the `approach` action (approach.hpp,
// trusted: SPEC_NAV2.md 14, T11). They pin the rules read in upstream's
// source (N38, N39): the static case, the time returned for a collision
// found in a step (the start of the step), the horizon, rotation, the
// circle, and the claim handed to the core. They do not compare with
// upstream's binary; the scenarios beside upstream's node do.

#include <cmath>
#include <cstdio>
#include <string>
#include <vector>

#include "roslean_collision_monitor/approach.hpp"

namespace
{

using namespace roslean_collision_monitor;  // NOLINT

int failures = 0;

void check(bool cond, const std::string & what)
{
  if (!cond) {
    std::printf("FAIL: %s\n", what.c_str());
    ++failures;
  }
}

}  // namespace

int main()
{
  // A square robot of 0.4 m, as four vertices in the base frame.
  ApproachShape square;
  square.poly = {{0.2, 0.2}, {0.2, -0.2}, {-0.2, -0.2}, {-0.2, 0.2}};
  const double horizon = 1.2, step = 0.1;
  const ApproachVelocity forward{0.5, 0.0, 0.0};

  // N38 (1): a point inside now.
  check(collision_time(square, {{0.1, 0.0}}, forward, 1, horizon, step) == 0.0,
    "a point inside the shape: time 0");
  check(approach_claim(square, {{0.1, 0.0}}, forward, 1, horizon, step) == 0.0,
    "a point inside the shape: claim 0");
  // min_points: one point inside is not enough for two.
  check(collision_time(square, {{0.1, 0.0}, {3.0, 3.0}}, {0.0, 0.0, 0.0}, 2, horizon, step) == -1.0,
    "fewer points inside than min_points, robot at rest: no collision");

  // N38 (2): a point 0.5 m ahead, 0.5 m/s. The front edge is at 0.2 m; after
  // step k the robot has moved 0.05 (k + 1) m. The point is inside once
  // 0.5 - 0.05 (k + 1) < 0.2, that is from k = 6 on, and the time returned
  // is that of the start of the step: the sum of six steps.
  {
    double t6 = 0.0;
    for (int k = 0; k < 6; ++k) {
      t6 += step;
    }
    const double t = collision_time(square, {{0.5, 0.0}}, forward, 1, horizon, step);
    check(t == t6, "a point ahead: the time at the start of the step that reaches it");
    check(approach_claim(square, {{0.5, 0.0}}, forward, 1, horizon, step) == t6 / horizon,
      "the claim is the time over the horizon");
  }
  // A collision found in the first step has time 0 (N38).
  check(collision_time(square, {{0.22, 0.0}}, forward, 1, horizon, step) == 0.0,
    "a collision in the first step: time 0");
  // Beyond the horizon: 13 steps of 0.05 m reach 0.65 m; the point at 1.0 m
  // would need the front edge at 0.8 m.
  check(collision_time(square, {{1.0, 0.0}}, forward, 1, horizon, step) == -1.0,
    "a point beyond the horizon: no collision");
  check(approach_claim(square, {{1.0, 0.0}}, forward, 1, horizon, step) == 1.0,
    "no collision: claim 1");
  // Driving away from the point.
  check(collision_time(square, {{0.5, 0.0}}, {-0.5, 0.0, 0.0}, 1, horizon, step) == -1.0,
    "a point behind the direction of travel: no collision");
  // At rest nothing is predicted.
  check(collision_time(square, {{0.25, 0.0}}, {0.0, 0.0, 0.0}, 1, horizon, step) == -1.0,
    "at rest, a point outside: no collision");

  // Rotation in place: a point beside a long robot is swept by its corner.
  {
    ApproachShape bar;
    bar.poly = {{0.5, 0.1}, {0.5, -0.1}, {-0.5, -0.1}, {-0.5, 0.1}};
    const std::vector<ApproachPoint> beside = {{0.0, 0.3}};
    check(collision_time(bar, beside, {0.0, 0.0, 0.0}, 1, horizon, step) == -1.0,
      "the bar at rest does not reach the point beside it");
    const double t = collision_time(bar, beside, {0.0, 0.0, 1.5}, 1, horizon, step);
    check(t > 0.0 && t <= horizon, "the bar turning reaches the point beside it");
    // The same turn the other way reaches it at the same time, by symmetry
    // of the bar and the point.
    check(collision_time(bar, beside, {0.0, 0.0, -1.5}, 1, horizon, step) == t,
      "turning the other way: the same time");
  }

  // The circle (Circle::getPointsInside): strictly inside the radius.
  {
    ApproachShape circle;
    circle.circle = true;
    circle.radius = 0.3;
    check(collision_time(circle, {{0.3, 0.0}}, {0.0, 0.0, 0.0}, 1, horizon, step) == -1.0,
      "a point on the circle is not inside");
    check(collision_time(circle, {{0.29, 0.0}}, {0.0, 0.0, 0.0}, 1, horizon, step) == 0.0,
      "a point within the radius is inside");
    check(collision_time(circle, {{0.5, 0.0}}, forward, 1, horizon, step) > 0.0,
      "the circle driving towards a point reaches it");
  }

  // The claim is in [0, 1] whenever the parameters are usable (ND15).
  {
    bool in_range = true;
    for (int i = 0; i < 400; ++i) {
      const double x = -1.0 + 0.005 * i;
      for (double w : {-2.0, 0.0, 2.0}) {
        const double c = approach_claim(square, {{x, 0.3}}, {0.6, 0.0, w}, 1, horizon, step);
        in_range = in_range && c >= 0.0 && c <= 1.0;
      }
    }
    check(in_range, "every claim is in [0, 1]");
  }
  check(approach_times_usable(1.2, 0.1, 1000.0), "Nav2's parameters are usable");
  check(!approach_times_usable(0.0, 0.1, 1000.0), "a horizon of 0 is refused");
  check(!approach_times_usable(1.2, 0.0, 1000.0), "a step of 0 is refused");
  check(!approach_times_usable(1.2, -0.1, 1000.0), "a negative step is refused");
  check(!approach_times_usable(-1.2, 0.1, 1000.0), "a negative horizon is refused");
  check(!approach_times_usable(std::nan(""), 0.1, 1000.0), "a NaN horizon is refused");
  check(!approach_times_usable(1.2, 1e-9, 1000.0), "too many steps are refused");

  std::printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
