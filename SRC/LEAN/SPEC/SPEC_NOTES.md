# Notes on the specs for humans

The descriptions of the primary specs (`SPECS_FOR_HUMANS`, listed in
[`specs.csv`](../../../specs.csv)) are kept short. This file holds what was
taken out of them and is still worth knowing for a reader who wants to dig
deeper: how a spec reaches the running program, which other spec says what a
word means, which specs complete it, and what is not covered. It is denser
than the descriptions and assumes they have been read.

It was written on 2026-12-14 from the notes that the descriptions carried
before they were shortened, checked against the specs as they are on that
day. Nothing checks this file automatically: if a spec is renamed, moved or
split, the notes here have to follow by hand.

## How to read these notes

* A name such as `answer_for_one_command` is a spec. Primary specs are in
  [`SPECS_FOR_HUMANS`](SPECS_FOR_HUMANS), further specs in
  [`FURTHER_SPECS`](FURTHER_SPECS), secondary specs in
  [`SECONDARY_SPECS`](SECONDARY_SPECS); the notes say "further" or
  "secondary" where it matters. `name (3)` is part (3) of that spec, in the
  numbering of its description.
* "Library theorem" is a theorem of the proof library
  (`PROOF/ROSlean/...`) that is not a spec.
* Every claim here is one of three kinds, and says which:
  * **proved**: a spec or a library theorem is named that states it;
  * **read from the code, not proved**: it rests on reading a function of
    the program, or the C++ code around it;
  * **an argument, not a statement in Lean**: it follows from proved
    statements by a step that nobody has written down in Lean.

## How a spec reaches the running program

### Collision monitor

Most specs speak of the *description*: the Lean functions `step` (one event),
`stepNoClock` (one command that arrives while the clock cannot be read),
`evaluate` (the decision the zones and the scan call for) and `run` (a list
of events, one `step` after the other). The robot runs the compiled program,
which the surrounding C++ program calls with raw numbers and bytes. Four
routes lead from one to the other.

**One command or event, in any situation.** These specs hold for every
configuration `cfg` and every situation `st`. Proved in
`running_program_answers_as_described`: with accepted settings, after any
sequence of requests, what the monitor remembers is `describedState` (6),
the answer it reports for the next command is `step`'s answer in that
situation (1), and the stage it reports is the stage of that situation (3).
So a spec about `step` applies with `st := describedState b.cfg rs`. That
last step is an instantiation and is an argument, not a statement in Lean,
except where a spec is stated on the program directly (below). A spec about
`evaluate` says what is *called for*; `answer_for_one_command` (further),
parts (1), (2) and (8), says when the decision called for is the one sent.

**Runs of events.** `run` handles the events one after the other, each from
the situation the one before left: secondary specs `run_output`,
`run_append`, `run_concat`. The running program does the same with its
calls. Proved: one call takes a monitor with accepted settings to the
situation `run` reaches on the events the call hands over (secondary spec
`exec_st`), and it answers an event as `step` does (secondary spec
`apply_of_ok`); for a whole sequence of calls, from any situation, the
library theorem `foldl_exec_run`
([`FFI.lean`](../PROOF/ROSlean/CollisionMonitor/FFI.lean)). For requests
without clockless commands `describedState` is the situation `run` reaches
from start-up: library theorem `foldl_mixedStep_ev`
([`Requests.lean`](../PROOF/ROSlean/CollisionMonitor/Requests.lean)).

**Commands without a clock reading.** They are not events of `run`; the
description handles them with `stepNoClock`. Proved for the description:
`no_clock_means_stop` (the answer), `after_the_clock_returns` (further: what
changes), `non_numeric_command_is_dropped` (2). Proved for the program:
`running_program_answers_as_described` (2) and
`no_clock_means_stop_in_the_running_program` (further). For a run that
contains such commands, `clockless_commands_do_not_escape_the_other_guarantees`
(further) proves that the *speed answer* to any next event is the one after
an ordinary run in which every handled clockless command is replaced by
switching off and on again (`substNoClock`). It also proves that the
situation after a handled clockless command is one that no ordinary run from
start-up produces, which is why this needs saying. The status message is not
covered by that spec. Carrying a spec about ordinary runs over to such a run
is an argument from it, not a statement in Lean. Which specs read differently
for such a command, and when one occurs:
[When a command has no clock reading](#when-a-command-has-no-clock-reading).

**Refused settings.** None of the above applies: every bridge assumes
accepted settings. What the program does then is
`refused_settings_mean_stop`. Which settings are refused:
`bad_settings_are_never_accepted`, `settings_are_accepted_exactly_when`,
`which_values_are_refused` (all further).

Stated on the running program directly, so that no transfer is needed:
`running_program_answers_as_described`, `refused_settings_mean_stop`, and
the further specs `no_clock_means_stop_in_the_running_program`,
`after_the_clock_returns` (4), `request_data_is_read_as_written`,
`shape_request_stores_and_reports_the_shape`,
`settings_are_recorded_as_given`, `skipping_unneeded_work_changes_nothing`.

What the description is told for a call is read from the call's numbers and
bytes by the program (`Call.events`); `request_data_is_read_as_written`
says what is proved about that, and which of the C++ writers are tested.

Not covered anywhere: the C++ program around the monitor. It reads the
sensors, the clock and the parameters, writes the bytes of each call,
decides when the clock counts as unreadable, turns the reported answer into
the message that is sent, and fails its set-up step for a monitor with
refused settings.

### Twist mux

The specs about the rule (`forwarding_rule`, `lock_blocks_weaker_sources`,
`stronger_fresh_source_wins`) speak of `step` after `run` from start-up. Proved in
`running_program_follows_the_rule`: the decision the running program reports
is that `step`'s decision, for the configuration
`configOf (sourcesOf s) (locksOf s)` built from the set-up calls `s` and for
the events of the calls received. `settings_are_kept_as_given_within_limits`
(further) says what that configuration is. Applying a rule spec to the
running program is then an instantiation: an argument, not a statement in
Lean. Two specs are stated on the running program (`muxForward`) directly
and their proofs do that step in Lean: `emergency_lock_blocks_everything`
and the further spec `out_of_range_settings_behavior`.

The mux has no refused settings: an out-of-range priority or time limit is
cut to the nearest allowed value (`settings_are_kept_as_given_within_limits`
(3), (4)), and `out_of_range_settings_behavior` says what follows.

Not covered: what the C++ node does before the set-up calls. It reads the
sources and locks from the parameters, converts time limits from seconds to
nanoseconds, and chooses the order of the calls (alphabetical by name).

## When a command has no clock reading

The descriptions of the collision monitor's specs speak of "a driving command"
and mean one that arrives with a clock reading. A command without one
("clockless" below) is the exception. This section says when that happens and
which specs it makes a difference to.

**When it happens.** Rarely. Read from the code, not proved
(`collision_monitor_node.cpp`; D15 in
[`differences.md`](../../../docs/collision_monitor/differences.md)): only
under simulated time (`use_sim_time: true`). On the system clock, as on a real
robot, the node always has a clock reading. Under simulated time there are two
causes:

* the last message on `/clock` carried a negative time. That takes a faulty
  publisher: for example a simulator or a replay tool that subtracts an offset
  and ends up below zero, or a fault injected on purpose;
* an exception left one of the node's callbacks and was caught in `main`. The
  node then distrusts the clock as a precaution.

Either way it lasts until the next usable `/clock` message, so one bad message
affects few commands. This holds for the stand-alone executable; loaded as a
component, the node ends with its container on a negative time (ND10).

These are *not* cases of a missing clock reading, and the specs apply as they
stand: no `/clock` message has arrived yet (the clock reads 0); `/clock` has
stopped (the last time stays in use, so a stored scan does not get too old);
the clock jumps back to a time that is not negative.

**What a clockless command does.** Proved, for a handled one (monitor switched
on, ordinary numbers):

* *Its own answer* is the stop for unusable scan data, always sent, whatever
  the settings, the scan, the zones and the record of zeros
  (`no_clock_means_stop` (1)). No zone is tested.
* *What it leaves behind*: no zero on record, and 'unusable scan data' as the
  last status; nothing else changes (`after_the_clock_returns` (1), further).

One that is not handled changes nothing and gets no answer
(`after_the_clock_returns` (2)), like any other command.

**Specs for which this makes a difference.** The Lean statements are about
commands with a clock reading and hold as they are. The table says what
changes if the description is read as covering a clockless command too, or a
run with clockless commands in it. Each entry is an argument from the two
specs above, not a statement in Lean.

| Spec | Difference |
| --- | --- |
| `answer_rule` | Cases (1) to (4) do not apply: the answer is the stop of (5), also if the scan data is usable. It is never held back. For the commands after it, the stop-repeat time is counted anew, although zero speed was called for all along. |
| `stop_for_one_command` | The stop is for unusable scan data and names no zone, also if a stop zone would be triggered. It is sent even if zero speed has already been called for longer than the stop-repeat time. |
| `clear_surroundings_for_one_command` | The command is not let through: the answer is a stop, however clear the surroundings. |
| `unusable_scan_data_for_one_command` | The same stop, but without its conditions: also with a fresh scan, a disabled scanner or a time limit of 0. It is never held back. |
| `zero_speed_is_repeated_for_the_stop_repeat_time` | A clockless command gets its zero also after the stop-repeat time. It clears the record of zeros, so the next command with a clock reading gets its answer sent, also a zero, and the stop-repeat time starts again from there. |
| `answer_for_one_command` (further) | (1), (2), (8): the decision sent is the stop for unusable scan data, not the one the zones and the scan call for, and the zero-speed exception does not apply. (4), (5): no zero is put on record although zero speed is called for, and the zone shapes are not refreshed. (3) and (9) hold unchanged. |
| `with_the_check_off_unusable_scan_data_never_causes_a_stop` (further) | It does get the stop for unusable scan data, with the check off too. The description says so. |
| `movement_is_never_held_back` (further) | (1): a moving command that the zones would let through or slow down gets a zero instead. |
| `first_command_after_switching_on_is_answered` (further) | If the first command is clockless, its answer is the stop, with the status 'unusable scan data', not what the zones and the scan call for. If clockless commands come between the switch-on and the first command with a clock reading, the speed answer to that one is sent as described, but its status is sent unless it is 'unusable scan data', instead of unless it is 'normal'. |
| `estimate_caps_the_speed` (further) | (1): the stop is for unusable scan data, which is not among the decisions listed there. No speed is higher for it. |

**Specs for which it makes none**, although they speak of commands:

* Proved for both kinds of command: `refused_settings_mean_stop`,
  `non_numeric_command_is_dropped`, `running_program_answers_as_described`.
* The conclusion is true of a clockless command as well, because its answer is
  a stop that names no zone, and it changes neither the stage nor a stored
  shape (an argument): `never_speeds_up_for_one_event`,
  `slowdown_is_strong_enough_for_one_command`,
  `obstacle_inside_approach_zone_means_stop`, `nonsense_estimate_means_stop`,
  `silent_unless_switched_on`, and the further specs
  `every_demand_is_met_for_one_command`, `command_while_switched_off_is_dropped`,
  `faulty_readings_are_ignored`,
  `without_approach_zones_estimates_are_irrelevant`,
  `approach_zone_without_shape_never_acts`, `zone_without_shape_never_acts`,
  `unusable_shape_means_stop`.
* The specs that say what a zone, a point, an estimate, a setting or a request
  is (for example `zone_is_triggered_exactly_when`, `what_the_zones_decide`,
  `points_tested_are_the_scans_valid_readings`) do not depend on the clock
  being readable. They play no part in the answer to a clockless command.

The twist mux has no such case: its core always gets a time. A negative
`/clock` time ends the mux node, as it ends upstream's (D8 in
[`differences.md`](../../../docs/twist_mux/differences.md)).

## Words the specs use, and where they are pinned down

Collision monitor:

| Word in a description | In the Lean | Said exactly by |
| --- | --- | --- |
| ordinary numbers | `Twist.finite` | `ordinary_number_means_neither_infinite_nor_not_a_number` (further). Read from the code, not proved: that `Twist.finite` is the program's test. |
| handled (command) | `st.phase = .active ∧ v.finite = true` | `answer_for_one_command` (further) (1) to (4); for a clockless command `no_clock_means_stop` (2) |
| switched on, stage | `st.phase` | `what_the_stage_requests_do` (further); `phaseAfter` for "after these events" |
| start-up | `State.init` | `settings_are_recorded_as_given` (further) (11) |
| accepted settings | `cmOk (cmNew b) = true` | `settings_are_accepted_exactly_when`, `bad_settings_are_never_accepted` (further) |
| the zones (as they are for this command) | `(liveConfig cfg st zoneVerts claims).zones` | `zones_tested_are_the_configured_zones` (further) |
| usable scan data, "the scan gives a list of points" | `sourcePoints cfg st now scanPts = some pts` | `points_tested_are_the_scans_valid_readings` (further); valid readings: `what_a_valid_reading_is` (further) |
| triggered | `Zone.triggered` | `zone_is_triggered_exactly_when` |
| inside a shape | `Shape.contains` | `inside_test_is_the_usual_one_plus_the_margin`, `circle_never_misses_an_obstacle`, `polygon_edge_is_covered_by_a_safety_margin` (further) |
| has a shape; approach zone | `ZoneShape.isSet`; `Zone.isApproach` | `what_the_zones_decide` (further) (6) |
| a zone demands a factor | `Zone.demand` | `what_a_zone_demands` (further) |
| the decision called for | `evaluate` | `answer_for_one_command` (8), `what_the_zones_decide` |
| zero speed is called for | `Action.yieldsZero` | `answer_for_one_command` (6) |
| a command is zero | `Twist.planarZero` | `zero_means_plus_or_minus_zero` (further) |
| below 1, smaller, no larger (of factors) | `<`, `≤` on stored bit patterns | `below_one_means_from_zero_up_to_one`, `what_the_zones_decide` (further) |
| no zero on record; the recorded start of the zeros | `st.prevZero`; `st.stopStamp` | `answer_for_one_command` (4) |
| sent, held back | `Output.velocity` is `some …` or `none` | `answer_for_one_command` (1), (2) |
| status | `Output.report` | `answer_for_one_command` (3), (7) |
| the description for the same sequence | `describedState` | definition in [`DEFS/CollisionMonitor/Fast.lean`](DEFS/CollisionMonitor/Fast.lean); `running_program_answers_as_described` (6) |

Two points about these words that several specs depend on:

* **Factors are compared as stored bit patterns.** A negative factor, minus
  zero, an infinity and 'not a number' all compare as above 1. Proved:
  `below_one_means_from_zero_up_to_one`; for estimates the secondary spec
  `one_lt_or_zero_iff`. That the order of patterns is the order of the
  numbers for numbers from 0 up to 1 is a property of the number format and
  is not proved.
* **'Unchanged' is about three of the six numbers.** Letting a command
  through means its forward, sideways and turning speeds. Read from the C++
  code, not proved: the node sends a new message with those three and with
  the other three components zero.

Twist mux:

| Word in a description | In the Lean | Said exactly by |
| --- | --- | --- |
| priority (in use) | `Handle.priority` | `settings_are_kept_as_given_within_limits` (further) (3): a priority set above 255 counts as 255, a negative one as 0 |
| the list of sources, earlier, later | position in `cfg.inputs` | the same spec (2): the order of the set-up calls |
| fresh (source) | `hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout` | `forwarding_rule` (3) |
| engaged (lock) | `lastLockValue j es false = true`, or a time limit and `lastLockStamp j es 0 + hj.timeout < t` | `forwarding_rule` (2) |
| not yet spoken | the defaults `0` and `false` above | A source or lock that has sent nothing counts as having last spoken at clock time 0, the clock's zero, which need not be the moment the node started; a lock that has sent nothing counts as 'off'. |

## Notes on each primary spec

In the order of `specs.csv`. "Proof" names the library theorems the spec
restates, one per part.

### Stability: collision monitor, bad input

#### `refused_settings_mean_stop`

* Stated on the running program (`cmOnCmdFast`, `cmOnCmdNoClock`), for
  settings that were not accepted. Proof: `FFI.cm_not_ok_after_requests`,
  `FFI.cm_not_ok_noClock_after_requests`.
* 'Switched on' is the stage of `describedState` for the same requests. The
  statement itself therefore says that a refused monitor follows the stage
  requests as an accepted one does.
* 'Send zero' is answer kind 4 and 'send nothing' kind 0; 'without a status
  message' is status code 0. The table of codes is `outputOfCodes` in
  [`DEFS/CollisionMonitor/FFI.lean`](DEFS/CollisionMonitor/FFI.lean).
* The condition "the command consists of ordinary numbers" is absent on
  purpose: a refused monitor that is switched on answers a command with an
  infinite number with a stop too. Compare
  `non_numeric_command_is_dropped`, which is about accepted settings.
* Counterpart for accepted settings:
  `running_program_answers_as_described`.
* Not proved, done by the C++ node: it fails its set-up step for such a
  monitor, so the monitor is never switched on. This spec is the safeguard
  if it were.

#### `non_numeric_command_is_dropped`

* Stated on the description: (1) on `step`, (2) on `stepNoClock`, for every
  configuration and situation. Proof: `step_cmd_of_not_finite`,
  `FFI.noClock_drops_non_numeric`.
* The Lean statement has no condition on the settings. "With accepted
  settings" in the description is where the bridge to the running program
  holds (`running_program_answers_as_described` (1), (2)). With refused
  settings the running program does something else:
  `refused_settings_mean_stop`.
* Read from the code, not proved: 'infinite or not a number' is the
  program's `Twist.finite`;
  `ordinary_number_means_neither_infinite_nor_not_a_number` says what is
  proved about it.
* Promoted: the proofs of `answer_for_one_command`,
  `faulty_readings_are_ignored`,
  `without_approach_zones_estimates_are_irrelevant` (further) and of several
  secondary specs use it.

### Correctness: twist mux

#### `forwarding_rule`

* Stated on `step` after `run` from start-up. Proof:
  `Mux.run_forward_iff_history`. The same rule for one command in any
  situation: secondary spec `forwarding_rule_for_one_command`.
* Priorities are those in use, after the cut to 0–255; the list of sources
  is in set-up order (`settings_are_kept_as_given_within_limits` (2), (3)).
* A source or lock that has not yet sent anything: see "not yet spoken" in
  the table above. So a lock with a time limit that never sends anything
  becomes engaged once the clock passes its time limit.
* Promoted: the proofs of `emergency_lock_blocks_everything` and
  `out_of_range_settings_behavior` use it.
* The running program: `running_program_follows_the_rule`.

#### `lock_blocks_weaker_sources`

* Two parts: (1) the lock's latest message said 'on'
  (`Mux.run_not_forward_of_lock_true`); (2) the lock has a time limit and
  has been silent for longer (`Mux.run_not_forward_of_silent_lock`). Both
  are one direction of condition (2) of `forwarding_rule`.
* Priorities are those in use. A lock set above 255 is a lock at 255 and
  does not block a source set to 255 or more:
  `out_of_range_settings_behavior` (4).
* The same for one command in any situation: secondary specs
  `passed_on_command_respects_priorities_and_locks`,
  `silent_lock_blocks_in_any_situation`.

#### `emergency_lock_blocks_everything`

* Stated on the running program (`muxForward`), not on `step`. Its proof
  (`Mux.not_forward_of_top_lock_on`) uses `forwarding_rule` and
  `running_program_follows_the_rule`, so here the step from the rule to the
  program is done in Lean.
* The condition is on the priorities as they were set up, before the cut:
  every source below the lock's and below 255.
* It says nothing about a lock that is not above every source;
  `forwarding_rule` says exactly when a lock blocks a source.

#### `stronger_fresh_source_wins`

* Two parts: (1) a fresh source of higher priority
  (`Mux.run_not_forward_of_higher_live`); (2) a fresh source of the same
  priority that is earlier in the list
  (`Mux.run_not_forward_of_earlier_equal_live`). Both are one direction of
  condition (3) of `forwarding_rule`.
* Priorities are those in use. Two sources set to 255 or more count as
  having the same priority, and the later one is not passed on while the
  earlier one is fresh; `out_of_range_settings_behavior` (5) is the case of
  an earlier source without a time limit.

#### `running_program_follows_the_rule`

* Stated on the running program. Proof: `Mux.muxForward_after_setup`. It has
  no hypothesis: any set-up calls, any messages.
* The rule is applied to the configuration
  `configOf (sourcesOf s) (locksOf s)` (definitions in
  [`DEFS/Mux/FFI.lean`](DEFS/Mux/FFI.lean)).
  `settings_are_kept_as_given_within_limits` proves what that is, piece by
  piece: each added source and lock once, in the order of the calls, with
  its priority cut to 0–255 and its time limit cut at 0.
* The messages are those delivered by the two functions the robot's software
  calls, one for a command and one for a lock message, each call working on
  what the call before it left behind.
* Promoted: the proofs of `emergency_lock_blocks_everything` and
  `out_of_range_settings_behavior` use it.

### Correctness: collision monitor, the decision

#### `answer_rule`

* Stated on `step` for a command event, on the speed decision sent
  (`Output.velocity`). Proof: `velocity_eq_pass_iff`,
  `velocity_eq_slowdown_iff`, `velocity_eq_approach_iff`,
  `velocity_eq_stopZone_iff`, `velocity_eq_stopSource_iff`; they rest on
  `answer_for_one_command`.
* The conditions are written with `IsFirstStop`, `NoStop`, `IsBestSlowdown`,
  `IsBestApproach`, `NoSlowdown`
  ([`DEFS/CollisionMonitor/Basic.lean`](DEFS/CollisionMonitor/Basic.lean)),
  the same definitions as `what_the_zones_decide`, which gives the zones'
  decision for a list of points without the conditions on the monitor.
* Part (5), the stop for unusable scan data, does not ask for a list of
  obstacle points: it is the case in which there is none, written with
  `SourceInvalid` (same file; in words in
  `unusable_scan_data_for_one_command`).
* The exception (a zero-speed answer held back after the stop-repeat time)
  concerns the speed decision only. A status message may still be sent:
  `answer_for_one_command` (3). How the record of zeros is kept:
  `answer_for_one_command` (4); how long zeros are repeated:
  `zero_speed_is_repeated_for_the_stop_repeat_time`.
* 'Smaller' and 'below 1' compare bit patterns, and 'unchanged' is about
  three numbers: see the two points under the table of words.

#### `zone_is_triggered_exactly_when`

* Stated on `Zone.triggered`, for any zone and any list of points. Proof:
  `triggered_iff_shape`.
* 'Has a shape' is `z.shape = .fixed s`. A zone that takes its shape from
  messages and has none stored has no shape for the command
  (`zones_tested_are_the_configured_zones` (2)), so it is not triggered;
  what follows for runs: `zone_without_shape_never_acts` (further).
* 'Inside' includes a safety margin, so a point slightly outside the shape
  as configured can count. Proved (all further): for a polygon, a point
  counts if it is inside by the usual test or at most √5 mm (about 2.24 mm)
  from an edge, with the corners and the point in whole millimetres
  (`inside_test_is_the_usual_one_plus_the_margin` (1), (3)); a circle is
  tested with a radius that is at least 1 mm and less than 2 mm larger than
  the configured one (`rounding_errors_are_small_and_cautious` (11), (12)).
  What else is proved about 'inside': the geometry specs named in the table
  of words.
* 'Its set number' is the number of the zone as it is for the command,
  `z.minPoints`. It is the configured one, with one exception: while a zone
  is marked unusable, because the last shape message accepted for it had an
  unusable corner, the number is 0. (In the Lean of
  `zones_tested_are_the_configured_zones` (3), further.) The zone, if it is
  switched on, is then triggered by any list of points, also an empty one,
  whatever number was configured. What that means for a stop zone, and what
  ends it: `unusable_shape_means_stop` (further).

#### `stop_for_one_command`

* Two parts. (1) A triggered stop zone: the decision called for is the stop
  naming the first triggered stop zone, and it is sent unless held back
  (`stop`). (2) Any stop called for, by a zone or for unusable scan data,
  is sent unless held back (`velocity_of_isStop`).
* 'Held back' is exactly: a zero is on record and its recorded start plus
  the stop-repeat time is before the command's time.
* Promoted: the proof of `unusable_scan_data_for_one_command` uses it.

#### `never_speeds_up_for_one_event`

* Stated on `step` for any event, not only commands. Proof:
  `no_amplification`. (For an event that is not a command nothing is sent:
  `silent_unless_switched_on` (6).)
* A slowdown's factor is the factor configured for the zone it names. An
  approach limit's factor is not a configured number: it comes from the
  estimate handed over with the command (`what_a_zone_demands` (3)); the
  spec says the zone named is an approach zone.
* 'Strictly below 1' compares bit patterns, so the factor stands for a
  number from plus zero up to, but not including, 1
  (`below_one_means_from_zero_up_to_one`).
* The spec is about the decision. Applying a factor to the speeds is outside
  the statement.

#### `slowdown_is_strong_enough_for_one_command`

* Stated on `evaluate`, the decision called for, with no condition on the
  stage or the command. Proof: `slowdown_bound`. When that decision is
  sent: `answer_for_one_command` (1).
* The general case, for any zone that demands a factor, approach zones
  included: `every_demand_is_met_for_one_command` (further). It was the
  second part of this spec until 2026-12-13, and this spec's proof uses it.
* 'No larger than' compares bit patterns. Both factors are below 1 here, so
  both stand for numbers from 0 up to 1.

#### `clear_surroundings_for_one_command`

* Two parts: (1) the decision called for is to let the command through, and
  it is sent unless the command is itself zero and held back
  (`pass_through`); (2) a command that is not zero is always sent
  (`pass_through_of_nonzero`).
* 'Told no collision expected' is: the estimate is exactly the pattern of
  1.0. The Lean asks this of every approach zone among the zones, switched
  on or not. An estimate that is not handed over counts as 0
  (`zones_tested_are_the_configured_zones`), which is not 'no collision
  expected': for a switched-on approach zone with a shape it means zero
  speed (`nonsense_estimate_means_stop`).
* 'Zero' and 'unchanged' are about the forward, sideways and turning speeds.

### Correctness: collision monitor, scan data

#### `unusable_scan_data_for_one_command`

* Three parts. (1) The general statement, with the three cases as one
  condition (`SourceInvalid` in
  [`DEFS/CollisionMonitor/Basic.lean`](DEFS/CollisionMonitor/Basic.lean);
  `source_invalid`). (2) No scan stored, or the stored scan too old
  (`stale`). (3) No usable positions (`no_transform`). The proof uses
  `stop_for_one_command`.
* Read from the code, not proved: 'not exactly one position for each
  reading' is the program's `Scan.fits` (through `NoScanPoints`).
* The other side: when there is a list of points, and which points:
  `points_tested_are_the_scans_valid_readings`. With the scanner disabled
  or a time limit of 0:
  `with_the_check_off_unusable_scan_data_never_causes_a_stop`. Both further.
* The time limit in nanoseconds: `accepted_time_limit_is_used_as_given`
  (further).
* A command without a clock reading gets the same stop whatever the scan
  and the settings: `no_clock_means_stop`.

### Correctness: collision monitor, approach zones

#### `obstacle_inside_approach_zone_means_stop`

* Stated on `evaluate`: zero speed is *called for*
  (`Action.yieldsZero`). Proof: `approach_static_stop`, which uses
  `every_demand_is_met_for_one_command`: a triggered approach zone demands
  the factor 0 (`what_a_zone_demands` (3)).
* The decision is then a stop by a zone, or a slowdown or approach limit by
  a factor of zero; `answer_for_one_command` (6) says these are the cases
  of zero speed. Whether it is sent: `answer_for_one_command` (1),
  `zero_speed_is_repeated_for_the_stop_repeat_time`.
* 'Approach zone' as the Lean writes it (`Zone.isApproach`):
  `what_the_zones_decide` (6).

#### `nonsense_estimate_means_stop`

* Stated on `evaluate`, like the spec above. The zone need not be triggered.
  Proof: `approach_nonsense_claim_stop`.
* The condition is on the number the estimate stands for: above 1, below 0,
  not an ordinary number, or zero (plus or minus zero). Read from the code,
  not proved: that number is taken with the program's own functions for the
  sign and size of a 64-bit number (`sval64` in `DEFS/CollisionMonitor`,
  built from `F64.neg`, `F64.mant`, `F64.shift`, `F64.bias`), and 'ordinary
  number' is the program's `F64.isFinite`.
* The same guarantee with the condition on the stored bit pattern (above
  the pattern of 1, or the pattern 0): secondary spec
  `approach_bad_claim_stop`. That the two conditions agree: secondary spec
  `one_lt_or_zero_iff`, which proves that every estimate meeting the
  condition above has such a pattern, and the converse for 64-bit patterns.
* An estimate that the command does not hand over counts as 0, so it falls
  under this spec.
* 'Has a shape' as the Lean writes it (`ZoneShape.isSet`):
  `what_the_zones_decide` (6).
* Estimates that are factors: `estimate_caps_the_speed` (further). An
  approach zone without a shape: `approach_zone_without_shape_never_acts`
  (further).

### Correctness: collision monitor, switching on and off

#### `silent_unless_switched_on`

* Stated on `run`. Proof, part by part: `run_silent_before_activate`,
  `run_silent_after_deactivate`, `run_silent_after_shutdown`,
  `run_silent_of_no_activate`, `step_of_finalized`,
  `sent_only_when_switched_on`. Part (1) is from start-up; parts (2) to (6)
  are from any situation.
* 'Sent or acknowledged' in (6) is: the answer is not silence. That includes
  a handled command for which neither a speed decision nor a status message
  is sent (`answer_for_one_command` (9), which also says what the C++ node
  publishes for an acknowledged command; that part is read from the C++
  code, not proved).
* The running program: see "Runs of events" above.
* A command without a clock reading is not an event of a run. Proved
  separately: it is answered only when the monitor is switched on
  (`no_clock_means_stop` (2)), and it does not change the stage
  (`after_the_clock_returns` (1), (2)).
* What the stage requests do: `what_the_stage_requests_do`. The start-up
  situation in (1): `settings_are_recorded_as_given` (11). The same for one
  command in any situation: `command_while_switched_off_is_dropped`, which
  the proof uses. What a handled command gets: `answer_for_one_command`.
  All further.

### Correctness: collision monitor, repeated stops

#### `zero_speed_is_repeated_for_the_stop_repeat_time`

* Part (1) is stated on `run` from any situation, parts (2) and (3) on
  `step`. Proof: `zero_period`, `velocity_of_within_stopPubTimeout`,
  `first_zero_is_sent`.
* 'No zero on record' is a note in the monitor's memory. When it is absent
  is not proved as one statement; it follows from three, and that is an
  argument, not a statement in Lean: the note is absent at start-up
  (`settings_are_recorded_as_given` (11)), every handled command sets it to
  whether zero speed was called for (`answer_for_one_command` (4)), and
  switching off removes it (`what_the_stage_requests_do` (1)).
* When zero speed is called for: `answer_for_one_command` (6).
* All of this is for commands that arrive with a clock reading. One without
  is answered with a stop if it is handled, also after the stop-repeat time,
  and the record starts anew after it (`no_clock_means_stop`,
  `after_the_clock_returns` (1), (3)). So "further zeros are held back" has
  an exception: the first zero after such a command is sent, although zero
  speed was called for all along. When this happens:
  [When a command has no clock reading](#when-a-command-has-no-clock-reading).
* The stop-repeat time is measured by the clock readings of the commands, and
  nothing is assumed about them moving forwards. A zero is held back exactly
  when the command's own reading is later than the recorded start of the
  zeros plus the stop-repeat time; the start does not move while zeros go on.
  So if the clock moves back to that deadline or before it, zeros that were
  already held back are sent again until the clock has passed the deadline
  once more: with a start at 10 s and a stop-repeat time of 1 s, a zero at
  12 s is held back and one at 10.5 s after it is sent. A jump forwards has
  the opposite effect: zeros are held back sooner. That a zero is sent up to
  the deadline whatever readings came before is proved: part (2).
* The other side, that an answer which is not zero speed is always sent:
  `movement_is_never_held_back` (further).
* The running program: see "Runs of events" above.

#### `no_clock_means_stop`

* Stated on `stepNoClock`, for any situation; it does not depend on the
  settings, the stored scan or the zones. Proof: `FFI.noClock_answer`,
  `noClock_processed_iff`.
* The stop is never held back: part (1) gives the answer whatever is on
  record, so the stop-repeat time plays no part here.
* The running program: `running_program_answers_as_described` (2). What it
  reports in its own codes ('send zero' exactly when the monitor is switched
  on and the numbers are ordinary, 'send nothing' exactly when not):
  `no_clock_means_stop_in_the_running_program` (further), which was part (3)
  of this spec until 2026-12-14. That further spec also follows from parts
  (1) and (2) here together with `running_program_answers_as_described`
  (2); this was checked once in Lean outside the repository and is not a
  statement in it.
* What such a command changes in the monitor's memory, and the first
  command after it: `after_the_clock_returns`.
* With refused settings the condition on the numbers falls away:
  `refused_settings_mean_stop` (2).
* Not covered: when the clock counts as unreadable, and so which of the two
  command requests is made. The C++ program decides that.

### Correctness: collision monitor, the running program

#### `running_program_answers_as_described`

* Stated on the running program, for settings that were accepted. Proof,
  part by part: `FFI.cm_readBack_after_requests`,
  `FFI.cm_readBack_noClock_after_requests`,
  `FFI.cm_phase_cases_after_requests`, `FFI.cmOnCmdFast_is_cmOnCmd`,
  `FFI.cm_out_codes`, `FFI.monitor_after_requests`.
* 'The description for the same sequence' is `describedState`
  ([`DEFS/CollisionMonitor/Fast.lean`](DEFS/CollisionMonitor/Fast.lean)):
  from start-up, one step of the description for each event a call hands
  over (`step`), and its clockless step for each command without a clock
  reading (`stepNoClock`). It is a definition on the side of the specs, not
  code of the program; part (6) is what ties it to what the monitor holds.
* What a call hands over is read from its numbers and bytes by the program;
  `request_data_is_read_as_written` (further) says what is proved about
  that.
* Which settings are accepted and what 'the recorded ones' are:
  `settings_are_recorded_as_given` (further).
* Parts (1) and (2) compare the description's answer with the five numbers
  the program reports, read through `outputOfCodes`. Part (5) is there so
  that this reading loses nothing: the numbers are always from the agreed
  table.
* Part (1) is for at most 2^32 zones; part (2) has no such limit.
* Sequences with clockless commands and sequences without:
  `clockless_commands_do_not_escape_the_other_guarantees` (further).
* With refused settings: `refused_settings_mean_stop`.
