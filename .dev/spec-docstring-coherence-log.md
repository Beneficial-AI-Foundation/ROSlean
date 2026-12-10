# Docstring coherence review: log of rulings and changes

Working through `.dev/spec-docstring-coherence-review.md` (review of commit
`5293d8f`, 62 specs, 85%: 38 accept, 12 accept with minor changes, 12 change
the written spec) on branch `review-2-gaps`. The review proposes docstring
edits only; no Lean statement or proof is changed by it or by this log.

Gone through point by point with the user on 10 December 2026. For each
point: the complaint, whether it is true, my recommendation, and the user's
ruling. The rules of `spec-fix-checklist.md` apply.

## Rulings

| # | Spec | Complaint | True? | Ruling (user) |
|---|---|---|---|---|
| 1 | `answer_rule`, `clear_surroundings_for_one_command` | "Unchanged" can be read as all six components; the node builds a new message from three and sets the other three to zero. | Yes | Accept, with a shorter fix than the review's: the term defined once in `answer_rule`, pointers elsewhere. |
| 2 | `answer_for_one_command` (9) | The remark that the node publishes "the outlines of the zones" for every acknowledged command is too broad: only enabled zones with a publisher. | Yes | Accept: one bracket, marked as read from the C++ code. The status-publisher sentence is not added. |
| 3 | `stop_for_one_command` | "Any stop that is called for is sent" omits "switched on" and "ordinary numbers", which the second conjunct has; a stop can be called for while switched off. | Yes | Accept: the two conditions added to the sentence. |
| 4 | `estimate_caps_the_speed` | The headline "a lower estimate never leads to a higher speed" is false for estimates above 1 (2.0 → 1.0 turns zero speed into pass). | Yes | Accept: headline only. |
| 5 | `polygon_edge_is_covered_by_a_safety_margin` | Missing in the English: obstacle coordinates are ordinary numbers; every configured corner accepted; the refresh pointer holds under that spec's conditions. | Three of four sub-points | **Reject.** No change. |
| 6 | `rounding_errors_are_small_and_cautious` (3) | "Keeps its sign" is stronger than two non-strict inequalities (−0.3 mm becomes 0). | Yes, narrowly | **Reject.** No change. |
| 7 | `faulty_readings_are_ignored` | (a) part (3) needs aligned prefixes; (b) part (4) is membership only; (c) "only if" in the later-command note reverses the implication. | (a) no: "with its position" says it. (b) already disclosed. (c) yes | Accept (c) only. |
| 8 | `shape_request_stores_and_reports_the_shape` | The headline equates acceptance with storing; a monitor without a slot reports acceptance and stores nothing. | Only for monitors the program never has; the docstring already cites the one-slot-per-zone bridge | **Leave it.** No change. |
| 9 | `unusable_shape_means_stop` | The aside on slowdown and approach zones omits "enabled" and says "so it demands … for every command"; a slowdown factor of 1 or more never slows. | Yes | Accept: the aside limited to pointers. |
| 10 | `zone_is_triggered_exactly_when` | The bracket "a zone whose set number is 0 is triggered by any points" drops "switched on" and "has a shape". | Yes | **Remove the bracket altogether** (user's own ruling). |
| 11 | `clockless_commands_do_not_escape_the_other_guarantees` | The headline says the run "behaves, for what is sent, like an ordinary run"; (1) compares only the answer to the next event, and the clockless command itself sends a stop. | Yes | Accept: headline, and the "so" sentence marked as an argument from (1). |
| 12 | `no_clock_means_stop` (2) | "Something is reported" reads as a status report, which is not always sent. | Yes | Accept: "is answered at all (the answer is not silence)". |
| 13 | `refreshed_shape_has_the_positions_handed_over` (1) | The limit is first given as "within 999.997 m" and corrected three lines later. | Yes | Accept: stated once, on the rounded position. |
| 14 | `points_tested_are_the_scans_valid_readings` | "No points at all" should be called an empty list. | Nothing false; but "no points at all" (empty list, can pass) and "no list of points" (stop) read alike | Accept: "there is a list and it is empty". The sentence on empty valid readings is not added. |
| 15 | `unusable_scan_data_for_one_command` | The scanner-check condition can be read as attached to the first alternative only; "no usable positions" undefined. | Yes; "scanner check" is also undefined in the docstring | Accept: worded as `answer_rule` (5). |
| 16 | `ordinary_number_means_neither_infinite_nor_not_a_number` | "The two ways … agree": the Lean says one is twice the other, for sign-cleared patterns. | Yes | Accept. |
| 17 | `which_values_are_refused` (2), (5) | "32-bit whole number" is signed; the 999.999 m example is listed under "Proved" without a conjunct. | Yes | **Add "signed"; delete the example** (user's own ruling; I had proposed to keep it outside the proved list). |
| 18 | `running_program_answers_as_described` (1), (6) | "About four billion" for 2^32; (6) should name its fields and say the node reads acceptance and error codes at creation. | (1) yes; (6) is F4 of the review-2 follow-up, decided then | **Leave both as is.** (I had recommended the exact number in (1).) |
| 19 | `skipping_unneeded_work_changes_nothing` (5) | Say that (5) is conditional on the plan returned and that when "zone shapes only" is chosen is read from the code. | (5) already says "when it says"; the rest was decided in review 2 | **Leave it.** |
| 20 | `refused_settings_mean_stop` | Tie the claim to the command codes and the description's stage. | The docstring already does | **Leave it.** |
| 21 | `never_speeds_up_for_one_event` | Name the Lean term; "unchanged" is planar; the bound is on the pattern. | Only "unchanged" (point 1) | **Leave it untouched**, also without the pointer I had proposed. |
| 22 | `request_data_is_read_as_written` | `Call.events` is not "the term `running_program_answers_as_described` is stated on"; it enters through `describedState` and `Request.told`. | Yes | Accept. |
| 23 | `accepted_time_limit_is_used_as_given` (4) | "At most 3 such parts" is slightly tighter than the cubed factor of the Lean (by about 3·2⁻¹⁰⁶). | Yes, by a hair | **Reject.** No change. |

## What changed

Docstrings of 16 specs; no Lean statement, no proof.

- `answer_rule`: a closing sentence that 'unchanged' is about the forward,
  sideways and turning speeds, and that the node sends a new message with
  those three and the other three components zero (read from the C++ code,
  not proved). File header: the same in a bracket.
- `clear_surroundings_for_one_command`: "'unchanged' as in answer_rule".
- `answer_for_one_command` (9): the bracket about outlines, as read from the
  C++ code: enabled zones that are set to be shown.
- `stop_for_one_command`: "While the monitor is switched on and the command
  consists of ordinary numbers, any stop that is called for … is sent".
- `estimate_caps_the_speed`: headline "is honoured, and lowering an estimate
  that is at most 1 never leads to a higher speed"; and that nothing is
  claimed for an estimate above 1 lowered to a number above 0 and at most 1.
- `faulty_readings_are_ignored`: "its answer is the same provided its
  positions are thinned out in the same way, which is (1) again".
- `unusable_shape_means_stop`: the aside now says "an enabled … zone … counts
  as triggered by any points too" with the two specs that give it, and
  points to `what_a_zone_demands` and `answer_rule` for the rest.
- `zone_is_triggered_exactly_when`: the bracket removed.
- `clockless_commands_do_not_escape_the_other_guarantees`: headline "After a
  run that contains commands without a clock reading, an ordinary event gets
  the speed answer it would get after an ordinary run"; the carry-over of
  the other guarantees marked as an argument from (1); pointer to
  `no_clock_means_stop` for the clockless command's own answer.
- `no_clock_means_stop` (2): "such a command is answered at all (the answer
  is not silence) exactly when …".
- `refreshed_shape_has_the_positions_handed_over` (1): "each, after rounding
  to whole millimetres, at most 999997 mm from the robot's origin along both
  axes"; the later sentence on the limit removed.
- `points_tested_are_the_scans_valid_readings`: "In three further cases
  there is a list and it is empty".
- `unusable_scan_data_for_one_command`: "if the scanner is enabled with a
  time limit above 0, and one of these holds: no scan is stored; the stored
  scan is older than the time limit …; the command hands over no positions,
  or not exactly one for each reading of the stored scan …".
- `ordinary_number_means_neither_infinite_nor_not_a_number`: the bracket
  says "for a pattern without its sign bit: the size the program reads from
  it, F64.mant times 2 to the power F64.shift, is twice the specs' own
  reading, magVal".
- `which_values_are_refused`: "signed 32-bit whole number"; the 999.999 m
  example deleted.
- `request_data_is_read_as_written`: "(Call.events, which
  running_program_answers_as_described uses through describedState and
  Request.told in SPEC/DEFS/CollisionMonitor/Fast.lean)".

`PROVED.md`: the rows for `answer_rule`, `stop_for_one_command`,
`clear_surroundings_for_one_command`, the approach-zones file, and the
sentence on runs with clockless commands follow the docstrings. The row for
`never_speeds_up_for_one_event` is untouched (point 21). `specs.csv`
regenerated (16 rows).

**Checked.** `scripts/build_all.sh --skip-ros --skip-playground`: build,
`specs.csv` matches, spec graph up to date, axioms ok for 62 specs. Counts
unchanged: 62 primary (9 promoted), 204 parts, 177 secondary. No C++
changed; the ROS tests were not run.

## Independent check of the new wording

**Status:** done on 10 December 2026. A fresh agent, reading only (the diff,
the Lean statements, `SPEC/DEFS`, the node); no build, no mutation tests,
not given this log or the review.

**Result.** The 16 docstring edits hold against their Lean statements; every
new pointer delivers; the two sentences marked as read from the C++ code
match the node (`on_cmd`, `publish_polygons`); nothing relies on the bracket
deleted from `zone_is_triggered_exactly_when`. Two findings, both in
`PROVED.md`, both valid and fixed:

| Where | Finding | Fix |
|---|---|---|
| The paragraph on the collision monitor's link | "relates the answer … to its answer": the Lean equates only the speed decision and the acknowledgement, and the docstring says the status message is not covered. | "relates the speed answer … to its speed answer after the ordinary run that stands for it (the status message is not covered)". |
| The `answer_rule` row | The sentence about the other three components is a C++ fact without the "not proved" marker the docstring has. | "read from the C++ code, not proved: the node sends the other three components as zero". |

## Not taken up

- The review's "most consequential residual assumption": a shim that drops a
  zero-velocity publication leaves every theorem true. That is the trust
  boundary `PROVED.md` and `FROM_THEOREMS_TO_CODE.md` already state; the
  review proposes no change for it.
