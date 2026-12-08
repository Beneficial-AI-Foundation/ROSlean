# Specs: decide which of the 75 primary specs to demote or delete

A proposal for a decision, with a candidate list. Nothing here is applied. Written on 2026-12-08 from a read-only audit by a helper agent; it is self-contained so that another session can start from it.

## Why

`SRC/LEAN/SPEC/SPECS_FOR_HUMANS/` holds 75 primary specs, the statements a human reader is meant to read (`specs.csv`, `PROVED.md`). Many are corollaries or special cases of others, or are about internal plumbing. A shorter list is easier to read and review. The audit found 9 high-confidence and 16 medium-confidence candidates, which would take the list to 66 or to 50.

## What "remove" can mean, and a constraint

- **Demote (A):** move the spec to `SPEC/SECONDARY_SPECS/` and its proof to `PROOF/ROSlean/Verified/Secondary/`. It stays proved; it leaves `specs.csv`.
- **Delete (B):** remove the statement and its `Proved` theorem.

`scripts/SpecGraph.lean` (around lines 166-167) reports a problem when a spec that no other spec uses is marked SECONDARY: "no other spec uses it, so it is PRIMARY, but it is marked SECONDARY". So today:

- a spec that other proofs use can only be demoted (A);
- a spec that nothing uses can only be deleted (B) or kept, unless the script gains a third class.

Rows marked **A\*** below need that script change before they can be demoted.

## How the audit was done, and what was verified

- The agent read all 75 Lean statements, `SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md`, and the proof bodies of the theorems named below. "Used by" comes from the committed graph.
- For every B row it grepped that the underlying library theorem is not referenced outside `Verified/`, except where noted.
- It did **not** run `lake build` or the graph script.
- Spot-checked afterwards in the sources by the main session, and found to hold: the `SpecGraph.lean` constraint above; that `answer_rule` has no clause for `approach`; that `settings_keep_their_order` has no clause for adding a lock. Everything else is the agent's reading and has not been checked a second time.

File abbreviations: TM = `Correctness/TwistMux.lean`, D = `Correctness/CollisionMonitorDecision.lean`, SD = `Correctness/CollisionMonitorScanData.lean`, NF = `Correctness/CollisionMonitorNumberFormats.lean`, RP = `Correctness/CollisionMonitorRunningProgram.lean`, BI = `Stability/CollisionMonitorBadInput.lean`.

## Candidates

### High confidence (9)

| Lean name | File | Rec. | Reason | Used by |
| --- | --- | --- | --- | --- |
| `never_speeds_up_for_one_event` | D | A | Same conclusion as part 1 of `monitor_never_speeds_the_robot_up`, which already quantifies over any start state; taking `es = [e]` gives this spec. | `monitor_never_speeds_the_robot_up` |
| `strongest_fresh_source_gets_through` | TM | A | The "if" half of `forwarding_rule_for_one_command`; the proof is `(forward_iff ..).mpr ⟨…⟩`. `forwarding_rule` gives the same from start-up. | `stale_source_never_blocks` |
| `passed_on_command_respects_priorities_and_locks` | TM | A | The "only if" half of the same iff, split into four bullets, plus "a lock message is never forwarded". | `forwarding_rule_at_every_moment`, `lock_blocks_weaker_sources`, `emergency_lock_blocks_everything`, `stronger_fresh_source_wins`, `silent_lock_blocks_in_any_situation` |
| `silent_lock_blocks_in_any_situation` | TM | A | Part 2 is the any-state twin of `lock_blocks_weaker_sources` part 2. Part 1 is a fact about the internal function `lockActive`. | `lock_blocks_weaker_sources` |
| `more_obstacle_points_never_lift_a_stop` | D | A | Near-duplicate of `more_obstacles_never_relax_the_answer`. Both are about the pure function `zonesAction`, so there is no "situation" to generalise over; part 1 of the kept spec is a one-line special case of part 2 here. Only loss for readers: "names that zone or an earlier one". | `more_obstacles_never_relax_the_answer` |
| `unusable_scan_data_for_one_command` | SD | A | Parts 2 and 3 are one-line instantiations of part 1, and part 1 is clause 4 of `answer_rule` plus the hold-back clause. The two whole-run specs say the same in observable terms. | `old_or_missing_scan_means_stop`, `missing_positions_mean_stop` |
| `zone_named_in_the_answer_is_unique` | D | B | Uniqueness of the spec predicates `IsFirstStop` / `IsBestSlowdown`: a sanity check on the wording of the rule, not on the software. `answer_rule` equates each predicate with one function value, so uniqueness is already forced where it matters. | nothing (`.unique` is used inside `Basic.lean`, so keep the library lemma) |
| `answer_has_a_speed_part_and_a_status_part` | D | B | Part 1 says an output equals `.answer` of its own two projections; part 2 is bookkeeping of `prevReport`. Both proofs are `rw [step_cmd]; rfl`. | nothing |
| `time_limit_includes_its_last_instant` | TM | B | Unfolds the internal `inputLive` (proof: `rw [inputLive_iff]; omega`). The inclusive boundary is already explicit in `forwarding_rule` (`t ≤ lastInputStamp k es 0 + hk.timeout`). | nothing |

### Medium confidence (16)

| Lean name | File | Rec. | Reason | Used by |
| --- | --- | --- | --- | --- |
| `forwarding_rule_at_every_moment` | TM | B | `forwarding_rule_for_one_command` indexed by position in the output list. Stated with `lockActive` / `inputLive`, so less readable than `forwarding_rule`. | nothing |
| `stale_source_never_blocks` | TM | B | Sits under "whole runs" but is an any-state statement: `strongest_fresh_source_gets_through` with "not fresh" unfolded. It is the "if" half of `forwarding_rule`. | nothing |
| `forwarding_rule_for_one_command` | TM | A | `forwarding_rule` is the self-contained statement in terms of message history. This one adds only unreachable states and needs two code functions to read. | 4 primary specs |
| `clear_surroundings_for_one_command` | D | A | Part 2 is part 1 plus `simp`. Both follow from `answer_rule` clause 1. The whole-run twin is what an operator reads. | `clear_surroundings_mean_unchanged_command` |
| `stop_for_one_command` | D | A | Part 2 is an instance of `answer_for_one_command`; part 1 is `answer_rule` clause 3 plus "a first triggered stop zone exists". See "Risks". | `obstacle_in_stop_zone_means_stop`, `unusable_scan_data_for_one_command` |
| `slowdown_is_strong_enough_for_one_command` | D | A | Part 1 is a one-line special case of part 2. Overlaps `slowdown_is_strong_enough_for_every_zone`. See "Pairs". | `slowdown_is_strong_enough_for_every_zone` and three approach-zone specs |
| `stop_beats_slowdown` | D | B | Immediate from `answer_rule` clauses 1-2 (`NoStop` fails). Weaker than the rule: it does not exclude an `.approach` answer. | nothing |
| `non_numeric_command_leaves_no_trace` | BI | B | Three rewrites from `non_numeric_command_is_dropped`, which already says "state unchanged, nothing sent". | nothing |
| `answer_depends_only_on_obstacle_points` | D | B | Non-interference of raw scan fields. `faulty_readings_are_ignored` part 1 is the reader-facing version of the same idea. | nothing |
| `latest_scan_is_the_one_used` | SD | B (or A\*) | Two lemmas about `lastScan`, a definition in `SPEC/DEFS`, not about the monitor. The link to the monitor's state (`run_scan`) is secondary. | nothing |
| `zone_that_needs_no_points` | D | B (or A\*) | One `simp` unfolding of `Zone.triggered` for the empty list. The general `triggered_iff` is secondary, so only this corner case is primary. | nothing |
| `comparisons_follow_the_standard` | NF | B (or A\*) | `F32.le` is used in exactly one place (`validBeam`), and `what_a_valid_reading_is` already states that in terms of real values and NaN. | nothing |
| `each_request_is_one_described_event` | RP | A\* | Per-call plumbing: lifecycle codes, phase codes, `kindOf` codes, `foldl apply`. The end-to-end guarantee is `running_program_answers_as_described`. Still useful as an interface contract for the C++ shim, so not B. | nothing |
| `data_survives_the_handover` | RP | A\* | Byte packing: decode is a left inverse of a spec-side encoder. The real packing is done by unverified C++. | nothing |
| `positions_are_matched_to_readings_one_to_one` | RP | A\* | Byte-size form of "one position per reading". The model-level fact is in `faulty_readings_are_ignored` part 3. | nothing |
| `raw_data_is_read_safely` | BI | A\* | Three of four parts are width facts about decoded bytes. Only "an unknown lifecycle code changes nothing" is user-visible, and could move into `silent_unless_switched_on` or `bad_settings_are_never_accepted`. | nothing |

### Low confidence (not counted in the totals)

- `stronger_fresh_source_wins` (TM, B): contrapositive of condition 3 of `forwarding_rule`. Left in because the section "Consequences worth knowing" is deliberately didactic.
- `rounding_errors_are_small_and_cautious` (`CollisionMonitorGeometry.lean`, A\*): its own section header calls it what "the guarantees above build on", but it is the only place a reader learns how much larger a zone gets (under 2 mm radius, under 1 mm position).

## Pairs and groups: which one to keep

- **`forwarding_rule` / `forwarding_rule_for_one_command` / `forwarding_rule_at_every_moment`**: keep `forwarding_rule`. It is the only one of the three that needs no internal function to read.
- **`lock_blocks_weaker_sources` / `silent_lock_blocks_in_any_situation`**: keep the first; it covers both the "on" and the "silent" case in terms of history.
- **`monitor_never_speeds_the_robot_up` / `never_speeds_up_for_one_event`**: keep the first. It strictly contains the second and adds the bit-level meaning of "below 1".
- **`more_obstacles_never_relax_the_answer` / `more_obstacle_points_never_lift_a_stop`**: keep the first; it has the scan-level clause.
- **`slowdown_is_strong_enough_for_every_zone` / `…_for_one_command`**: the closest call. The one-command spec is the more general (any zone demand, including approach zones and zones shaped by messages); the whole-run part covers only fixed-shape slowdown zones. The agent would keep `…_for_every_zone` for the reader; keeping the one-command spec and dropping the other is defensible.
- **`obstacle_in_stop_zone_means_stop` / `stop_for_one_command`** and **`clear_surroundings_mean_unchanged_command` / `clear_surroundings_for_one_command`**: keep the whole-run ones; they are stated in observable terms.
- **`old_or_missing_scan_means_stop` + `missing_positions_mean_stop` / `unusable_scan_data_for_one_command`**: keep the two whole-run ones.
- **`non_numeric_command_leaves_no_trace` / `non_numeric_command_is_dropped`**: keep the promoted one-command spec. It is shorter, strictly stronger, used by about ten proofs, and symmetric with `command_while_switched_off_is_dropped`.
- **`comparisons_follow_the_standard` / `what_a_valid_reading_is`**: keep the second.

## Examined and kept

- `answer_for_one_command` (promoted): not subsumed by `answer_rule`. It is the only primary spec that says when nothing is sent, when a status report is sent, and that covers the `.approach` answer.
- `command_while_switched_off_is_dropped`, `non_numeric_command_is_dropped` (promoted): one line each, and they state "state unchanged", which the whole-run specs do not.
- `lock_blocks_weaker_sources`, `emergency_lock_blocks_everything`: corollaries of the rule, but they are the safety properties people look up by name; the second carries the "strictly above / 255" caveat.
- Caveats, all kept: `with_the_check_off_scan_data_never_causes_a_stop`, `zone_without_shape_never_acts`, `approach_zone_without_shape_never_acts`. The two "without shape" specs do not overlap: the first covers stop and slowdown answers and reports, the second covers `.approach`.
- Ties to the compiled program, all kept: `running_program_follows_the_rule`, `running_program_answers_as_described`, and `settings_keep_their_order` / `settings_are_recorded_as_given`, which make `b.cfg` mean "what was configured".
- `skipping_unneeded_work_changes_nothing`: looks like plumbing, but the C++ node really skips work based on it.
- `shape_request_reports_what_happened`: the accepted/unusable flags are not covered by the main refinement spec.
- `without_approach_zones_estimates_are_irrelevant`: unverified input provably has no effect when no approach zone is configured.
- `clockless_commands_do_not_escape_the_other_guarantees`: part 1 is what makes the whole-run specs apply to runs with clockless commands. Part 2 (the state is unreachable) is only motivation.
- `movement_is_never_held_back`, `zero_speed_is_repeated_for_the_stop_repeat_time`: each has a one-liner part, but the other part is a real trace proof.
- `zero_means_plus_or_minus_zero`, `ordinary_number_means_neither_infinite_nor_not_a_number`: they give meaning to "zero command" and "ordinary numbers" in the rule.
- `far_away_points_change_nothing`, `which_values_are_refused`, `faulty_readings_are_ignored`, `what_a_valid_reading_is`, `first_command_after_switching_on_is_answered`, `unusable_shape_means_stop`, the three other approach-zone specs, and the three geometry headline specs: each carries its own guarantee.

## Totals per file

| File | Now | After high | After high + medium |
| --- | ---: | ---: | ---: |
| TwistMux | 13 | 9 | 6 |
| CollisionMonitorDecision | 17 | 13 | 7 |
| CollisionMonitorScanData | 5 | 4 | 3 |
| CollisionMonitorApproachZones | 5 | 5 | 5 |
| CollisionMonitorSwitchingOnAndOff | 6 | 6 | 6 |
| CollisionMonitorRepeatedStops | 5 | 5 | 5 |
| CollisionMonitorGeometry | 4 | 4 | 4 |
| CollisionMonitorNumberFormats | 3 | 3 | 2 |
| CollisionMonitorRunningProgram | 7 | 7 | 4 |
| Stability/CollisionMonitorBadInput | 9 | 9 | 7 |
| Stability/TwistMuxSettings | 1 | 1 | 1 |
| **Total** | **75** | **66** | **50** |

Promoted specs remaining: 7 of 13 after high; 3 of 13 after high + medium (`answer_for_one_command` and the two "dropped" specs).

## Risks

- **Demoting two specs narrows what the human list says.** The whole-run twins of `stop_for_one_command` and `slowdown_is_strong_enough_for_one_command` assume `z.shape = .fixed sh`; the one-command versions also cover zones shaped by messages. After demotion that case rests on `answer_rule` clause 3 alone. This is why both are medium, not high.
- **"Follows from `answer_rule`" is a reading, not a derivation.** For `stop_for_one_command`, `clear_surroundings_for_one_command` and `stop_beats_slowdown` the agent read the statements and `NoStop` / `NoSlowdown` / `IsFirstStop`. The actual proofs go through secondary `evaluate_eq_*_iff` lemmas; nobody wrote the derivation in Lean.
- **References outside `SRC/LEAN` were not checked.** `PROVED.md` and `specs.csv` name specs, and `docs/`, `site/`, `twist_mux.md` and the test scripts may.
- **Whether integrators want the per-call and byte-level specs in RP as interface documentation** is the owner's call; hence A\*, not B.

## Gaps found on the way (separate from pruning)

Verified by reading the Lean:

- **`answer_rule` has no clause for the `.approach` answer**, although its English says the answer "follows one exact rule". Only `answer_for_one_command` (via `evaluate`) covers approach. (Spot-checked: no mention of approach in the statement.)
- **`settings_keep_their_order` has a clause for `builderAddInput` but none for `builderAddLock`**, which exists in `SRC/LEAN/CODE/ROSleanCore/FFI.lean`, although the English says "sources and locks". (Spot-checked.)
- **`shape_message_changes_only_its_own_zone` part 3 is a pure `List.set` fact** and does not mention `step`. The English sentence "an accepted one replaces the shape of its own zone" is really backed by secondary `step_shape_of_accepted` and by `shape_request_reports_what_happened`. Parts 3-5 could move to secondary.
- **`stale_source_never_blocks` and `emergency_lock_blocks_everything` are in the whole-run section but are stated for an arbitrary state `st`.**
- Plumbing clauses inside specs that would be kept, which could be trimmed if specs are split:
  - `ordinary_number_means_…` part 2: the English itself says "the two ways the proofs read the size of a stored number agree".
  - `after_the_clock_returns` parts 2-3: preservation of `Inv` and of FFI fields.
  - `clockless_commands_…` part 2.
  - `polygon_edge_is_covered_by_a_safety_margin` part 4: an instance of part 3 with `ex = id`.
  - `missing_positions_mean_stop` parts 2-3: one-liners from `no_transform`.

## Decisions needed before any work

1. Apply the high-confidence set only, high + medium, or a hand-picked subset?
2. For the A\* rows: add a third class to `scripts/SpecGraph.lean` (proved, used by nothing, not for human readers), delete those specs, or keep them primary?
3. The slowdown pair: keep the whole-run spec or the one-command spec?
4. Fix the two gaps (`answer_rule` and approach; `settings_keep_their_order` and locks) as part of this, or separately? Both need new proofs, not only moves.

## Doing it

For each spec demoted: move the `def` to the matching file under `SPEC/SECONDARY_SPECS/`, change its docstring to `SECONDARY SPEC:`, move its `Proved` theorem to `PROOF/ROSlean/Verified/Secondary/`, and fix imports. For each deleted: remove both, and keep library lemmas that other proofs use. Then, from `SRC/LEAN`:

```sh
lake build
lake env lean --run ../../scripts/SpecGraph.lean      # rewrites SPEC/dependencies.json and the graph
python3 ../../scripts/specs_csv.py                    # run at the repository root: rewrites specs.csv
python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean
```

Texts to update by hand: the counts "75 / 188 / 13 / 12" in `SRC/LEAN/README.md`, the two folder READMEs under `SPECS_FOR_HUMANS/` and `DEPENDENCY_GRAPH.md`; the "One command at a time" section headers in the spec files; the spec counts and names in `PROVED.md`; and any spec names found by grep in `docs/`, `site/` and `twist_mux.md`.

## Done when

- The decisions above are recorded here.
- `scripts/build_all.sh --skip-ros --skip-playground` passes.
- `PROVED.md` and the READMEs state the new counts, and no document names a spec that no longer exists.

## Decisions and outcome (2026-12-08)

Decided by the owner on a worksheet built from this list, with one change of principle: where two specs say the same thing, the shorter or more general statement stays, even where the audit above preferred the whole-run one. The list went from 75 primary specs to 50, and from 204 secondary specs to 191.

- **Deleted (22):** `zone_named_in_the_answer_is_unique`, `answer_has_a_speed_part_and_a_status_part`, `time_limit_includes_its_last_instant`, `monitor_never_speeds_the_robot_up`, `obstacle_in_stop_zone_means_stop`, `clear_surroundings_mean_unchanged_command`, `slowdown_is_strong_enough_for_every_zone`, `old_or_missing_scan_means_stop`, `missing_positions_mean_stop`, `more_obstacles_never_relax_the_answer`, `forwarding_rule_at_every_moment`, `stale_source_never_blocks`, `stop_beats_slowdown`, `non_numeric_command_leaves_no_trace`, `answer_depends_only_on_obstacle_points`, `latest_scan_is_the_one_used`, `zone_that_needs_no_points`, `comparisons_follow_the_standard`, `each_request_is_one_described_event`, `data_survives_the_handover`, `positions_are_matched_to_readings_one_to_one`, `raw_data_is_read_safely`.
- **Kept, against the audit:** the six one-command specs `never_speeds_up_for_one_event`, `stop_for_one_command`, `clear_surroundings_for_one_command`, `slowdown_is_strong_enough_for_one_command`, `unusable_scan_data_for_one_command`, `more_obstacle_points_never_lift_a_stop`. Their whole-run twins are the ones deleted.
- **Demoted to secondary (3):** `forwarding_rule_for_one_command`, `passed_on_command_respects_priorities_and_locks`, `silent_lock_blocks_in_any_situation`.
- **Deleted instead of demoted (1):** `strongest_fresh_source_gets_through`. Its only user was `stale_source_never_blocks`, so after that deletion the graph script would not accept it as secondary.
- **Promoted (1):** the secondary `lt_one_iff` became the primary `below_one_means_from_zero_up_to_one` in `CollisionMonitorNumberFormats.lean`. With `monitor_never_speeds_the_robot_up` gone it is where a reader learns what a factor "below 1" means as a number.
- **Secondary specs deleted because nothing uses them any more (16):** `decodeBeams_length`, `decodePairs_length`, `getElem_decodeBeams`, `getElem_decodePairs`, `lifecycleEvent_eq_none`, `pairAt_encodePairs`, `parseZoneVerts_flatMap`, `u32At_encodeRanges`, `takePairs_flatMap`, `leNat_leBytes`, `lastScan_append`, `le_iff_of_nonneg`, `liveConfig_of_fixed`, `run_sourcePoints_eq_some_iff`, `run_scan`, and `strongest_fresh_source_gets_through` above. The theorems stay in the proof library; only the spec statements and their `Proved` wrappers are gone.
- **No third class** was added to `scripts/SpecGraph.lean`.
- **Gaps:** `answer_rule` now has a clause for `.approach`, and `settings_keep_their_order` one for `builderAddLock`. The other gaps listed above are open.
- **Not done:** `run_phase` and `run_scan` were not promoted as bridge specs (left undecided), so no primary spec states that what the monitor remembers matches the message history.
