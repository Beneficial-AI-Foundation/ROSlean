# Twist mux: differences from upstream

`roslean_twist_mux` is meant to decide as upstream `twist_mux` 4.5.0 decides.
This document lists where it does not, what it leaves out, and what its
proofs take on trust. Everything not listed here is reproduced as upstream
has it, including the behaviour people find surprising (see "Worth knowing"
in [PROVED.md](../../PROVED.md)).

The differences are numbered `D1`, `D2`, …; code comments and other documents
cite them by these numbers.

## Differences from upstream

| # | Upstream | ROSlean | Why |
| --- | --- | --- | --- |
| D1 | — | — | Withdrawn. ROSlean used to reject equal input priorities at start-up. It now does what upstream does: of two inputs with the same priority, the one listed first wins, and the node takes the order from the same `list_parameters` call as upstream. That call returns the parameter names `topics.<name>.…` in byte (ASCII) order, not in the order of the parameter file, so the input whose name sorts first wins (`config/example.yaml` says the same). Each name is compared with the dot that follows it: `Zeta` comes before `alpha`, and `nav-2` before `nav`, because `-` sorts before `.`. The number is kept so that the others stay stable. |
| D2 | The age of a message, `now − stamp`, is computed in floating-point seconds | Integer nanoseconds throughout; timeouts are truncated to nanoseconds as upstream | No floating point in the core. The two can differ only when the age is within about a microsecond of the timeout; see [Extent of D2](#extent-of-d2). |
| D3 | Diagnostics publisher, `twist_marker`, `joystick_relay` | Not provided. Where the helper nodes are wanted, upstream's are used: the launch file starts them from the package `twist_mux` ([DROP_IN.md](DROP_IN.md)) | Out of scope. |
| D4 | The clock is read again for every expiry check within one callback | One clock reading per message, used for the stamp and for all checks | Makes a decision a function of the state and the message. Upstream's checks can cross a timeout boundary during the callback, and can expire even the input that has just arrived if its timeout is short enough. |
| D5 | NaN, infinite or very large timeouts are accepted; beyond ±2⁶³ ns the conversion is undefined behaviour | Non-finite timeouts and timeouts of magnitude 9.2·10⁹ s or more are rejected at start-up | Avoids undefined behaviour. Slightly conservative: 9.2·10⁹ s to 9.22·10⁹ s is still well defined upstream. |
| D6 | The priority is read as a 32-bit `int` before it is clamped to 0…255 | Clamped from the 64-bit parameter value | Differs only for priorities beyond ±2³¹. |
| D7 | A start-up error escapes `main` and aborts the process (SIGABRT) | Logged as FATAL, exit code 1 | Clean failure. Visible to launch files that inspect exit codes. |
| D8 | — | A negative node time would be treated as 0 | Not observable: `rclcpp` aborts both nodes on a negative `/clock` value before either sees it. The clamp is defensive only. |
| D9 | Ships a launch file | Withdrawn. `twist_mux_launch.py` is installed with the same arguments and defaults, together with copies of upstream's three config files. Upstream's ROS 1 file `twist_mux.launch` is not copied. | — |

### Extent of D2

Measured against upstream, and reproduced bit for bit by emulating upstream's
arithmetic (`double(ns) / 1e9`):

- The two nodes agree whenever the age of the message is more than 400 ns
  from the timeout at today's Unix time, and always under simulated time
  except *exactly* at the boundary.
- Exactly at `now − stamp = timeout` with a decimal timeout such as 0.1, 0.3
  or 0.7 s, upstream's rounding makes its strict `>` behave as `≥` for a
  fraction of (stamp, timeout) pairs, so it expires the handle one tick
  early; ROSlean never does. Under simulated time with a ticking clock,
  exact-boundary hits are an ordinary case, not a rare one.
- At Unix-scale clock values both directions occur: upstream may expire a
  handle up to a few hundred nanoseconds early or late.
- Timeouts that are binary fractions (0.25, 0.5, …) show no difference under
  simulated time as long as the stamp and the clock reading are binary
  fractions too. Otherwise the same early expiry occurs exactly at the
  boundary: with a stamp of 0.6 s, a clock reading of 1.1 s and a timeout of
  0.5 s, upstream's subtraction gives an age just above 0.5 s and it expires
  the handle; ROSlean does not.

ROSlean applies the documented rule exactly: a handle has expired when its
timeout is above zero and `now − stamp > timeout`.

## Features left out

- The `/diagnostics` publisher.
- The helper nodes `twist_marker` and `joystick_relay.py` (D3).

Nothing else is left out. Every configuration upstream accepts is accepted,
apart from the timeouts of D5.

## What is trusted

The theorems are about the Lean function `step` and the exported functions
around it ([FROM_THEOREMS_TO_CODE.md](../FROM_THEOREMS_TO_CODE.md)). They do
not cover the C++ node around them. The node is trusted to:

- read the parameters as given and hand the sources and locks to the core in
  the order of the parameter list (sources first, then locks);
- convert each time limit from seconds to whole nanoseconds, and refuse one
  that is not finite or is 9.2e9 s or more in size (D5); both happen in C++
  (`timeout_to_ns`), before the core is asked;
- hand over a negative clock reading as 0 (D8);
- deliver every message as one call, in arrival order, with one reading of
  the node's clock taken at delivery;
- forward the message unchanged when the core says "forward", and publish
  nothing otherwise.

Also trusted: Lean's compiler and runtime and the C compiler, which turn the
definitions into the library the node loads.

## Assumptions

- Nothing is assumed about time moving forwards. If the clock moves back to
  or before `stamp + timeout`, an expired input becomes live again, and a
  lock that was active only because it had expired becomes inactive. A lock
  last set to true stays active.
- Stopping the robot when all inputs are silent is the base driver's job. The
  mux forwards messages; it does not publish a stop of its own.
