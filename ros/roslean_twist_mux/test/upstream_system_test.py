#!/usr/bin/env python3
"""Upstream twist_mux's system test, run on two twist_mux nodes side by side.

    upstream_system_test.py NODE OTHER

NODE and OTHER are executable paths or `<package>/<executable>` (to test one
node alone, name it twice).

The tests are those of twist_mux 4.5.0 (Apache License 2.0):
`test/system.test.py` has test_empty and test_basic and, commented out,
test_basic_with_priorities; `test/system_blackbox.py`, the ROS 1 original of
the same file, has all three. The configuration is upstream's
`test/system_config.yaml`, and as in upstream's launch file `lock_1` is
published as false at 20 Hz throughout (that lock has a timeout, and a lock
that is not heard from counts as locked).

Upstream does not run these tests: its CMakeLists registers
`test_joystick_relay.py` only, and `system.test.py` as it stands cannot pass
(its subscriber is in the namespace `ns`, where the node does not publish;
its messages are Twist, while the node expects TwistStamped unless
`use_stamped` is false; `test_empty` catches its own failure). So what is
taken from upstream is what each test sends and what it expects, not its
code:

  test_empty                   no input: nothing is published
  test_basic                   input 1 at 5 Hz: its messages are published
  test_basic_with_priorities   input 1 at 5 Hz is used; input 3 (higher
                               priority) at 10 Hz takes over; input 3 stops,
                               and 0.5 s later (its timeout is 0.3 s) input 1
                               is used again

They run as the other tests of this directory do: under simulated time, on a
50 ms grid, with the machinery of random_diff.py, so every decision is
checked, not a sample of the output every 0.3 s. No message falls on a
timeout boundary. docs/UPSTREAM_TESTS.md lists every upstream test and what
became of it.
"""

import sys

import rclpy

from random_diff import NS, STEP, resolve, run_case

# test/system_config.yaml: (name, topic, timeout, priority)
CFG = {
    'inputs': [('input1', 'vel_1', 0.7, 5), ('input2', 'vel_2', 0.0, 1),
               ('input3', 'vel_3', 0.3, 10)],
    'locks': [('emergency_255', 'lock_1', 0.5, 255), ('emergency_10', 'lock_2', 0.0, 10)],
    'stamped': False,
}
VEL_1, VEL_3 = 0, 2
LOCK_1 = 0
BASE = 100 * NS


def schedule(ticks, senders):
    """Events for `ticks` steps of 50 ms. Every step: the clock, `lock_1` false,
    then for each (input, first, last, period, offset) whose turn it is a command.

    Returns the events and, per command, (tick, input).
    """
    events, sent = [('clock', BASE)], []
    for k in range(ticks):
        events.append(('clock', BASE + (k + 1) * STEP))
        events.append(('lock', LOCK_1, False))
        for inp, first, last, period, offset in senders:
            if first <= k < last and k % period == offset:
                events.append(('cmd', inp))
                sent.append((k, inp))
    return events, sent


def test_empty():
    events, _ = schedule(20, [])
    return events, '', 'twist_mux should not be publishing without any input'


def test_basic():
    events, sent = schedule(20, [(VEL_1, 0, 20, 4, 0)])
    return events, '1' * len(sent), 'input 1 at 5 Hz: every message is published'


def test_basic_with_priorities():
    # Steps 0-19: input 1 alone. Steps 20-39: input 3 as well, at 10 Hz, on the
    # odd steps. From step 40: input 1 alone again; input 3 was last heard at
    # step 39 and its timeout is 0.3 s, six steps.
    events, sent = schedule(60, [(VEL_1, 0, 60, 4, 0), (VEL_3, 20, 40, 2, 1)])
    first_3, last_3 = 21, 39
    want = ''
    for k, inp in sent:
        if inp == VEL_3:
            want += '1'
        else:
            assert k - last_3 != 6, 'a message on the timeout boundary'
            want += '1' if k < first_3 or k - last_3 > 6 else '0'
    return events, want, ('input 1 is used; input 3 has priority over it; '
                          'input 3 stops and times out: input 1 is used again')


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    exes = [resolve(sys.argv[1]), resolve(sys.argv[2])]
    rclpy.init()
    bad = 0
    for test in (test_empty, test_basic, test_basic_with_priorities):
        events, want, what = test()

        def judge(res):
            return (res['a'] == res['b'] == res['model'] == want and not res['problems']
                    and res.get('received') == {'a': want.count('1'), 'b': want.count('1')})

        res = run_case(test.__name__, CFG, events, exes)
        ok = judge(res)
        if not ok:  # once more, slowly: harness timing or a real difference
            first = res
            res = run_case(test.__name__ + '_r', CFG, events, exes, settle=0.3)
            ok = judge(res)
            print(f'  first  {first}\n  retry  {res}')
        bad += not ok
        print(f"{'ok  ' if ok else 'FAIL'}  {test.__name__}: {what}\n"
              f"      expected {want or '(nothing)'}\n"
              f"      NODE     {res['a'] or '(nothing)'}\n"
              f"      OTHER    {res['b'] or '(nothing)'}", flush=True)
    rclpy.shutdown()
    print(f'{bad} failure(s) in 3 tests')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
