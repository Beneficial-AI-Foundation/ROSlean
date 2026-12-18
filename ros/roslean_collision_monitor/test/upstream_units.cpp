// The unit tests of upstream's nav2_collision_monitor (Nav2 1.3.12,
// Apache License 2.0; test/kinematics_test.cpp, test/polygons_test.cpp,
// test/sources_test.cpp) that call a function with numbers and compare the
// result, rewritten for the code that does the same work here. The inputs
// and the expected values are upstream's; each check is named after the
// upstream test it comes from. docs/UPSTREAM_TESTS.md lists every upstream
// test and where it went.
//
// Upstream's tests call methods of its classes (Polygon, Circle, Scan). This
// package has no such classes, so each test is run on what computes the same
// thing here:
//
//   kinematics.cpp          approach.hpp (the shim's simulation, trusted)
//   Polygon::getCollisionTime  approach.hpp, collision_time
//   getPointsInside         twice: approach.hpp (points_inside, in double, used
//                           by the simulation only) and the Lean core, which
//                           decides stop and slowdown zones in millimetres
//   Scan::getData           transforms.hpp, scan_points, and the core's range
//                           check
//
// The core has no call that returns a count. The count is read off its
// decisions: a stop zone with `min_points: k` stops exactly when at least k
// points are inside, so the count is the largest k that stops.

#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <limits>
#include <optional>
#include <string>
#include <vector>

#include "roslean_collision_monitor/approach.hpp"
#include "roslean_collision_monitor/transforms.hpp"
#include "roslean_core/collision_monitor.hpp"
#include "roslean_core/scan_points_monitor.hpp"

namespace
{

using namespace roslean_collision_monitor;  // NOLINT
using CM = roslean::ScanPointsMonitor;
using roslean::bits_of;

// As in upstream's three files.
constexpr double EPSILON = std::numeric_limits<float>::epsilon();
constexpr int MIN_POINTS = 2;
constexpr double TIME_BEFORE_COLLISION = 1.0;
constexpr double SIMULATION_TIME_STEP = 0.01;
constexpr double CIRCLE_RADIUS = 0.5;
const std::vector<ApproachPoint> SQUARE_POLYGON{{0.5, 0.5}, {0.5, -0.5}, {-0.5, -0.5}, {-0.5, 0.5}};
const std::vector<ApproachPoint> ARBITRARY_POLYGON{
  {1.0, 1.0}, {1.0, 0.0}, {2.0, 0.0}, {2.0, -1.0}, {-1.0, -1.0}, {-1.0, 1.0}};

int failures = 0;

void check(bool cond, const std::string & what)
{
  std::printf("%s  %s\n", cond ? "ok  " : "FAIL", what.c_str());
  if (!cond) {
    ++failures;
  }
}

bool near(double a, double b, double eps)
{
  return std::fabs(a - b) <= eps;
}

void put(std::vector<uint8_t> & out, uint64_t v, int bytes)
{
  for (int k = 0; k < bytes; ++k) {
    out.push_back(static_cast<uint8_t>(v >> (8 * k)));
  }
}

// A scan whose readings denote `points` (range limits 0.1 m to `range_max`),
// then one command: does the monitor answer with the stop of zone 0?
bool core_stops(
  const ApproachShape & shape, int min_points, const std::vector<ApproachPoint> & points,
  float range_max = 10.0f)
{
  CM::Builder b;
  b.set_source(true, 5.0, std::nullopt);
  b.set_stop_pub_timeout(1.0);
  if (shape.circle) {
    b.add_circle(shape.radius, CM::ZoneAction::Stop, 0.5, min_points, true);
  } else {
    b.add_polygon(CM::ZoneAction::Stop, 0.5, min_points, true);
    for (const ApproachPoint & v : shape.poly) {
      b.add_vertex(static_cast<float>(v.x), static_cast<float>(v.y));
    }
  }
  CM m = b.build();
  if (!m.ok()) {
    check(false, "the core accepts the zone");
    return false;
  }
  std::vector<uint8_t> bytes;
  for (const ApproachPoint & p : points) {
    // The range only says whether the reading counts (0.1 m to range_max);
    // upstream's tests hand points over without one, the origin included.
    put(bytes, bits_of(std::max(static_cast<float>(std::hypot(p.x, p.y)), 0.2f)), 4);
    put(bytes, bits_of(p.x), 8);
    put(bytes, bits_of(p.y), 8);
  }
  const uint64_t now = 1000000000;
  m.on_scan(now, now, true, bits_of(0.1f), bits_of(range_max), bytes.data(), bytes.size());
  const auto out = m.on_cmd(
    now, bits_of(0.5), bits_of(0.0), bits_of(0.0), bits_of(0.0), bits_of(0.0), bits_of(0.0));
  return out.kind == CM::OutputKind::StopZone;
}

// The number of points the core counts inside the zone.
int core_points_inside(const ApproachShape & shape, const std::vector<ApproachPoint> & points)
{
  int count = 0;
  for (int k = 1; k <= static_cast<int>(points.size()); ++k) {
    if (core_stops(shape, k, points)) {
      count = k;
    }
  }
  return count;
}

ApproachShape polygon(const std::vector<ApproachPoint> & vertices)
{
  ApproachShape s;
  s.poly = vertices;
  return s;
}

ApproachShape circle(double radius)
{
  ApproachShape s;
  s.circle = true;
  s.radius = radius;
  return s;
}

double coord(const std::vector<uint8_t> & pairs, size_t point, size_t which)
{
  double v;
  std::memcpy(&v, pairs.data() + kPairSize * point + 8 * which, sizeof v);
  return v;
}

// ---- kinematics_test.cpp ---------------------------------------------------

void testTransformPoints()
{
  // Transform: move frame to (2.0, 1.0) coordinate and rotate it on 30 degrees
  const ApproachPose tf{2.0, 1.0, M_PI / 6.0};
  std::vector<ApproachPoint> points{{3.0, 2.0}, {0.0, 0.0}};
  transform_points(tf, points);

  double new_point_distance = std::sqrt(1.0 + 1.0);
  double new_point_angle = M_PI / 4.0 - M_PI / 6.0;
  check(
    near(points[0].x, new_point_distance * std::cos(new_point_angle), EPSILON) &&
    near(points[0].y, new_point_distance * std::sin(new_point_angle), EPSILON),
    "KinematicsTest.testTransformPoints: the point (3, 2)");

  new_point_distance = std::sqrt(1.0 + 4.0);
  new_point_angle = M_PI + std::atan(1.0 / 2.0) - M_PI / 6.0;
  check(
    near(points[1].x, new_point_distance * std::cos(new_point_angle), EPSILON) &&
    near(points[1].y, new_point_distance * std::sin(new_point_angle), EPSILON),
    "KinematicsTest.testTransformPoints: the origin");
}

void testProjectState()
{
  ApproachPose pose{2.0, 1.0, M_PI / 4.0};
  ApproachVelocity vel{0.0, 1.0, M_PI / 4.0};
  const double dt = 1.0;
  project_state(dt, pose, vel);

  check(
    near(pose.x, 2.0, EPSILON) && near(pose.y, 2.0, EPSILON) &&
    near(pose.theta, M_PI / 2, EPSILON),
    "KinematicsTest.testProjectState: the pose after one second");
  const double rotated_vel_angle = M_PI / 2.0 + M_PI / 4.0;
  check(
    near(vel.x, std::cos(rotated_vel_angle), EPSILON) &&
    near(vel.y, std::sin(rotated_vel_angle), EPSILON) &&
    near(vel.tw, M_PI / 4.0, EPSILON),
    "KinematicsTest.testProjectState: the velocity turned with the robot");
}

// ---- polygons_test.cpp -----------------------------------------------------

// The same counts from the shim's test in double and from the core's zones.
void points_inside_both(
  const ApproachShape & shape, const std::vector<ApproachPoint> & points, int expected,
  const std::string & name)
{
  check(points_inside(shape, points) == expected, name + " (approach.hpp)");
  check(core_points_inside(shape, points) == expected, name + " (Lean core)");
}

void testPolygonGetPointsInside()
{
  std::vector<ApproachPoint> points{{1.0, 0.0}, {0.0, 1.0}, {-1.0, 0.0}, {0.0, -1.0}};
  points_inside_both(
    polygon(SQUARE_POLYGON), points, 0, "testPolygonGetPointsInside: four points outside");
  points.push_back({-0.1, 0.3});
  points_inside_both(
    polygon(SQUARE_POLYGON), points, 1, "testPolygonGetPointsInside: one more, inside");
}

void testPolygonGetPointsInsideEdge()
{
  // Points on the lines through the polygon's horizontal edges and through a
  // vertex, outside it: the crossing count must not be fooled.
  std::vector<ApproachPoint> points{
    {-2.0, -1.0}, {-2.0, 0.0}, {-2.0, 1.0}, {3.0, -1.0}, {3.0, 0.0}, {3.0, 1.0}};
  points_inside_both(
    polygon(ARBITRARY_POLYGON), points, 0, "testPolygonGetPointsInsideEdge: six points outside");
  points.push_back({0.0, 0.0});
  points_inside_both(
    polygon(ARBITRARY_POLYGON), points, 1, "testPolygonGetPointsInsideEdge: one more, inside");
}

void testCircleGetPointsInside()
{
  std::vector<ApproachPoint> points{{1.0, 0.0}};
  points_inside_both(
    circle(CIRCLE_RADIUS), points, 0, "testCircleGetPointsInside: a point outside");
  points.push_back({-0.1, 0.3});
  points_inside_both(
    circle(CIRCLE_RADIUS), points, 1, "testCircleGetPointsInside: one more, inside");
}

void testPolygonGetCollisionTime()
{
  // Upstream's footprint is the square, received on the footprint topic; how
  // it gets there is a node test (upstream_node_tests.py).
  const ApproachShape footprint = polygon(SQUARE_POLYGON);
  auto time = [&footprint](const ApproachVelocity & vel, const std::vector<ApproachPoint> & points) {
      return collision_time(
        footprint, points, vel, MIN_POINTS, TIME_BEFORE_COLLISION, SIMULATION_TIME_STEP);
    };

  check(
    near(time({0.5, 0.0, 0.0}, {{0.7, -0.01}, {0.7, 0.01}}), 0.4, SIMULATION_TIME_STEP),
    "testPolygonGetCollisionTime: 0.5 m/s forward movement");
  check(
    near(time({-0.5, 0.0, 0.0}, {{-0.7, -0.01}, {-0.7, 0.01}}), 0.4, SIMULATION_TIME_STEP),
    "testPolygonGetCollisionTime: 0.5 m/s backward movement");
  check(
    near(time({0.0, 0.5, 0.0}, {{-0.01, 0.6}, {0.01, 0.6}}), 0.2, SIMULATION_TIME_STEP),
    "testPolygonGetCollisionTime: 0.5 m/s sideway movement");
  // Upstream writes `45 / 180 * M_PI`, which is 0 in integer arithmetic: the
  // two points are inside the footprint already. Kept as it is.
  const double exp_res = 45 / 180 * M_PI;
  check(
    near(time({0.0, 0.0, 1.0}, {{0.49, -0.01}, {0.49, 0.01}}), exp_res, EPSILON),
    "testPolygonGetCollisionTime: 1.0 rad/s rotation");
  check(
    near(time({0.5, 0.0, 0.0}, {{0.1, -0.01}, {0.1, 0.01}}), 0.0, EPSILON),
    "testPolygonGetCollisionTime: points inside the footprint");
  check(
    time({0.5, 0.0, 0.0}, {{1.1, -0.01}, {1.1, 0.01}}) < 0.0,
    "testPolygonGetCollisionTime: no collision within the horizon");
}

// ---- sources_test.cpp (the scan; the other source types are not provided) ---

void testGetData()
{
  // base_link -> base_source is a shift by (0.1, 0.1); four readings of 1 m,
  // a quarter turn apart.
  tf2::Transform tf;
  tf.setIdentity();
  tf.setOrigin(tf2::Vector3(0.1, 0.1, 0.0));
  const auto pairs = scan_points(
    tf, 0.0f, static_cast<float>(M_PI / 2), std::vector<float>(4, 1.0f));
  check(pairs.size() == 4 * kPairSize, "testGetData (scan): four points");
  const double want[4][2] = {{1.1, 0.1}, {0.1, 1.1}, {-0.9, 0.1}, {0.1, -0.9}};
  for (size_t i = 0; i < 4 && pairs.size() == 4 * kPairSize; ++i) {
    check(
      near(coord(pairs, i, 0), want[i][0], EPSILON) && near(coord(pairs, i, 1), want[i][1], EPSILON),
      "testGetData (scan): point " + std::to_string(i));
  }
}

void testIncorrectData()
{
  // Readings of 2 m in a scan whose range_max is 1.1 m are not obstacles.
  const std::vector<ApproachPoint> points{{2.1, 0.1}, {0.1, 2.1}, {-1.9, 0.1}, {0.1, -1.9}};
  check(
    !core_stops(circle(5.0), 1, points, 1.1f),
    "testIncorrectData (scan): readings beyond range_max are not counted");
  check(
    core_stops(circle(5.0), 4, points, 10.0f),
    "testIncorrectData (scan): the same readings within range_max are");
}

}  // namespace

int main()
{
  testTransformPoints();
  testProjectState();
  testPolygonGetPointsInside();
  testPolygonGetPointsInsideEdge();
  testCircleGetPointsInside();
  testPolygonGetCollisionTime();
  testGetData();
  testIncorrectData();
  std::printf("%d failure(s)\n", failures);
  return failures == 0 ? 0 : 1;
}
