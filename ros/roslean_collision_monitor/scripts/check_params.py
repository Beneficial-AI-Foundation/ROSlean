#!/usr/bin/env python3
# Copyright 2026 Beneficial AI Foundation
# Licensed under the Apache License, Version 2.0.
"""A first look at a parameter file: would the Lean-backed collision monitor refuse it?

    python3 check_params.py FILE.yaml [FILE.yaml ...]

Reads every collision monitor section of each file (a `ros__parameters`
mapping with `polygons` or `observation_sources`, under any node name) and
prints what is in it that the node does not provide or refuses: actions
other than `stop`, `slowdown` and `approach`, zone types other than `polygon`
and `circle`, more or fewer than one source, a source that is not a laser
scan, and the smaller cases of docs/collision_monitor/differences.md,
"Features left out". It also checks the numbers the node checks when it is
configured, and their types (an integer where the node reads a decimal number
is refused there: write `2.0`, not `2`): the timeouts `source_timeout`, the
source's own `source_timeout` and `stop_pub_timeout` (D9); a circle's
`radius` (D4, D12); a polygon's `points`, read as the node reads them (at
least four vertices, each within 999.997 m of both axes; D12); `min_points`
(D10); and on slowdown and approach zones `slowdown_ratio` (D5),
`time_before_collision` and `simulation_time_step` (ND15). Only the zones
named in `polygons` and the sources named in `observation_sources` are
looked at, because only those are read by the node (and by upstream's).

Needs Python with PyYAML and nothing else: it runs before anything is built.

Exit code: 0 nothing unsupported found in any section; 1 something found;
2 no collision monitor section in a file, or a file that cannot be read.

This is not the node's own check and does not replace it. It does not see
values that come from launch substitutions or from the command line, nor the
types of the parameters not named above. The authority is the node: its
`configure` transition fails with one message that names every refused
parameter (docs/collision_monitor/DROP_IN.md, "Check your parameters
first").
"""

from fractions import Fraction
import math
import re
import struct
import sys

import yaml


# The core's limits (SRC/LEAN/CODE/ROSleanCore/CollisionMonitorConvert.lean).
TIMEOUT_LIMIT_S = 9.2e9         # timeoutNs: refused at this or more
COORD_LIMIT_MM = 1000000        # coordLimit: a circle's radius
VERTEX_LIMIT_MM = 1000000 - 3   # Shape.ok: a polygon's vertices
DECIMAL = 'must be written as a decimal number, such as {}'
NUMBER = re.compile(r'[-+]?(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][-+]?[0-9]+)?')
# How rcl_yaml_param_parser types a plain scalar: an integer if strtol (base 0)
# reads all of it, otherwise a double if strtod reads all of it. PyYAML (YAML
# 1.1) reads fewer forms as numbers (not `1e3`, `+.5`, `inf`, `nan`, `0x1p3`,
# `0X10`, `08`, or an integer beyond 64 bits as ROS does), so a text that ROS
# reads as a number is taken as that number here. A quoted number is text for
# ROS too; it is recognised if PyYAML would read it, written plain, as a number
# (`"0.5"`, `"4"`), and not otherwise (`"1e3"`, `"+.5"`): those pass here and
# the node refuses them.
ROS_INT = re.compile(r'[-+]?(?:0[xX][0-9a-fA-F]+|0[0-7]*|[1-9][0-9]*)')
ROS_DOUBLE = re.compile(
    r'[-+]?(?:(?:[0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE][-+]?[0-9]+)?'
    r'|0[xX](?:[0-9a-fA-F]+\.?[0-9a-fA-F]*|\.[0-9a-fA-F]+)(?:[pP][-+]?[0-9]+)?'
    r'|inf(?:inity)?|nan)', re.IGNORECASE)


def quoted_number(text):
    """Whether PyYAML reads `text`, written plain, as a number: then it was quoted."""
    return not isinstance(yaml.safe_load(text), str)


def decimal(value):
    """Return the value as the node reads a decimal number, or None if it is not one."""
    if isinstance(value, float):
        return value
    if isinstance(value, int) and not isinstance(value, bool) and not -2**63 <= value < 2**63:
        return float(value)  # strtol overflows; rcl reads it with strtod
    if (isinstance(value, str) and ROS_DOUBLE.fullmatch(value) and not ROS_INT.fullmatch(value)
            and not quoted_number(value)):
        text = value.lower().lstrip('+')
        number = float.fromhex(text) if 'x' in text else float(text)
        return number if math.isfinite(number) or 'inf' in text or 'nan' in text else None
    return None


def whole(value):
    """Return the value as the node reads a whole number, or None if it is not one."""
    if isinstance(value, int) and not isinstance(value, bool):
        return value if -2**63 <= value < 2**63 else None
    if isinstance(value, str) and ROS_INT.fullmatch(value) and not quoted_number(value):
        text = value.lower()
        sign = -1 if text.startswith('-') else 1
        digits = text.lstrip('+-')
        base = 16 if digits.startswith('0x') else 8 if digits[:1] == '0' else 10
        number = sign * int(digits, base)
        return number if -2**63 <= number < 2**63 else None
    return None


def float32(text):
    """Return the single-precision value `>> float` reads, or None if it fails."""
    value = float(text)
    if not math.isfinite(value):
        return None
    try:
        return struct.unpack('<f', struct.pack('<f', value))[0]
    except OverflowError:
        return None


def parse_points(text):
    """Return (vertices, error) of a `points` string, as the node reads it."""
    # Upstream's parseVVF, as parse_vvf and parse_points in conversions.hpp.
    result, current, depth, i = [], [], 0, 0
    while i < len(text):
        c = text[i]
        if c == '[':
            depth += 1
            if depth > 2:
                return [], 'Array depth greater than 2'
            current = []
            i += 1
        elif c == ']':
            depth -= 1
            if depth < 0:
                return [], 'More close ] than open ['
            i += 1
            if depth == 1:
                result.append(current)
        elif c in ', \t':
            i += 1
        else:
            if depth != 2:
                return [], f"Numbers at depth other than 2. Char was '{c}'."
            j = i
            while j < len(text) and text[j].isspace():
                j += 1
            m = NUMBER.match(text, j)
            value = float32(m.group()) if m else None
            if value is None:
                break  # the stream fails, and the loop ends
            current.append(value)
            i = m.end()
    if depth != 0:
        return [], 'Unterminated vector string.'
    for v in result:
        if len(v) != 2:
            return [], f'every point must be a pair of numbers; found one with {len(v)}'
    return result, ''


def millimetres_up(metres):
    """Return radiusMm: the magnitude in whole millimetres rounded up, plus 1."""
    return math.ceil(abs(Fraction(metres)) * 1000) + 1


def millimetres_nearest(metres):
    """Return vertexMm in magnitude: whole millimetres, a half rounded away from zero."""
    return math.floor(abs(Fraction(metres)) * 1000 + Fraction(1, 2))


def timeout_problem(value):
    """Return why the node refuses this timeout, or None."""
    value = decimal(value)
    if value is None:
        return DECIMAL.format('2.0')
    if not math.isfinite(value) or value < 0 or value >= TIMEOUT_LIMIT_S:
        return 'must be finite, not negative and below 9.2e9 s (D9)'
    return None


def polygon_problems(name, zone):
    """Return why the node refuses this polygon's shape, as read_zone decides it."""
    points = zone.get('points')
    if 'points' in zone and not isinstance(points, str):
        return [f'{name}.points: {points!r} (must be a string such as "[[x, y], ...]")']
    vertices, error = parse_points(points) if points is not None else ([], '')
    if points is not None and not error and len(vertices) > 3:
        far = [v for v in vertices if max(map(millimetres_nearest, v)) > VERTEX_LIMIT_MM]
        if far:
            return [f'{name}.points: {far[0]} is not within 999.997 m of both axes (D12)']
        return []
    # Without usable points the shape comes from a topic, if there is one: an
    # approach zone always has `footprint_topic` (upstream's default).
    if zone.get('action_type') == 'approach' or 'polygon_sub_topic' in zone:
        return []
    if points is None:
        return [f'{name}: a polygon without points and without polygon_sub_topic'
                + (' (footprint_topic is read for approach only)'
                   if 'footprint_topic' in zone else '')]
    if error:
        return [f'{name}.points: {error}']
    return [f'{name}.points: {len(vertices)} vertices (a polygon needs at least four)']


def sections(node, path=''):
    """Every `ros__parameters` mapping that has `polygons` or `observation_sources`."""
    if not isinstance(node, dict):
        return
    for key, value in node.items():
        if key == 'ros__parameters' and isinstance(value, dict) and (
                'polygons' in value or 'observation_sources' in value):
            yield path or '/', value
        else:
            yield from sections(value, f'{path}/{key}')


def unsupported(p):
    """What the section `p` asks for that the node does not provide."""
    bad = []
    if p.get('use_realtime_priority'):
        bad.append('use_realtime_priority: true')
    for key in ('source_timeout', 'stop_pub_timeout'):
        problem = key in p and timeout_problem(p[key])
        if problem:
            bad.append(f'{key}: {p[key]!r} ({problem})')
    sources = list(p.get('observation_sources') or [])
    if len(sources) != 1:
        bad.append(f'observation_sources names {len(sources)} sources; the node takes exactly one')
    for name in sources:
        source = p.get(name) or {}
        if source.get('type', 'scan') != 'scan':
            bad.append(f"{name}.type: {source.get('type')} (only scan)")
        if 'roslean_sensor_pose' in source:
            bad.append(f'{name}.roslean_sensor_pose (removed; the pose comes from TF)')
        problem = 'source_timeout' in source and timeout_problem(source['source_timeout'])
        if problem:
            bad.append(f"{name}.source_timeout: {source['source_timeout']!r} ({problem})")
    zones = list(p.get('polygons') or [])
    if len(set(zones)) != len(zones) or '' in zones or 'invalid source' in zones:
        bad.append('polygons: a name twice, an empty name, or the name "invalid source"')
    for name in zones:
        zone = p.get(name) or {}
        if zone.get('action_type') not in ('stop', 'slowdown', 'approach'):
            bad.append(f"{name}.action_type: {zone.get('action_type')} "
                       '(only stop, slowdown and approach)')
        if zone.get('action_type') == 'approach':
            # ND15: both finite and positive, at most 1000 steps to the horizon. A
            # value that is not a decimal number is refused, and the default used.
            times = []
            for key, default in (('time_before_collision', 2.0), ('simulation_time_step', 0.1)):
                value = decimal(zone.get(key, default))
                if value is None:
                    bad.append(f'{name}.{key}: {zone[key]!r} ({DECIMAL.format(default)})')
                times.append(default if value is None else value)
            horizon, step = times
            usable = all(math.isfinite(v) and v > 0 for v in (horizon, step))
            if not usable or horizon / step > 1000:
                bad.append(f'{name}.time_before_collision and simulation_time_step: '
                           f'{horizon}, {step} (both finite and positive, at most 1000 steps)')
        if zone.get('type') not in ('polygon', 'circle'):
            bad.append(f"{name}.type: {zone.get('type')} (only polygon and circle)")
        if zone.get('type') == 'circle' and 'radius' not in zone:
            bad.append(f'{name}: a circle without radius')
        elif zone.get('type') == 'circle':
            radius = decimal(zone['radius'])
            if radius is None:
                bad.append(f"{name}.radius: {zone['radius']!r} ({DECIMAL.format('0.5')})")
            elif not math.isfinite(radius) or millimetres_up(radius) > COORD_LIMIT_MM:
                bad.append(f'{name}.radius: {radius} (finite, and at most 999.999 m in '
                           'magnitude; D4, D12)')
        if zone.get('type') == 'polygon':
            bad += polygon_problems(name, zone)
        if 'min_points' in zone:
            count = whole(zone['min_points'])
            if count is None:
                bad.append(f"{name}.min_points: {zone['min_points']!r} (must be a whole number)")
            elif not -2**31 <= count < 2**31:
                bad.append(f'{name}.min_points: {count} (outside the range of a 32-bit '
                           'integer; D10)')
        if 'max_points' in zone:
            bad.append(f'{name}.max_points (use min_points)')
        if 'sources_names' in zone and list(zone['sources_names'] or []) != sources:
            bad.append(f'{name}.sources_names: not the one source')
        # Read on a slowdown zone only, as upstream: elsewhere it may hold anything.
        ratio = decimal(zone.get('slowdown_ratio', 0.5))
        if zone.get('action_type') == 'slowdown' and ratio is None:
            bad.append(f"{name}.slowdown_ratio: {zone['slowdown_ratio']!r} "
                       f"({DECIMAL.format('0.5')})")
        elif zone.get('action_type') == 'slowdown' and (
                ratio < 0 or str(zone.get('slowdown_ratio')).startswith('-')):
            bad.append(f'{name}.slowdown_ratio: {ratio} (negative)')
    return bad


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    code = 0
    for file in sys.argv[1:]:
        try:
            with open(file) as f:
                content = yaml.safe_load(f)
        except (OSError, yaml.YAMLError) as e:
            print(f'{file}: cannot be read: {e}')
            code = max(code, 2)
            continue
        found = False
        for path, p in sections(content):
            if 'frequency' in p and 'cmd_vel_in_topic' not in p and 'detector' in path:
                continue  # a collision_detector section
            found = True
            bad = unsupported(p)
            if bad:
                code = max(code, 1)
                print(f'{file}: {path}: NOT ACCEPTED by the Lean-backed node:')
                for line in bad:
                    print(f'    {line}')
            else:
                print(f'{file}: {path}: nothing unsupported found')
        if not found:
            print(f'{file}: no collision monitor section found')
            code = max(code, 2)
    sys.exit(code)


if __name__ == '__main__':
    main()
