# What is proved

This is a guided tour of the main specifications of the project, contained in two files:
[`TwistMux.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean)
and
[`CollisionMonitorDecision.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean).
Each opens with one rule that says exactly what its node decides, and goes on
to the consequences of that rule that people rely on. Together they hold 16
specifications. Each is a Lean statement with a description in plain English
above it, and each has a proof that Lean checks on every build.
(The complete set of specs can be found in `SRC/LEAN/SPEC/SPECS_FOR_HUMANS`, consisting of all top-level specs. However, some of them are fairly technical and obvious from the code.)

## How to read a spec

A spec looks like this (shortened, from `TwistMux.lean`):

```lean
/-- PRIMARY SPEC: If the latest message of a lock said 'on', and every source
was set up with a priority below that lock's and below 255, the running
program passes nothing at all on to the motors. … -/
def emergency_lock_blocks_everything : Prop :=
  ∀ (s : List SetupCall) (cs : List Call) (i : UInt32) (now : UInt64)
      (j : Nat) (pj tj : Int64)
      (hj : (locksOf s)[j]? = some (pj, tj))
      (hon : lastLockValue j (cs.map Call.event) false = true)
      (htop : ∀ pt ∈ sourcesOf s, pt.1.toInt < pj.toInt ∧ pt.1.toInt < 255),
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew (builderAfter s))) i now) = false
```

- The comment is the claim in English, written for someone who does not
  program. The `def … : Prop` under it is the same claim in Lean, and it is
  the Lean that is proved. If the two disagree, the Lean is what holds.
- Both files are written to be read top to bottom. Each starts with what the
  node is for and the words it uses (source, lock, zone, fresh, triggered).
- A spec named `X.Spec.name` is proved by the theorem `X.Proved.name` in
  [`SRC/LEAN/PROOF/ROSlean/Verified/`](SRC/LEAN/PROOF/ROSlean/Verified/). You
  do not need to read a proof to trust it. That is Lean's job.

## Twist mux: which command reaches the motors

The mux is a switch between the motors and everything that wants to steer:
navigation, a joystick, an emergency stop. Each source has a priority and may
have a time limit, after which a silent source counts as stale. A lock is an
on/off signal with a priority of its own.
[`TwistMux.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean) has six specs.

| Spec | What it says |
| --- | --- |
| `forwarding_rule` | **The rule.** After any history of messages, a command is passed on exactly when its source is configured with a priority above zero, no engaged lock outranks it, and every other fresh source has a lower priority or loses the tie on list position. It is an "exactly when", so it also says the mux never blocks without cause. |
| `lock_blocks_weaker_sources` | A lock blocks every source of lower priority (priorities as in use, capped at 255) when its latest message said "on", and also when it has a time limit and has been silent for longer. A lock whose sender has died blocks too. |
| `emergency_lock_blocks_everything` | If a lock's latest message said "on" and every source was set up with a priority below the lock's and below 255, the running program passes nothing on. |
| `stronger_fresh_source_wins` | A command is not passed on while a fresh source of higher priority exists, or a fresh source of the same priority that stands earlier in the list. Priorities are those in use, capped at 255: two sources set to 255 or more count as equal. |
| `running_program_follows_the_rule` | Set the mux up with any sources and locks, then let it receive any messages: the decision the compiled program reports is the decision of the rule for those sources and locks, in the order of the set-up calls, with each priority cut to 0–255 and each time limit (whole nanoseconds) cut at 0. |
| `settings_are_kept_as_given_within_limits` | What the configuration is that `running_program_follows_the_rule` proves the running program decides by. With no set-up call it has no source and no lock. Each call adds exactly one source or lock at the end and changes nothing else, so each is there once, in the order of the calls; the order decides ties. Its priority is the number handed over, with a negative one as 0 and one above 255 as 255; its time limit is the number of nanoseconds handed over, with a negative one as 0. Not proved, because it is C++: reading the parameters, converting time limits from seconds to nanoseconds, and making the calls in the original's order (ASCII order of the names, not file order). |

Worth knowing before you configure one: a lock blocks only sources of
*strictly* lower priority, and priorities are capped at 255. An emergency
stop lock must sit above every source, and a source at 255 can never be
blocked.

## Collision monitor: let through, slow down or stop

The monitor sits between the planner and the base. For each velocity command
it looks at the latest laser scan and lets the command through, slows it, or
answers with a stop. What it does depends on zones drawn around the robot: a
zone is triggered when enough of the scan's obstacle points lie inside it.
[`CollisionMonitorDecision.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean) has eleven specs.

| Spec | What it says |
| --- | --- |
| `answer_rule` | **The rule.** Exactly when a command is let through unchanged, slowed by a slowdown zone's factor, limited by an approach zone's factor, stopped on behalf of a zone, or stopped because the scan data is unusable. One exception: zero speed that has been called for longer than the stop-repeat time is no longer sent. |
| `zone_is_triggered_exactly_when` | A zone is triggered by a list of points exactly when it is switched on, has a shape, and at least its set number of the points lie inside that shape. |
| `what_a_zone_demands` | A stop zone demands no factor. A slowdown zone demands its configured factor if it is triggered, nothing if not. An approach zone that is switched on and has a shape demands 0 if it is triggered, otherwise its estimate if that is at most 1, and 0 if not; switched off or without a shape it demands nothing. |
| `what_the_zones_decide` | What the zones decide for a list of points, case by case: a stop for the first triggered stop zone; otherwise the slowdown or approach limit with the smallest factor below 1 (the earliest zone if several tie); otherwise the command is let through. Never the stop for unusable scan data. |
| `zones_tested_are_the_configured_zones` | The zones a command is tested against are the configured ones, in order, each with its configured switch. An approach zone carries the estimate handed over with the command (0 if none). A zone with a configured shape keeps it; a zone fed by a topic has its stored polygon (refreshed for this command if the zone is switched on) or no shape if none is stored, and its set number counts as 0 if the stored shape is marked unusable. |
| `answer_for_one_command` | Exactly when a speed decision is sent, when nothing is sent, when a status report is sent, when a command is acknowledged, what the decision is, and what the command leaves in memory. |
| `stop_for_one_command` | If a stop zone is triggered, a stop is called for, naming the first triggered stop zone. Any stop that is called for is sent, except under the stop-repeat exception. |
| `never_speeds_up_for_one_event` | Whatever the monitor sends is the unchanged command, a stop, or the command scaled by a factor strictly below 1 that belongs to the zone it names. |
| `slowdown_is_strong_enough_for_one_command` | If a zone demands a factor below 1, the decision is a stop or a factor no larger than that. The factor chosen is the smallest demanded by any zone. |
| `clear_surroundings_for_one_command` | If no zone is triggered and every approach zone is told "no collision expected", the command is let through unchanged. |
| `more_obstacle_points_never_lift_a_stop` | For the same zones and estimates, adding obstacle points, in any order, never makes the zones more permissive: a stop stays a stop by that zone or an earlier one, and a limiting factor never grows. A scan with more readings, with the same stated ranges, gives such a larger collection of points. |

The three after the rule say what the rule speaks of: when a zone is
triggered, what a zone demands, and which zones a command is tested against. (Which points it is tested
against is `points_tested_are_the_scans_valid_readings`, in the scan data
file.) The rest are in the section "One command at a time, in any situation":
they speak of a single command and hold whatever the monitor remembers at that
moment.

## What is not proved

The proofs are about the Lean core. 
The file [docs/FROM_THEOREMS_TO_CODE.md](docs/FROM_THEOREMS_TO_CODE.md) contains the argument f
or why these proofs are relevant for what is actually being run on a robot.
For fully trusting the Lean node, one may want other assurances. The main ones are:

- **That the nodes behave like upstream's.** The Lean models are readings of
  the C++ sources of `twist_mux` and `nav2_collision_monitor`. They are
  compared with the upstream binaries by running both on the same inputs
  ([mux](docs/twist_mux/BENCHMARK.md),
  [collision monitor](docs/collision_monitor/COMPARISON.md)). The known
  differences are numbered in
  [docs/twist_mux/differences.md](docs/twist_mux/differences.md) and
  [docs/collision_monitor/differences.md](docs/collision_monitor/differences.md).
- **The C++ shim.** Reading parameters, the clock and TF, computing the
  points of a scan, calling the core once per message in order, and
  publishing its answer are tested, not proved. The trusted parts of the
  collision monitor are listed in
  [docs/collision_monitor/differences.md](docs/collision_monitor/differences.md#what-is-trusted),
  "What is trusted".
- **The approach simulation.** No theorem says that an approach zone
  slows the robot early enough.
- **The final multiplication.** The core returns a ratio below 1, which is
  proved. The shim multiplies the command by it in `double`.
- **One event at a time.** The proofs take events in order. That no two
  callbacks are in the core at once is ensured by the node's executor or
  callback group.
- **The clock.** Specs take clock readings, but do not guarantee they are correct. (For instance, if the clock jumps back, an expired source in the mux counts as fresh again, and a scan that was too old in the collision monitor counts as usable again. )
- **That the mux stops the robot when every source goes silent.** It passes
  nothing on in that case, as upstream's does. Stopping is left to the base.
- **That an accepted configuration protects anything.** Accepting a configuration is about a configuration being well-formed, not necessarily sufficient for protection.
- **Trusted components**: The correctness of Lean compiler and runtime, ROS, tf2 and the middleware. 

**A concrete example** The base controller must stop the robot on its own
when commands cease, within a time the deployment chooses. Lean checks what
the collision monitor decides and whether the mux forwards a command. It does
not check that the decision arrives: that depends on ROS delivery.
Furthermore, we cannot claim what happens once no command is passed, this is an implicit assumption on the behavior of the robot's base.
For instance, the mux passes nothing on while a lock blocks a
command or every source is silent. A base that keeps its last command forever keeps
driving even in that case. 
(This is not the case in reality, just a thought experiment to illustrate limitations of the existing proofs.)

## Check it yourself

Only [elan](https://github.com/leanprover/elan) is needed.

```sh
cd SRC/LEAN
lake exe cache get      # Mathlib's build cache, first time only
lake build              # checks every proof
python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean
```

The last command confirms that the proofs of all the specs in `specs.csv`
use only Lean's three standard axioms (`propext`, `Classical.choice`,
`Quot.sound`). There is no `sorry`, no `native_decide`, and no `@[extern]`,
`@[implemented_by]`, `unsafe` or `opaque` code in the core. CI runs these
checks on every push.

## Going deeper

- The theorem lists: every theorem of the proof library by its Lean name,
  with what it assumes. Each opens with a table from the specs above to the
  theorems that prove them.
  [Twist mux](docs/twist_mux/THEOREMS.md),
  [collision monitor](docs/collision_monitor/THEOREMS.md).
- How the Lean sources are laid out, and how to add a spec:
  [SRC/LEAN/README.md](SRC/LEAN/README.md).

## The other specs

The two files above are 17 of the 62 specs meant to be read by people. The
other 45 are in nine more files under
[`SRC/LEAN/SPEC/SPECS_FOR_HUMANS/`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/). They say
that the two rules survive bad input and the trip through the compiled
program, or cover one topic of the collision monitor in detail.

| File | Specs | What it tells you |
| --- | ---: | --- |
| [`Stability/TwistMuxSettings.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Stability/TwistMuxSettings.lean) | 1 | What the running program does with out-of-range settings: it never passes on a source whose priority was set to zero or less; a source with a time limit of zero or less never goes stale; a lock with such a time limit never blocks by being silent; no lock blocks a source set to 255 or more; and a source set above 255 does not outrank an earlier source set to 255. |
| [`Correctness/CollisionMonitorScanData.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorScanData.lean) | 4 | No scan, an old scan, or no position for the scanner means stop. Which obstacle points the zones are tested against: the stored scan's valid readings, each at the position handed over for it. A new scan replaces the stored one and changes nothing else. One caveat: with the time limit set to 0 the check is off. |
| [`Correctness/CollisionMonitorApproachZones.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorApproachZones.lean) | 5 | An approach zone slows the robot by a time-to-collision estimate that is computed in C++ and **not proved**. These specs bound the damage a wrong estimate can do: points inside the zone mean zero speed whatever the estimate says, a nonsense estimate means zero, and no estimate can raise the speed. |
| [`Correctness/CollisionMonitorSwitchingOnAndOff.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorSwitchingOnAndOff.lean) | 8 | The monitor sends nothing unless it is switched on (it is a lifecycle node), and what each of the five stage requests does. Zones whose shape arrives on a topic: an unusable shape for a stop zone means stop, and a stored shape that follows another frame is given exactly the positions handed over with the command. One caveat: such a zone does nothing before its first shape arrives. |
| [`Correctness/CollisionMonitorRepeatedStops.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRepeatedStops.lean) | 5 | How long zero speed is repeated before the monitor goes quiet, and that movement is never held back. A command that arrives while the clock cannot be read is answered with a stop, and exactly what it changes in the monitor's records. |
| [`Correctness/CollisionMonitorGeometry.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorGeometry.lean) | 4 | The core works in whole millimetres. Rounding is kept from losing an obstacle: a point strictly inside a circle as configured is counted as inside, and so is a point on a polygon's edge or within the rounding error of it. That a point well inside a polygon is still inside after rounding is argued in the documents, not proved. |
| [`Correctness/CollisionMonitorNumberFormats.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorNumberFormats.lean) | 4 | Infinity, "not a number" and minus zero are read as the floating-point standard prescribes, and a stored factor "below 1" is a number from plus zero up to, but not including, 1 (minus zero does not count). One worked example checks the scale at the value 1: the stored number 1 is read as 1000 mm by each conversion of a position, as a radius of 1001 mm, and as a time limit of 1000000000 ns. For other values the reading of a stored number is taken from the code, as the specs concerned say. |
| [`Correctness/CollisionMonitorRunningProgram.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRunningProgram.lean) | 6 | The compiled program, fed raw bytes through its C interface, answers as the description says after any sequence of requests, commands without a clock reading included; bytes laid out the agreed way are read as written; settings arrive intact, each request changing only what it names; and an accepted time limit becomes the number of nanoseconds it stands for, up to rounding. This ties the other specs to the code that runs. |
| [`Stability/CollisionMonitorBadInput.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Stability/CollisionMonitorBadInput.lean) | 8 | Unusable settings are refused as a whole, with exactly which values are refused and what the zone checks are; settings are accepted exactly when nothing is on record against them and every zone passes those checks; and a monitor whose settings were refused only ever answers with a stop. Faulty laser readings, commands that are not numbers and far-away points never change a decision. |

- [`specs.csv`](specs.csv) has all 62 descriptions as one table, without the
  Lean.
- The folders `Security` and `Privacy` hold no specs, and a README that says
  why:
  [Security](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Security/README.md),
  [Privacy](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Privacy/README.md). The verified
  code is a pure function that opens no connection and writes no file. All
  communication is done by the C++ node and by ROS, which are outside the
  proofs.
- The stepping stones behind the 62 specs are in
  [`SECONDARY_SPECS/`](SRC/LEAN/SPEC/SECONDARY_SPECS/) and the
  [dependency graph](SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md). The 62 specs cover
  204 theorems.

## How the theorems reach the code

The rules above are stated on a mathematical description of each node, not on
the compiled program. [From the main theorems to the running
code](docs/FROM_THEOREMS_TO_CODE.md) shows, link by link, how a statement
about that description becomes a statement about what the C++ node reads back
from the library, which links are proved, and which are trusted.

A spec about the description does not repeat the link to the program. The
link is a spec of its own, stated once per node, and each spec file names it
in one line at the end of its header:

| Node | Link to the running program | What it says |
| --- | --- | --- |
| Twist mux | `running_program_follows_the_rule` | After any set-up calls and any sequence of calls to the two exported functions, the decision the program reports is the description's decision for the same messages and for the sources and locks the set-up calls stand for. |
| Collision monitor | `running_program_answers_as_described` | With accepted settings, after any sequence of requests (commands that arrive while the clock cannot be read included), the answer and the stage the program reports are the description's for the same requests, and so is what the monitor remembers. `request_data_is_read_as_written` says what the description is told for the bytes of a request. `settings_are_recorded_as_given` adds which settings that description has. |

So a spec such as `forwarding_rule` or `answer_rule` is read together with
its node's link: the rule holds for the description, and the program reports
what the description says. A spec that already speaks of the program's own
calls (for example `out_of_range_settings_behavior`,
`no_clock_means_stop`, `refused_settings_mean_stop`) needs no link.

The collision monitor's link covers every request the node makes of a
running monitor, including a command that arrives while the clock cannot be
read. The description handles such a command with a step of its own;
`no_clock_means_stop` and `after_the_clock_returns` say what that step does,
and `clockless_commands_do_not_escape_the_other_guarantees` relates runs that
contain such commands to runs that do not.
