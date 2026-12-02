// Reads the cases written by claims_wasm.mjs on stdin and prints, for each,
// the bit pattern of the claim that the node's header computes on the host.
// See claims.sh.

#include <cinttypes>
#include <cstdint>
#include <cstdio>
#include <cstring>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include "roslean_collision_monitor/approach.hpp"

using namespace roslean_collision_monitor;  // NOLINT

static std::vector<double> doubles(const std::string & hex)
{
  if (hex == "-") {
    return {};
  }
  std::vector<double> out(hex.size() / 16);
  for (size_t i = 0; i < out.size(); ++i) {
    unsigned char b[8];
    for (int k = 0; k < 8; ++k) {
      unsigned v = 0;
      std::sscanf(hex.c_str() + 16 * i + 2 * k, "%2x", &v);
      b[k] = static_cast<unsigned char>(v);
    }
    std::memcpy(&out[i], b, 8);
  }
  return out;
}

int main()
{
  std::string line;
  while (std::getline(std::cin, line)) {
    std::istringstream is(line);
    int circle = 0, nv = 0, np = 0, min_points = 0;
    std::string radius_hex, verts_hex, pts_hex, vel_hex, times_hex;
    is >> circle >> radius_hex >> nv >> np >> verts_hex >> pts_hex >> vel_hex >> min_points >>
    times_hex;
    const auto radius = doubles(radius_hex), v = doubles(verts_hex), p = doubles(pts_hex),
      vel = doubles(vel_hex), times = doubles(times_hex);
    ApproachShape shape;
    shape.circle = circle != 0;
    shape.radius = radius[0];
    for (int i = 0; i < nv; ++i) {
      shape.poly.push_back({v[2 * i], v[2 * i + 1]});
    }
    std::vector<ApproachPoint> pts;
    for (int i = 0; i < np; ++i) {
      pts.push_back({p[2 * i], p[2 * i + 1]});
    }
    const double claim =
      approach_claim(shape, pts, {vel[0], vel[1], vel[2]}, min_points, times[0], times[1]);
    uint64_t bits;
    std::memcpy(&bits, &claim, 8);
    std::printf("%" PRIx64 "\n", bits);
  }
  return 0;
}
