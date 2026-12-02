"""A Python model of the observed behaviour of upstream nav2_collision_monitor.

Covers the subset under test: one laser scan, stop, slowdown and approach
zones, circles and fixed polygons, min_points, the source timeout and the
stop-publication timeout. The approach action (SPEC_NAV2.md, N37 to N39) is
written from upstream's source (Nav2 1.3.12: src/kinematics.cpp,
Polygon::getCollisionTime, CollisionMonitor::processApproach), not from the
shim's approach.hpp: this file is what both nodes are compared with. It is an executable summary of
docs/collision_monitor/UPSTREAM_BEHAVIOUR.md and has two users:
random_diff.py compares every answer of the nodes under test with it, and
reference_node.py wraps it into a plain ROS node.

Times are integer nanoseconds. Scan geometry follows upstream's precision
(float32 angles, summed up ray by ray, float32 products) when numpy is
available, and falls back to doubles otherwise; the difference shows only
within about 1e-5 m of a zone boundary.
"""

import math
import struct

try:
    import numpy as np
except ImportError:  # pragma: no cover
    np = None

DO_NOTHING, STOP, SLOWDOWN, APPROACH = 0, 1, 2, 3
INVALID_SOURCE = 'invalid source'


def f32(x):
    return struct.unpack('f', struct.pack('f', x))[0]


def to_ns(seconds):
    """Seconds parameter to nanoseconds, truncating as upstream does."""
    return int(seconds * 1e9)


class Zone:
    """A circle (radius) or a polygon (list of (x, y)), with its action."""

    def __init__(self, name, kind, geometry, action, ratio=0.5, min_points=4,
                 time_before_collision=2.0, simulation_time_step=0.1):
        self.name, self.kind, self.action = name, kind, action
        self.ratio, self.min_points = ratio, min_points
        # Read for an approach zone only (N37); the defaults are upstream's.
        self.time_before_collision = time_before_collision
        self.simulation_time_step = simulation_time_step
        if kind == 'circle':
            self.radius = float(geometry)           # a double
        else:
            self.poly = [(f32(x), f32(y)) for x, y in geometry]   # float32 vertices

    def inside(self, p):
        x, y = p
        if self.kind == 'circle':
            return x * x + y * y < self.radius * self.radius
        # Ray crossing; points on a left or top edge come out as inside.
        res = False
        i = len(self.poly) - 1
        for j in range(len(self.poly)):
            (xi, yi), (xj, yj) = self.poly[i], self.poly[j]
            if (y <= yi) == (y > yj):
                # yj == yi only gets here if y is NaN; C++ then compares a NaN.
                if yj != yi and xi + (y - yi) * (xj - xi) / (yj - yi) > x:
                    res = not res
            i = j
        return res


def fdiv(a, b):
    """a / b as C++ computes it for doubles: a division by zero gives an
    infinity or a NaN and no error."""
    try:
        return a / b
    except ZeroDivisionError:
        if a == 0.0 or a != a:
            return math.nan
        return math.copysign(math.inf, a) * math.copysign(1.0, b)


def project_state(dt, pose, vel):
    """kinematics.cpp, projectState: the pose after dt at vel, and vel turned
    by the angle covered. Both are (x, y, angle) triples; returns the new ones."""
    theta = vel[2] * dt
    cos_theta, sin_theta = math.cos(theta), math.sin(theta)
    pose = (pose[0] + vel[0] * dt, pose[1] + vel[1] * dt, pose[2] + theta)
    vel = (vel[0] * cos_theta - vel[1] * sin_theta, vel[0] * sin_theta + vel[1] * cos_theta,
           vel[2])
    return pose, vel


def transform_points(pose, points):
    """kinematics.cpp, transformPoints: the points in the frame of the pose."""
    cos_theta, sin_theta = math.cos(pose[2]), math.sin(pose[2])
    out = []
    for x, y in points:
        mul_x, mul_y = x - pose[0], y - pose[1]
        out.append((mul_x * cos_theta + mul_y * sin_theta, -mul_x * sin_theta + mul_y * cos_theta))
    return out


def has_shape(z):
    """Polygon::isShapeSet, Circle::isShapeSet: a polygon has vertices."""
    return z.kind == 'circle' or len(z.poly) > 0


def simulate(z, points, vel):
    """Polygon::getCollisionTime, step by step: yields (time, points in the
    frame of the simulated pose, collided) for the static test (time None)
    and for every step of the loop, and stops after the first collision.
    `time` is the loop variable: the clock of the simulation at the start
    of the step, although the pose is the one at its end (N38)."""
    def collided(pts):
        return sum(z.inside(p) for p in pts) >= z.min_points

    hit = collided(points)
    yield None, points, hit
    if hit:
        return
    pose = (0.0, 0.0, 0.0)
    time = 0.0
    while time <= z.time_before_collision:      # False for a NaN horizon
        pose, vel = project_state(z.simulation_time_step, pose, vel)
        moved = transform_points(pose, points)
        hit = collided(moved)
        yield time, moved, hit
        if hit:
            return
        time += z.simulation_time_step


def collision_time(z, points, vel):
    """Polygon::getCollisionTime: 0 if the shape holds min_points of the
    points now; else the time of the first step after which it does; -1 if
    there is none up to the horizon."""
    for time, _, hit in simulate(z, points, vel):
        if hit:
            return 0.0 if time is None else time
    return -1.0


def sq_norm(v):
    """Velocity::operator<: x*x + y*y + tw*tw, in this order."""
    return v[0] * v[0] + v[1] * v[1] + v[2] * v[2]


def apply_zones(zones, points, v):
    """The zone loop of CollisionMonitor::process for a source that is not
    invalid: (velocity, name, action type). `zones` are the enabled zones in
    order, each as it stands for this command; None stands for a zone without
    shape (isShapeSet false: it takes no action)."""
    req, name, action = v, '', DO_NOTHING
    for z in zones:
        if z is None or not has_shape(z):
            continue
        if z.action == 'approach':
            # processApproach (N39).
            time = collision_time(z, points, v)
            if time >= 0.0:
                ratio = fdiv(time, z.time_before_collision)
                safe = tuple(c * ratio for c in v)
                if sq_norm(safe) < sq_norm(req):
                    req, name, action = safe, z.name, APPROACH
            continue
        if z.action not in ('stop', 'slowdown'):
            continue
        if sum(z.inside(p) for p in points) < z.min_points:
            continue
        if z.action == 'stop':
            # Unconditional, and the loop ends (R12).
            return (0.0, 0.0, 0.0), z.name, STOP
        slow = tuple(c * z.ratio for c in v)
        if sq_norm(slow) < sq_norm(req):
            req, name, action = slow, z.name, SLOWDOWN
    return req, name, action


def scan_points(ranges, angle_min, angle_increment, range_min, range_max, tf=(0.0, 0.0, False)):
    """Points of a scan in the base frame; rays outside [range_min, range_max] are dropped.

    tf = (x, y, half_turn): the pose of the scan frame in the base frame.
    """
    tx, ty, flip = tf
    pts = []
    if np is not None:
        with np.errstate(all='ignore'):
            angle = np.float32(angle_min)
            inc = np.float32(angle_increment)
            lo, hi = np.float32(range_min), np.float32(range_max)
            for r in ranges:
                r = np.float32(r)
                if r >= lo and r <= hi:  # False for NaN
                    x, y = float(r * np.cos(angle)), float(r * np.sin(angle))
                    if flip:
                        x, y = -x, -y
                    pts.append((x + tx, y + ty))
                angle = np.float32(angle + inc)
        return pts
    lo, hi = f32(range_min), f32(range_max)
    for i, r in enumerate(ranges):
        r = f32(r)
        if r >= lo and r <= hi:
            a = f32(angle_min) + i * f32(angle_increment)
            x, y = r * math.cos(a), r * math.sin(a)
            if flip:
                x, y = -x, -y
            pts.append((x + tx, y + ty))
    return pts


class Model:
    """State machine: feed it clock values, scans and commands in order."""

    def __init__(self, zones, source_timeout, stop_pub_timeout):
        self.zones = zones
        self.source_timeout = to_ns(source_timeout)
        self.stop_pub_timeout = to_ns(stop_pub_timeout)
        self.now = 0
        self.scan = None          # (stamp in ns, points), points None if unusable
        self.prev_name = ''
        self.prev_zero = False    # was the previous output zero?
        self.stop_stamp = 0

    def clock(self, t_ns):
        self.now = t_ns

    def scan_in(self, stamp_ns, points):
        """The latest scan received replaces the previous one, whatever its stamp."""
        self.scan = (stamp_ns, points)

    def cmd(self, vel):
        """vel: (vx, vy, wz) or all six components.

        Returns (velocity, state): velocity is the six output components or
        None if nothing is published; state is (zone name, action type) or
        None if no state message is published.
        """
        if len(vel) == 3:
            vel = (vel[0], vel[1], 0.0, 0.0, 0.0, vel[2])
        if not all(math.isfinite(c) for c in vel):
            return None, None                       # ignored altogether
        v = (vel[0], vel[1], vel[5])
        req, name, action = v, '', DO_NOTHING
        points = []
        usable = (self.scan is not None and self.scan[1] is not None and (
            self.source_timeout == 0 or self.now - self.scan[0] <= self.source_timeout))
        if usable:
            points = self.scan[1]
        elif self.source_timeout != 0:
            req, name, action = (0.0, 0.0, 0.0), INVALID_SOURCE, STOP
        if action != STOP:
            req, name, action = apply_zones(self.zones, points, v)
        state = (name, action) if name != self.prev_name else None
        zero = all(c == 0.0 for c in req)
        publish = True
        if zero:
            if not self.prev_zero:
                self.stop_stamp = self.now          # the output just became zero
            elif self.now - self.stop_stamp > self.stop_pub_timeout:
                publish = False
        self.prev_name, self.prev_zero = name, zero
        return ((req[0], req[1], 0.0, 0.0, 0.0, req[2]) if publish else None), state
