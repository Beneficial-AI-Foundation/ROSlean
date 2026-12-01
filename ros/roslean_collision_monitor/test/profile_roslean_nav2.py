"""Where the ROSlean node is expected to differ from upstream in scenario_nav2.py.

    scenario_nav2.py roslean_collision_monitor/collision_monitor --profile profile_roslean_nav2

The expectations of scenario_nav2.py are what upstream's binary does. This
file is the one place that states an answer the ROSlean node is to give
differently, each with the number of the difference in
docs/collision_monitor/SPEC.md, "Deliberate differences". Anything not listed must be
exactly as upstream, and a listed difference that does not occur is a
failure too.

Written by T07, before the node has the extension (T06): nothing here has
been run against a node that implements it. Only the differences a scenario
can see and that do not depend on where the transform is applied are stated
(ND4, ND5, ND6, and the wording of the refusal, ND11; ND6 as changed by T09 for
finding 1 of the review CM5). T08 runs the node
through the scenarios and completes this file: what the node does at a zone
boundary after a transform (ND1, and D3/D4 of SPEC.md) is deliberately not
stated here. The scenarios keep every point at least 0.125 m from every
zone edge, with one exception: `shift-interpolation` puts points exactly on
a circle and one float32 step inside it, to pin upstream's interpolation.
The two nodes are not expected to agree there (the ROSlean node's points are
a second floating-point evaluation of upstream's formula, and its zones are
in millimetres), so that scenario is not run for this node.

EXPECT maps a scenario name to a dict with any of

  diffs    {text: dict(tag, why[, out][, state][, polys])}
                           the check whose label contains `text` differs:
                           `out` (None: nothing published), `state` (None: no
                           state message) and `polys` replace upstream's
  refused  (tag, why)      the node must fail `configure`; the steps are not run
  log      (tag, why, [needle, ...])
                           the node's refusal is worded differently: these
                           must be in its output instead of upstream's text
  skip     (tag, why)      not run
"""

ND4 = 'after shutdown the node publishes nothing (SPEC_NAV2 E5); upstream keeps answering'
ND6 = ('after a polygon message with a non-finite coordinate the zone has no shape and demands '
       'its action until a usable message arrives: a stop, where upstream passes')
ND6_STATE = "the stop demanded since the NaN message never ended, so no state message"
ND11 = 'the same refusal; the message also says that footprint_topic is read for approach only'
# The approach action (SPEC_NAV2 section 14). Written from the specification
# on 2026-12-01 and NOT yet run against the node.
ND15 = ('an approach zone whose time_before_collision or simulation_time_step is not finite and '
        'positive is refused at configuration; upstream runs with it')
ND16 = ('a footprint message whose pose cannot be looked up is ignored and the zone keeps the '
        'footprint it had (ND16, ND18); upstream takes the vertices as they are, in the '
        "message's frame")
ND16_STATE = 'the zero demanded since the first footprint never ended, so no state message'
ND17 = ('the footprint is placed with the full transform from its frame to the base frame, '
        'upstream with the position and yaw of the base alone: with the base pitched by 0.5 rad '
        'the square is 0.351 m long here and 0.4 m upstream')

EXPECT = {
    'lifecycle-shutdown-active': {'diffs': {
        'STILL FORWARDED': dict(tag='ND4', why=ND4, out=None),
        'a stop is still decided and published': dict(tag='ND4', why=ND4, out=None, state=None),
    }},
    'polygon-topic': {'diffs': {
        # Upstream: the NaN box replaces the box, the point passes and the
        # state returns to normal; the next box stops again and reports it.
        # Here the zone stops from the NaN message on, and shows no polygon.
        'a box with a NaN coordinate is ACCEPTED': dict(
            tag='ND6', why=ND6, out=(0.0, 0.0, 0.0), state=None,
            polys=(('Dyn', 'base_footprint', []),)),
        'the box once more: stop': dict(tag='ND6', why=ND6_STATE, state=None),
    }},
    'polygon-topic-nan': {'diffs': {
        # Review CM5, finding 1. Upstream's zone with a NaN vertex catches
        # some points and not others; the node stops for all of them.
        'inside the square: PASSES': dict(tag='ND6', why=ND6, out=(0.0, 0.0, 0.0), state=None),
        'NaN in the 1st vertex, reading 5 m behind: stop': dict(
            tag='ND6', why=ND6_STATE, state=None),
    }},
    'state-name-collision': {'refused': (
        'ND5', 'a zone named "invalid source" is refused: the state topic could not tell it '
               'from an invalid source')},
    'shift-interpolation': {'skip': (
        'ND1', 'points exactly on a zone boundary: the two nodes are not expected to agree')},
    'approach-zero-horizon': {'refused': ('ND15', ND15)},
    'approach-negative-horizon': {'refused': ('ND15', ND15)},
    'approach-footprint-no-pose': {'diffs': {
        # The first footprint could be placed; the three that cannot be are
        # ignored, so the reading inside the robot is answered with zero
        # throughout and the state does not change.
        'the same vertices in a frame without transform': dict(
            tag='ND16', why=ND16, out=(0.0, 0.0, 0.0), state=None),
        'a square around the origin in a frame without transform': dict(
            tag='ND16', why=ND16_STATE, state=None),
        'a footprint stamped 3 s after the newest odom sample': dict(
            tag='ND16', why=ND16, out=(0.0, 0.0, 0.0), state=None),
    }},
    'approach-footprint-tilted': {'diffs': {
        # 0.19 m is outside a footprint whose front edge is at 0.176 m, and
        # the command drives away from the reading.
        'inside the footprint placed by yaw alone': dict(
            tag='ND17', why=ND17, out=(-0.5, 0.0, 0.0), state=None),
        'a point 0.25 m ahead, driving away: outside, passes': dict(
            tag='ND17', why='the state was never other than normal', state=None),
    }},
    'footprint-edit-stop': {'log': ('ND11', ND11, ['polygon_sub_topic'])},
    'footprint-edit-slowdown': {'log': ('ND11', ND11, ['polygon_sub_topic'])},
    'footprint-edit-example-file': {'log': ('ND11', ND11, ['polygon_sub_topic'])},
}
