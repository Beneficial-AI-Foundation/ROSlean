// The simulation behind the `approach` action, for the browser: one function
// with C linkage around
// ros/roslean_collision_monitor/include/roslean_collision_monitor/approach.hpp,
// which is included as it is. The page's shim (../shim.js) calls it where
// the C++ node calls `approach_claim` (collision_monitor_node.cpp,
// approach_claims), so that the browser runs the same statements as the node
// and not a second port of them.
//
// Trusted, like the header (docs/collision_monitor/differences.md, "What is
// trusted"):
// no theorem about the Lean core says that what this returns is the
// collision time. Compiled with -ffp-contract=off like the header in the
// node; `cos` and `sin` are those of Emscripten's C library, not the host's.

#include <vector>

#include "roslean_collision_monitor/approach.hpp"

extern "C" {

/// The claim of one approach zone for one command.
/// @param circle not 0: the shape is a circle of `radius` around the origin
///   of the base frame; 0: a polygon with `n_vertices` vertices.
/// @param vertices `2 * n_vertices` doubles: x and y in the base frame.
/// @param points `2 * n_points` doubles: x and y of the valid readings in
///   the base frame.
/// @return collision time / `time_before_collision`, or 1.0 for no collision
///   within the horizon. The caller has checked the two times (ND15).
double roslean_pg_approach_claim(
  int circle, double radius, const double * vertices, int n_vertices, const double * points,
  int n_points, double vx, double vy, double w, int min_points, double time_before_collision,
  double simulation_time_step)
{
  using namespace roslean_collision_monitor;  // NOLINT
  ApproachShape shape;
  shape.circle = circle != 0;
  shape.radius = radius;
  shape.poly.reserve(n_vertices > 0 ? n_vertices : 0);
  for (int i = 0; i < n_vertices; ++i) {
    shape.poly.push_back({vertices[2 * i], vertices[2 * i + 1]});
  }
  std::vector<ApproachPoint> pts;
  pts.reserve(n_points > 0 ? n_points : 0);
  for (int i = 0; i < n_points; ++i) {
    pts.push_back({points[2 * i], points[2 * i + 1]});
  }
  return approach_claim(
    shape, pts, {vx, vy, w}, min_points, time_before_collision, simulation_time_step);
}

/// ND15: 1 if the two times of an approach zone are usable (finite,
/// positive, at most `max_steps` steps to the horizon), else 0.
int roslean_pg_approach_times_usable(
  double time_before_collision, double simulation_time_step, double max_steps)
{
  return roslean_collision_monitor::approach_times_usable(
    time_before_collision, simulation_time_step, max_steps) ? 1 : 0;
}

}  // extern "C"
