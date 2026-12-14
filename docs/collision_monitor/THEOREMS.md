# Collision monitor: the main theorems

This is the reference list of the theorems in the proof library for the
Lean-backed collision monitor, by their Lean names, with a link to each
statement. For a summary in plain English of what is proved about both nodes,
read [PROVED.md](../../PROVED.md) first.

Run `lake build` in `SRC/LEAN` to check the proofs. The
proofs use Lean’s three standard axioms: `propext`, `Classical.choice`,
and `Quot.sound`. The [audit](../../.dev/AUDIT.md) lists the axiom checks.

The differences `D…` and `ND…` are those of
[differences.md](differences.md). Lean reasons about the
coordinates supplied with each command. The C++ node computes those
coordinates using TF and floating-point arithmetic.

| File | Content |
| --- | --- |
| [`Basic.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean) | Which points are tested, which zone is selected, the zones with their shapes filled in |
| [`Properties.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean) | One command: the output, the state, the property table |
| [`Lifecycle.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean) | The other events: lifecycle transitions, shape messages; the invariants of reachable states |
| [`Trace.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean) | Event sequences: the trace invariant, the history, when nothing is published, `stop_pub_timeout` |
| [`Geometry.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean) | Circle and polygon tests, the margin, saturated points, `Config.ok` |
| [`Margin.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean) | The conversions of the base-frame coordinates a command carries; the polygon margin with room for the shim's floating-point transform |
| [`Rounding.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean) | Rounding with its direction and sign: configured corners, the edge margin for a polygon built from the settings, zones bounded by the coordinate limit after any requests |
| [`StopRepeat.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean) | The state after a command as one equation, the lifecycle transitions, the first command after an activation with scans and shapes in between |
| [`Shapes.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean) | Shape messages: when one is accepted and what it stores; a zone without a shape and a zone marked unusable over runs in which ignored messages are allowed; the shape request of the running program as one equation |
| [`Monotone.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean) | `zonesAction` case by case, restated for the further spec `what_the_zones_decide`; more points in any order and lower estimates never make the decision more permissive |
| [`Bits.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean) | The IEEE-754 bit-pattern helpers |
| [`Convert.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean) | The conversions at the boundary: millimetres, nanoseconds, refusals |
| [`FFI.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean) | C interface equivalence and the active-phase fallback for a refused configuration |
| [`NoClock.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean) | Invalid clock: zero for finite commands received while active (D15) |
| [`Fast.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean) | The command path that C calls computes the same function as `step` |
| [`Requests.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean) | Any sequence of the node's requests, commands without a clock included, against the description; the plan query and refused monitors on the exported calls; the round trips of the byte decoders |
| [`Approach.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean) | The claims of approach zones: without approach zones nothing depends on them; a claim of an earlier collision never gives a larger ratio |

Approach zones were added on 2026-12-01 ("Approach zones" below). The line
numbers in the links of this document were regenerated on 2026-12-03, when the
Lean sources moved to `SRC/LEAN`, and again on 2026-12-14.

## From the specs to these theorems

The specs in
[`SRC/LEAN/SPEC/SPECS_FOR_HUMANS`](../../SRC/LEAN/SPEC/SPECS_FOR_HUMANS)
restate these theorems under descriptive names, without their proofs. The
six specs of
[`CollisionMonitorDecision.lean`](../../SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean),
which [PROVED.md](../../PROVED.md) walks through, and the six further specs
`what_a_zone_demands`, `what_the_zones_decide`,
`zones_tested_are_the_configured_zones`, `answer_for_one_command`,
`every_demand_is_met_for_one_command` and
`more_obstacle_points_never_lift_a_stop`
([`SPEC/FURTHER_SPECS`](../../SRC/LEAN/SPEC/FURTHER_SPECS/Correctness/CollisionMonitorDecision.lean)) are these:

| Spec | Theorems below |
| --- | --- |
| `answer_rule` | `velocity_eq_pass_iff`, `velocity_eq_slowdown_iff`, `velocity_eq_approach_iff`, `velocity_eq_stopZone_iff`, `velocity_eq_stopSource_iff` |
| `zone_is_triggered_exactly_when` | `triggered_iff_shape` |
| `what_a_zone_demands` | `demand_eq_none_of_stop`, `demand_eq_of_slowdown`, `demand_eq_of_approach_set`, `demand_eq_none_of_approach_off` |
| `what_the_zones_decide` | `zones_decide_stop_iff`, `zones_decide_slowdown_iff`, `zones_decide_approach_iff`, `zones_decide_pass_iff`, `zones_never_decide_stopSource`, `has_shape_and_is_approach` |
| `zones_tested_are_the_configured_zones` | `liveConfig_zones_length`, `liveConfig_zone_of_fixed`, `liveConfig_zone_of_topic_none`, `liveConfig_zone_of_topic_some` |
| `answer_for_one_command` | `velocity_eq_some_iff`, `velocity_eq_none_iff`, `report_eq_some_iff`, `handled_command_state`, `moved_shapes`, `zero_speed_called_for`, `status_of_decision`, `decision_called_for`, `command_acknowledged` |
| `stop_for_one_command` | `stop`, `velocity_of_isStop` |
| `never_speeds_up_for_one_event` | `no_amplification` |
| `slowdown_is_strong_enough_for_one_command` | `slowdown_bound` |
| `every_demand_is_met_for_one_command` | `demand_bound` |
| `clear_surroundings_for_one_command` | `pass_through`, `pass_through_of_nonzero` |
| `more_obstacle_points_never_lift_a_stop` | `more_points_keep_a_stop`, `more_points_keep_a_factor`, `zonesAction_perm`, `more_readings_more_points` |

The [dependency graph](../../SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md) gives the
theorems behind every other spec, and [`specs.csv`](../../specs.csv) has the
descriptions of the primary specs as one table; see
[`SRC/LEAN/README.md`](../../SRC/LEAN/README.md).

## What the theorems are about

The model is in
[`SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean)
and, for bit patterns, points and the two conversions the model applies,
[`SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean).

| Name | Meaning |
| --- | --- |
| [`step`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L722) | Processes one event. Returns the new state and the output. Total. |
| [`Event`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L238) | `configure`, `activate`, `deactivate`, `cleanup`, `shutdown`; `scan now s`; `shape k verts foreign`, a polygon message for zone `k` with its vertices in the base frame, or `none` if its transform was not found; `cmd now v scanPts zoneVerts claims`, a velocity command with the base-frame coordinates of the readings of the stored scan as the shim computed them for this command (or `none`: no transform), for each zone the base-frame vertices of its stored message (or `none`), and for each zone a *claim*, a binary64 pattern read for approach zones only: the time before a predicted collision as a fraction of the horizon, as the shim computed it, or the pattern of 1.0 for "no collision". A missing transform is not an event. Coordinates are pairs of binary64 patterns ([`Coords`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L197)). |
| [`run`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L788) | `step` over a list of events. |
| [`State.init`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L291) | The state at start-up, for a configuration: unconfigured, no scan, no shape. |
| [`Phase`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L218) | `unconfigured`, `inactive`, `active`, `finalized`. |
| [`Output`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L665) | `silent` (nothing is published, on any topic), or `answer velocity report` for a processed command: `velocity` is the action to publish or `none` if it is withheld (a repeated zero after `stop_pub_timeout`); `report` is the state message or `none`. `answer none none` differs from `silent`: the zone polygons are published. [`Output.velocity`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L678) and [`Output.report`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L683) read the two parts and are `none` for `silent`. |
| [`Action`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L535) | `pass` (preserve the planar velocity), `slowdown k r` (multiply by the double with bit pattern `r`; zone `k`), `stopZone k` (zero; zone `k`), `stopSource` (zero; the source is invalid), `approach k r` (multiply by the double with bit pattern `r`; approach zone `k`). |
| [`Report`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L228) | `normal`, `stop k`, `slowdown k`, `source`, `approach k`: what a state message says. [`Action.report`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L656): what an action reports for a command. |
| [`evaluate`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L630) | The action demanded at a given time with given coordinates. It does not depend on the command's velocity. |
| [`sourcePoints`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L567) | The points the zones are tested against, or `none` if the source is invalid. |
| [`Scan.points`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L313), [`Scan.fits`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L305) | `s.points c`: the points of the scan's valid readings, given one coordinate pair per reading: reading `i` is paired with pair `i`, pairs of readings that are not valid are dropped, the others converted to millimetres. `s.fits c`: there is exactly one pair per reading. |
| [`liveConfig`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L623) | The zones as they are tested for a command: the configured zones, each topic zone with the shape the state holds for it, refreshed with the command's zone vertices, and each approach zone with the claim the command carries for it, or the pattern 0 if it carries none. |
| `Zone.demand`, `claimRatio` | The ratio a zone demands for given points, if any: a stop zone none (its stop is `firstStop`); a triggered slowdown zone its configured ratio; an enabled approach zone that has a shape the pattern of 0.0 if it is triggered, and otherwise `claimRatio` of its claim: the claim itself if its pattern is at most that of 1.0, the pattern of 0.0 for any other (a number above 1, a negative number, `-0.0`, infinity, NaN). |
| [`Zone.triggered`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L388) | The zone is enabled, has a shape, and at least `minPoints` points are inside it. |
| [`scanPointMm`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean#L147), [`vertexPointMm`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean#L153) | A scan point from its base-frame coordinates: each truncated toward zero to whole millimetres and saturated at ±1,000,000 ([`coordMm`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean#L118)). A vertex of a topic zone: each coordinate rounded to the nearest millimetre ([`vertexCoordMm`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean#L137)). Integer arithmetic on the bit patterns. |
| [`Action.yieldsZero`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L646) | The velocity the action yields for a command is zero: a stop, or a zero command, or a ratio of zero. |
| `prevZero`, `stopStamp`, `prevReport` | The state fields behind `stop_pub_timeout` and the state topic. |

"The output of a command" below is what `step` returns for a command in a
state `st`. Unless said otherwise the state is arbitrary, nothing is assumed
about the clock, and nothing is assumed about the configuration (`Config.ok`
is needed only where stated).

Two predicates name the zone that wins:
[`IsFirstStop`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Basic.lean#L38) `zones pts k`
(zone `k` is a triggered stop zone and no stop zone before it is triggered)
and
[`IsBestSlowdown`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Basic.lean#L55) `zones pts k r`
(zone `k` is a triggered slowdown zone with ratio pattern `r` below that of
1.0, **no zone demands a smaller ratio pattern**, and none before
`k` demands the same; "demands" is `Zone.demand`, so approach zones count).
`IsBestApproach zones pts k r` is the same for an approach zone `k` that
demands `r`, and `IsBest` is either of the two (`isBest_iff`);
`NoSlowdown zones pts` says that no zone demands a ratio below 1. Each holds for at most one `k`
([`IsFirstStop.unique`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L164), [`IsBestSlowdown.unique`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L357)),
which is the answer to "which zone is named when several trigger". The zones
are always those in force, `(liveConfig cfg st zoneVerts claims).zones`.

Two more name the source:
[`SourceInvalid`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Basic.lean#L31) (the source is enabled and its timeout is positive, and the scan is
missing, stale, or has no usable coordinates) and
[`NoScanPoints`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Basic.lean#L20) (the command carries no coordinates for the scan, or a
list that does not have one pair per reading of the stored scan).

## The two central theorems

**When a command is processed, and what is then published.**

| | Theorem | Statement |
| --- | --- | --- |
| Processed | [`processed_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L54), [`output_eq_silent_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L350) | The output of an event is not `silent` **iff** the event is a command, the node is active, and the command has no infinite or NaN component. Every other event, and every event in another phase, gives `silent`. |
| Velocity | [`velocity_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L407), [`velocity_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L436), [`velocity_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L364) | The output carries the velocity action `a` **iff** the command is processed, `a` is the action `evaluate` demands, and it is not the case that all three hold: the velocity `a` yields is zero, the velocity demanded for the previous command was zero, and the stop stamp is more than `stop_pub_timeout` before `now`. In that case, and for a command that is not processed, there is no velocity. Nothing else is ever published ([`velocity_eq_none_or`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L453)). |
| Report | [`report_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L470), [`report_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L379), [`step_cmd_prevReport`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L328) | The output carries the report `r` **iff** the command is processed, `r` is what the demanded action reports for it, and `r` differs from the previous report. The new previous report is what the action reports, in both cases. Whether the velocity is published or withheld does not enter: a report is made also when the velocity is withheld. |
| Whole | [`step_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L269), [`output_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L391) | The new state and the output of a processed command, in one equation. |

**Which action is demanded.** Five if-and-only-if statements, one per action:

| Action | Demanded iff | Theorem |
| --- | --- | --- |
| `stopSource` | the source is invalid (`SourceInvalid`) | [`evaluate_eq_stopSource_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L80) |
| `stopZone k` | the source is valid and `k` is the first stop zone triggered by its points | [`evaluate_eq_stopZone_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L92) |
| `slowdown k r` | the source is valid, **no stop zone is triggered**, and `k` is a triggered slowdown zone and the first zone that demands the smallest ratio pattern, `r`, which is below the pattern of 1.0 | [`evaluate_eq_slowdown_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L107) |
| `approach k r` | the source is valid, no stop zone is triggered, and `k` is an approach zone and the first zone that demands the smallest ratio pattern, `r`, which is below the pattern of 1.0 | [`evaluate_eq_approach_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L123) |
| `pass` | the source is valid, no stop zone is triggered, and no zone demands a ratio below 1: no slowdown zone with ratio below 1 is triggered, and no enabled approach zone that has a shape is triggered or carries a claim other than 1.0 | [`evaluate_eq_pass_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L139) |

"The source is valid, with points `pts`" is
[`sourcePoints_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L120):
the source is disabled and there are no points; or the timeout is 0, no scan
is stored, and there are no points; or a scan is stored, its stamp is not
more than the timeout before `now`, and either the command carries
coordinates `c` that fit the scan and `pts` are the points of the scan's
valid readings under `c`, or it carries none that fit, the timeout is 0, and
there are no points.
[`sourcePoints_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L88): otherwise the source is invalid.

Combined, they say when each velocity occurs:
[`velocity_eq_pass_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L542), [`velocity_eq_slowdown_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L557),
[`velocity_eq_approach_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1476),
[`velocity_eq_stopZone_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L573), [`velocity_eq_stopSource_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L587).

Because these are equivalences, they also give the "only if" directions that
a list of safety properties alone does not: a monitor that is silent
whenever a stop is demanded, or that stops whenever a slowdown zone
triggers, or that always stops, satisfies "never publishes more than
allowed" but not these. Read off separately:
[`evaluate_stopZone_only_if`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L755)
(a stop named after zone `k` only if zone `k` is an enabled stop zone that
has a shape with at least `minPoints` points inside, or is a topic zone for
which the state holds the mark of an unusable message, ND6),
[`evaluate_slowdown_only_if`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L783),
[`evaluate_isStop_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L809)
(zero is demanded whatever the command iff the source is invalid or a stop
zone is triggered).

## The property table

One command, from an arbitrary state. "Published" and "withheld" are about
the velocity of the output; a withheld velocity is `answer none _`, not
`silent`.

| Property | Theorem | Statement |
| --- | --- | --- |
| Stop | [`stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L625) | Node active, command finite, source valid, some stop zone in force triggered: the action is `stopZone k` for the first such zone, and it is published, unless `prevZero` holds and the stop stamp is more than `stop_pub_timeout` old; then, and only then, the velocity is withheld. |
| A demanded stop is published | [`velocity_of_isStop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L607) | The same for any stop, by a zone or for an invalid source. |
| Stop wins over slowdown | [`stop_not_pass_or_slowdown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L644) | With a triggered stop zone neither `pass` nor a slowdown is published, wherever the stop zone stands in the configuration. |
| Stale data | [`stale`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L685) | Source enabled, timeout not 0, and no scan or a scan stamped more than the timeout ago: the action is `stopSource` **whatever coordinates the command carries**, published or withheld exactly as for Stop. |
| No transform | [`no_transform`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L708), [`no_transform_none`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L721) | Source enabled, timeout not 0, and the command carries no usable coordinates for the scan (none at all, which is what the shim hands over when the lookup failed): the action is `stopSource` whatever scan is stored, published or withheld exactly as for Stop. Both are readings of [`source_invalid`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L666). |
| Wrong number of points | [`wrong_count`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L735) | Coordinates that are not one pair per reading of the stored scan are not used: the answer is that of No transform. A shim that works as specified never hands such a list over; the model does not rely on it. |
| … needs its hypotheses | [`evaluate_ne_stopSource_of_off`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L850), [`sourcePoints_of_no_transform_timeout_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L863) | With the source disabled or timeout 0, `stopSource` is never demanded; with timeout 0 and no usable coordinates the zones are tested against no points at all. The counterexample is in `Examples.lean`: the scan that stops the robot when its points are known lets it pass when the transform is missing. Upstream's behaviour, kept; fail-open. |
| Bad data (a) | [`output_filter_validBeam`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L970), [`points_of_not_validBeam`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1000) | Readings that are not valid never change a decision: with them removed from the stored scan, and their pairs from the command's coordinates, the output of the command is the same; one such reading can be removed whatever coordinates the command carries for it. More generally two scans with the same stamp, the same number of readings and the same points under all coordinates are answered alike ([`output_congr_scan`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L954)). |
| … what "valid" is | [`validBeam_iff_value`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L176) | A reading is valid iff neither it nor a range limit is NaN and the number it denotes lies between the limits, inclusive. |
| Which points are tested | [`sourcePoints_eq_some_iff_readings`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L751) | `sourcePoints_eq_some_iff` with the scan's points written out: the valid readings, in order, at the positions handed over. Further spec `points_tested_are_the_scans_valid_readings`. |
| When a zone is triggered | [`triggered_iff_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L774) | Enabled, has a shape, and at least `minPoints` of the points are inside that shape. Primary spec `zone_is_triggered_exactly_when`. |
| Which zones are tested | [`liveConfig_zones_length`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1023), [`liveConfig_zone_of_fixed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1040), [`liveConfig_zone_of_topic_none`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1054), [`liveConfig_zone_of_topic_some`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1072) | The zones in force are the configured ones, in order; each written out for a configured shape, a topic zone with no stored shape, and a topic zone with a stored shape. Further spec `zones_tested_are_the_configured_zones`. |
| What a zone demands | [`demand_eq_none_of_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L281), [`demand_eq_of_slowdown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L286), [`demand_eq_of_approach_set`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L294), [`demand_eq_none_of_approach_off`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L301) | The demand of a zone written out for each kind of zone. Further spec `what_a_zone_demands`. |
| What the refresh gives | [`refresh_eq_of_foreign`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1104), [`refresh_eq_self`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1114) | A shape received in another frame takes exactly the vertices handed over (as many as it has, all within the limit); in every other case it stays as it was. Further spec `refreshed_shape_has_the_positions_handed_over`. |
| The coordinate limit written out | [`inRange_vertex_limit_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L264), [`acceptShape_unusable_iff_mm`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L1134), [`contains_of_shim_mm`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L441), [`vertexPointMm_finite_mm`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L278), [`vertexPointMm_sub_le_mm`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L271) | "Within the coordinate limit for vertices" is: both coordinates of the rounded point are at most 999,997 mm in size. The other four are the theorems of the same name without `_mm`, restated with that condition written out; these are the forms the further specs use. |
| A reading's point | [`scanPointMm_coords`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L285) | The point of a scan reading is its two coordinates, each converted by `coordMm`. Part of `rounding_errors_are_small_and_cautious`. |
| … what the points are | [`points_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L880), [`mem_points_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L887) | The points of a scan under the coordinates a command carries are the converted pairs of its valid readings, in order. |
| … how many there are | [`points_length`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L906), [`points_length_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L913), [`points_eq_nil_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1012) | **The number of points is decided by the stored scan**: if the coordinates fit, there are exactly as many points as valid readings, whatever the coordinates are; never more, also if they do not fit; none iff no reading is valid. The shim cannot add a point or drop one. Which readings count stays a function of the stored ranges. |
| Bad data (b) | [`step_cmd_of_not_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L261) | A command with an infinite or NaN component: output `silent`, state unchanged. |
| Bad data (c), Totality | by definition | `step`, `run`, `scanPointMm` and `vertexPointMm` are total functions; Lean accepts them without `partial` or `unsafe`. |
| No amplification | [`no_amplification`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1075) | Whatever velocity is published, for whatever event, is `pass`, a stop, `slowdown k r` where `r` is below the pattern of 1.0 and is the configured ratio of zone `k`, or `approach k r` where `r` is below the pattern of 1.0 and zone `k` is an approach zone. Holds for every configuration, every state, and **every claim the command carries**. |
| … as a number | [`published_ratio_in_unit_interval`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1096), [`published_approach_ratio_in_unit_interval`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1104), [`lt_one_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L228) | Such an `r` has its sign bit clear and denotes a number in `[0, 1)`. |
| Slowdown bound | [`slowdown_bound`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1148), [`evaluate_slowdown_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1165) | If a slowdown zone in force with ratio pattern `rz` below 1.0 is triggered, the action is a stop by a zone, or a slowdown or an approach with ratio pattern at most `rz`; a demanded ratio is at most the ratio *every* zone demands ([`demand_bound`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1115)). |
| Pass-through | [`pass_through`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1279), [`pass_through_of_nonzero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1314) | Node active, command finite, source valid, no zone triggered, **and every approach zone in force carries the claim 1.0 ("no collision")**: the action is `pass`; it is published, except that a zero command is withheld once zero has been published for `stop_pub_timeout`. A non-zero command is always published unchanged. ("Source valid" includes, when a scan is stored and the timeout is not 0, coordinates that fit it.) The hypothesis on the claims was added with approach zones: an approach zone that is not triggered still slows the command if the shim claims a collision. |
| Monotonicity | [`zonesAction_stop_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1338), [`zonesAction_slowdown_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1403), [`evaluate_isStop_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1435) | Adding points never lifts a stop (the zone named stays or moves earlier), and never turns a slowdown or an approach into `pass` or into a larger ratio ([`zonesAction_ratio_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1379): for the same claims). Adding readings to the stored scan, each with its coordinates, never lifts a stop, for the same clock and the same zone vertices (both coordinate lists must fit their scan). |
| State | [`step_cmd_scan`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L291), [`step_cmd_prevZero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L304), [`step_cmd_stopStamp`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L314), [`step_cmd_shapes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L338) | A command never changes the scan or the phase. After a processed command `prevZero` is "the demanded velocity was zero" (published or not), `stopStamp` is `now` if it was zero and the previous one was not, else unchanged, and the shapes are the refreshed ones, or unchanged if the source was invalid. |
| `stop_pub_timeout`, simple cases | [`velocity_of_not_yieldsZero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L505), [`velocity_of_not_prevZero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L516), [`velocity_of_within_stopPubTimeout`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L527) | A processed command gets a velocity if the demanded velocity is not zero, or the previous one was not zero, or `now` is at most `stopStamp + stop_pub_timeout`. |

### What the two velocity properties do and do not say

The core never multiplies. For a slowdown and for an approach it hands the
shim the ratio's bit pattern, and the shim computes `command × ratio` in
floating point. For an approach the ratio is not a configured one: see
"Approach zones".

- **Proved in Lean:** a published slowdown carries a pattern `r` with
  `r < F64.one`; this is equivalent to "sign bit clear, and the number
  denoted is in `[0, 1)`" (`lt_one_iff`); `r` is the configured ratio of the
  zone named; `r` is at most the ratio pattern of every triggered slowdown
  zone, and for patterns with the sign bit clear the order of patterns is the
  order of the numbers
  ([`magVal_strictMono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L33)).
- **Not proved, trusted:** that the IEEE-754 product of a finite double
  with a double in `[0, 1)` has magnitude at most the original and the same
  sign or is zero, and that it does not grow when the ratio shrinks. "The
  published magnitude is at most the commanded one" and "at most that of
  `command × rz`" are therefore the Lean theorems *plus*
  this trusted fact, not Lean theorems.

## Approach zones

Added on 2026-12-01. An approach zone scales the
command by the time before a predicted collision of its shape with the
points, over the zone's horizon. The prediction is a simulation with `cos`
and `sin` that the C++ shim runs and that is trusted
([differences.md](differences.md#what-is-trusted)); the core is handed its result
for each zone, the *claim*, as part of the command, and no theorem says that
a claim is that time. What is proved is what the core does with a claim,
whatever it is:

| Property | Theorem | Statement |
| --- | --- | --- |
| Points inside: zero | [`approach_static_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1199) | Source valid, an approach zone in force triggered by the points (enabled, with a shape, at least `min_points` inside): the velocity demanded is zero, **whatever the claims**. The test of the points against the shape is the core's own, in integer millimetres on the grown zone (D3, D4; ND14). An approach zone is never less protective than a stop zone of the same shape. |
| No amplification | [`no_amplification`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1075), [`run_no_amplification`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L455), [`published_approach_ratio_in_unit_interval`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1104) | A published `approach k r` has `r` below the pattern of 1.0, sign bit clear, and names an approach zone, for every claim, in every run. |
| A bad claim: zero | [`approach_bad_claim_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1224) | Source valid, an enabled approach zone that has a shape, and a claim whose pattern is above that of 1.0 (a number above 1, a negative number, `-0.0`, infinity, NaN) or is the pattern 0, which is also what a missing claim counts as: the velocity demanded is zero. |
| A bad claim, as a number: zero | [`approach_nonsense_claim_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean#L209), [`one_lt_or_zero_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L489) | `approach_bad_claim_stop` with the condition on the number the claim denotes: above 1, below 0, not finite, or zero. `one_lt_or_zero_iff` says that every such pattern is above that of 1.0 or is the pattern 0, and that for a 64-bit pattern these are all of them. The number is read with `sval64` and "finite" with `F64.isFinite`, the program's own functions. Primary spec `nonsense_estimate_means_stop`. |
| A claim bounds the ratio | [`approach_claim_bound`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1251), [`demand_bound`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1115) | With a claim `c` below the pattern of 1.0 on such a zone, the action is a stop by a zone, or a slowdown or an approach with ratio pattern at most `c`. More generally the ratio applied is at most what every zone demands. |
| Monotone in the claims | [`zonesAction_ratio_claims_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean#L170) | For the same zones, shapes and points: if every claim of a second list counts for no more than the first list's claim for the same zone (`claimRatio`), the ratio of the action under the second list is at most that under the first. A shim that claims an earlier collision never makes the robot faster. |
| Monotone in the points | [`zonesAction_ratio_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L1379) | For the same claims, more points never raise the ratio: a slowdown zone stays triggered, an approach zone that becomes triggered demands zero. |
| When (iff) | [`evaluate_eq_approach_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L123) | The row of "Which action is demanded" above. |
| No shape: no approach | [`evaluate_approach_of_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L451) | If the zone is fed by a topic (for an approach zone: `footprint_topic`) and the state holds no shape for it, no command is answered with an approach by that zone, whatever its claim. Before the first footprint the zone takes no action: upstream's behaviour, and fail-open like "No shape" below. |
| Stop wins | [`evaluate_eq_stopZone_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L92) | Unchanged: the first triggered stop zone is named, wherever approach zones stand in the list and whatever they demand (an approach by 0 does not end upstream's zone loop). |
| Without approach zones, nothing changes | [`step_claims_irrelevant`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean#L65), [`evaluate_of_no_approach`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean#L53), [`liveConfig_of_no_approach`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Approach.lean#L36) | For a configuration without approach zones, `step cfg st (.cmd now v scanPts zoneVerts claims) = step cfg st (.cmd now v scanPts zoneVerts claims')` for any two lists of claims: the state and the output of a command do not depend on its claims, and the zones in force are the configured zones with their shapes. Every statement about stop and slowdown zones means what it meant before approach zones existed. |
| The fast path | [`crossings_even_of_not_has`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L329), `containsEdges_eq`, `stepCmdFast_eq` | The command path that C calls counts crossings only for a point in the polygon's bounding box; a point outside it has an even number of them, so the path still computes `step`. |

What this does **not** say: that a claim is the collision time upstream
would compute; that the robot is slowed early enough, or at all, before the
points are inside the shape; anything about `cos` and `sin`. That part is
`approach.hpp`, trusted and tested beside upstream's binary.

Statements that changed because approach zones exist: Pass-through has one
more hypothesis (above); Slowdown bound and the monotonicity of a slowdown
conclude "a stop, or a slowdown or an approach with a ratio at most …";
`IsBestSlowdown` and `NoSlowdown` range over every zone that demands a
ratio; `liveConfig_of_fixed` (a zone with a fixed shape stands in the zones
in force as configured) holds for stop and slowdown zones, since an
approach zone stands there with its claim.

## The Nav2 extension

The properties of the lifecycle, the topic zones and the state topic that
are not in the tables above.
One step from an arbitrary state, in
[`Lifecycle.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean); the
versions over runs are in the next section.

| Property | Theorem | Statement |
| --- | --- | --- |
| Inactive | [`output_of_not_active`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L76), [`step_cmd_of_not_active`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L253) | While the node is not active the output of every event is `silent`, and a command leaves the state unchanged. |
| After shutdown | [`step_of_finalized`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L143) | In the finalized phase no event changes the state and every output is `silent` (ND4). |
| The lifecycle | [`step_phase`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L86), [`nextPhase`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Lifecycle.lean#L19), [`step_configure`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L104), [`step_activate`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L110), [`step_deactivate`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L116), [`step_cleanup`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L123), [`step_shutdown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L131), [`step_scan`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L136) | The phase after an event is a function of the phase before it and the event: a transition the phase does not allow changes nothing; `shutdown` leads to `finalized` from everywhere; scans, shapes and commands never change the phase. Activation changes nothing else. Deactivation clears `prevZero` and sets the previous report to `normal`; the scan, the shapes and the stop stamp stay. Cleanup discards the scan and every shape. A scan is stored while the node is inactive or active and not otherwise. No transition publishes anything ([`output_of_not_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L40)). |
| Shape accepted (iff) | [`acceptShape_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L201), [`placeVerts_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L167) | A polygon message for zone `k` installs a shape **iff** the node is inactive or active, zone `k` exists and is a topic zone, the shim handed over its vertices in the base frame (for a message in another frame: the transform was found), and there are at least three. What it installs: if every vertex, rounded to the millimetre, is within the coordinate limit of `Shape.ok`, which a coordinate that is not finite never is ([`vertexCoordMm_finite_of_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L214)), the shape (whether the frame is foreign, the rounded vertices); otherwise the mark of an unusable message (ND6, next row). |
| Unusable message (ND6) | [`acceptShape_unusable_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L529), [`step_shape_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L557), [`triggered_withShape_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L569), [`triggered_of_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L581), [`triggered_unusable_of_triggered`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L593), [`liveZone_triggered_of_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L603), [`evaluate_isStop_of_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L631), [`output_of_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L657), [`step_keeps_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L671), [`shapeUnusable_refreshShapes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L169), [`refresh_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L161), [`shapeUnusable`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L410), [`TopicShape.unusableMark`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L432) | **When (iff):** a polygon message installs the mark iff the node is inactive or active, zone `k` is a topic zone, the vertices were handed over, there are at least three, and one of them, rounded to the millimetre, is not within the coordinate limit. **What the zone then does (iff):** a topic zone with an entry is triggered iff it is enabled and either the entry is the mark or at least `minPoints` points are inside its polygon; with the mark: exactly when it is enabled, whatever the points and `minPoints`. **Never less restrictive for that zone:** if the zone is triggered by some points with whatever else the state could hold for it (no shape, or any shape, in particular the one it had before), it is triggered by them with the mark. **An enabled stop zone with the mark stops every command:** the action is a stop, by that zone or an earlier triggered one or for an invalid source, with no hypothesis on the scan, the coordinates, the clock or `source_timeout`; so every velocity published is zero (it may be withheld after `stop_pub_timeout`, like any stop). **The mark stays** over every event but a polygon message for that zone and a cleanup; the refresh at a command neither sets nor removes it. Not proved, because it is false: that the node is never more restrictive than upstream here. It is, on purpose. |
| … the state | [`step_shape_of_accepted`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L260), [`step_shape_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L267), [`shapes_after_accepted`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L302), [`step_shape_changes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L276), [`step_shape_same`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L285) | An accepted message replaces entry `k` of the shapes and changes nothing else: not the other entries, the scan, `prevZero`, the stop stamp, the previous report, the phase. A refused message changes nothing. The state changes **only if** the message is accepted; the converse is false (see below). |
| No shape | [`not_triggered_of_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L410), [`evaluate_of_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L424), [`output_of_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L490) | If zone `k` is a topic zone and the state holds no shape for it, zone `k` is not triggered by any points, whatever its `min_points`, and no output names it, neither as a velocity action nor in a report. This is upstream's behaviour and it is **not** fail-safe: a stop zone without shape does not stop. |
| Replacing a shape affects that zone only | [`withShapes_getElem?_congr`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L703), [`zonesAction_withShapes_congr`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L713) | A zone as it stands depends on the shapes only through its own entry; for two lists of shapes that agree on every zone but `k`, the actions for any points are the same unless zone `k` is triggered under the one and not under the other. |
| The shapes at a command | [`refreshShapes_getElem?`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L320), [`refresh_of_base`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L347), [`refresh_of_foreign`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L360), [`refresh_of_no_transform`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L353), [`refresh_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L370), [`refresh_foreign`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L387), [`refreshShapes_getD_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L329) | For a command the shape of every enabled topic zone is refreshed with that zone's vertices: a shape received in the base frame never moves; one received in another frame takes the vertices the command carries, rounded, if they are as many as it has and all within the coordinate limit, and keeps its vertices otherwise, in particular when the command carries none. The refresh changes neither the frame flag nor the number of vertices, and neither gives a zone a shape nor takes one away. |
| Lifecycle invariants | [`Inv`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Lifecycle.lean#L46), [`inv_init`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L748), [`inv_step`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L792), [`reachable_inv`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L147) | In every state reachable from `State.init cfg`: while the node is unconfigured or inactive, `prevZero` is false and the previous report is `normal`; while it is unconfigured, no scan and no shape is stored; the shapes have one entry per zone, and a shape only at a topic zone; every stored shape has at least three vertices, all within the coordinate limit ([`ShapeOk`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Lifecycle.lean#L30)). |
| After activation | [`after_activation`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L923), [`after_activation_of_inv`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L945), [`run_after_activation`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L666) | From an inactive state with no zero on record and previous report `normal` (every reachable inactive state), `activate` makes the node active, and a finite command that comes next gets a velocity, also when that velocity is zero: a stop is never withheld right after an activation. Its report is published unless it is `normal`. |
| Saturated points and topic zones | [`liveConfig_bounded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L966), [`zonesAction_filter_inRange'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L696), [`contains_eq_false_of_far'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L631) | In a reachable state with an accepted configuration every zone in force, topic zones with their shapes included, lies within the coordinate limit ([`ShapeBounded`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Geometry.lean#L27)); so a saturated point, which is what a coordinate that is not finite becomes, is in none of them and does not change the action. |

### Two statements that were false as first written

Two statements of the design did not hold of the model it specifies. The
model was not changed; the theorems state what is true.

1. **"A `shape` event changes the state iff it is accepted."** Only "only
   if" holds. Counterexample: the same accepted message delivered twice. The
   second is accepted and leaves the state exactly as it was
   ([`step_shape_same`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L285)). True: a refused message changes nothing
   ([`step_shape_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L267)); an accepted one sets entry `k` to the new
   shape and changes nothing else ([`step_shape_of_accepted`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L260)).
2. **"If `phase ≠ active` then `prevZero = false` and `prevReport =
   normal`."** False in the finalized phase. Counterexample: `configure`,
   `activate`, a finite command with no scan stored and a non-zero source
   timeout (a stop: `prevZero` becomes true, the previous report `source`),
   `shutdown`. A shutdown changes the phase and nothing else, so the finalized state
   has `prevZero = true`. True, and proved ([`Inv`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Lifecycle.lean#L46), field `quiet`): the
   statement for the phases unconfigured and inactive. In the finalized
   phase the two fields are never read again ([`step_of_finalized`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Lifecycle.lean#L143)).

One statement of the design no longer exists and one was made precise:

3. **"`Xform.identity.pointMm x y = (coordMm x, coordMm y)`"** was about
   the transform in the model. With option A there is no transform in the
   model: a scan point **is** `(coordMm x, coordMm y)` of the coordinates
   the command carries, by definition ([`scanPointMm`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean#L147)).
4. **"On runs: no output names a topic zone `k` before an accepted `shape k`
   event that follows the last cleanup."** "The last cleanup" has to be one
   that took effect (a `cleanup` outside the inactive phase is a no-op and
   discards nothing). Proved in the form: after any history that leaves the
   node unconfigured, and any events that follow among which no shape
   message for zone `k` is accepted, no output names zone `k`
   ([`run_shapeless_zone`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L183)).

## Over sequences of events

In [`Trace.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean). "From
start-up" is from `State.init cfg`, where the node is unconfigured; the
events are arbitrary, lifecycle transitions in any order included. The phase
reached is [`phaseAfter`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Trace.lean#L18) `.unconfigured es`, the scan in force [`lastScan`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Trace.lean#L32)
`es .unconfigured none`.

| Theorem | Statement |
| --- | --- |
| [`run_getElem?`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L85), [`run_output`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L96) | **Trace invariant.** The `n`-th output of any run from any state is the single-step output for the `n`-th event in the state reached after the first `n` events. Every theorem above therefore holds at every point of every run. [`run_append`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L60), [`run_concat`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L70): running two sequences one after the other; one more event. |
| [`run_phase`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L132), [`reachable_inv`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L147), [`run_inv`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L139) | The phase after a run is the fold of `nextPhase` over its events. Every state reachable from start-up satisfies the lifecycle invariants. |
| [`run_scan`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L193) | After any run the stored scan is the scan in force: that of the scan event received last while the node was inactive or active, unless a cleanup that took effect followed it; whatever the stamps say. [`lastScan_append_scan`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L207), [`lastScan_append_cmd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L214), [`lastScan_append`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L199). |
| [`run_sourcePoints_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L223) | The points tested after any events since start-up, stated on the events and the command's coordinates alone. |
| [`run_processed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L111) | **Only processed commands are answered.** If a position of a run has an output other than `silent`, the event there is a finite command and the node was active. |
| [`run_silent_before_activate`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L257) | **Inactive.** In any run from start-up, if no event before position `n` is an `activate`, the output at position `n` is `silent`. |
| [`run_silent_after_shutdown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L293) | In any run from any state, every output after a `shutdown` event is `silent`, whatever follows it (ND4). |
| [`run_silent_after_deactivate`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L334), [`run_silent_of_no_activate`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L242) | If position `m` is a `deactivate` and no `activate` lies strictly between `m` and `n`, the output at position `n` is `silent`. |
| [`run_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L377) | **Stop.** After any events since start-up that leave the node active: if the scan in force is not too old, the command carries coordinates that fit it, and the scan's points under them trigger a stop zone with a fixed shape, a finite command gets the velocity `stopZone k` for the first triggered stop zone, or none in the one case in which a repeated zero is withheld. |
| [`run_stale`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L407) | **Stale data.** Likewise with `stopSource` when no scan is in force or the one in force is too old, whatever the command carries. |
| [`run_no_transform`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L428) | **No transform.** Likewise with `stopSource` when the command carries no coordinates that fit the scan in force, whatever that scan is. |
| [`run_cmd_of_not_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L442) | **Bad data.** A non-finite command leaves no trace: the run with it is the run without it, plus one `silent`. |
| [`run_no_amplification`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L455) | **No amplification.** Every velocity action published anywhere in any run is `pass`, a stop, or a slowdown with a ratio pattern below that of 1.0, configured for the zone named. |
| [`run_slowdown_bound`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L478) | **Slowdown bound**, with hypotheses on the scan in force and a slowdown zone with a fixed shape. |
| [`run_pass_through`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L510) | **Pass-through.** Node active, the scan in force not too old, coordinates that fit it, no zone in force triggered: a finite non-zero command is published unchanged. |
| [`run_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L573), [`run_output_of_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L605), [`no_shape_of_unconfigured`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L586), [`step_no_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L533) | **No shape.** From a state without a shape for zone `k`, over events none of which is a shape message for zone `k`, the state still has none: an accepted shape message is the only way to give a zone a shape. After any history that leaves the node unconfigured (start-up, or a cleanup that took effect) and any such events, no output names the topic zone `k`. |
| [`run_stop_after_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L641), [`run_keeps_unusable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L623) | **After an unusable message, over a run (ND6).** Zone `k` an enabled stop zone fed by a topic; any events since start-up; a polygon message for zone `k` that installs the mark; then any events among which there is no polygon message for zone `k` and no cleanup (deactivations and activations included): whatever velocity is published for the next event is a stop. |
| [`shape_message_step`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L24), [`shape_message_accepted_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L37) | **A shape message, in full.** The step for a shape message written out; a message is accepted iff the node is inactive or active, the zone is a topic zone, vertices were handed over and there are at least three, and what is stored is the rounded vertices with the `foreign` flag, or the mark of an unusable message if a rounded coordinate exceeds 999,997 mm in size. |
| [`shapeless_zone_output`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L75), [`run_shapeless_zone`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L183), [`step_no_shape'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L150), [`run_no_shape'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L162) | **No shape, with ignored messages allowed.** As `run_output_of_no_shape`, but shape messages for zone `k` may occur as long as none is accepted, and the conclusion also covers the approach action and the three reports. |
| [`run_stop_after_unusable'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L255), [`run_keeps_unusable'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L232), [`step_keeps_unusable'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L218) | **After an unusable message, with ignored messages and ineffective cleanups allowed.** As `run_stop_after_unusable`, but among the events that follow there may be shape messages for zone `k` that are not accepted and cleanup requests that do not take effect. |
| [`approach_decision_without_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L121), [`named_nowhere_without_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L131) | A zone without a shape is not named as an approach zone by `evaluate`, and is named in no velocity and no report of a step (restating `shapeless_zone_output`). |
| [`run_shapes_length`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L144), [`run_shapeless_state`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L204) | In every run from start-up there is one shape slot per zone (`Inv.len`); under the hypotheses of `run_shapeless_zone` no shape is stored for the zone. |
| [`shape_queries_read`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L342), [`monitor_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L356) | What the two shape queries read; for accepted settings, after any requests, the monitor's settings are the builder's, its state is `describedState`, and the shapes list has one entry per zone. |
| [`shape_request_accepted_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L298), [`cmOnShape_of_accepted`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L307), [`cmOnShape_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Shapes.lean#L321) | **The shape request as one equation on the whole monitor**: accepted iff ok and `acceptShape` gives a shape; then only that zone's entry, the pending output and the accepted flag change; otherwise only the pending output and the flag. |
| [`run_after_activation`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L666) | **After activation**, for a history that leaves the node inactive. |
| [`run_first_command`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L159) | **The first command after switching on**, with any number of scans and shape messages between the activation and the command: it is answered (a stop included), and its report is published unless it is `normal`. The state the command is evaluated in is the one after those messages. |
| [`handled_command_state`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L26), [`moved_shapes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L60) | **What a processed command leaves in the state**, as one equation: the shapes (refreshed iff the source is valid), `prevZero`, `stopStamp`, `prevReport`; and entry `k` of the refreshed shapes, written out without `Config.refreshes`. |
| [`zero_speed_called_for`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L83), [`status_of_decision`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L90) | `Action.yieldsZero` and `Action.report` written out for the specs (`yieldsZero_iff` without `Action.isStop`; `report_eq`). |
| [`lifecycle_steps`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L104), [`first_zero_is_sent`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L123) | The five lifecycle transitions in one statement; with no zero on record a processed command is answered (restates `velocity_of_not_prevZero`). |
| [`no_points_when_limit_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L194) | Source enabled, timeout 0, no usable coordinates (no stored scan included): `sourcePoints` is `some []` and the action is `zonesAction` of the live zones on no points. |
| [`state_filter_validBeam`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L214) | Deleting the invalid readings and their coordinates gives the same state after a command, apart from the stored scan (the companion of `output_filter_validBeam`). |
| [`decision_called_for`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L256), [`command_acknowledged`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L266), [`sent_only_when_switched_on`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L284) | `evaluate` written out (`sourcePoints`, then `zonesAction` of the live zones); the output of a command is other than `silent` iff the node is active and the command finite; an output other than `silent` in a run belongs to such a command (restates `run_processed`). |
| [`stage_after_run`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/StopRepeat.lean#L292) | The phase after a run is `phaseAfter` of the phase before and the events (`run_phase`), and `phaseAfter` unfolds along `step`: the definition used in spec hypotheses is tied to the program. |
| [`zones_decide_stop_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L23), [`zones_decide_slowdown_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L29), [`zones_decide_approach_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L36), [`zones_decide_pass_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L43), [`zones_never_decide_stopSource`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L48) | `zonesAction` case by case (restating `zonesAction_eq_stopZone_iff`, `zonesAction_eq_slowdown_iff`, `zonesAction_eq_approach_iff`, `zonesAction_eq_pass_iff`, `zonesAction_ne_stopSource`). |
| [`zonesAction_perm`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L53), [`more_points_keep_a_stop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L63), [`more_points_keep_a_factor`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L71) | **More points, in any order.** `zonesAction` does not depend on the order of the points; `zonesAction_stop_mono`, `zonesAction_slowdown_mono` and `zonesAction_approach_mono` for `List.Subperm` instead of `List.Sublist`. |
| [`more_readings_more_points`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L89) | **More readings, more points.** `points_sublist` with `List.Subperm` as conclusion: readings added to a scan, each with its position and with the same range limits, only add obstacle points. The two lists of points are written out as in `points_tested_are_the_scans_valid_readings` (they are `Scan.points` by definition). |
| [`lower_estimates_lower_factor`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L173), [`lower_estimates_lower_factor_aux`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L99), [`liveConfig_claims_congr`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L144) | **Lower estimates never raise the factor**, on `evaluate` for two commands that differ only in their claims, with the comparison of claims written out and asked only of the approach zones (the `_aux` version asks it of every index; the live zones depend only on the approach zones' claims). |
| [`has_shape_and_is_approach`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Monotone.lean#L133) | `ZoneShape.isSet` and `Zone.isApproach` written out. |

In the hypotheses of `run_stop` and `run_slowdown_bound` the zone has a
fixed shape, because such a zone is in force in every state
([`liveConfig_of_fixed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L360)) and the statement then speaks about events only.
For a topic zone the single-step theorems apply at every point of a run,
with the shape the state holds; there is no closed description of that shape
in terms of the history (it depends on every refresh).

### `stop_pub_timeout`: when the node withholds although a stop is demanded

This is upstream's rule and the model reproduces it: zero is published for
`stop_pub_timeout` after it first appears, then no velocity, until a
non-zero velocity is demanded. Three theorems say exactly what that means.

| Theorem | Statement |
| --- | --- |
| [`run_withheld_last_published_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L899) | **A withheld velocity follows a published zero.** In any run from start-up, if a command is processed and gets no velocity, then the velocity published last before it was a zero: an earlier command was answered with an action that yields zero for it, and no velocity was published in between ([`ZeroPublishedLast`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Trace.lean#L39)). |
| [`zero_period`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L777) | **A period of zero.** If a processed command at time `t` is the first for which zero is demanded, no `deactivate` follows, and every velocity published afterwards is zero, then a later finite command at `now'`, with the node still active, gets the demanded action unless that is again zero and `t + stop_pub_timeout < now'`. So zeros are published from `t` up to and including `t + stop_pub_timeout`, whatever their cause, and a non-zero demand is always published. |
| [`step_zero_start`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L689), [`run_zero_streak`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L728), [`step_zero_record`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L708) | What the state records: the first zero is published and sets the stop stamp to its time; during the period `prevZero` stays set and the stop stamp does not move. Only a command and a `deactivate` touch the record. |
| [`run_withheld_after_published`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Trace.lean#L915) | No velocity is withheld before one has been published: the first processed command after start-up always gets a velocity. |

**What the robot receives.** The statement "a demanded stop is always
published" is false, for upstream and for the model, and the theorems do not
claim it. The following scenario is real (it is an example in
[`Examples.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Examples.lean), checked by
`decide`): the planner sends zero commands for longer than
`stop_pub_timeout`, so the node has published zero for one second and then
stopped publishing velocities; now an obstacle enters a stop zone and the
planner starts to command 0.5 m/s. A stop is demanded, and **no velocity is
published, not once**, because the idle zeros and the stop are one period of
zero. What `run_withheld_last_published_zero` guarantees is that the last
velocity the base received is a zero (here: one of the idle zeros). A base
that holds its last command stays stopped. A base that needs fresh zero
messages to stay stopped, or that takes commands from elsewhere in the
meantime, is not protected by this node during that time; that is an
assumption ([differences.md](differences.md#assumptions)): stopping the
robot when the node publishes nothing is the base driver's job. Publishing
zero for as long as a stop is demanded would remove it. With the extension the state topic does say
"stop" in that scenario (the report does not depend on the velocity), and a
`deactivate` followed by `activate` starts a new period
(`run_after_activation`).

Upstream's behaviour is kept here on purpose. Why the theorem is therefore weaker than "a demanded stop is
published", with the sequence, how much it matters and what would
strengthen it, is written up in
[`.dev/findings/stop_pub_timeout_theorem.md`](../../.dev/findings/stop_pub_timeout_theorem.md).

The invariant needs the run to start at `State.init cfg`. From an arbitrary
state with `prevZero` set, a velocity can be withheld with nothing published
before.

## The coordinates a command carries, and the margin (option A)

In [`Margin.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean), about
`scanPointMm` and `vertexPointMm` of
[`CollisionMonitorPoint.lean`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorPoint.lean)
(option A: the transform is applied by the shim). [`sval64`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Margin.lean#L24) is the number a finite
binary64 pattern denotes, with its sign. "The value the shim handed over"
is `sval64` of a pattern, in metres.

| Theorem | Statement |
| --- | --- |
| [`coordMm_eq_truncReal`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L124), [`coordMm_sub_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L167), [`scanPointMm_sub_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L175) | **A scan point is the shim's point, truncated.** For a finite coordinate, `coordMm` is the value the shim handed over, in millimetres, truncated toward zero and saturated at ±1,000,000 ([`truncReal`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Margin.lean#L37)); unless it saturates it is less than 1 mm from that value, on each axis. With `coordMm_abs_le` and `coordMm_sign` of `Convert.lean`: never further from an axis, same sign. |
| [`scanPointMm_inRange`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L182) | A scan point is within ±1,000,000 whatever the patterns (NaN and the infinities included). |
| [`vertexCoordMm_sub_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L230), [`vertexPointMm_sub_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L246), [`vertexMagMm_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L189) | **A vertex of a topic zone is within half a millimetre of the shim's vertex** on each axis, if it is within the coordinate limit (as every accepted vertex is). |
| [`vertexCoordMm_finite_of_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L214), [`vertexPointMm_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L258) | **A vertex that is not finite is never accepted** (ND6): a vertex coordinate below the coordinate limit denotes a finite number below 1024 m. A NaN, an infinity or a value of 1024 m or more becomes ±1,000,000 mm, which no shape may reach. |
| [`contains_of_close`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L301), [`contains_of_rounded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L319) | **The margin covers any displacement within its budget.** If every vertex of the model's polygon is within `dv` per axis of a real polygon's vertex, a point `q` of that polygon's boundary is within `dp` per axis of the model's point, and `2·(dv + dp)² ≤ 5` (that is, `dv + dp ≤ 1.5811` mm), the model counts the point. `contains_of_rounded` is the case `dv = 1/2`, `dp = 1`. |
| [`contains_of_shim`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L348) | **Option A, a topic zone.** Let the shim hand over the vertices of an accepted shape and the finite, unsaturated coordinates of a reading. If upstream's vertices and upstream's point are each within `δ` per axis of the shim's, upstream's point lies on the boundary of upstream's polygon, and **`δ ≤ 1/25` mm**, the model counts the reading. (`2·(3/2 + 2δ)² ≤ 5`.) |
| [`contains_of_shim_fixed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L379) | **Option A, a fixed polygon.** The same when the vertices are the parameters, rounded by the model, and only the point differs: **`δ ≤ 2/25` mm** suffices. |
| [`circle_safe_shim`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Margin.lean#L406) | **Option A, a circle.** If upstream's point is within `δ ≤ 1/2` mm per axis of the shim's and lies strictly inside the configured circle, the model counts the reading: the 1 mm added to every radius covers it. |
| [`vertexMm_sub_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L118), [`vertexOfRaw_sub_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L125) | **A configured corner, sign included**: an accepted corner is within half a millimetre of `sval32` of its pattern times 1000, along each axis ([`sval32`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Margin.lean#L32) is `val32` with the sign `F32.neg` reads). |
| [`contains_of_shim_settings`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L77) | **Option A, a polygon from the settings.** As `contains_of_shim_fixed`, but stated on the request data: the corners are `sval32` of the patterns given, and the polygon is the one `vertexOfRaw` makes of them. |
| [`coordMm_toward_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L137), [`radiusMm_at_least_one_more`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L142), [`circle_test_exact`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L148), [`margin_is_sqrt5`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L154), [`edges_are_cyclic_pairs`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L132) | Restatements for the specs of `coordMm_abs_le`, `radiusMm_ge`, the circle test, `nearSegment_iff` and `edges_eq_cyclicPairs`. |
| [`far_point_in_no_bounded_shape`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L163), [`bounded_zones_ignore_far_points`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L169) | A point at 1,000,000 mm or more along either axis is in no shape within the limit (`ShapeBounded`); every zone of a configuration within the limit (`ZonesBounded`) is triggered, and demands, the same without the points beyond 999,999 mm. |
| [`vertexCoordMm_small`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L197), [`vertexPointMm_small`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L233) | **A small enough corner is accepted**: if the number handed over is at most 999,997 mm in size, so is its rounded value (so the bound on the rounded value in the other theorems is not an empty condition). |
| [`inRange_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L188), [`coordLimit_value`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L193), [`box_crossings_odd`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L240) | `Point.inRange` and `coordLimit` written out; `insidePolygon_box` stated on the crossing count. |
| [`inv_foldl_mixedStep`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L249), [`described_live_zones_bounded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Rounding.lean#L263) | **The zones a command is tested against lie within the limit**: if the monitor is ok, then after any requests `liveConfig` on the described state is `ZonesBounded`, whatever corners and estimates the command hands over. |

**What is proved, what is prose and what is trusted in "a point upstream
counts is always counted"**, with the transform in the shim. Write `u` for
the point upstream computes for a reading, `s` for the point the shim
computes, `m` for the model's point; likewise for the vertices of a topic
zone.

- **Proved.** `m` is `s` truncated: less than 1 mm from it per axis, toward
  the origin (`scanPointMm_sub_lt`). A topic-zone vertex of the model is
  within 1/2 mm of the shim's (`vertexPointMm_sub_le`); a fixed vertex within
  1/2 mm of the parameter (`vertexMm_abs_sub_le`). **If** `u` and `s`, and
  the vertices, differ by at most `δ` per axis with `δ ≤ 0.04` mm, a point
  `u` on the boundary of upstream's polygon is counted (`contains_of_shim`);
  for circles with `δ ≤ 0.5` mm (`circle_safe_shim`).
- **Trusted, not proved.** That `|u − s| ≤ δ` for such a `δ`. The
  shim evaluates upstream's formula for applying a transform in `double` **without** fused
  multiply-add (the node is built with `-ffp-contract=off` on every
  platform, on purpose); upstream's arm64 binary
  fuses the two sums, baseline x86-64 builds cannot. So `s` and `u` are two
  roundings of the same exact expression and can differ in the last bits of
  a coordinate. The estimate, from the IEEE-754 bound of half a unit in the
  last place per operation, about fourteen operations, and coordinates below
  1000 m, is 10⁻⁸ mm for each of them against the exact image; the
  design allows 10⁻⁶ mm. The budget the theorems leave is 0.04 mm,
  40,000 times that allowance. It is an estimate: Lean has no model of
  binary64 arithmetic or of the two compilers in this repository. What is
  tested of the shim's code (`transforms.hpp`, test `smoke_transforms`): on
  200,000 transforms its points are, bit for bit, a reference written out
  operation by operation, never fused.
- **Prose, not proved, as for fixed zones.** That the boundary passes over
  the point when a point inside upstream's polygon ends up outside the
  rounded one (the topological half, see "Geometry").

Not proved either: that the coordinates handed over are those of the stored
scan's readings, in order, under the right transform; and that
`sval64` is IEEE-754's reading of a pattern (it is `val64` of `Convert.lean`
with the sign, see "The bit-pattern helpers").

### What option B proved and option A does not have

| Option B (the transform in the model) | Now |
| --- | --- |
| `pointMm_x_eq`, `pointMm_y_eq`: a scan point is the **exact image** of the scan-frame point under the transform, truncated | Cannot be stated: the model has neither the scan-frame point nor the transform. Replaced by `coordMm_eq_truncReal`: a scan point is **the shim's point**, truncated. That the shim's point is the image, to within rounding, is trusted. |
| `pointMm_x_abs_le`, `pointMm_x_abs_gt`, `pointMm_x_sub_lt` (and `y`): bounds against the exact image | `coordMm_abs_le`, `coordMm_abs_gt`, `coordMm_sub_lt`: the same bounds against the shim's point. |
| `vertexMm_x_sub_le`, `vertexMm_y_sub_le`: a topic-zone vertex is within 1/2 mm of its exact image | `vertexPointMm_sub_le`: within 1/2 mm of the shim's vertex. |
| `pointMm_identity`: under the identity the point is `coordMm` | True by definition for every command. |
| `rotX_of_unit`, `rotY_of_unit`, `rotX_smul`, `rotY_smul`, `usable_iff`: the formula for applying a transform is the rotation of the normalised quaternion; when a transform is usable | Dropped: the formula is the shim's, in C++ (it is tested against tf2). ND7 (a non-finite or zero quaternion) is the shim's to turn into "no points". |
| `contains_of_transformed`, `contains_of_image_on_boundary`: the margin, measured from exact images; upstream within 10⁻⁶ mm of them with a budget of 0.114 mm Euclidean | `contains_of_shim`, `contains_of_shim_fixed`: the margin, measured from the shim's values, with the distance `δ` between the shim and upstream as an explicit hypothesis; budget 0.04 mm per axis (0.08 mm for fixed polygons). |
| "The points are a function of the stored scan and the transform" | The points are a function of the stored scan (which readings, how many: `points_length`) and of the coordinates the command carries (where). That those coordinates belong to the stored scan is trusted. |
| The shape of a foreign topic zone was recomputed in Lean from the received vertices (`refresh_of_foreign` with `raw`) | The shim keeps the message and hands over the recomputed vertices; the model checks their number and range (`refresh_foreign`, `refresh_of_refused`). |

## Geometry

In [`Geometry.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean).

| Theorem | Statement |
| --- | --- |
| [`contains_circle_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L37) | A point is inside a circle zone iff `x² + y² < r²`, strictly. |
| [`contains_circle_of_truncated`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L49) | **Safe direction, circle.** A real point strictly inside the circle of real radius `R ≥ 0` is counted, if the model's radius is at least `R` and the model's point is no further from each axis (truncation toward zero). |
| [`crosses_iff_upstream`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L99) | The crossing test with the division multiplied out is upstream's test `a.x + (p.y − a.y)·(b.x − a.x)/(b.y − a.y) > p.x` together with its half-open straddle condition, evaluated in exact rational arithmetic (D3). |
| [`contains_polygon_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L135) | A point is inside a polygon zone iff an odd number of edges is crossed (upstream's rule on the integer polygon) or it is within the margin of some edge. In particular every point upstream's rule puts inside the integer polygon is counted. |
| [`nearSegment_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L154) | **The margin is a distance.** The margin test for an edge holds iff some point of the closed segment (real parameter in `[0, 1]`) is at squared distance at most 5 mm² from the point: at most √5 mm from the segment. |
| [`nearBoundary_of_rounded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L315), [`nearSegment_of_close`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L269) | **The margin covers the rounding.** Take a polygon with real vertices, any rounding that moves each vertex by at most 1/2 mm per axis, a point `q` on the real polygon's boundary, and an integer point within 1 mm per axis of `q`. Then the model counts that integer point as inside the rounded polygon. (`2·(1/2 + 1)² = 4.5 ≤ 5`.) |
| [`insidePolygon_box`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L541) | For an axis-parallel box, every point strictly inside is inside by the crossing rule. |
| [`contains_polygon_eq_false_of_beyond`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L476) | A point at least 3 mm beyond every vertex along one axis is not counted: a polygon zone never reaches outside its bounding box grown by 3 mm. |
| [`config_ok_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L580), [`shape_ok_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L560) | **What `Config.ok` guarantees:** every fixed circle has radius at most 1,000,000 mm; every fixed polygon has at least four vertices, each within 999,997 mm of both axes; every slowdown ratio has its sign bit clear. A topic zone has no shape in the configuration. |
| [`contains_eq_false_of_far'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L631), [`contains_eq_false_of_far`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L667), [`ShapeBounded`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Geometry.lean#L27) | **A saturated point is in no zone.** If a shape lies within the coordinate limit (a circle of radius at most 1,000,000 mm, a polygon whose vertices are within 999,997 mm of both axes; `Shape.ok` implies it, and so does the check on a received shape), a point with a coordinate of magnitude 1,000,000 mm or more is not inside it (D12). The safe-direction argument relies on this for readings that are NaN, infinite or 1000 m away. |
| [`zonesAction_filter_inRange'`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L696), [`zonesAction_filter_inRange`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L715) | If every zone lies within the coordinate limit, in particular with an accepted configuration, saturated points do not change the action. |

### The safe-direction claim for polygons: what is proved and what is prose

The claim: every point that upstream's rule, in exact arithmetic, puts
inside the polygon as configured is counted by the model, after the vertices
are rounded to the nearest millimetre and the point is truncated.

- **Proved.** (1) If the truncated point is inside the rounded polygon by
  upstream's rule, it is counted (`contains_polygon_iff`). (2) If, for any
  polygon whose vertices are within 1/2 mm per axis of the rounded ones, a
  point of its boundary is within 1 mm per axis of the truncated point, the
  truncated point is counted (`nearBoundary_of_rounded`).
- **Prose, not proved.** That one of these two cases always applies:
  if upstream's rule puts the real point inside the real polygon and the
  truncated point outside the rounded polygon, then, moving every vertex
  and the point in straight lines from their real positions to their rounded
  ones, at some moment the moving point lies on an edge of the moving
  polygon. That moment's configuration satisfies the hypotheses of (2). The
  missing step is that the parity of crossings cannot change while the point
  stays off the boundary. It needs a definition of upstream's rule over the
  reals and a continuity argument; neither is in this repository.

The margin argument of the design was checked against these theorems and no
error was found in it: its Euclidean bound 0.71 + 1.42 = 2.13 < 2.24
and the per-axis bound used here (1.5 mm on each axis, squared distance
4.5 ≤ 5) are the same fact. The slack between 4.5 and 5 is what covers the
floating-point error of the two multiplications by 1000.

Also not proved: the "other direction" figures (a point up to
3.5 mm outside a circle, 4.4 mm outside a polygon, can count as inside).

## The bit-pattern helpers

In [`Bits.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean). The model
compares and classifies IEEE-754 bit patterns without ever computing with
them. The theorems relate the helpers to
[`magVal`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Bits.lean#L20), the magnitude a
sign-less pattern denotes, as a whole number of units of the smallest
subnormal (IEEE-754's formula: the fraction for exponent field 0, otherwise
`(2^w + fraction) · 2^(exponent − 1)`).

| Theorem | Statement |
| --- | --- |
| [`magVal_strictMono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L33) | Magnitudes are ordered as their patterns, for any fraction width. |
| [`le_of_isNaN_left`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L98), [`le_of_isNaN_right`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L102) | `F32.le` is false whenever either side is NaN. |
| [`le_iff_value`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L139) | For two patterns that are not NaN, `F32.le a b` iff the number denoted by `a` is at most that denoted by `b` ([`f32Value`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Bits.lean#L31): the magnitude with the sign). Includes `-0 <= +0`, `+0 <= -0` and the infinities. |
| [`le_iff_of_le_inf`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L119), [`le_iff_of_nonneg`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L112) | Non-negative patterns (up to that of +∞) are ordered as natural numbers. |
| [`isFinite_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L195) | `F64.isFinite b` iff `b` without its sign bit is below the pattern of +∞. |
| [`isZero_iff_of_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L205), [`isZero_iff_magVal`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L211) | A 64-bit pattern is a zero iff it is that of `+0.0` or `-0.0`; iff the magnitude it denotes is 0. |
| [`magVal_one`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L222), [`lt_one_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L228) | `F64.one` denotes 1.0, and `r < F64.one` iff `r` has its sign bit clear and denotes a magnitude below 1.0. |
| [`finite_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L249), [`planarZero_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Bits.lean#L261) | `Twist.finite` and `Twist.planarZero` written out per component. |

**Trusted, not proved:**

- that `magVal` and `f32Value` are the right reading of a pattern (they are
  short and were written from the standard; `f32Value` gives an infinity the
  value just above the largest finite number, which is what an order needs);
- that the C++ compiler's `float` and `double` are IEEE-754 binary32 and
  binary64 and that `memcpy` into an integer yields the pattern;
- that upstream's own `<=`, `isfinite` and `== 0.0` are the IEEE operations.

The reviewer's `.dev/review/collision_monitor/Checks.lean` compares the helpers
with the hardware operations on some 300,000 patterns each (0
disagreements); that is a test and complements the theorems on exactly the
trusted points.

Bits above the format's width: `F32.le`, `F64.isFinite` and `F64.isZero`
ignore them. A slowdown ratio is compared as a natural number, so a pattern
of 2⁶⁴ or more is never selected (it is not below `F64.one`); `Config.ok`
refuses it.

## Supporting results

| Theorem | Statement |
| --- | --- |
| [`firstStop_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L196), [`firstStop_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L216) | The stop loop returns the first triggered stop zone, or nothing iff none is triggered. |
| [`bestSlowdown_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L525), [`bestSlowdown_snd_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L543) | The slowdown loop returns the best slowdown zone, or nothing iff no slowdown zone with a ratio below 1 is triggered. |
| [`zonesAction_eq_stopZone_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L567), [`zonesAction_eq_slowdown_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L581), [`zonesAction_eq_pass_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L628) | The action for given points, by cases. |
| [`zonesAction_congr`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L693) | The action depends on the points only through which zones they trigger. |
| [`zonesAction_eq_of_map`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L654) | More generally, the action depends on the zones and the points only through the action of each zone, in order, and whether it is triggered. |
| [`triggered_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L45), [`triggered_nil_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L68), [`not_triggered_of_topic`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L57) | A zone triggers iff it is enabled, has a shape, and has at least `minPoints` points inside; without points, only a zone with `minPoints = 0` triggers; a zone without shape never triggers. |
| [`withShapes_getElem?`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L786), [`withShape_fields`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L706), [`withShape_of_fixed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L722), [`withShape_of_topic`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L739), [`withShape_none`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Basic.lean#L730) | The zones with their shapes filled in: zone `k` is the configured zone `k` with entry `k` of the shapes; the action and the flag are the configured ones, and so is the threshold unless the zone is a topic zone whose entry is the mark of an unusable message, where it is 0 (ND6); a fixed zone is unaffected; a topic zone with an entry is the polygon of its current vertices, and without one stays without. |
| [`evaluate_congr`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Properties.lean#L70) | The demanded action reads the state only through the stored scan and the shapes. |

## The C interface and the conversions

The node calls the exported wrappers of
`SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean`, and the shim hands every
parameter, every range, and every coordinate of a point or vertex over as a
bit pattern, to be converted in Lean
(`SRC/LEAN/CODE/ROSleanCore/CollisionMonitorConvert.lean`,
`CollisionMonitorPoint.lean`). The theorems are in
[`FFI.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean) and
[`Convert.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean).

In this interface a
monitor starts unconfigured; the node delivers every lifecycle transition
(`cmOnLifecycle`), a scan as its ranges (`cmOnScan`), a polygon message as
its vertices in the base frame (`cmOnShape`), and a command together with
one coordinate pair per reading of the stored scan and the vertices of the
topic zones (`cmOnCmd`). **The interface keeps nothing between calls but the
monitor**: everything an event carries is an argument of its call, so the
events a sequence of calls delivers are a function of the calls alone
(`events`).

| Theorem | Statement |
| --- | --- |
| **End to end** | |
| [`cm_readBack_after`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1696), [`cm_out_after`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1681), [`cm_readBack_after_fast`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L668), [`cm_phase_after`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1719) | Stated on the exported functions in the order the node calls them. Create a monitor from a builder that is ok (`cmNew`), make any sequence of lifecycle, scan, shape and command calls ([`Call`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L95), [`Call.exec`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L103); no condition on the sequence or on any argument), then deliver a command with `cmOnCmd`: the five numbers that `cmOutKind`, `cmOutZone`, `cmOutRatio`, `cmOutReport` and `cmOutReportZone` return determine, and are the codes of, the **whole output** of `step` for that command's event ([`cmdEvent`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean#L449)): whether it was processed at all, the velocity action or that it is withheld, and the report. The state is the one `run` reaches on the events the calls deliver ([`events`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L114), [`Call.events`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L114)), **from the initial state `State.init`**, on the builder's configuration. So every theorem above about runs from start-up is a statement about the running node with `es := events cs`; there is no prefix to add, **for a node that has processed no command without a clock reading** (D15). `Call` has no such command. Once the node has processed one, its state is one that no sequence of calls reaches ([`noClock_unreachable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L185)), and the theorems stated from start-up apply only through [`mixed_from_init`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L276) ("A command without a clock reading" below): read on the events in which that command is `deactivate, activate`, for everything but one state message. `cm_readBack_after_fast` is the same statement on the functions C calls. `cm_phase_after`: the phase query returns the phase of that run. |
| [`cm_not_ok_after`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1732), [`foldl_exec_not_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1478), [`apply_cmd_of_not_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1092), [`apply_out_of_not_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1112), [`apply_st_of_not_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1101) | **Fail closed.** If the configuration was refused, the answer to every command, after any calls whatever, is `stopSource` (kind 4) if the monitor is in the active phase and `silent` otherwise: never a pass, never a slowdown; also for a non-finite command, and without the withholding after `stop_pub_timeout`. The node fails `configure` for such a monitor and drops it; this is the backstop. A monitor that is not ok follows the lifecycle like any other. |
| [`readBack_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1604), [`outputOfCodes_codes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1493), [`kindOf_eq_zero_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1506), [`kindOf_eq_five_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1515), [`step_publish_stopZone`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1524), [`step_publish_slowdown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1533), [`step_report_zone`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1548) | Nothing is truncated on the way to C: a published or reported zone index is below the number of zones (at most 2³² assumed), and a published ratio is below the pattern of 1.0. **Kind 0 is `silent` and nothing else** (the shim then publishes nothing, on any topic); kind 5 is a processed command whose velocity is withheld (the report and the polygons are still published). |
| **Events** | |
| [`cmOnLifecycle_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1142), [`cmOnLifecycle_of_unknown`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1147), [`lifecycleEvent_codes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1124), [`lifecycleEvent_eq_none`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1130), [`cmPhase_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1152), [`cmOnScan_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1160), [`cmOnShape_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1167), [`cmOnCmd_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1246), [`exec_st`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1431), [`exec_cfg`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1415), [`apply_of_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1083), [`foldl_apply`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1404), [`foldl_exec_run`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1463), [`foldl_exec_cfg`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1451) | Each call is `step` on the event it delivers: transition codes 0 to 4 are `configure`, `activate`, `deactivate`, `cleanup`, `shutdown`, and any other code delivers nothing and changes nothing; a scan call delivers a `scan` with the decoded ranges; a shape call a `shape` with the decoded vertices, or none if `has_verts` is 0; a command call a `cmd` with the decoded coordinate pairs, or none if `has_points` is 0, and the decoded zone vertices. A sequence of calls is `run` on those events, with no hypothesis about the calls. |
| [`cmShapeUnusable_after`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1194), [`cmShapeUnusable_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1187), [`cmShapeAccepted_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1178), [`cmOnShape_st_of_accepted`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1215), [`cmOnShape_st_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1226) | **Shape messages.** The query after a shape call returns true iff the monitor is ok and the model accepts the message (`acceptShape`, characterised by `acceptShape_eq_some_iff`). An accepted call installs the shape, or the mark, in its zone and changes nothing else; a refused one changes no state. The shim keeps a message for later lookups only on "true". The second query, `roslean_cm_shape_unusable`, returns whether the state holds the mark of an unusable message for the zone; after an accepted call for a zone the state has an entry for, it is true iff what the call installed is the mark (ND6): the shim then keeps no message for the zone. |
| [`step_cmd_of_plan_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1315), [`step_cmd_of_plan_one`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1331), [`cmOnCmd_of_plan_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1369), [`cmOnCmd_of_plan_one`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1386), [`cmdPlan_eq_three_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1341), [`cmdPlan_cases`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1256), [`sourcePoints_of_plan_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1264), [`sourcePoints_of_plan_one`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1288), [`cmCmdPlan_of_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1363) | **The plan of a command** ([`cmdPlan`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean#L459); the query returns a number and no monitor, so it cannot change one). If the plan is 0 the command call returns the same monitor for all coordinate arrays and all zone-vertex arrays: the shim looks nothing up and waits for nothing. If it is 1 the result does not depend on the scan's coordinates: only the zones' transforms are looked up. It is 3 iff the command is processed, the source is enabled, a scan is stored and it is not too old: exactly when upstream looks the scan's transform up. The plan is always 0, 1 or 3. |
| **Configuration and refusals** | |
| [`builderAddCircle_zones`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L193), [`builderAddPolygon_zones`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L207), [`foldl_addVertex`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L267), [`zoneOfRaw_fields`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L178), [`builderSetSource_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L114), [`builderSetStopPubTimeout_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L145), [`actionOfRaw_cases`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L155) | The configuration is what the builder calls say: zones in the order added, a polygon's vertices in the order of its `add_vertex` calls, each value the conversion of its argument. Each call with accepted values is an equation on the whole builder, so it changes nothing but what it names: `set_source` the source's flag, its timeout and the record that the source was set; `set_stop_pub_timeout` that timeout. Action code 1 is slowdown with the given ratio, 2 is approach, every other code is stop. |
| [`cmOk_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L347), [`cmOk_cfg_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L385), [`error_eq_zero_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L326), [`builderNew_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L93), [`cmNew_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L304), [`builderAddTopicPolygon_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L213), [`cmOk_zones_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L392), [`zone_ok_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Geometry.lean#L591) | A monitor is ok iff the source was set, no timeout was refused, no vertex was given to no polygon, no zone carries a refused value, and every zone passes `Zone.ok`; so `Config.ok` holds for it, which is the hypothesis of "a saturated point is in no zone" (`contains_eq_false_of_far`). A new builder is not ok. A new monitor is unconfigured (`State.init`). `add_topic_polygon` appends a zone without shape and changes nothing else. `zone_ok_iff` spells `Zone.ok` out: a circle of at most 1,000,000 mm, a polygon of at least four vertices within 999,997 mm on both axes, a slowdown ratio whose pattern is below 2⁶³. |
| [`builder_cfg_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L400), [`state_init_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L406), [`cmOk_of_source_only`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L414) | The settings a builder stands for and the start-up state, written out; and **something is accepted**: fresh settings followed by one source request with accepted time limits make a monitor that is ok. |
| [`accepted_exactly_when`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L356), [`fresh_settings_records`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L364) | `cmOk_iff` under a name of its own, for the further spec `settings_are_accepted_exactly_when`; and fresh settings have no zones and nothing on record (no refused time limit, no vertex given to no polygon, the source not set). |
| [`one_is_read_at_scale`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L374) | **The scale, at one value.** By evaluation in the kernel: the patterns of 1 and −1 are read as 1000 mm and −1000 mm by `vertexOfRaw`, `scanPointMm` and `vertexPointMm`; the pattern of 1 is a radius of 1001 mm (`radiusMm`) and a time limit of 1000000000 ns (`timeoutNs`). The further spec `one_is_read_as_1000_mm_and_1000000000_ns`. |
| [`not_ok_of_refused_call`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L622) | **No refused value is dropped, wherever it occurs.** Take any builder and any sequence of the six builder calls ([`BuilderCall`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L19)). If any one call carries a refused value ([`BuilderCall.Refused`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L39): a timeout of `set_source` or `set_stop_pub_timeout`, a radius, a `min_points`, a vertex with a coordinate that is not finite), the monitor made from the result is not ok, whatever the calls before and after it. In particular a refused vertex makes the monitor not ok also when the zone added last is a circle or when there is no zone, and no later call (a second `set_source` with a good value, further vertices) clears a refusal. |
| [`not_ok_of_stray_vertex`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L633), [`not_ok_without_set_source`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L661) | A vertex, refused or not, that is added when the zone added last is not a polygon makes the monitor not ok. A monitor made from a new builder by calls among which there is no `set_source` is not ok: the source timeout is never 0, "check off", by omission. |
| [`exec_marked_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L578), [`exec_marked_mono`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L555), [`not_ok_of_marked`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L507), [`not_ok_of_source_timeout`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L451), [`not_ok_of_stop_pub_timeout`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L462), [`entryError_addCircle_ne_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L469), [`foldl_addVertex_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L674), [`not_ok_of_entry`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L440), [`vertexOfRaw_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L712) | The steps of the two rows above: each refused value leaves a mark on the builder, no call removes a mark, and a marked builder is not ok. Within one polygon the mark is a code on that polygon, which is how the node names the parameter. |
| **Scan decoding** | |
| [`decodeBeams_length`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L768), [`decodePairs_length`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L772), [`getElem_decodeBeams`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L776), [`getElem_decodePairs`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L781), [`beamAt_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L760), [`pairAt_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L763), [`decodeZoneVerts_empty`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1060) | A byte array of any length is a scan of `size / 4` readings, or `size / 16` coordinate pairs; every decoded pattern fits its field, whatever the bytes. The zone vertices are decoded by a total function too ([`decodeZoneVerts`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean#L334)): it stops at the end of the array or at the first entry the array does not hold in full, and a zone it does not reach has none. |
| [`fits_decode`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L788), [`points_decode`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L796) | The coordinates of a command fit the stored scan iff the coordinate array holds as many pairs as the scan array held readings (otherwise the model treats the lookup as failed). Then the scan's points are the converted pairs of the readings whose range is valid, reading `i` with pair `i`, in order. |
| [`decodeBeams_encodeRanges`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L940), [`decodePairs_encodePairs`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L951), [`decodeZoneVerts_encodeZoneVerts`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L1045), [`u32At_encodeRanges`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L879), [`pairAt_encodePairs`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L900), [`parseZoneVerts_flatMap`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L984), [`takePairs_flatMap`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L958), [`leNat_leBytes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/FFI.lean#L821) | Decoding inverts the shim's encoding, for each of the four arrays: the model sees the ranges, the coordinate pairs of a command, the vertices of a shape message and the zone vertices of a command (for each zone a list of fewer than 2³² − 1 vertices, or none: [`ZoneEntryFits`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean#L87)) as written, unconverted. Coordinates become points when a command is evaluated (`coordMm`), vertices when a shape is accepted or refreshed (`vertexCoordMm`). |
| **Conversions** (against the number a bit pattern denotes, `val64`, `val32`) | |
| [`coordMm_abs_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L227), [`coordMm_abs_gt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L238), [`coordMm_sign`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L249), [`coordMm_natAbs_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L216) | A scan coordinate in millimetres is never farther from zero than the true value, is less than 1 mm short of it unless it saturates, keeps its sign, and is within ±1,000,000. |
| [`radiusMm_ge`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L294), [`radiusMm_lt`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L302), [`radiusMm_abs`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L263), [`radiusMm_le_limit`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L284), [`radiusMm_of_not_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L259), [`radiusMm_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L448) | The model's radius is at least the configured magnitude plus 1 mm and less than that plus 2 mm; the sign of the parameter does not matter. A radius is refused iff it is not finite or its magnitude is more than 999,999 mm. |
| [`circle_safe`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L315) | **Circles are safe**: a point strictly inside the configured circle, in exact arithmetic on the values the shim passed, is inside the model's circle. This is the safe-direction claim for circles, with the conversions included. |
| [`vertexMm_abs_sub_le`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L341), [`vertexMm_isSome_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L336) | A vertex coordinate of a fixed polygon (a `float` parameter) moves by at most half a millimetre; it is refused iff it is not finite. For the vertices of a topic zone (`double`, base frame) see `vertexCoordMm_sub_le` above. |
| [`timeoutNs_of_neg`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L372), [`timeoutNs_of_not_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L368), [`timeoutNs_of_huge`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L380), [`timeoutNs_isSome`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L395), [`sourceTimeoutNs_eq_none`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L408), [`timeoutNs_isSome_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L472), [`sourceTimeoutNs_eq_none_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L497) | A timeout is accepted iff it is finite, not negative (`-0.0` passes) and below 9.2·10⁹ s; so a refused timeout cannot become 0, "check disabled". The source's timeout is refused iff the node's is, or its own is, if it has one. |
| [`timeoutNs_value`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Timeout.lean#L204), [`nsViaSeconds_bounds`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Timeout.lean#L223), [`sourceTimeoutNs_own`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L420), [`sourceTimeoutNs_default`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L507), [`nearest_rel`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Timeout.lean#L128), [`mulE9Trunc_bounds`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Timeout.lean#L187) | **An accepted timeout is used as given.** Its nanoseconds are the parameter's value times 10⁹, up to one part in 2⁵³ (`nearest` is within that of the exact quotient) and the truncation to a whole number. The source's timeout is the conversion of its own parameter if it has one, and otherwise the node's nanoseconds through `nsViaSeconds`, which changes a number by at most three such roundings and the truncation. |
| [`minPointsOfRaw_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L428) | `min_points` is accepted iff it is in the range of a 32-bit `int`. |
| [`mant_shift_eq_magVal`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Convert.lean#L113) | The reading of a binary64 pattern used for the conversions is `magVal` of `Bits.lean`. |

### A command without a clock reading (D15)

[`stepNoClock`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean#L779)
is the transition the node takes for a command that arrives while the
`/clock` message received last carried a negative time (D15).
It is a function beside `step`, not a constructor of `Event`, so that
`step` and every theorem above stand as they are. The price: `run`,
`events` and the trace theorems speak of sequences of `Event`s and do not
mention such commands.

**What that means, exactly.** A processed no-clock command leaves the report
`source` on record without a zero on record, and no run of `step` from
`State.init` reaches such a state (`noClock_unreachable`). So from the
node's first processed no-clock command until its next cleanup, **no theorem
whose hypothesis is "the state is `(run cfg (State.init cfg) es).1`"
applies**: not `cm_readBack_after`, `cm_out_after`, `run_stop`,
`run_stale`, `run_pass_through`, `run_after_activation`,
`run_withheld_last_published_zero`, `reachable_inv`; also not on the
stretches without such commands. What does apply:

- the end-to-end theorems stated on mixed histories
  (`cm_readBack_after_requests`, "Any sequence of requests" below);
- every theorem about one step from an arbitrary state, and every trace
  theorem stated from an arbitrary state (`noClock_state`: only `prevZero`
  and `prevReport` change);
- every theorem with the hypothesis `Inv` (`inv_noClock`: the invariant of
  `Lifecycle.lean` is kept);
- **`mixed_from_init`**: after any sequence of events and no-clock commands
  from start-up, the node's state agrees with the state `run` reaches on
  the *substituted* events, in which every processed no-clock command is
  `deactivate, activate` and every other one is dropped, in phase, stored
  scan, shapes, record of zeros and stop stamp; the report on record can
  differ (`source` where the other has `normal`). With
  `mixed_next_velocity`: the next event is answered with the same velocity
  in both, and is a processed command in the one iff in the other. So a
  theorem stated from start-up about those fields or about a velocity holds
  for the node after no-clock commands, read on the substituted events;
  one about a state message holds except for the first processed command
  after a no-clock command.

| Theorem | Statement |
| --- | --- |
| [`noClock_velocity`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L71), [`noClock_output`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L62) | **Stop without a clock.** Node active and command finite: the velocity `stopSource` is published. No hypothesis on the configuration, the stored scan, the zones or `prevZero`: also with `source_timeout: 0`, with the source disabled, and after zero has been published for longer than `stop_pub_timeout`. The report is `source` unless that was reported last. |
| [`noClock_processed_iff`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L88), [`noClock_of_not_active`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L48), [`noClock_of_not_finite`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L54) | The output is not `silent` iff the node is active and the command is finite: the two conditions of `processed_iff`. Otherwise nothing changes. |
| [`noClock_velocity_isStop`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L77) | Whatever velocity is published without a clock reading is `stopSource`: never `pass`, never a slowdown. |
| [`noClock_state`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L99), [`noClock_keeps`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L105) | A processed one sets `prevZero := false` and `prevReport := source`. The phase, the stored scan, the shapes and the stop stamp are never changed. |
| [`inv_noClock`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L115) | `Inv` is kept. |
| [`noClock_unreachable`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L185), [`source_report_has_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L152) | **The state after a processed no-clock command is reached by no run from start-up**, for any configuration and any events: every state reached by events has a zero on record whenever it has the report `source` on record; after the no-clock command the report is `source` and no zero is on record. |
| [`mixed_from_init`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L276), [`mixed_next_velocity`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L286), [`agreesUpToReport_mixed`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L236), [`agreesUpToReport_step`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L202), [`AgreesUpToReport`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/NoClock.lean#L21), [`MixedEvent`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/NoClock.lean#L30), [`mixedStep`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/NoClock.lean#L38), [`substNoClock`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/NoClock.lean#L47) | **Mixed runs from start-up.** For every list of events and no-clock commands (`MixedEvent`): the state after it (`mixedStep`) and the state `run` reaches from `State.init` on the substituted events (`substNoClock`: `deactivate, activate` for each processed no-clock command, nothing for the others) have the same phase, scan, shapes, `prevZero` and `stopStamp`, and the same `prevReport` or `source` against `normal` with no zero on record (`AgreesUpToReport`). One event from two states that agree in this sense gives states that agree again, the same velocity, and "processed" in the one iff in the other; hence the velocity for whatever event follows a mixed run is the one of the substituted run. |
| [`evaluate_after_noClock`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L126) | The action demanded for a later command with a clock reading is the same as if the command without one had not arrived. |
| [`velocity_after_noClock`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L137) | The first command with a clock reading after a processed one without has its velocity published, whatever it is: the period after which a repeated zero is withheld starts anew. |
| [`cmOnCmdNoClock_kind`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L316), [`cmOnCmdNoClock_kind_cases`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L328), [`cmOnCmdNoClock_keeps`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L343), [`applyNoClock_of_ok`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/NoClock.lean#L308) | On the exported call: in the active phase a finite command reads back as kind 4, for a monitor that is ok or not; the kind is 0 or 4 in every case; the configuration and the record of the last shape call are untouched. The lifecycle node uses this call unchanged; no lookup is made for such a command. |

Not proved, and trusted: *when* the node has no valid clock reading.
That is decided in C++, by the sign of `sec` in the `/clock` message.

### Any sequence of requests, commands without a clock included

[`Requests.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean) puts the two together
(added on 2026-12-10, review 2). A
[`Request`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Fast.lean) is one of
the four calls of `Call` or a command without a clock reading: all the
exported calls that change a monitor. `describedState cfg rs` is the state
of the description after the requests `rs` from start-up: `step` for every
event of a call, `stepNoClock` for every command without a clock reading.
The specs `running_program_answers_as_described`,
`refused_settings_mean_stop`,
`no_clock_means_stop_in_the_running_program`,
`skipping_unneeded_work_changes_nothing` and
`request_data_is_read_as_written` are stated on these.

| Theorem | Statement |
| --- | --- |
| [`cm_readBack_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L108), [`cm_readBack_noClock_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L132), [`cm_phase_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L150), [`foldl_request_run`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L68) | **End to end, for every history the node can produce.** Create a monitor from a builder that is ok, make any sequence of requests, then deliver a command with a clock reading (the exported `cmOnCmdFast`, at most 2³² zones) or without one (`cmOnCmdNoClock`). The five numbers read back determine the output of `step`, respectively `stepNoClock`, in `describedState`. The phase read back is that of `describedState`. |
| [`cm_not_ok_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L217), [`cm_not_ok_noClock_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L236), [`foldl_request_phase`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L202) | **Fail closed, on both command calls.** If the builder is not ok, both command calls answer kind 4 if `describedState` is in the active phase and kind 0 otherwise, after any requests. The phase of a monitor, ok or not, follows the lifecycle requests. |
| [`cm_noClock_kind_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L256) | With an ok builder, after any requests, the clockless call reads back kind 4 iff `describedState` is active and the command is finite, and kind 0 iff not. |
| [`noClock_handled`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L274), [`noClock_not_handled`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L281), [`noClock_drops_non_numeric`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L292) | The exact effect of `stepNoClock`: a handled command sets `prevZero := false` and `prevReport := source` and changes nothing else; one that is not handled changes nothing and is silent. |
| [`cmCmdPlan_cases`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L298), [`cmCmdPlan_three_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L316), [`cmCmdPlan_of_refused`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L307), [`cmOnCmdFast_of_plan_zero`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L330), [`cmOnCmdFast_of_plan_one`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L339) | **The plan query, on the exported calls.** `cmCmdPlan` is 0, 1 or 3; for an ok builder after any requests it is 3 iff `describedState` is active, the command is finite, the source is enabled and a scan is stored that is not too old; it is 0 for a monitor that is not ok; with plan 0 `cmOnCmdFast` returns the same for any data, with plan 1 for any scan coordinates. |
| [`noClock_answer`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L435), [`cm_out_codes`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L448), [`cm_phase_cases_after_requests`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L458), [`cmOnCmdFast_without_points`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L485) | Added after the independent review of the bridge. The whole answer to a handled command without a clock reading, status included. The codes an answer is read back with are from the table (kind at most 6, status at most 5, kind 0 has status 0), so `outputOfCodes` loses nothing the node reads. The stage query returns 0, 1, 2, 3 exactly for the four phases. With the source enabled and a non-zero timeout, a command handed over without coordinates gets the same result for all zone-vertex and claim arrays: the skip the node makes when the scan's transform is missing. For a refused monitor the status code of a command's answer is 0. |
| [`events_lifecycle`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L388), [`events_scan_encoded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L399), [`events_shape_encoded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L409), [`events_cmd_encoded`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L418), [`decodeClaims_encodeClaims`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Requests.lean#L379) | **What each call tells the description, for bytes written the agreed way.** For arrays built by the spec-side encoders (`encodeRanges`, `encodePairs`, `encodeZoneVerts`, `encodeClaims` in `SPEC/DEFS/CollisionMonitor/FFI.lean`), `Call.events` is the event that carries exactly the values encoded. That the shim writes the bytes this way is tested (`test_cm_ffi.cpp`), not proved. |

### The command path that C calls

`roslean_cm_on_cmd` is
[`cmOnCmdFast`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean#L555), which
computes the command by
[`stepCmdFast`](../../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFast.lean#L179), a
second way to compute `step` for a command.
Every theorem above is stated on `step` and `cmOnCmd`. The theorems of
[`Fast.lean`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean) say that this is no
loss: the two are the same function.

| Theorem | Statement |
| --- | --- |
| [`execFast_eq_exec`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L651), [`execFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L660) | **What C calls is what the theorems are about.** The exported calls ([`Call.execFast`](../../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Fast.lean#L20): `cmOnLifecycle`, `cmOnScan`, `cmOnShape`, `cmOnCmdFast`) and the definitions the theorems are stated on (`Call.exec`, with `cmOnCmd`) are the same function of monitor and call; so folding either over any sequence of calls, from any monitor, gives the same monitor, every field. No hypothesis. |
| [`stepCmdFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L455) | **The fast step is `step`.** For every configuration (accepted or not), state, time, velocity, zone vertices, number `n` of coordinates (or none) and functions `f`, `g` with `f i = scanPointMm (g i)` for all `i`: `stepCmdFast cfg st now v n f zoneVerts = step cfg st (.cmd now v (n.map fun n => (List.range n).map g) zoneVerts)`. State and output. The command call uses it with `n` the number of pairs in the array, `f := pointAt points` and `g := pairAt points`. |
| [`cmOnCmdFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L641), [`applyCmdFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L629) | The exported command call returns what `cmOnCmd` returns, on every monitor and for all arguments: it is `Monitor.apply` on the command event that carries the coordinate pairs of the array (or none) and the decoded zone vertices. The coordinates are read from the bytes into machine words and are never decoded into a list; the zone vertices, which are few, are decoded as lists. |
| [`pointsBy_toList`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L57), [`sourcePointsBy_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L65) | The points produced in one pass are `Scan.points`; `sourcePointsBy` is `sourcePoints`. |
| [`coordMm64_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L580), [`coordMagMm64_toNat`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L513), [`word64At_toNat`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L481), [`coordMmAt_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L617), [`pointAt_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L622) | **The conversion on machine words.** Eight bytes read into a `UInt64` are the pattern `u64At` reads, for every array and offset. `coordMm64`, which takes sign and magnitude apart and shifts on a 64-bit word, is `coordMm` of the word's value, for every one of the 2⁶⁴ words (no overflow: the significand is below 2⁵³ and the factor 1000 below 2¹⁰; a shift of 64 bits or more is treated as the zero it is). So the point read from a record is `scanPointMm` of the record's coordinates. |
| [`nearSegment_box`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L130), [`nearBoundary_near`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L219), [`boxOf_spec`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L190), [`mem_of_mem_edges`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L203) | **The bounding box.** A point within √5 mm of a segment (`nearSegment`) lies, on each axis, at most 2 mm outside the range the segment's end points span. So a point within the band of D4 around a polygon's boundary is within 2 mm of the polygon's bounding box, and the band test that the fast path skips for all other points would have said "no". |
| [`containsEdges_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L375), [`countIn_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L397), [`countFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L410), [`triggeredFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L416), [`firstStopFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L420), [`bestSlowdownFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L436), [`zonesActionFast_eq`](../../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/Fast.lean#L441) | The zone tests with the edges and the box computed once are `Shape.contains`; the counts, the triggers and the selected action are those of `Zone.count`, `Zone.triggered` and `zonesAction`. |

The box is used for the band only. The crossing count of the polygon test is made for
every point as before: that a point left of the box is crossed an even
number of times is true of a closed polygon but is not proved here.
`cmOnCmdNoClock` has no fast variant; it needs none.

Two limits of these theorems:

- **Timeouts are tested, not proved, to be upstream's to the nanosecond.**
  `timeoutNs` reproduces `(int64_t)(seconds * 1e9)` by rounding an exact
  product to the nearest binary64 value in integer arithmetic (`nearest`).
  That this is the IEEE-754 product is checked against `rclcpp::Duration`
  and against the hardware on 530,000 values with no disagreement, and not
  proved: there is no formal IEEE-754 multiplication here to prove it
  against. What is proved is which timeouts are refused, and that an
  accepted one is the parameter's value times 10⁹ up to one part in 2⁵³ and
  the truncation (`timeoutNs_value`; three such roundings on the default
  path, `nsViaSeconds_bounds`), which rules out a wrong scale.
- **What the arrays of a command hold is the shim's word.** The end-to-end
  theorems hold for every sequence of calls and all bytes. That pair `i` of
  a command is the image of reading `i` of the scan the model has stored,
  under the transform upstream would use for this command, and that the
  vertices handed over for a zone are those of the message the model last
  accepted for it, is the work of `transforms.hpp` and of the node (trusted:
  [differences.md](differences.md#what-is-trusted); tested in `smoke_transforms` and by the scenarios
  of `scenario_nav2.py`). The model checks the number of pairs and of
  vertices, and nothing else about them.
- **Commands without a clock reading are not in `Call`, but they are in
  `Request`.** `cmOnCmdNoClock` is not an event of the model; a sequence of
  calls that contains such commands is not covered by `foldl_exec_run`, and
  after the first processed one no theorem stated from start-up on `run`
  applies as it stands. The end-to-end theorems for such sequences are
  `cm_readBack_after_requests` and its companions ("Any sequence of
  requests"), stated on `describedState`; `mixed_from_init` relates that
  state to a run of `step` alone.
- **Zone names are the shim's.** A report carries a zone index; the name in
  the state message is the shim's table, and that names are distinct
  and none is `invalid source` or empty (ND5) is checked in C++ when the
  parameters are read, not in Lean.

## What is not proved

The short list for both nodes is in
[PROVED.md, "What is not proved"](../../PROVED.md#what-is-not-proved). This
is the detailed list for the collision monitor.

- **That the model equals upstream `nav2_collision_monitor`.** The rules were
  read from the source and tested by the reviewer; the known differences are
  D1–D15 and ND1–ND18 of [differences.md](differences.md).
- **That the claim of an approach zone is the time before a collision**:
  the simulation of the robot's motion is C++ (`approach.hpp`), with
  `cos`, `sin` and a division. No theorem says that an approach zone slows
  the robot before the points are inside its shape. See "Approach zones"
  for what is proved whatever the claim is.
- **The slowdown multiplication**, also applied for an approach, as said above. No theorem speaks
  about a published velocity value other than "unchanged" and "zero", and
  those two only through the shim's contract.
- **That the points a command carries are the right ones**: tf2's
  tree, interpolation and product, the shim's lookup, the shim's evaluation
  of the transform in `double`, and that the pairs are those of the stored scan's
  readings, in order. The theorems hold for whatever coordinates each
  command carries, and for none. What the model does check: that there is
  one pair per reading, and which readings count.
- **That the shim's floating-point point is within 0.04 mm of upstream's**,
  on which "a point upstream counts is always counted" rests. See
  "The coordinates a command carries, and the margin".
- **The C++ shim**: the scan's points in metres (`cos`, `sin`
  and which library entry the compiler calls for them, the angle, the transform and how it is compiled, and which transform
  is looked up: `transforms.hpp`), the parsing of the `points`
  text, the clock, and that the shim passes values unaltered and publishes
  what the output says. The conversions to millimetres and nanoseconds and
  the refusals are not in the shim.
- **The topological half of the polygon safe-direction claim**, and the
  "other direction" tolerances (see Geometry).
- **That `magVal` is IEEE-754** (see the bit-pattern helpers), and likewise
  the reading of a pattern as a number that `coordMm` and `vertexCoordMm`
  rest on.
- **That a demanded stop is always published.** It is not; see "What
  the robot receives". Likewise the node publishes nothing when no command
  arrives, nothing for a non-finite command, and nothing while it
  is not active, also while a stop is demanded.
- **That a topic zone has a shape, or a current one.** A stop zone fed by a
  topic takes no action until its first accepted message ("No shape"),
  and a shape in another frame is where the last command that carried its
  vertices put it. Both are upstream's behaviour and both
  are fail-open.
- **That a missing transform stops the robot when `source_timeout` is 0.**
  It does not (`sourcePoints_of_no_transform_timeout_zero`).
- **That an accepted configuration protects anything.** `Config.ok` accepts
  no zones, a circle of radius 0, a degenerate polygon,
  and a configuration whose only zone is a topic zone.
  The node warns about the first three at start-up (and about a source
  timeout of 0, a disabled source, `min_points` of 0 or less and a slowdown
  ratio of 1 or more); it does not refuse them.
- **That a topic zone's vertices in the base frame are rounded like a fixed
  polygon's.** They are not the same function: a fixed vertex is a `float`
  parameter (`vertexMm`), a topic vertex a `double` from the shim
  (`vertexCoordMm`). Each is proved to be within 1/2 mm of its number.
- **That time moves forward.** No theorem assumes it. If the clock jumps
  back, a stale scan counts as fresh and zeros keep being published, as the
  theorems state.
- **Anything about the time spent waiting for a transform**, the bond,
  or the lifecycle manager: the model has the outcome of each lookup, and
  the transitions as events.
- **Anything about concurrent callbacks.** The model handles one event at a
  time.
