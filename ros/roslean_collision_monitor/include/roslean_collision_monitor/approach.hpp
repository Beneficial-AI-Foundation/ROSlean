// The simulation behind the `approach` action: the time before a predicted
// collision of the robot's shape with the points of the sources, as upstream
// computes it, and the claim the core is handed for it. Nothing else.
//
// Everything here is *trusted* (docs/collision_monitor/differences.md, "What
// is trusted"):
// no theorem about the Lean core says that a claim is the collision time.
// What the core proves about a claim is independent of this file: a zone
// with points inside its shape demands zero whatever the claim (the core
// tests that itself, in millimetres); a claim that is not a number in [0, 1]
// counts as zero; no claim, whatever it is, yields a ratio above 1.
//
// The functions are upstream's, statement for statement (Nav2 1.3.12:
// nav2_collision_monitor/src/kinematics.cpp, Polygon::getCollisionTime,
// Polygon::isPointInside, Circle::getPointsInside,
// CollisionMonitor::processApproach), so that the two can be compared bit
// for bit under the same compiler flags and the same libm. The header is
// free of ROS and of Lean, to be read in one sitting and tested on its own
// (test/smoke_approach.cpp).

#ifndef ROSLEAN_COLLISION_MONITOR__APPROACH_HPP_
#define ROSLEAN_COLLISION_MONITOR__APPROACH_HPP_

#include <cmath>
#include <cstddef>
#include <vector>

namespace roslean_collision_monitor
{

struct ApproachPoint
{
  double x;
  double y;
};

struct ApproachPose
{
  double x;
  double y;
  double theta;
};

struct ApproachVelocity
{
  double x;
  double y;
  double tw;
};

/// The shape the points are tested against: a circle around the origin of
/// the base frame, or a polygon in the base frame (upstream's `poly_`).
struct ApproachShape
{
  bool circle{false};
  double radius{0.0};
  std::vector<ApproachPoint> poly;
};

/// kinematics.cpp, transformPoints: the points in the frame of `pose`.
inline void transform_points(const ApproachPose & pose, std::vector<ApproachPoint> & points)
{
  const double cos_theta = std::cos(pose.theta);
  const double sin_theta = std::sin(pose.theta);

  for (ApproachPoint & point : points) {
    const double mul_x = point.x - pose.x;
    const double mul_y = point.y - pose.y;
    point.x = mul_x * cos_theta + mul_y * sin_theta;
    point.y = -mul_x * sin_theta + mul_y * cos_theta;
  }
}

/// kinematics.cpp, projectState: the pose after `dt` at `velocity`, and the
/// velocity turned by the angle covered.
inline void project_state(double dt, ApproachPose & pose, ApproachVelocity & velocity)
{
  const double theta = velocity.tw * dt;
  const double cos_theta = std::cos(theta);
  const double sin_theta = std::sin(theta);

  pose.x = pose.x + velocity.x * dt;
  pose.y = pose.y + velocity.y * dt;
  pose.theta = pose.theta + theta;

  const double velocity_upd_x = velocity.x * cos_theta - velocity.y * sin_theta;
  const double velocity_upd_y = velocity.x * sin_theta + velocity.y * cos_theta;
  velocity.x = velocity_upd_x;
  velocity.y = velocity_upd_y;
}

/// Polygon::isPointInside: an odd number of crossings of the ray towards +x.
inline bool point_inside_polygon(
  const std::vector<ApproachPoint> & poly, const ApproachPoint & point)
{
  const int poly_size = static_cast<int>(poly.size());
  int i, j;
  bool res = false;

  i = poly_size - 1;
  for (j = 0; j < poly_size; j++) {
    if ((point.y <= poly[i].y) == (point.y > poly[j].y)) {
      const double x_inter = poly[i].x +
        (point.y - poly[i].y) * (poly[j].x - poly[i].x) /
        (poly[j].y - poly[i].y);
      if (x_inter > point.x) {
        res = !res;
      }
    }
    i = j;
  }
  return res;
}

/// Polygon::getPointsInside, Circle::getPointsInside.
inline int points_inside(const ApproachShape & shape, const std::vector<ApproachPoint> & points)
{
  int num = 0;
  if (shape.circle) {
    const double radius_squared = shape.radius * shape.radius;
    for (const ApproachPoint & point : points) {
      if (point.x * point.x + point.y * point.y < radius_squared) {
        num++;
      }
    }
  } else {
    for (const ApproachPoint & point : points) {
      if (point_inside_polygon(shape.poly, point)) {
        num++;
      }
    }
  }
  return num;
}

/// Polygon::getCollisionTime. The time before the shape, moving at
/// `velocity`, holds at least `min_points` of the points: 0 if it holds them
/// now; else the time at the start of the first simulation step after which
/// it does; -1 if there is none up to `time_before_collision`.
///
/// The caller has checked that both times are finite and positive and that
/// their quotient is bounded (ND15): the loop then ends.
inline double collision_time(
  const ApproachShape & shape, const std::vector<ApproachPoint> & collision_points,
  const ApproachVelocity & velocity, int min_points, double time_before_collision,
  double simulation_time_step)
{
  ApproachPose pose = {0.0, 0.0, 0.0};
  ApproachVelocity vel = velocity;

  std::vector<ApproachPoint> points_transformed = collision_points;

  if (points_inside(shape, collision_points) >= min_points) {
    return 0.0;
  }

  for (double time = 0.0; time <= time_before_collision; time += simulation_time_step) {
    project_state(simulation_time_step, pose, vel);
    points_transformed = collision_points;
    transform_points(pose, points_transformed);
    if (points_inside(shape, points_transformed) >= min_points) {
      return time;
    }
  }

  return -1.0;
}

/// The claim for one approach zone and one command: upstream's
/// `collision_time / time_before_collision` (processApproach), or 1.0 if no
/// collision is predicted. A ratio of exactly 1 changes nothing upstream
/// either: the scaled velocity is not smaller than the command.
inline double approach_claim(
  const ApproachShape & shape, const std::vector<ApproachPoint> & collision_points,
  const ApproachVelocity & velocity, int min_points, double time_before_collision,
  double simulation_time_step)
{
  const double time = collision_time(
    shape, collision_points, velocity, min_points, time_before_collision, simulation_time_step);
  if (time >= 0.0) {
    return time / time_before_collision;
  }
  return 1.0;
}

/// ND15. Whether the two parameters of an approach zone are usable: finite,
/// positive, and at most `max_steps` simulation steps to the horizon.
inline bool approach_times_usable(
  double time_before_collision, double simulation_time_step, double max_steps)
{
  return std::isfinite(time_before_collision) && std::isfinite(simulation_time_step) &&
         time_before_collision > 0.0 && simulation_time_step > 0.0 &&
         time_before_collision / simulation_time_step <= max_steps;
}

}  // namespace roslean_collision_monitor

#endif  // ROSLEAN_COLLISION_MONITOR__APPROACH_HPP_
