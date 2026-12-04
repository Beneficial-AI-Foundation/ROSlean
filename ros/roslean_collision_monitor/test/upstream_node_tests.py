#!/usr/bin/env python3
"""Upstream's own tests of nav2_collision_monitor, run on a node over real topics.

    upstream_node_tests.py [NODE] [options]

NODE is a path to an executable or `<package>/<executable>`; the default is
upstream's `nav2_collision_monitor/collision_monitor`.

The tests are those of Nav2 1.3.12 (Apache License 2.0), files
`test/collision_monitor_node_test.cpp`, `test/polygons_test.cpp` and
`test/sources_test.cpp` of nav2_collision_monitor, rewritten. Each test here
has the name of the upstream test it comes from, the same parameters, the
same messages, the same expected values and the same tolerances.
docs/UPSTREAM_TESTS.md lists every upstream test and what became of it.

What had to change, for every test:

  * Upstream's tests create the node (or one Polygon or Source object) inside
    the test process and look at its members. Here the node is a process of
    its own and only its topics and services are looked at. A test that reads
    a member (`getPolygon`, `getMinPoints`, `getData`, ...) checks instead
    what that member makes the node do: the polygon it publishes, the answer
    to a command, the state message.
  * Upstream's tests run on the wall clock and sleep. Here the node runs with
    `use_sim_time` and the test publishes `/clock`, as the rest of this
    directory does: where upstream sleeps, the clock is advanced.

What had to change for some tests, because the ROSlean node provides a subset
(docs/collision_monitor/SPEC.md, "Excluded features"): a test whose obstacle
comes from a range sensor or a point cloud gets the same points from a laser
scan; a `limit` zone beside the zones under test is left out. Each such test
says so where it is defined, and it is the changed test that both nodes run,
so that upstream's binary confirms the changed expectations too. The original
configurations are run as well (CONFIGURATIONS): upstream must accept each,
and the ROSlean node must refuse each at `configure`.

Options:
  --roslean      NODE is the ROSlean node: the differences from upstream that
                 a test here can see are expected (each is printed with the
                 number it has in SPEC.md), and the configurations that need
                 an excluded feature must be refused
  --only A,B,... run only these tests
  --settle S     wall seconds allowed for delivery (default 0.2)
  --logs DIR     keep the node's output, one file per test
  --list         list the tests and exit
"""

import argparse
import math
import os
import sys
import tempfile

import rclpy
import yaml
from lifecycle_msgs.msg import Transition
from rcl_interfaces.msg import Parameter, ParameterType, ParameterValue
from rcl_interfaces.srv import SetParameters

from cm_harness import (
    APPROACH, DO_NOTHING, NS, SLOWDOWN, STOP, UPSTREAM, Driver, Side, resolve, xf)

PI = math.pi
T0 = 100 * NS                      # the node-clock time at which every test starts

# collision_monitor_node_test.cpp
EPSILON = 1e-5
BASE_FRAME_ID = 'base_link'
SOURCE_FRAME_ID = 'base_source'
ODOM_FRAME_ID = 'odom'
CMD_VEL_IN_TOPIC = 'cmd_vel_in'
CMD_VEL_OUT_TOPIC = 'cmd_vel_out'
STATE_TOPIC = 'collision_monitor_state'
FOOTPRINT_TOPIC = 'footprint'
SCAN_NAME = 'Scan'
POINTCLOUD_NAME = 'PointCloud'
RANGE_NAME = 'Range'
POLYGON_SOURCE_NAME = 'Polygon'
MIN_POINTS = 2
SLOWDOWN_RATIO = 0.7
LINEAR_LIMIT = 0.4
ANGULAR_LIMIT = 0.09
TIME_BEFORE_COLLISION = 1.0
SIMULATION_TIME_STEP = 0.01
TRANSFORM_TOLERANCE = 0.5
SOURCE_TIMEOUT = 5.0
STOP_PUB_TIMEOUT = 0.1

# polygons_test.cpp and sources_test.cpp
FLT_EPSILON = 2.0 ** -23           # std::numeric_limits<float>::epsilon()
BASE2_FRAME_ID = 'base2_link'
POLYGON_SUB_TOPIC = 'polygon_sub'
POLYGON_PUB_TOPIC = 'polygon_pub'
POLYGON_NAME = 'TestPolygon'
CIRCLE_NAME = 'TestCircle'
OBSERVATION_SOURCE_NAME = 'source'
SQUARE_POLYGON = [(0.5, 0.5), (0.5, -0.5), (-0.5, -0.5), (-0.5, 0.5)]
SQUARE_POLYGON_STR = '[[0.5, 0.5], [0.5, -0.5], [-0.5, -0.5], [-0.5, 0.5]]'
INCORRECT_POINTS_1_STR = '[[0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]'
INCORRECT_POINTS_2_STR = '[[0.5, 0.5], [0.5, -0.5], [-0.5, -0.5], [-0.5, 0.5], [0]]'
INVALID_POINTS_STR = '[[[0.5, 0.5], [0.5, -0.5], [-0.5, -0.5], [-0.5, 0.5], 0]]'
CIRCLE_RADIUS = 0.5
UNIT_TRANSFORM_TOLERANCE = 0.1
SOURCES_SCAN_NAME = 'LaserScan'
SOURCES_SCAN_TOPIC = 'scan'

ACTION_NAMES = {DO_NOTHING: 'DO_NOTHING', STOP: 'STOP', SLOWDOWN: 'SLOWDOWN', APPROACH: 'APPROACH'}


# ---- parameters, as upstream's fixtures set them ------------------------------

class Params:
    """A parameter file in the making: dotted names, as upstream's tests declare them."""

    def __init__(self):
        self.tree = {}

    def set(self, name, value):
        node = self.tree
        parts = name.split('.')
        for part in parts[:-1]:
            node = node.setdefault(part, {})
        node[parts[-1]] = value
        return self

    def text(self):
        return yaml.safe_dump({'/**': {'ros__parameters': self.tree}}, default_flow_style=False)


def set_common_parameters():
    """Tester::setCommonParameters of collision_monitor_node_test.cpp."""
    return (Params()
            .set('cmd_vel_in_topic', CMD_VEL_IN_TOPIC)
            .set('cmd_vel_out_topic', CMD_VEL_OUT_TOPIC)
            .set('state_topic', STATE_TOPIC)
            .set('base_frame_id', BASE_FRAME_ID)
            .set('odom_frame_id', ODOM_FRAME_ID)
            .set('transform_tolerance', TRANSFORM_TOLERANCE)
            .set('source_timeout', SOURCE_TIMEOUT)
            .set('stop_pub_timeout', STOP_PUB_TIMEOUT))


def square_str(size):
    """The `points` string of addPolygon (std::to_string prints six decimals)."""
    return '[[%f, %f], [%f, %f], [%f, %f], [%f, %f]]' % (
        size, size, size, -size, -size, -size, -size, size)


def add_polygon(p, name, kind, size, at, sources_names=None):
    """Tester::addPolygon of collision_monitor_node_test.cpp."""
    if kind == 'polygon':
        p.set(name + '.type', 'polygon')
        if at != 'approach':
            p.set(name + '.points', square_str(size))
        else:
            p.set(name + '.footprint_topic', FOOTPRINT_TOPIC)
    elif kind == 'circle':
        p.set(name + '.type', 'circle')
        p.set(name + '.radius', size)
    elif kind == 'velocity_polygon':
        p.set(name + '.type', 'velocity_polygon')
        p.set(name + '.holonomic', False)
    else:
        p.set(name + '.type', 'unknown')
    p.set(name + '.enabled', True)
    p.set(name + '.action_type', at)
    p.set(name + '.min_points', MIN_POINTS)
    p.set(name + '.slowdown_ratio', SLOWDOWN_RATIO)
    p.set(name + '.linear_limit', LINEAR_LIMIT)
    p.set(name + '.angular_limit', ANGULAR_LIMIT)
    p.set(name + '.time_before_collision', TIME_BEFORE_COLLISION)
    p.set(name + '.simulation_time_step', SIMULATION_TIME_STEP)
    p.set(name + '.visualize', False)
    p.set(name + '.polygon_pub_topic', name)
    if sources_names:
        p.set(name + '.sources_names', list(sources_names))
    return p


def add_velocity_sub_polygon(p, name, sub, linear_min, linear_max, theta_min, theta_max, size):
    """Tester::addPolygonVelocitySubPolygon."""
    p.set(f'{name}.{sub}.points', square_str(size))
    p.set(f'{name}.{sub}.linear_min', linear_min)
    p.set(f'{name}.{sub}.linear_max', linear_max)
    p.set(f'{name}.{sub}.theta_min', theta_min)
    p.set(f'{name}.{sub}.theta_max', theta_max)
    return p


def add_source(p, name, kind):
    """Tester::addSource of collision_monitor_node_test.cpp."""
    if kind == 'scan':
        p.set(name + '.type', 'scan')
    elif kind == 'pointcloud':
        p.set(name + '.type', 'pointcloud')
        p.set(name + '.min_height', 0.1)
        p.set(name + '.max_height', 1.0)
        p.set(name + '.use_global_height', False)
    elif kind == 'range':
        p.set(name + '.type', 'range')
        p.set(name + '.obstacles_angle', PI / 200)
    elif kind == 'polygon':
        p.set(name + '.type', 'polygon')
        p.set(name + '.sampling_distance', 0.1)
        p.set(name + '.polygon_similarity_threshold', 2.0)
    else:
        p.set(name + '.type', 'unknown')
    p.set(name + '.topic', name)
    return p


def set_vectors(p, polygons, sources):
    p.set('polygons', list(polygons))
    p.set('observation_sources', list(sources))
    return p


def unit_node(zone, action, sources_names=None):
    """A node around one zone, for the tests of polygons_test.cpp.

    The zone's parameters are those of that file's Tester::setCommonParameters
    (`visualize` is true there); the node's are what a node needs besides, with
    the file's transform tolerance and a laser scan as the one source.
    """
    p = (Params()
         .set('cmd_vel_in_topic', CMD_VEL_IN_TOPIC)
         .set('cmd_vel_out_topic', CMD_VEL_OUT_TOPIC)
         .set('state_topic', STATE_TOPIC)
         .set('base_frame_id', BASE_FRAME_ID)
         .set('odom_frame_id', ODOM_FRAME_ID)
         .set('transform_tolerance', UNIT_TRANSFORM_TOLERANCE)
         .set('source_timeout', SOURCE_TIMEOUT)
         .set('stop_pub_timeout', STOP_PUB_TIMEOUT))
    if action is not None:
        p.set(zone + '.action_type', action)
    p.set(zone + '.min_points', MIN_POINTS)
    p.set(zone + '.slowdown_ratio', SLOWDOWN_RATIO)
    p.set(zone + '.linear_limit', LINEAR_LIMIT)
    p.set(zone + '.angular_limit', ANGULAR_LIMIT)
    p.set(zone + '.time_before_collision', TIME_BEFORE_COLLISION)
    p.set(zone + '.simulation_time_step', SIMULATION_TIME_STEP)
    p.set(zone + '.visualize', True)
    p.set(zone + '.polygon_pub_topic', POLYGON_PUB_TOPIC)
    if sources_names:
        p.set(zone + '.sources_names', list(sources_names))
    p.set(OBSERVATION_SOURCE_NAME + '.type', 'scan')
    p.set(OBSERVATION_SOURCE_NAME + '.topic', OBSERVATION_SOURCE_NAME)
    return set_vectors(p, [zone], [OBSERVATION_SOURCE_NAME])


def static_polygon(p, points=SQUARE_POLYGON_STR):
    """Tester::setPolygonParameters(points, true)."""
    p.set(POLYGON_NAME + '.type', 'polygon')
    if points is not None:
        p.set(POLYGON_NAME + '.points', points)
    return p


def dynamic_polygon(p):
    """Tester::setPolygonParameters(points, false): both topics, no points."""
    p.set(POLYGON_NAME + '.type', 'polygon')
    p.set(POLYGON_NAME + '.polygon_sub_topic', POLYGON_SUB_TOPIC)
    p.set(POLYGON_NAME + '.footprint_topic', FOOTPRINT_TOPIC)
    return p


def sources_node(zones, base_shift_correction=True):
    """A node around the scan source of sources_test.cpp (Tester::createSources).

    zones: (name, x_min, x_max, y_min, y_max) rectangles, or (name, radius);
    each a stop zone that one point triggers.
    """
    p = (Params()
         .set('cmd_vel_in_topic', CMD_VEL_IN_TOPIC)
         .set('cmd_vel_out_topic', CMD_VEL_OUT_TOPIC)
         .set('state_topic', STATE_TOPIC)
         .set('base_frame_id', BASE_FRAME_ID)
         .set('odom_frame_id', ODOM_FRAME_ID)
         .set('transform_tolerance', UNIT_TRANSFORM_TOLERANCE)
         .set('source_timeout', SOURCE_TIMEOUT)
         .set('stop_pub_timeout', STOP_PUB_TIMEOUT)
         .set('base_shift_correction', base_shift_correction))
    for zone in zones:
        name = zone[0]
        if len(zone) == 2:
            p.set(name + '.type', 'circle')
            p.set(name + '.radius', zone[1])
        else:
            _, x0, x1, y0, y1 = zone
            p.set(name + '.type', 'polygon')
            p.set(name + '.points', '[[%f, %f], [%f, %f], [%f, %f], [%f, %f]]' % (
                x1, y1, x1, y0, x0, y0, x0, y1))
        p.set(name + '.action_type', 'stop')
        p.set(name + '.min_points', 1)
    p.set(SOURCES_SCAN_NAME + '.type', 'scan')
    p.set(SOURCES_SCAN_NAME + '.topic', SOURCES_SCAN_TOPIC)
    return set_vectors(p, [z[0] for z in zones], [SOURCES_SCAN_NAME])


# ---- one test on one node ------------------------------------------------------

class Case:
    """The fixture: one node process, and what upstream's Tester does to it."""

    def __init__(self, name, exe, opts):
        self.name, self.exe, self.opts = name, exe, opts
        self.roslean = opts.roslean
        self.lines, self.tags = [], []
        self.side = self.d = None
        self.ident = 0
        self.mark = (0, 0, 0)

    # -- bookkeeping --

    def check(self, ok, text):
        self.lines.append((bool(ok), text))
        return bool(ok)

    def differs(self, tag, why):
        """An expected difference of the ROSlean node; prefix for the check's text."""
        self.tags.append(tag)
        return f'[{tag}: {why}] '

    # -- bringing the node up --

    def start(self, params, scan_topic=SCAN_NAME, expect='active', shapes=(), watch=(),
              connect=True):
        """Start the node with `params`. expect: 'active', 'configured' or 'refused'.

        Returns whether the test can go on (the node is in the expected state
        and that state is not 'refused').
        """
        tmp = tempfile.mkdtemp(prefix='roslean_cm_upstream_')
        params_file = os.path.join(tmp, 'params.yaml')
        with open(params_file, 'w') as f:
            f.write(params.text())
        log = os.path.join(self.opts.logs, f'{self.name}.log') if self.opts.logs else None
        self.side = side = Side(self.exe, 'collision_monitor', CMD_VEL_OUT_TOPIC, STATE_TOPIC)
        self.d = d = Driver('upstream_tests_driver', [side], False, cmd_topic=CMD_VEL_IN_TOPIC,
                            scan_topic=scan_topic, scan_frame=SOURCE_FRAME_ID)
        # The node of the previous test had the same name: wait until it has
        # left the graph (see scenario_nav2.py).
        d.spin_until(lambda: not d.endpoints_of(side, '/clock', False), 10.0)
        side.start(params_file, [], log)
        for topic in watch:
            d.watch_polygon(side, topic)
        for topic in shapes:
            d.shape_publisher(topic)
        if not d.detect_lifecycle(side, 'auto'):
            return self.check(False, 'the node offers no lifecycle services (or has exited)') and False
        if not d.spin_until(lambda: d.clock_pub.get_subscription_count() >= 1
                            and len(d.endpoints_of(side, '/clock', False)) == 1, 20.0):
            raise RuntimeError('the node did not subscribe to /clock')
        d.spin_for(0.3)
        d.set_clock(T0, self.opts.settle)
        configured = d.change_state(side, Transition.TRANSITION_CONFIGURE)
        if expect == 'refused':
            self.check(not configured, 'configure fails' if not configured
                       else 'configure SUCCEEDED; the test expects it to fail')
            return False
        if not configured:
            return self.check(False, 'configure failed') and False
        if connect:
            def ready():
                return (d.cmd_pub.get_subscription_count() == 1
                        and d.scan_pub.get_subscription_count() == 1
                        and d.count_publishers(side.out_topic) == 1
                        and len(d.endpoints_of(side, '/tf', False)) == 1
                        and all(pub.get_subscription_count() == 1 for pub in d.shape_pubs.values()))
            if not d.spin_until(ready, 20.0):
                raise RuntimeError('the node\'s endpoints did not appear after configure')
            d.spin_for(0.5)
        if expect == 'configured':
            return True
        if not d.change_state(side, Transition.TRANSITION_ACTIVATE):
            return self.check(False, 'activate failed') and False
        d.spin_for(self.opts.settle)
        return True

    def stop(self):
        if self.side:
            self.side.stop()
        if self.d:
            self.d.destroy_node()

    # -- what upstream's Tester publishes --

    @property
    def now(self):
        return self.d.now_ns

    def advance(self, seconds):
        """Where upstream sleeps: the node's clock moves on."""
        self.d.set_clock(self.now + round(seconds * NS), self.opts.settle)

    def send_transforms(self, stamp=None, ahead=1.0, source_shift=(0.0, 0.0)):
        """Tester::sendTransforms: base -> source and odom -> base, every 50 ms for
        `ahead` seconds from `stamp` (one sample if `ahead` is 0)."""
        stamp = self.now if stamp is None else stamp
        out = []
        for k in range(int(round(ahead / 0.05)) + 1):
            t = stamp + k * 50_000_000
            out.append(xf(BASE_FRAME_ID, SOURCE_FRAME_ID, x=source_shift[0], y=source_shift[1],
                          stamp=t))
            out.append(xf(ODOM_FRAME_ID, BASE_FRAME_ID, stamp=t))
        self.d.publish_dynamic(out, self.opts.settle)

    def publish_scan(self, dist, stamp=None):
        """Tester::publishScan: 360 readings of `dist`, a degree apart."""
        self.d.send_scan({
            'ranges': [dist] * 360, 'angle_min': 0.0, 'angle_max': 2 * PI,
            'angle_increment': PI / 180, 'range_min': 0.1, 'range_max': dist + 1.0,
            'stamp': T0 if stamp is None else stamp}, self.opts.settle)

    def publish_arc(self, dist, stamp=None):
        """The points upstream's Range source makes of Tester::publishRange(dist):
        an arc of pi / 10 around the x axis, a point every pi / 200 (range.cpp,
        with `obstacles_angle` as addSource sets it), as a laser scan."""
        self.d.send_scan({
            'ranges': [dist] * 21, 'angle_min': -PI / 20, 'angle_increment': PI / 200,
            'range_min': 0.1, 'range_max': dist + 0.1,
            'stamp': T0 if stamp is None else stamp}, self.opts.settle)

    def publish_rays(self, n, dist, stamp=None, angle=0.0):
        """n readings of `dist`, 0.01 rad apart, around `angle`."""
        self.d.send_scan({
            'ranges': [dist] * n, 'angle_min': angle - 0.01 * (n - 1) / 2,
            'angle_increment': 0.01, 'range_min': 0.1, 'range_max': dist + 1.0,
            'stamp': T0 if stamp is None else stamp}, self.opts.settle)

    def publish_cmd_vel(self, x, y, tw, wait=0.5):
        """Tester::publishCmdVel and waitCmdVel(wait): the velocity published in
        answer, or None."""
        d, side = self.d, self.side
        self.mark = (len(side.out), len(side.states), len(side.polys))
        self.ident += 1
        d.cmd_pub.publish(d.make_cmd((x, y, tw), self.ident))
        d.spin_until(lambda: len(side.out) > self.mark[0], wait)
        d.spin_for(self.opts.settle)
        outs = side.out[self.mark[0]:]
        if len(outs) > 1:
            self.check(False, f'{len(outs)} velocity messages for one command')
        return outs[-1] if outs else None

    def late_cmd_vel(self, x, y, tw, advance):
        """A command whose answer needs the clock to move (a transform lookup
        that waits, SPEC N26): the command, then the clock, then the answer."""
        d, side = self.d, self.side
        self.mark = (len(side.out), len(side.states), len(side.polys))
        self.ident += 1
        d.cmd_pub.publish(d.make_cmd((x, y, tw), self.ident))
        d.spin_for(self.opts.settle)
        self.d.set_clock(self.now + round(advance * NS), 0.0)
        d.spin_until(lambda: len(side.out) > self.mark[0], 2.0)
        d.spin_for(self.opts.settle)
        outs = side.out[self.mark[0]:]
        return outs[-1] if outs else None

    def set_bool_parameter(self, name, value):
        """The SetParameters call of testPolygonNotEnabled; whether it was accepted."""
        d = self.d
        client = d.create_client(SetParameters, f'/{self.side.name}/set_parameters')
        try:
            if not client.wait_for_service(timeout_sec=5.0):
                return None
            req = SetParameters.Request()
            req.parameters = [Parameter(name=name, value=ParameterValue(
                type=ParameterType.PARAMETER_BOOL, bool_value=value))]
            future = client.call_async(req)
            if not d.spin_until(future.done, 5.0):
                return None
            return future.result().results[0].successful
        finally:
            d.destroy_client(client)

    # -- upstream's assertions --

    def vel(self, got, want, what, eps=EPSILON):
        """ASSERT_NEAR on linear.x, linear.y and angular.z (eps: one number or three)."""
        if got is None:
            return self.check(False, f'{what}: no velocity was published')
        eps = (eps,) * 3 if isinstance(eps, float) else eps
        have = (got.linear.x, got.linear.y, got.angular.z)
        ok = all(abs(h - w) <= e for h, w, e in zip(have, want, eps))
        text = '(%s)' % ', '.join('%.6g' % h for h in have)
        return self.check(ok, f'{text}  {what}' + ('' if ok else f'   [expected {want} +- {eps}]'))

    def silent(self, got, what):
        """ASSERT_FALSE(waitCmdVel(...))."""
        return self.check(got is None, ('nothing published' if got is None
                                        else 'a velocity WAS published') + f'  {what}')

    def state(self, action, name, what=''):
        """waitActionState(500 ms) and the two ASSERT_EQ on the message."""
        d, side = self.d, self.side
        d.spin_until(lambda: len(side.states) > self.mark[1], 0.5)
        states = side.states[self.mark[1]:]
        if not states:
            return self.check(False, f'no state message; expected ({ACTION_NAMES[action]}, {name!r})'
                              f'  {what}')
        m = states[-1]
        ok = m.action_type == action and m.polygon_name == name
        return self.check(
            ok, f'state ({ACTION_NAMES.get(m.action_type, m.action_type)}, {m.polygon_name!r})'
            f'  {what}' + ('' if ok else f'   [expected ({ACTION_NAMES[action]}, {name!r})]'))

    def polygon(self, topic, want, what, eps=FLT_EPSILON, wait=1.0):
        """The polygon published on `topic` since the last command: its points
        (want None: there must be none)."""
        d, side = self.d, self.side
        got = lambda: [m for t, m in side.polys[self.mark[2]:] if t == topic]  # noqa: E731
        if want is None:
            d.spin_for(wait)
            return self.check(not got(), f'{len(got())} polygon(s) on {topic}  {what}')
        d.spin_until(lambda: bool(got()), wait)
        if not got():
            return self.check(False, f'no polygon on {topic}  {what}')
        pts = [(q.x, q.y) for q in got()[-1].polygon.points]
        ok = len(pts) == len(want) and all(
            abs(a - b) <= eps for p, w in zip(pts, want) for a, b in zip(p, w))
        text = '[' + ', '.join('(%.4g, %.4g)' % p for p in pts) + ']'
        return self.check(ok, f'polygon {text}  {what}' + ('' if ok else f'   [expected {want}]'))


# ---- collision_monitor_node_test.cpp -------------------------------------------

V = (0.5, 0.2, 0.1)
ZERO = (0.0, 0.0, 0.0)


def testProcessStopSlowdownLimit(c):
    """Changed: the outermost zone, `Limit` (action `limit`, not provided), is left
    out, so that in step 2 the command passes. The other four steps are upstream's."""
    p = set_common_parameters()
    add_polygon(p, 'SlowDown', 'polygon', 2.0, 'slowdown')
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    set_vectors(p, ['SlowDown', 'Stop'], [SCAN_NAME])
    if not c.start(p):
        return
    c.send_transforms()

    c.publish_scan(4.5)
    c.vel(c.publish_cmd_vel(*V), V, '1. obstacle is far away from robot')

    c.publish_scan(3.0)
    c.vel(c.publish_cmd_vel(*V), V, '2. obstacle where upstream\'s test has its limit zone: passes')

    c.publish_scan(1.5)
    c.vel(c.publish_cmd_vel(*V), tuple(v * SLOWDOWN_RATIO for v in V),
          '3. obstacle is in slowdown robot zone')
    c.state(SLOWDOWN, 'SlowDown')

    c.publish_scan(0.5)
    c.vel(c.publish_cmd_vel(*V), ZERO, '4. obstacle is inside stop zone')
    c.state(STOP, 'Stop')

    c.publish_scan(4.5)
    c.vel(c.publish_cmd_vel(*V), V, '5. restoring back normal operation')
    c.state(DO_NOTHING, '')


def testProcessApproach(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'Approach', 'circle', 1.0, 'approach')
    add_source(p, SCAN_NAME, 'scan')
    set_vectors(p, ['Approach'], [SCAN_NAME])
    if not c.start(p):
        return
    c.send_transforms()
    v = (0.5, 0.2, 0.0)

    c.publish_scan(3.0)
    c.vel(c.publish_cmd_vel(*v), v, '1. obstacle is far away from robot')

    c.publish_scan(1.2)
    change_ratio = (0.2 / 0.538516481) / TIME_BEFORE_COLLISION
    c.vel(c.publish_cmd_vel(*v), (0.5 * change_ratio, 0.2 * change_ratio, 0.0),
          '2. approaching obstacle (0.2 m ahead from robot footprint)',
          eps=(0.5 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION,
               0.2 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION, EPSILON))
    c.state(APPROACH, 'Approach')

    c.publish_scan(0.5)
    c.vel(c.publish_cmd_vel(1000000000.0, 0.2, 0.0), ZERO,
          '3. obstacle is inside robot footprint (impossible cmd_vel)')

    c.publish_scan(3.0)
    c.vel(c.publish_cmd_vel(*v), v, '4. restoring back normal operation')
    c.state(DO_NOTHING, '')


def testProcessApproachRotation(c):
    """Changed: upstream's obstacle comes from a range sensor (not provided);
    here the same arc of points comes from a laser scan. The footprint, the
    commands and the expected values are upstream's.

    The order of upstream's test is kept: the footprint is published before the
    transforms. For upstream that is harmless, because it places a footprint
    when a command arrives. The ROSlean node places it when it arrives, and
    ignores it if it cannot (SPEC ND18); the footprint is in the base frame
    here, which needs no transform, so the node has it all the same."""
    p = set_common_parameters()
    add_polygon(p, 'Approach', 'polygon', 1.0, 'approach')
    add_source(p, SCAN_NAME, 'scan')
    set_vectors(p, ['Approach'], [SCAN_NAME])
    if not c.start(p, shapes=[FOOTPRINT_TOPIC]):
        return
    r = 1.0
    c.d.send_shape(FOOTPRINT_TOPIC, [(r, r), (r, -r), (-r, -r), (-r, r)], BASE_FRAME_ID,
                   c.opts.settle, stamp=T0)
    c.send_transforms()
    v = (0.0, 0.0, PI / 4)

    c.publish_arc(2.0)
    c.vel(c.publish_cmd_vel(*v), v, '1. obstacle is far away from robot')

    c.publish_arc(1.4)
    c.vel(c.publish_cmd_vel(*v), (0.0, 0.0, PI / 5),
          '2. approaching rotation to obstacle (pi / 4 - pi / 20 ahead from robot)',
          eps=(EPSILON, EPSILON, (PI / 4) * (SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION)))
    c.state(APPROACH, 'Approach')

    c.publish_arc(0.5)
    c.vel(c.publish_cmd_vel(*v), ZERO, '3. obstacle is inside robot footprint')

    c.publish_arc(2.5)
    c.vel(c.publish_cmd_vel(*v), v, '4. restoring back normal operation')
    c.state(DO_NOTHING, '')


def cross_over_parameters():
    p = set_common_parameters()
    add_polygon(p, 'SlowDown', 'polygon', 2.0, 'slowdown')
    add_polygon(p, 'Approach', 'circle', 1.0, 'approach')
    add_source(p, SCAN_NAME, 'scan')
    return set_vectors(p, ['SlowDown', 'Approach'], [SCAN_NAME])


def testCrossOver(c):
    """Changed: upstream has two sources, a point cloud that stays at 2.5 m and a
    range sensor that comes closer (several sources, and both kinds, are not
    provided). Here one laser scan gives the range sensor's arc of points; the
    cloud's two points, which never decide an answer in upstream's test once the
    arc is at the same distance or nearer, are left out."""
    if not c.start(cross_over_parameters()):
        return
    c.send_transforms()

    c.publish_arc(2.5)
    change_ratio = (1.5 / 3.0) / TIME_BEFORE_COLLISION
    c.vel(c.publish_cmd_vel(3.0, 0.0, 0.0), (3.0 * change_ratio, 0.0, 0.0),
          '1. obstacle outside the slowdown zone, less than time_before_collision ahead',
          eps=(3.0 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION, EPSILON, EPSILON))
    c.state(APPROACH, 'Approach')

    c.publish_arc(1.5)
    c.vel(c.publish_cmd_vel(0.1, 0.0, 0.0), (0.1 * SLOWDOWN_RATIO, 0.0, 0.0),
          '2. obstacle inside slowdown zone, speed too slow for approach')
    c.state(SLOWDOWN, 'SlowDown')

    change_ratio = (0.5 / 1.0) / TIME_BEFORE_COLLISION
    c.vel(c.publish_cmd_vel(1.0, 0.0, 0.0), (1.0 * change_ratio, 0.0, 0.0),
          '3. faster: approach again, inside the slowdown area',
          eps=(1.0 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION, EPSILON, EPSILON))
    c.state(APPROACH, 'Approach')


def testSourceTimeout(c):
    """Changed: upstream configures a point cloud, which publishes, and a range
    sensor, which does not; the silent source makes the node stop. Here the one
    source, a laser scan, is the silent one."""
    if not c.start(cross_over_parameters()):
        return
    c.send_transforms()
    c.vel(c.publish_cmd_vel(3.0, 3.0, 3.0), ZERO, 'a source that has not published: stop')
    c.state(STOP, 'invalid source')


def testSourceTimeoutOverride(c):
    """Changed as testSourceTimeout: with `source_timeout: 0.0` the silent source
    does not stop the robot. Upstream's test sees that in the approach answer the
    other source's points lead to; here the command first passes (there are no
    points at all), then the scan arrives and the answer is upstream's."""
    p = cross_over_parameters().set('source_timeout', 0.0)
    if not c.start(p):
        return
    c.send_transforms()
    v = (3.0, 0.0, 0.0)
    c.vel(c.publish_cmd_vel(*v), v, 'a source that has not published, source_timeout 0: no stop')

    c.publish_arc(2.5)
    change_ratio = (1.5 / 3.0) / TIME_BEFORE_COLLISION
    c.vel(c.publish_cmd_vel(*v), (3.0 * change_ratio, 0.0, 0.0),
          'obstacle less than time_before_collision ahead: approach',
          eps=(3.0 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION, EPSILON, EPSILON))
    c.state(APPROACH, 'Approach')


def testCeasePublishZeroVel(c):
    """As upstream; its two sleeps of stop_pub_timeout + 0.01 s are clock steps."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_polygon(p, 'Approach', 'circle', 2.0, 'approach')
    add_source(p, SCAN_NAME, 'scan')
    set_vectors(p, ['Stop', 'Approach'], [SCAN_NAME])
    if not c.start(p):
        return
    c.send_transforms()

    c.publish_scan(1.5)
    c.vel(c.publish_cmd_vel(*V), ZERO, '1. obstacle is inside approach footprint: robot should stop')
    c.state(APPROACH, 'Approach')

    c.advance(STOP_PUB_TIMEOUT + 0.01)
    c.silent(c.publish_cmd_vel(*V, wait=0.3), '2. zero velocity is not published any more')

    c.publish_scan(3.0)
    c.vel(c.publish_cmd_vel(*V), V, '3. release robot to normal operation')
    c.state(DO_NOTHING, '')

    c.publish_scan(0.5)
    c.vel(c.publish_cmd_vel(*V), ZERO, '4. obstacle is inside stop zone')
    c.state(STOP, 'Stop')

    c.advance(STOP_PUB_TIMEOUT + 0.01)
    c.silent(c.publish_cmd_vel(*V, wait=0.3), '5. zero velocity is not published any more')


def not_enabled(c, parameter):
    """testPolygonNotEnabled and testSourceNotEnabled.

    Upstream switches `enabled` off while the node runs. The ROSlean node
    rejects every change of a parameter at run time (SPEC ND8): for it the
    first half ends with the rejection, and the robot keeps stopping. The
    second half, which both nodes run, is the same switch made in the
    parameter file."""
    def parameters():
        p = set_common_parameters()
        add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
        add_source(p, SCAN_NAME, 'scan')
        return set_vectors(p, ['Stop'], [SCAN_NAME])

    if not c.start(parameters()):
        return
    c.send_transforms()
    c.publish_scan(0.5)
    c.vel(c.publish_cmd_vel(*V), ZERO, 'enabled: the robot stops')
    c.state(STOP, 'Stop')

    accepted = c.set_bool_parameter(parameter, False)
    c.send_transforms()
    c.publish_scan(0.5)
    if c.roslean:
        tag = c.differs('ND8', 'no parameter changes at run time')
        c.check(accepted is False, f'{tag}set_parameters {parameter}=false: successful={accepted}')
        c.vel(c.publish_cmd_vel(*V), ZERO, f'{tag}the robot still stops')
    else:
        c.check(accepted is True, f'set_parameters {parameter}=false: successful={accepted}')
        c.vel(c.publish_cmd_vel(*V), V, 'disabled at run time: the robot does not stop')
        c.state(DO_NOTHING, '')
    c.stop()

    if not c.start(parameters().set(parameter, False)):
        return
    c.send_transforms()
    c.publish_scan(0.5)
    c.vel(c.publish_cmd_vel(*V), V, 'disabled in the parameter file: the robot does not stop')


def testPolygonNotEnabled(c):
    not_enabled(c, 'Stop.enabled')


def testSourceNotEnabled(c):
    not_enabled(c, SCAN_NAME + '.enabled')


def testProcessNonActive(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    set_vectors(p, ['Stop'], [SCAN_NAME])
    if not c.start(p, expect='configured'):
        return
    c.send_transforms()
    c.silent(c.publish_cmd_vel(1.0, 0.0, 0.0, wait=0.3), 'configured, not active: no cmd_vel_out')


def testIncorrectPolygonType(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'UnknownShape', 'unknown', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    c.start(set_vectors(p, ['UnknownShape'], [SCAN_NAME]), expect='refused')


def testIncorrectSourceType(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, 'UnknownSource', 'unknown')
    c.start(set_vectors(p, ['Stop'], ['UnknownSource']), expect='refused')


def testPolygonsNotSet(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    c.start(p, expect='refused')


def testSourcesNotSet(c):
    """As upstream."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    c.start(p.set('polygons', ['Stop']), expect='refused')


def testToggleService(c):
    """Not provided by the ROSlean node (SPEC ND8). What can be said for both
    nodes is whether the service is there."""
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    if not c.start(set_vectors(p, ['Stop'], [SCAN_NAME])):
        return
    name = f'/{c.side.name}/toggle'
    c.d.spin_for(1.0)
    there = c.d._has_service(name)
    if c.roslean:
        c.check(not there, c.differs('ND8', 'no toggle service') + f'service {name}: {there}')
    else:
        c.check(there, f'service {name}: {there}')


# ---- polygons_test.cpp ---------------------------------------------------------

FORWARD = (0.5, 0.0, 0.0)


def testPolygonGetStopParameters(c):
    """Upstream reads name, action type, min_points, visualize and the points
    back from the object. Here: the published polygon, the state message, and
    that one point inside does not trigger the zone and two do."""
    if not c.start(static_polygon(unit_node(POLYGON_NAME, 'stop')),
                   scan_topic=OBSERVATION_SOURCE_NAME, watch=[POLYGON_PUB_TOPIC]):
        return
    c.send_transforms()
    c.publish_rays(1, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'one point inside, min_points 2: no action')
    c.polygon(POLYGON_PUB_TOPIC, SQUARE_POLYGON, 'visualize: the polygon is published')
    c.publish_rays(2, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'two points inside: stop')
    c.state(STOP, POLYGON_NAME)


def testPolygonGetSlowdownParameters(c):
    """The action type and the slowdown ratio, seen in the answer."""
    if not c.start(static_polygon(unit_node(POLYGON_NAME, 'slowdown')),
                   scan_topic=OBSERVATION_SOURCE_NAME):
        return
    c.send_transforms()
    c.publish_rays(2, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), (0.5 * SLOWDOWN_RATIO, 0.0, 0.0), 'two points inside')
    c.state(SLOWDOWN, POLYGON_NAME)


def approach_answer(c, name, what):
    """Two points 0.2 m ahead of the shape's front edge at 0.5 m/s: 0.4 s to the
    collision, a ratio of 0.4 (the numbers of testPolygonGetCollisionTime)."""
    c.publish_rays(2, 0.7)
    c.vel(c.publish_cmd_vel(*FORWARD), (0.5 * 0.4 / TIME_BEFORE_COLLISION, 0.0, 0.0), what,
          eps=(0.5 * SIMULATION_TIME_STEP / TIME_BEFORE_COLLISION, EPSILON, EPSILON))
    c.state(APPROACH, name)


def testPolygonGetApproachParameters(c):
    """The action type and the two times of the simulation, seen in the answer."""
    if not c.start(static_polygon(unit_node(POLYGON_NAME, 'approach')),
                   scan_topic=OBSERVATION_SOURCE_NAME):
        return
    c.send_transforms()
    approach_answer(c, POLYGON_NAME, 'two points 0.2 m ahead of the polygon')


def testCircleGetParameters(c):
    """The radius of an approach circle, seen in the answer."""
    p = unit_node(CIRCLE_NAME, 'approach')
    p.set(CIRCLE_NAME + '.type', 'circle').set(CIRCLE_NAME + '.radius', CIRCLE_RADIUS)
    if not c.start(p, scan_topic=OBSERVATION_SOURCE_NAME):
        return
    c.send_transforms()
    approach_answer(c, CIRCLE_NAME, 'two points 0.2 m ahead of the circle')


def testPolygonUndeclaredActionType(c):
    """As upstream, on the node: `configure` fails."""
    c.start(static_polygon(unit_node(POLYGON_NAME, None)), expect='refused')


def testPolygonUndeclaredPoints(c):
    """As upstream: neither `points` nor `polygon_sub_topic`."""
    c.start(static_polygon(unit_node(POLYGON_NAME, 'stop'), points=None), expect='refused')


def testPolygonIncorrectActionType(c):
    """As upstream."""
    c.start(static_polygon(unit_node(POLYGON_NAME, 'incorrect_action_type')), expect='refused')


def testPolygonIncorrectPoints1(c):
    """As upstream: three points."""
    c.start(static_polygon(unit_node(POLYGON_NAME, 'stop'), INCORRECT_POINTS_1_STR),
            expect='refused')


def testPolygonIncorrectPoints2(c):
    """As upstream: a point with one coordinate."""
    c.start(static_polygon(unit_node(POLYGON_NAME, 'stop'), INCORRECT_POINTS_2_STR),
            expect='refused')


def testPolygonInvalidPointsString(c):
    """As upstream."""
    c.start(static_polygon(unit_node(POLYGON_NAME, 'stop'), INVALID_POINTS_STR),
            expect='refused')


def testPolygonMaxPoints(c):
    """Upstream: `max_points: 5` means min_points 6. The ROSlean node refuses the
    deprecated parameter (SPEC D10)."""
    p = static_polygon(unit_node(POLYGON_NAME, 'stop')).set(POLYGON_NAME + '.max_points', 5)
    if c.roslean:
        tag = c.differs('D10', 'max_points is refused')
        c.lines.append((True, f'{tag}expected: configure fails'))
        c.start(p, scan_topic=OBSERVATION_SOURCE_NAME, expect='refused')
        return
    if not c.start(p, scan_topic=OBSERVATION_SOURCE_NAME):
        return
    c.send_transforms()
    c.publish_rays(5, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'five points inside: no action')
    c.publish_rays(6, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'six points inside: stop')


def testCircleUndeclaredRadius(c):
    """As upstream: a circle with neither `radius` nor `polygon_sub_topic`."""
    p = unit_node(CIRCLE_NAME, 'stop').set(CIRCLE_NAME + '.type', 'circle')
    c.start(p, expect='refused')


def testPolygonTopicUpdate(c):
    """Upstream reads the shape back. Here: two points 0.3 m ahead pass while the
    zone has no shape, also after a message with one point, and stop the robot
    after the square has arrived; the published polygon is the square."""
    if not c.start(dynamic_polygon(unit_node(POLYGON_NAME, 'stop')),
                   scan_topic=OBSERVATION_SOURCE_NAME, shapes=[POLYGON_SUB_TOPIC],
                   watch=[POLYGON_PUB_TOPIC]):
        return
    c.send_transforms()
    c.publish_rays(2, 0.3)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'no shape yet: no action')
    c.d.send_shape(POLYGON_SUB_TOPIC, SQUARE_POLYGON[:1], BASE_FRAME_ID, c.opts.settle)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'after a message with one point: no action')
    c.d.send_shape(POLYGON_SUB_TOPIC, SQUARE_POLYGON, BASE_FRAME_ID, c.opts.settle)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'after the square: stop')
    c.polygon(POLYGON_PUB_TOPIC, SQUARE_POLYGON, 'the shape that arrived')


def shift_transform(c, shift, stamp):
    """Tester::sendTransforms(shift) of polygons_test.cpp."""
    c.d.publish_dynamic([xf(BASE_FRAME_ID, BASE2_FRAME_ID, x=shift, y=shift, stamp=stamp)],
                        c.opts.settle)


def testPolygonTopicUpdateDifferentFrame(c):
    """Upstream reads the vertices back after the message (the square shifted by
    0.1 m) and again after a newer transform and `updatePolygon`, which the node
    calls for every command (shifted by 0.2 m). The node publishes such a zone
    as it arrived, in the message's frame, so here the vertices are located by
    what triggers the zone: two points 5 cm inside or outside an edge."""
    if not c.start(dynamic_polygon(unit_node(POLYGON_NAME, 'stop')),
                   scan_topic=OBSERVATION_SOURCE_NAME, shapes=[POLYGON_SUB_TOPIC]):
        return
    c.send_transforms()
    shift_transform(c, 0.1, c.now)
    c.d.send_shape(POLYGON_SUB_TOPIC, SQUARE_POLYGON, BASE2_FRAME_ID, c.opts.settle)
    c.publish_rays(2, 0.65)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'shift 0.1: points at x = 0.65 are outside')
    c.publish_rays(2, 0.55)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'shift 0.1: points at x = 0.55 are inside')
    c.publish_rays(2, 0.35, angle=PI)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'shift 0.1: points at x = -0.35 are inside')
    c.advance(0.05)
    shift_transform(c, 0.2, c.now)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD,
          'newer transform, shift 0.2: the points at x = -0.35 are outside')
    c.publish_rays(2, 0.65)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'shift 0.2: points at x = 0.65 are inside')


def testPolygonTopicUpdateIncorrectFrame(c):
    """As upstream: a shape in a frame without transform is not taken."""
    if not c.start(dynamic_polygon(unit_node(POLYGON_NAME, 'stop')),
                   scan_topic=OBSERVATION_SOURCE_NAME, shapes=[POLYGON_SUB_TOPIC]):
        return
    c.send_transforms()
    shift_transform(c, 0.1, c.now)
    c.publish_rays(2, 0.3)
    c.d.send_shape(POLYGON_SUB_TOPIC, SQUARE_POLYGON, 'incorrect_frame', c.opts.settle)
    # The node waits for the transform, in node-clock time (SPEC N26, N33).
    c.advance(2 * UNIT_TRANSFORM_TOLERANCE)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'shape in a frame without transform: no action')


def testPolygonFootprintUpdate(c):
    """Upstream reads the footprint back. Here: an approach zone without shape
    proposes nothing; after the footprint has arrived it gives the answer of a
    fixed polygon of that shape."""
    if not c.start(dynamic_polygon(unit_node(POLYGON_NAME, 'approach')),
                   scan_topic=OBSERVATION_SOURCE_NAME, shapes=[FOOTPRINT_TOPIC]):
        return
    c.send_transforms()
    c.publish_rays(2, 0.7)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'no footprint yet: no action')
    c.d.send_shape(FOOTPRINT_TOPIC, SQUARE_POLYGON, BASE_FRAME_ID, c.opts.settle)
    approach_answer(c, POLYGON_NAME, 'two points 0.2 m ahead of the footprint')


def testPolygonPublish(c):
    """As upstream, on the node's polygon topic."""
    if not c.start(static_polygon(unit_node(POLYGON_NAME, 'stop')),
                   scan_topic=OBSERVATION_SOURCE_NAME, watch=[POLYGON_PUB_TOPIC]):
        return
    c.send_transforms()
    c.publish_scan(4.5)
    c.publish_cmd_vel(*FORWARD)
    c.polygon(POLYGON_PUB_TOPIC, SQUARE_POLYGON, 'the polygon is published')


def testPolygonDefaultVisualize(c):
    """As upstream: only `action_type` and `points` are set; nothing is published."""
    p = (Params()
         .set('cmd_vel_in_topic', CMD_VEL_IN_TOPIC)
         .set('cmd_vel_out_topic', CMD_VEL_OUT_TOPIC)
         .set('base_frame_id', BASE_FRAME_ID)
         .set('odom_frame_id', ODOM_FRAME_ID)
         .set(POLYGON_NAME + '.action_type', 'stop')
         .set(OBSERVATION_SOURCE_NAME + '.type', 'scan')
         .set(OBSERVATION_SOURCE_NAME + '.topic', OBSERVATION_SOURCE_NAME))
    set_vectors(static_polygon(p), [POLYGON_NAME], [OBSERVATION_SOURCE_NAME])
    if not c.start(p, scan_topic=OBSERVATION_SOURCE_NAME,
                   watch=[POLYGON_PUB_TOPIC, POLYGON_NAME]):
        return
    c.send_transforms()
    c.publish_scan(4.5)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'obstacle far away')
    c.polygon(POLYGON_PUB_TOPIC, None, 'visualize not set', wait=0.3)
    c.polygon(POLYGON_NAME, None, 'visualize not set', wait=0.1)


def testPolygonSourceInvalidAssociation(c):
    """Changed: upstream has three sources and names a fourth in `sources_names`.
    Here there is one source and `sources_names` names a second."""
    p = static_polygon(unit_node(POLYGON_NAME, 'stop',
                                 sources_names=[OBSERVATION_SOURCE_NAME, 'source_4']))
    c.start(p, expect='refused')


# ---- sources_test.cpp (the scan) -----------------------------------------------

# Where sources_test.cpp expects point 0 of its scan (a reading of 1 m along x,
# the source frame shifted by 0.1 m in x and y), and where the point would be
# without the shift. Each is a stop zone of 8 cm that one point triggers; the
# state message names the zone that acted, and `Unshifted` is asked first.
SHIFT_ZONES = [('Unshifted', 0.96, 1.04, -0.04, 0.04), ('Shifted', 1.06, 1.14, 0.06, 0.14)]
SHIFT = (0.1, 0.1)


def sources_scan(c, stamp, dist=1.0):
    """TestNode::publishScan of sources_test.cpp: four readings a quarter turn apart."""
    c.d.send_scan({'ranges': [dist] * 4, 'angle_min': 0.0, 'angle_max': 2 * PI,
                   'angle_increment': PI / 2, 'range_min': 0.1, 'range_max': 1.1,
                   'stamp': stamp}, c.opts.settle)


def testGetData(c):
    """The scan's part. Upstream reads the four points back; the same numbers are
    checked on the function that computes them (upstream_units.cpp). Here: the
    node acts on a point where upstream expects point 0."""
    if not c.start(sources_node(SHIFT_ZONES), scan_topic=SOURCES_SCAN_TOPIC):
        return
    c.send_transforms(ahead=0.0, source_shift=SHIFT)
    sources_scan(c, c.now)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'a point at (1.1, 0.1)')
    c.state(STOP, 'Shifted')


def testGetOutdatedData(c):
    """The scan's part: a scan older than the source timeout is no data, and the
    node, which has no other source, stops."""
    if not c.start(sources_node(SHIFT_ZONES), scan_topic=SOURCES_SCAN_TOPIC):
        return
    c.send_transforms(ahead=0.0, source_shift=SHIFT)
    sources_scan(c, c.now - round((SOURCE_TIMEOUT + 1.0) * NS))
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'scan 6 s old, source_timeout 5 s')
    c.state(STOP, 'invalid source')


def testIncorrectFrameData(c):
    """The scan's part: the only transforms are a second older than the scan, so
    the lookup fails once the transform tolerance has passed."""
    if not c.start(sources_node(SHIFT_ZONES), scan_topic=SOURCES_SCAN_TOPIC):
        return
    c.send_transforms(stamp=c.now - NS, ahead=0.0, source_shift=SHIFT)
    sources_scan(c, c.now)
    c.vel(c.late_cmd_vel(*FORWARD, advance=2 * UNIT_TRANSFORM_TOLERANCE), ZERO,
          'no transform at the scan\'s time')
    c.state(STOP, 'invalid source')


def testIncorrectData(c):
    """The scan's part: readings beyond range_max are not points."""
    if not c.start(sources_node([('Everywhere', 5.0)]), scan_topic=SOURCES_SCAN_TOPIC):
        return
    c.send_transforms(ahead=0.0, source_shift=SHIFT)
    sources_scan(c, c.now, dist=2.0)
    c.vel(c.publish_cmd_vel(*FORWARD), FORWARD, 'readings of 2 m, range_max 1.1 m: no points')


def testIgnoreTimeShift(c):
    """The scan's part: without base shift correction the newest transform is
    used, whatever its age."""
    if not c.start(sources_node(SHIFT_ZONES, base_shift_correction=False),
                   scan_topic=SOURCES_SCAN_TOPIC):
        return
    c.send_transforms(stamp=c.now - NS, ahead=0.0, source_shift=SHIFT)
    sources_scan(c, c.now)
    c.vel(c.publish_cmd_vel(*FORWARD), ZERO, 'a point at (1.1, 0.1)')
    c.state(STOP, 'Shifted')


# ---- the configurations of the tests that are not rewritten ----------------------

def config_limit():
    p = set_common_parameters()
    add_polygon(p, 'Limit', 'polygon', 3.0, 'limit')
    add_polygon(p, 'SlowDown', 'polygon', 2.0, 'slowdown')
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, SCAN_NAME, 'scan')
    return set_vectors(p, ['Limit', 'SlowDown', 'Stop'], [SCAN_NAME])


def config_polygon_source():
    p = set_common_parameters().set('source_timeout', 0.1)
    add_polygon(p, 'SlowDown', 'polygon', 2.0, 'slowdown')
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, POLYGON_SOURCE_NAME, 'polygon')
    return set_vectors(p, ['SlowDown', 'Stop'], [POLYGON_SOURCE_NAME])


def config_range_source():
    p = set_common_parameters()
    add_polygon(p, 'Approach', 'polygon', 1.0, 'approach')
    add_source(p, RANGE_NAME, 'range')
    return set_vectors(p, ['Approach'], [RANGE_NAME])


def config_pointcloud_source():
    p = set_common_parameters()
    add_polygon(p, 'Stop', 'polygon', 1.0, 'stop')
    add_source(p, POINTCLOUD_NAME, 'pointcloud')
    return set_vectors(p, ['Stop'], [POINTCLOUD_NAME])


def config_two_sources():
    p = set_common_parameters()
    add_polygon(p, 'SlowDown', 'polygon', 2.0, 'slowdown')
    add_polygon(p, 'Approach', 'circle', 1.0, 'approach')
    add_source(p, POINTCLOUD_NAME, 'pointcloud')
    add_source(p, RANGE_NAME, 'range')
    return set_vectors(p, ['SlowDown', 'Approach'], [POINTCLOUD_NAME, RANGE_NAME])


def config_velocity_polygon():
    p = set_common_parameters()
    add_polygon(p, 'VelocityPolygon', 'velocity_polygon', 1.0, 'stop')
    add_velocity_sub_polygon(p, 'VelocityPolygon', 'Forward', 0.0, 0.5, 0.0, 1.0, 4.0)
    add_velocity_sub_polygon(p, 'VelocityPolygon', 'Backward', -0.5, 0.0, 0.0, 1.0, 2.0)
    p.set('VelocityPolygon.velocity_polygons', ['Forward', 'Backward'])
    add_source(p, SCAN_NAME, 'scan')
    return set_vectors(p, ['VelocityPolygon'], [SCAN_NAME])


def config_sources_names():
    p = set_common_parameters()
    add_source(p, SCAN_NAME, 'scan')
    add_source(p, RANGE_NAME, 'range')
    add_polygon(p, 'StopOnRangeSource', 'polygon', 1.0, 'stop', [RANGE_NAME])
    add_polygon(p, 'SlowdownOnAllSources', 'polygon', 1.0, 'slowdown')
    return set_vectors(p, ['StopOnRangeSource', 'SlowdownOnAllSources'], [SCAN_NAME, RANGE_NAME])


def config_dynamic_radius():
    p = unit_node(CIRCLE_NAME, 'stop')
    p.set(CIRCLE_NAME + '.type', 'circle').set(CIRCLE_NAME + '.polygon_sub_topic', POLYGON_SUB_TOPIC)
    return p


# name, the SPEC's reason, parameters, the upstream tests that need the feature.
CONFIGURATIONS = [
    ('limit-action', 'the `limit` action', config_limit,
     'testProcessStopSlowdownLimit (as written), testPolygonGetLimitParameters'),
    ('polygon-source', 'a source of type `polygon`', config_polygon_source, 'testPolygonSource'),
    ('range-source', 'a source of type `range`', config_range_source,
     'testProcessApproachRotation (as written)'),
    ('pointcloud-source', 'a source of type `pointcloud`', config_pointcloud_source,
     'testPointCloudMinRange, the cloud of testVelocityPolygonStop*'),
    ('two-sources', 'several sources', config_two_sources,
     'testCrossOver, testSourceTimeout, testSourceTimeoutOverride (as written)'),
    ('velocity-polygon', 'a zone of type `velocity_polygon`', config_velocity_polygon,
     'testVelocityPolygonStop, testVelocityPolygonStopGlobalHeight, velocity_polygons_test.cpp'),
    ('sources-names', 'several sources, a zone bound to one of them', config_sources_names,
     'testSourceAssociatedToPolygon, testPolygonSourceAssociation'),
    ('dynamic-radius', 'a circle whose radius arrives on a topic (ND12)', config_dynamic_radius,
     'testCircleTopicUpdate'),
]


def configuration_test(why, parameters, tests):
    def run(c):
        if c.roslean:
            c.lines.append((True, c.differs('D1', why + ' is not provided')
                            + 'expected: configure fails'))
            c.start(parameters(), expect='refused')
        elif c.start(parameters(), connect=False):
            c.check(True, 'configured and activated')
    run.__doc__ = f'The configuration of {tests}: upstream accepts it, the ROSlean node refuses it.'
    return run


TESTS = [
    testToggleService, testProcessStopSlowdownLimit, testProcessApproach,
    testProcessApproachRotation, testCrossOver, testSourceTimeout, testSourceTimeoutOverride,
    testCeasePublishZeroVel, testPolygonNotEnabled, testSourceNotEnabled, testProcessNonActive,
    testIncorrectPolygonType, testIncorrectSourceType, testPolygonsNotSet, testSourcesNotSet,
    testPolygonGetStopParameters, testPolygonGetSlowdownParameters,
    testPolygonGetApproachParameters, testCircleGetParameters, testPolygonUndeclaredActionType,
    testPolygonUndeclaredPoints, testPolygonIncorrectActionType, testPolygonIncorrectPoints1,
    testPolygonIncorrectPoints2, testPolygonMaxPoints, testCircleUndeclaredRadius,
    testPolygonTopicUpdate, testPolygonTopicUpdateDifferentFrame,
    testPolygonTopicUpdateIncorrectFrame, testPolygonFootprintUpdate, testPolygonPublish,
    testPolygonDefaultVisualize, testPolygonInvalidPointsString,
    testPolygonSourceInvalidAssociation,
    testGetData, testGetOutdatedData, testIncorrectFrameData, testIncorrectData,
    testIgnoreTimeShift,
]
ALL = [(f.__name__, f) for f in TESTS] + [
    ('config-' + name, configuration_test(why, parameters, tests))
    for name, why, parameters, tests in CONFIGURATIONS]


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('node', nargs='?', default=UPSTREAM)
    ap.add_argument('--roslean', action='store_true')
    ap.add_argument('--only', default='')
    ap.add_argument('--settle', type=float, default=0.2)
    ap.add_argument('--logs', default='')
    ap.add_argument('--list', action='store_true')
    opts = ap.parse_args()
    if opts.list:
        for name, f in ALL:
            print(f'{name}: {" ".join(f.__doc__.split())}')
        return 0
    only = [n for n in opts.only.split(',') if n]
    unknown = set(only) - {n for n, _ in ALL}
    if unknown:
        sys.exit(f'no such test: {sorted(unknown)}')
    if opts.logs:
        os.makedirs(opts.logs, exist_ok=True)
    exe = resolve(opts.node)
    rclpy.init()
    checks = failures = 0
    failed, tags = [], []
    for name, f in ALL:
        if only and name not in only:
            continue
        c = Case(name, exe, opts)
        try:
            f(c)
            if c.side and c.side.proc.poll() is not None:
                c.check(False, f'the node exited with code {c.side.proc.returncode}')
        except RuntimeError as e:
            c.check(False, str(e))
        finally:
            c.stop()
        print(f'--- {name}')
        for ok, text in c.lines:
            print(f"{'ok  ' if ok else 'FAIL'}  {text}")
        sys.stdout.flush()
        checks += len(c.lines)
        bad = sum(not ok for ok, _ in c.lines)
        failures += bad
        if bad or not c.lines:
            failed.append(name)
            failures += not c.lines
        tags += c.tags
    rclpy.shutdown()
    print(f'\n{checks} check(s), {failures} failure(s)' + (f': {", ".join(failed)}' if failed else ''))
    if tags:
        print('expected differences from upstream: '
              + ', '.join(f'{t} x{tags.count(t)}' for t in sorted(set(tags))))
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())
