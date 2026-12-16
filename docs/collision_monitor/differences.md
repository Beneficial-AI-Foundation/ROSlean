# Collision monitor: differences from upstream

`roslean_collision_monitor` is meant to decide as Nav2's
`nav2_collision_monitor` (Jazzy, 1.3.x) decides, for one laser scan source,
one velocity input, circle and polygon zones and the `stop`, `slowdown` and
`approach` actions. This document lists where it does not, what it leaves
out, and what its proofs take on trust. Everything not listed here is
reproduced as upstream has it.

The differences are numbered: `D1`, `D2`, … for the core of the monitor,
`ND1`, `ND2`, … for the lifecycle, transforms, topic zones and the `approach`
action. Code comments and other documents cite them by these numbers. A
number whose difference was later closed is kept, so that the others stay
stable.

How the node was compared with upstream, scenario by scenario, is in
[COMPARISON.md](COMPARISON.md). What is proved is in
[PROVED.md](../../PROVED.md) and [THEOREMS.md](THEOREMS.md).

Three words used below: the **core** is the Lean code that decides; the
**shim** is the C++ node around it, which talks to ROS; the **model** is the
core's function `step`, which the theorems are about.

## Differences from upstream

### The core of the monitor

| # | Upstream | ROSlean | Why |
| --- | --- | --- | --- |
| D1 | The features listed under [Features left out](#features-left-out) | Refused or ignored as stated | Scope. |
| D2 | Lifecycle node with a bond; `~/toggle`; `enabled` changeable at run time | A lifecycle node with the same transitions and the same bond (`nav2_util::LifecycleNode`). What remains: no toggle and no run-time parameter changes (ND8), and after shutdown from the active state the node is silent (ND4) | Scope. |
| D3 | Points in `double` metres; zone tests in floating point, the polygon test with a division | Points and shapes in integer millimetres; tests exact, the division multiplied out | No floating point in the core. A point within a few millimetres of a boundary can be classified differently; the direction is fixed by D4. |
| D4 | Zone is the configured shape | Circle radius rounded up plus 1 mm; polygon with a band of √5 mm around its boundary | Makes the rounding of D3 err only towards "inside": a point upstream counts is always counted. Zones grow by up to 3.5 mm (circle) or 4.4 mm (polygon). Upstream's uneven treatment of polygon boundary points disappears: all boundary points are inside. |
| D5 | Any `slowdown_ratio` accepted; negative ones reverse the command or do nothing, `-0.0` gives zero | A ratio with the sign bit set is refused at start-up | The reversal is a hazard, and "no amplification" is false with it. The model would treat such a ratio as never selected; refusing avoids a silent difference. Ratios of 1 or more, infinite or NaN are accepted and never take effect, as upstream. |
| D6 | Slowdown selection and the zero test use the computed floating-point velocity | Selection by exact order of the ratios; zero iff stop, or the command is zero, or the selected ratio is 0 | The core does not compute velocities. Three differences. (a) When a product or squared norm underflows or overflows (command components below about 10⁻¹⁶² or above 10¹⁵⁴ in magnitude, or a ratio below about 10⁻¹⁶² with an ordinary command), or two ratios are within rounding of each other: upstream then passes the command unscaled or picks the other zone, and a product that underflows to zero counts as zero when upstream decides whether to withhold a repeated zero, but not in the model, where the ratio is not 0 and the command is not zero: after `stop_pub_timeout` upstream withholds that zero and this node goes on publishing it (seen on the binaries with a ratio of 10⁻³⁰⁰ and a command of 10⁻³⁰). (b) For a command that is zero in the three components, in a triggered slowdown zone: upstream takes no action (`0 < 0` is false), the model returns `slowdown k r`. The published bits are the same (zero), but the action, and so `out_kind` and any log line, differ. That `evaluate` does not depend on the command is therefore a difference from upstream, not one of its rules. |
| D7 | The clock is read at the start of `process` and again in `publishVelocity` | One reading per event, taken before the lookups (ND2) | A decision is a function of (state, event). Differs by the run time of the callback, which now includes any wait for a transform (up to `transform_tolerance` per lookup); only for the boundary of `stop_pub_timeout`. |
| D8 | A scan stamp with negative seconds ends the process with an uncaught exception when the next command arrives | The stamp is taken as 0: under a non-zero timeout the scan is too old once the node clock is past the timeout (`0 + source_timeout < now`) | The node must not crash on input. The scan is **used** with timeout 0, and also while the node clock is still at or below the timeout (simulated time shortly after start: with `source_timeout: 2.0` and the clock at 1.5 s the scan counts as fresh). The shim's sum does not detect every stamp upstream refuses (`sec = -1` with `nanosec ≥ 10⁹` is positive). |
| D9 | Negative timeouts accepted (a negative `source_timeout` makes nearly every scan too old; a negative `stop_pub_timeout` publishes zero once); non-finite or huge ones are undefined behaviour in the conversion | Negative, non-finite, and timeouts of 9.2·10⁹ s or more are refused, in Lean (`timeoutNs`); the core returns a stop for a refused timeout only in the active phase | Keeps times in `Nat`; avoids undefined behaviour. A refused value never becomes 0, which would switch the source check off. Accepted values are upstream's, to the nanosecond, including the default of `<source>.source_timeout`. |
| D10 | `max_points` overrides `min_points`; `min_points` read into a 32-bit `int`, so `min_points: 4294967297` is 1 | `max_points` refused; `min_points` outside −2³¹ … 2³¹ − 1 refused | One rule for the threshold in the core. Inside the range the two agree; outside it upstream's value is the wrapped one, and taking the number at face value would make a zone that triggers upstream never trigger here. |
| D11 | Scan points transformed to `base_frame_id` by TF, by default with correction for the robot's motion since the stamp; a failed lookup stops the robot | The same: TF is used as upstream uses it, base shift correction included, and a tilted sensor is projected as upstream projects it. The transform is applied in the shim, never fused (ND1). `<source>.roslean_sensor_pose` is removed and refused | — |
| D12 | Coordinates unbounded | Coordinates saturate at ±1000 m; zones must lie inside | Bounded integers at the boundary. A saturated point lies in no zone. |
| D13 | Publishes zone shapes, collision point markers and, if `state_topic` is set, the current action | The state topic and the zone polygons are provided. Only the point markers are not (ND9) | Display only. |
| D14 | A configuration error fails the lifecycle transition; the process stays up, unconfigured | As upstream: `configure` fails, the node stays unconfigured, the process stays up | — |
| D15 | Under `use_sim_time`, a `/clock` message with a negative time (`sec < 0`) ends the process: rclcpp's time source throws "cannot store a negative time point in rclcpp::Time" in its clock thread, where nothing catches it (seen on the binary, 1.3.12, signal 6) | The node goes on. It runs without rclcpp's clock thread (`use_clock_thread(false)`), so the message is taken in by the executor that spins the node and the exception arrives in `main`, which spins again. While the `/clock` message received last is such a one the node has no valid clock reading, and every command goes to the core as "without a clock reading" (`roslean_cm_on_cmd_no_clock`, the model's `stepNoClock`): a finite command is answered with **zero velocity** (the stop for an invalid source), whatever the configuration, the scan and the zones, also with `source_timeout: 0` and with the source disabled, and the zero is not withheld after `stop_pub_timeout`. A command that is not finite is ignored. With the next usable `/clock` message commands are evaluated as before; the period after which a repeated zero is withheld starts anew. Scans keep being stored meanwhile | No topic content may end the node (as D8). Without a clock neither the age of a scan nor that period can be judged, so the answer is the stop, for every configuration. Not a lifecycle matter and not an `Event` of the model: `stepNoClock` is a transition beside `step` ([THEOREMS.md](THEOREMS.md), "A command without a clock reading"). The difference is observable only after a message that kills upstream. Test: `roslean_fault_clock_negative`. **Promised for the stand-alone executable only**: the handling is in its `main`; loaded as a component the node ends with its container on such a message, as upstream's component does (ND10). |

### Lifecycle, transforms and zones fed by a topic

| # | Upstream | ROSlean | Why |
| --- | --- | --- | --- |
| ND1 | The transform is applied in `double`, with or without fused multiply-add depending on the build; the arm64 binary fuses | Applied in `double` by the shim, by the same formula, **never fused** (`-ffp-contract=off`); then truncated to millimetres in Lean (`coordMm`) | Before truncation the two are equal where upstream's build does not fuse, and differ by an estimated 10⁻⁸ mm at most where it does; after it, as D3 and D4 already say. |
| ND2 | The clock is read at the start of `process` and again in `publishVelocity`, after any wait for a transform | One reading per command, taken before the lookups | Extends D7. The two readings can now differ by up to `transform_tolerance` per lookup that waits, instead of by the run time of the callback. Affects only the boundary of `stop_pub_timeout`, and only for commands that waited. |
| ND3 | The transform of a topic zone's shape in another frame is looked up when the zone loop reaches the zone | The shim looks up the transforms of all such zones before the command is evaluated, and the model refreshes all enabled ones | The lookups cannot be interleaved with a decision taken in Lean in one call. Differences: lookups, and their waits, for zones behind a triggered stop zone, so that **a stop by an earlier zone is published later than upstream publishes it, by up to `transform_tolerance` for each such lookup that fails** (read from the source, not run); and the vertices of such a zone are refreshed where upstream leaves them until the zone is next reached. No command is decided differently unless a later lookup for that zone fails. |
| ND4 | Shut down from the active state, the node keeps answering commands | After `shutdown` nothing is published | A finalized node that drives the robot is a defect. Nav2's manager never takes that path. |
| ND5 | A state message is published when the acting zone's **name** changes | When the report changes, which identifies a zone by its position. A configuration in which two zones have the same name, or a zone is named `invalid source` or has an empty name, is refused | Only then can the two rules differ. |
| ND6 | A shape message is taken whatever its coordinates. With a NaN in a vertex the zone catches some points and misses others, by accident of the arithmetic | A message with at least three vertices of which one, in the base frame, is not finite or lies beyond the coordinate limit of D12 (999.997 m from an axis) is not stored as a shape. It leaves a mark in the model's state (`TopicShape.unusable`): the zone has no vertices and **demands its action for every command while it is enabled** (a stop zone stops, a slowdown zone slows down), whatever the points and whatever `min_points`, until a usable message for the zone arrives or the node is cleaned up. Deactivation does not lift the mark, and neither does a message that is ignored (fewer than three points, no transform). The zone's published polygon is empty meanwhile | Integers cannot hold such a vertex, and what upstream's zone does with it is not a rule that could be reproduced on purpose. Never less restrictive than upstream for that zone: with the mark the zone is triggered whenever it is enabled (`triggered_of_unusable`), hence whenever it would be with any shape (`triggered_unusable_of_triggered`); an enabled stop zone with the mark stops every command (`evaluate_isStop_of_unusable`, `run_stop_after_unusable`); when the mark is set: `acceptShape_unusable_iff`. More restrictive than upstream, which may pass where this node stops (scenarios `polygon-topic`, `polygon-topic-nan`). |
| ND7 | tf2 does not return a non-finite or all-zero quaternion, as far as its source shows | Such a transform counts as a failed lookup: the **shim** checks the seven numbers before it uses them and hands over "none" (trusted and tested there, since the model no longer sees the transform) | Totality; fail closed. Not reachable through tf2 as read. Without the check a NaN would become a saturated point, which lies in no zone. |
| ND8 | `~/toggle`; `enabled` of a zone or source changeable at run time | Not provided; an attempt to change a parameter at run time is refused | Scope. Was part of D2. |
| ND9 | `~/collision_points_marker` | Not provided | Display only. The shim has the base-frame points and could publish them; still out of scope. |
| ND10 | Loadable as the component `nav2_collision_monitor::CollisionMonitor` | Loadable as the component `roslean_collision_monitor::CollisionMonitorNode` (library `collision_monitor_component`), and as the stand-alone executable `collision_monitor`. Observed (test `smoke_component`, macOS): in `component_container_isolated`, in one process with upstream's monitor and Nav2's lifecycle manager, the node is configured, activated and bonded by the manager and answers commands. The same in `component_container` (one thread for all nodes) and `component_container_mt` (tests `smoke_component_single`, `smoke_component_mt`); every thread that calls into Lean is prepared for it. **In a container the handling of D15 is not there: D15 is promised for the stand-alone executable only**: an exception that leaves a callback (a `/clock` message with a negative time) is the container's to catch, and Nav2's containers do not. The class is not registered under upstream's name, `nav2_collision_monitor::CollisionMonitor`: two libraries that register one name cannot be loaded into one process, which is what `smoke_component` does with upstream's. | The stand-alone executable is the form that has every property claimed. |
| ND11 | A zone without `points` and with an action other than `approach` and no `polygon_sub_topic` fails configuration with a message about `polygon_sub_topic` | The same failure, and if `footprint_topic` is set the message says that `footprint_topic` is read for `approach` only and names the two ways out. If the zone has `points` that cannot be used and no `polygon_sub_topic`, upstream gives the same message about `polygon_sub_topic`; this node names `points` and says what is wrong with them. `configure` fails in both | The edit users will try first. |
| ND12 | A circle's radius can arrive on a topic | Refused | Scope. |
| ND13 | At a command, the vertices of a topic zone whose message is in another frame are recomputed under the newest transform whatever the result | If one of the recomputed vertices is not finite or lies beyond the coordinate limit (999.997 m from an axis), or their number is not the shape's, the zone stays where it was for that command (`refresh_of_refused`) | Integers, D12. tf2 holds no transform with a NaN, so this needs the zone's frame to be about a kilometre from the base. Upstream's zone is then a kilometre away; this node's is where it last was, which catches the points near the robot that it caught before and misses points a kilometre away that upstream's would catch. Unlike ND6 the zone does not demand its action. |

### The `approach` action

| # | Upstream | ROSlean | Why |
| --- | --- | --- | --- |
| ND14 | Whether points are inside an approach zone's shape now is tested in `double` | In millimetres on the grown zone (D3, D4), by the core | The zero is proved (`approach_static_stop`). The zone can only grow |
| ND15 | `time_before_collision` and `simulation_time_step` are not range-checked: a horizon that is not positive makes the zone never act, a step that is not positive never lets the callback return (read in the source, not tried on the binary) | Refused at configuration unless both are finite and positive with at most 1000 steps to the horizon | Neither is a usable configuration (—) |
| ND16 | A footprint whose pose lookup fails is used in the message's frame (read in the source) | The zone keeps the last shape that could be placed. **Not built:** that a zone which never had a footprint it could place demands zero (an open decision) | A footprint in the wrong frame is not a shape to act on |
| ND17 | The footprint is shifted and then rotated by the yaw of the base at the message's stamp | **The same.** The pose of the base in the message's frame at the message's stamp is looked up, and the vertices are shifted by minus its position and rotated by minus its yaw, in upstream's order of floating-point operations (`footprint_vertices` in `transforms.hpp`). Roll, pitch and height play no part, as upstream | Closed. The node used to apply the full transform, which differed from upstream with the base tilted (scenario `approach-footprint-tilted`). The number is kept so that the others stay stable |
| ND18 | A footprint message whose pose lookup fails on arrival is tried again at every command | The message is ignored, as a polygon message without a transform is | The path of the topic zones |

### What is reproduced, including the surprising parts

Apart from the entries above the node does what upstream does. That includes
behaviour a reader might take for a mistake here:

- Without velocity commands the node publishes nothing.
- A scan reading that is not valid (NaN, or outside the scan's range
  limits) counts as free space, not as an obstacle. An infinite reading is
  outside every finite range limit, so it is valid only if the limit on its
  side is infinite too.
- The age of a scan is judged by its header stamp, not by its arrival time.
- A scan stamped in the future is never too old: it is used until
  `source_timeout` after its stamp, however long ago it arrived.
- With `source_timeout: 0` the check of the scan's age is off, and a missing
  scan or a failed transform does not stop the robot.
- A command whose transform cannot be had waits until the node clock has
  advanced by `transform_tolerance`, and nothing else is handled meanwhile.
  Under simulated time with a `/clock` that stands still the node therefore
  does not answer at all, not even with a stop, until the clock moves again.
  On the wall clock the wait ends after `transform_tolerance`.
- A zone with `min_points` of zero or less is triggered by every command.
- A repeated zero velocity is withheld once zero has been demanded for longer
  than `stop_pub_timeout`.
- Commands are dropped while the node is inactive; scans and shapes are still
  stored.
- A zone fed by a topic takes no action before its first shape arrives, and
  a shape in another frame follows the newest transform and is left behind
  when its publisher stops.

## Features left out

What the node does when a configuration asks for a feature it does not have.
"Refused" means: the `configure` transition fails with one error message that
names every refused parameter, before any subscription is created; the node
stays unconfigured and the process stays up.

| Feature | Requested by | Lean node |
| --- | --- | --- |
| Several sources, or none | `observation_sources` with other than one name | Refused |
| Point cloud, range, polygon sources | `<source>.type` other than `scan` | Refused |
| Costmap source | not in Jazzy | — |
| `limit` action | `<zone>.action_type` | Refused |
| `approach` action | `<zone>.action_type` | Provided, with `time_before_collision`, `simulation_time_step` and `footprint_topic`. The simulation is the shim's and is trusted. Refused: values of the two times that are not finite and positive, or more than 1000 steps to the horizon (ND15) |
| Zone that does nothing | `action_type: none` | Refused |
| Velocity polygons | `<zone>.type: velocity_polygon` | Refused |
| Dynamic radius | `radius` absent on a circle (upstream then needs `polygon_sub_topic`) | Refused (ND12). A polygon without `points` is fed by `polygon_sub_topic`, as upstream; without that parameter it is refused, as upstream, with the message of ND11. `polygon_sub_topic` next to `points` is ignored, as upstream |
| Footprint subscription | `footprint_topic` on an `approach` zone without `points` | Provided, through the path of the topic zones and not through `nav2_costmap_2d`'s subscriber (ND18). The vertices are placed as that subscriber places them, by the position and the yaw of the base (ND17, closed) |
| Zone bound to a subset of sources | `<zone>.sources_names` other than the one source | Refused |
| Deprecated `max_points` | `<zone>.max_points` set | Refused (D10) |
| Component | loading the node into a component container | Provided as `roslean_collision_monitor::CollisionMonitorNode` (library `collision_monitor_component`; tests `smoke_component`, `smoke_component_single`, `smoke_component_mt`), without the handling of D15, which lives in the stand-alone executable's `main` (ND10) |
| Toggle and run-time parameters | `~/toggle`; setting a parameter while the node runs | Not provided; a change is rejected (ND8) |
| The removed sensor pose | `<source>.roslean_sensor_pose` | Refused, with a message that points to TF |
| Zone names the state topic cannot report | two zones of one name, a zone named `invalid source`, an empty name | Refused (ND5) |
| Collision point markers | always present upstream | Not provided (ND9) |
| Real-time priority | `use_realtime_priority: true` | Refused |
| `footprint_topic` on a zone that is not `approach` | Nav2's default zone with `action_type` changed | Not read, as upstream; the zone then needs `points` or `polygon_sub_topic` |

## What is trusted

The theorems are about the Lean function `step` and the exported functions
around it ([FROM_THEOREMS_TO_CODE.md](../FROM_THEOREMS_TO_CODE.md)). For
every sequence of lifecycle transitions, scans, shape messages and commands,
with whatever coordinates the shim handed over or failed to hand over, they
say which velocity action and which report the node gives. They do not cover
what the C++ shim computes itself. Each item below is something no theorem
covers.

- **The simulation behind `approach`.** For each enabled approach zone that
  has a shape, the shim predicts the time before a collision as upstream
  does (`approach.hpp`, upstream's functions statement for statement; test
  `smoke_approach`) and hands the core the result as a fraction of
  `time_before_collision`: the zone's *claim*. Trusted: that the claim is
  that number, which readings the shim takes as valid for the simulation, and
  that it simulates with the shape the core holds for the zone. **No theorem
  says that an approach zone slows the robot early enough, or at all, before
  the points are inside its shape.** What is proved about a claim, whatever
  it is: points inside the shape give zero; the ratio applied is below 1; a
  claim that is missing or is not a number from 0 to 1 gives zero; a claim
  of an earlier collision never gives a larger ratio. A shim that always
  claimed "no collision" would turn an approach zone into a stop zone of the
  same shape, and could not make it less than that.
- **The scan's points in the base frame.** The shim computes each reading's
  point from its range and angle in `float` (`cos`, `sin`, the angle
  accumulated over the scan) and transforms it to the base frame in
  `double`, by tf2's own arithmetic, compiled with `-ffp-contract=off` so
  that no multiply-add is fused. It is trusted to hand over, when it
  hands positions over at all, one coordinate pair per reading of the scan
  last handed to Lean, in order, under the transform looked up for that
  command; and for a zone the vertices of the message Lean last took as that
  zone's shape. It does not always hand them over: before each command with a
  valid clock it asks the core which lookups the command needs (the plan
  call, `roslean_cm_cmd_plan`), hands over scan positions only if the plan
  asks for them and the lookup succeeds, and hands over neither zone corners
  nor estimates if the plan asks for nothing, or if the scan lookup fails and
  the scanner's time limit is not zero; estimates only if there is an
  approach zone. That withholding changes no answer is proved
  (`skipping_unneeded_work_changes_nothing`,
  `without_approach_zones_estimates_are_irrelevant`). Trusted: that the plan
  is asked with the same time and velocity as the command, and that the
  shim's own test "the time limit is zero" (computed from the parameters
  through a separate exported conversion) agrees with the monitor's. Lean
  checks the number of pairs and of vertices and nothing else about them.
  All of it is `transforms.hpp`, tested by `smoke_transforms` and
  `smoke_conversions`. The conversion of those metres to whole millimetres is
  **not** trusted: it is done in Lean and proved. So is which readings count.
- **The transforms.** That tf2 returns the transform between the frames and
  at the times asked for; that the shim asks for the same transforms, at the
  same times and with the same timeout as upstream; that it uses the seven
  numbers unaltered; that a failed lookup, and a transform with a number
  that is not finite or with a zero quaternion (ND7), is passed on as "none".
  The wait for a transform and the clearing of the TF buffer when the clock
  jumps back are the node's own code. Tested on the node by the scenarios
  `tf-*` and `shift-*`.
- **The slowdown multiplication** (also applied for `approach`). The core
  returns a ratio; the shim multiplies the three velocity components by it.
  Trusted: that for a finite `x` and `0 ≤ r < 1` the IEEE-754 product `x * r`
  has the sign of `x` or is zero, is at most `|x|` in magnitude, and does
  not grow when `r` is made smaller. The core guarantees the premise: a
  slowdown or approach answer always carries a ratio below 1.
- **The configuration.** The parsing of the `points` text into numbers
  (upstream's grammar); that the shim passes every parameter as it read it
  and tells the core truthfully which zones are fed by a topic; that zone
  names are distinct, not empty and not `invalid source` (ND5); and which
  parameter a polygon's shape comes from. The conversions themselves (radius,
  vertices, timeouts, `min_points`) and every refusal of a value that Lean
  is given are in Lean. Refused in C++, before Lean is asked: a parameter of
  the wrong type, the number and type of sources, an unknown zone type or
  action, `max_points`, and the two approach times
  (`time_before_collision`, `simulation_time_step`, ND15), which Lean never
  receives. For the radius, vertices and coordinates they are proved against the
  number a bit pattern denotes. For timeouts, what is proved is which values
  are refused; that an accepted value is upstream's nanosecond count is
  tested on 230,000 values against `rclcpp::Duration` (`smoke_timeouts.cpp`)
  and on 300,000 against `(int64_t)(seconds * 1e9)` (`test_cm_ffi.cpp`), not
  proved.
- **The meaning of bit patterns.** The core classifies and compares
  floating-point values by their bit patterns. That its definitions mean
  what IEEE-754 says is proved against the formula for the number a pattern
  denotes. Trusted: that formula, and that the compiler's `float` and
  `double` are binary32 and binary64.
- **The shim as a messenger.** That it delivers every message as one event
  with one clock reading and every lifecycle transition as its event, in
  order, and no other; that it passes the fields unaltered (the scan's stamp
  is combined from seconds and nanoseconds, and a negative clock reading is
  handed over as 0); and that it publishes what the answer says and nothing
  else. Decisions of the shim here, covered by no theorem: the velocity it
  publishes is a new message with `linear.x`, `linear.y` and `angular.z`
  from the answer and the other three components 0, also when the command
  is "let through"; the state message is published only if `state_topic` is
  set; the outlines of the zones are published for every command the core
  acknowledges and once at activation, for zones that are enabled and marked
  for visualisation; the monitor is built anew at every `configure` and
  discarded at `cleanup`, so the history the theorems speak of starts again
  there; a shape message with fewer than three corners is handed over as it
  is, without a lookup (the core ignores it); whether a shape message is "in
  another frame" is a comparison of frame names; an exception that leaves a
  callback is caught and logged, so a callback can end between the core's
  answer and the publication, and the core then remembers a zero or a status
  as sent that was not. The simulation's own copy of a zone's shape follows
  a test in metres (`vertices_placeable`) that can differ from the core's
  test on whole millimetres within half a millimetre of the limit. Carrying out an answer is
  one function, `apply_answer` in `conversions.hpp`, tested on its own
  (`smoke_conversions`).
- **Whether the clock is valid** (D15). Under simulated time the shim decides
  whether it has a valid clock reading: it has none while the `/clock`
  message received last has a negative time, or after an exception has left
  a callback and until the next usable `/clock` message that the node's own
  `/clock` subscription takes in. That subscription exists only while the
  node is configured, but the client library's exists from start-up, so a
  negative `/clock` message can arrive before the first `configure` (or
  after a clean-up): the exception it causes clears the flag then too
  (`use_sim_time` is read when the node is created; fault case
  `clock-negative-before-configure`). A usable message that arrives while
  the node is not configured does not set the flag again, so commands after
  activation are answered with zero until a usable `/clock` message arrives
  after `configure`. Under simulated time any exception that leaves a
  callback is treated this way, whatever caused it. What the node
  answers without a clock reading is the model's (`stepNoClock`); when it
  has none is the shim's. The handling is in the stand-alone executable's
  `main`, so **D15 is promised for the executable only** (ND10).
- **The Lean runtime in the node's threads.** Every thread that calls into
  Lean is prepared for it first (`roslean::initialize()`), and the node runs
  every callback that reaches the core in one mutually exclusive callback
  group. Trusted, and not checked by any test: that Lean objects, whose
  reference counts are not atomic, are never used by two threads at once.
- **Display.** The names in state messages and the polygons published for
  visualisation. A mistake here misinforms an observer; it changes no
  velocity.
- **The distance between the shim's points and upstream's** (for the
  comparison only). That the points upstream computes are within 0.04 mm per
  axis of the shim's, for coordinates below 1000 m; the estimate is 10⁻⁸ mm.
  It is the hypothesis on which "a point upstream counts is always counted"
  rests, and enters no other theorem.

Also trusted: Lean's compiler and runtime and the C compiler, which turn the
definitions into the library the node loads.

## Assumptions

- Events are delivered one at a time, each with one reading of the node's
  clock.
- Nothing is assumed about the clock moving forwards, nor about stamps being
  ordered. If the clock jumps backwards, a stored scan is not too old and
  zero keeps being published, as upstream. A `/clock` message with a negative
  time is not a clock reading at all (D15).
- Stopping the robot when the node publishes nothing is the base driver's
  job. The node is silent when no command arrives, when a command is not
  finite, and once zero has been published for `stop_pub_timeout`. A base
  that keeps executing its last command needs a watchdog.
- The TF tree is right and timely, and the sensor's clock agrees with the
  node's well enough for the age of a scan to be meaningful.
