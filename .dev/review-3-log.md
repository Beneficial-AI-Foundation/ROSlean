# Review 3: log of findings, rulings and changes

Working through `.dev/review-3-ROSlean.md` (review of commit `1a46a16`, 60
specs, prompt `veriapp-spec-checklist-review-prompt.md`) on branch
`review-2-gaps`. Same form as `review-2-log.md`; the rules of
`spec-fix-checklist.md` apply.

The review's result: 57 accept, 2 accept with minor changes, 1 change the
written spec, 3 gaps, 2 proposed new specs. No Lean statement was found
wrong.

**Decision (user, 10 December 2026):** after my check of each finding
against the repository, "Yes, all of it": apply the wording fixes and add
both new specs, as I recommended.

## Findings, and whether I agree

| # | Finding | Checked how | Ruling |
|---|---|---|---|
| 1 | `answer_rule`: the English says "the triggered slowdown zone with the strongest slowdown" and "the smallest factor of all zones"; with a 0.5 slowdown zone and a 0.3 approach estimate the two clauses disagree. The stop clauses omit "switched on, ordinary numbers, usable scan". | Read `IsBestSlowdown`, `IsBestApproach`, `NoSlowdown`, `IsFirstStop`, `SourceInvalid` (SPEC/DEFS/CollisionMonitor/Basic.lean): both "best" predicates compare with every zone of either kind and require a factor below 1; conjuncts 4 and 5 carry the phase and the ordinary-numbers condition. | Valid. English only. |
| 2 | `lock_blocks_weaker_sources`: "below the lock's" hides the cap at 255 (a lock set to 300 does not block a source set to 260). | The Lean compares `hi.priority < hj.priority` on the configuration, which holds the capped values. | Valid, minor. |
| 3 | `stronger_fresh_source_wins`: the same for "higher priority". | The same. | Valid, minor. The review's pointer to `out_of_range_settings_behavior` (5) covers only an earlier source without a time limit, so the new sentence does not cite it. |
| 4 | Header of `Stability/CollisionMonitorBadInput.lean`: "it never lets broken input loosen its decision" is contradicted by a scan whose range limit is 'not a number' (no reading is valid, so no obstacle is seen). | `what_a_valid_reading_is` in the same file requires both limits not to be 'not a number'; `COMPARISON.md` records the behaviour as the same as upstream. | Valid. |
| 5 | Gap: the scale of stored numbers is unpinned (a wrong `F32.bias` halves every corner and keeps every spec true). | This is the disclosure chosen in review 2, group 3 ("read from the code, not proved"). The proposed anchor is five evaluated examples, not a rewrite of specs on bit patterns. Proved here by `decide +kernel`. | Valid. Add the anchor, on the functions the primary specs use. |
| 6 | Gap: nothing says which settings are accepted (a `Builder.error` that refuses every set with a zone keeps every spec true; the robot never moves). | Left out on purpose in review 2, group 6 (refusing too much is safe). The proposed statement is `cmOk_iff`, already a secondary spec. | Valid. Add it. |
| 7 | Gap: a scan with a broken range limit hides every obstacle. | Finding 4. | No new spec; the header says it. |

## What changed

**Wording (no Lean statement changed).**

- `answer_rule`: rewritten as five numbered clauses, one per conjunct, with
  "the situation" defined once (switched on, ordinary numbers, the scan data
  gives a list of obstacle points). Slowed: a triggered slowdown zone whose
  factor is below 1, no zone of either kind demands a smaller factor, no
  earlier zone demands the same. Limited: the same for an approach zone.
  Stop for unusable scan data: switched on, ordinary numbers, the scanner
  enabled with a time limit above 0, and no scan, a scan too old, or not one
  position per reading. Pointers for "list of points", "triggered",
  "demands", "below 1" and "ordinary numbers".
  Differences from the review's text: "the scanner check is on" is written
  out as in `SourceInvalid`; "usable scan data" is "gives a list of
  obstacle points (also an empty one)".
- `lock_blocks_weaker_sources`, `stronger_fresh_source_wins`: one sentence
  each that priorities are those in use, capped at 255, with what follows
  for values set above 255 and the spec that proves the cap.
- Header of `CollisionMonitorBadInput.lean`: the sentence is replaced by the
  caveat about a range limit that is 'not a number', with a pointer to
  `what_a_valid_reading_is`.

**New primary spec `settings_are_accepted_exactly_when`** (Stability,
bad-input file; 2 parts).

- (1) Fresh settings have no zones and nothing on record: no refused time
  limit, no corner given to no polygon, the scanner not set
  (`fresh_settings_records`, by `rfl`).
- (2) A monitor created from any settings counts as acceptable exactly when
  the four records are clear (and the scanner set) and every zone is
  unmarked and passes the zone checks (`accepted_exactly_when`, which is
  `cmOk_iff` under a name of its own: one wrapper per library theorem).
- Part (1) is not in the review's proposal. Without it the iff is about
  fields that nothing ties to fresh settings: `settings_are_recorded_as_given`
  (1) gives only the configuration of fresh settings and the error code 5.
  With it the chain is: fresh records (this spec (1)); accepted requests
  leave the records alone and add unmarked zones
  (`settings_are_recorded_as_given` (2) to (4), (6) to (8)); acceptance from
  the records (this spec (2)).
- The docstring names the four fields and the mark and where they are
  defined, and says that which record a refused request sets is read from
  the code (that it ends in refusal is `bad_settings_are_never_accepted`).
  It has no sentence "so from fresh settings …": no conjunct states the
  chain as one statement.
- `bad_settings_are_never_accepted` (4) is now one direction of part (2).
  Left in place: that spec was accepted as it is.

**New primary spec `one_is_read_as_1000_mm_and_1000000000_ns`** (Correctness,
number-formats file; 1 part, `one_is_read_at_scale`, by `decide +kernel`).

- Five examples: the patterns of 1 and −1 are read as 1000 mm and −1000 mm
  by `vertexOfRaw` (32-bit), `scanPointMm` and `vertexPointMm` (64-bit); the
  pattern of 1 is a radius of 1001 mm and a time limit of 1000000000 ns.
- Differences from the review's proposal: stated on `vertexOfRaw`,
  `scanPointMm` and `vertexPointMm`, the functions the primary specs speak
  of, instead of `vertexMm`, `coordMm` and `vertexCoordMm` (review 2, G7-7);
  both signs in each position example. The name says what the Lean says
  (the review's `one_metre_is_1000_mm` names a unit the Lean does not have).
- The docstring says what is not proved (that these are the standard's
  patterns of 1 and −1; metres and seconds), what the spec is for, and that
  it fixes the conversions at these five inputs only.
- This partly revisits the decision of review 2, group 3 (no numerical
  detail in the specs; disclose). The disclosures in the other specs stay.

**Generated files and documents.** `specs.csv`, `dependencies.json`,
`DEPENDENCY_GRAPH.md`/`.dot`; `PROVED.md` (62 specs; 17 and 45; the rows for
the two files and for the two mux specs); `SRC/LEAN/README.md`;
`docs/collision_monitor/THEOREMS.md` (rows for the three new library
theorems; "eleven specs" of the decision file, which said "ten").

**Counts.** 62 primary specs (9 promoted), 204 parts, 177 secondary specs.

**Checked.** `scripts/build_all.sh --skip-ros --skip-playground`: build,
`specs.csv`, axioms ok for 62 specs. (Its spec-graph step compares
`dependencies.json` with the last commit, so it reports a difference until
this is committed; regenerating the file twice gives the same file.) No C++
changed; the ROS tests were not run again.

**Program functions and fields left in the new statements, and where each is
stated.** `cmNew`: `settings_are_recorded_as_given` (10). `cmOk`: stated
by this spec, on `cmNew b`, which is where it is used.
`builderNew`: this spec (1) and `settings_are_recorded_as_given` (1). The
fields `sourceErr`, `stopPubBad`, `sourceSet`, `stray` and the zone mark:
named in the docstring with their file; what accepted requests do to them:
`settings_are_recorded_as_given`; what refused requests do: read from the
code (disclosed). `Zone.ok`: `bad_settings_are_never_accepted` (6).
`vertexOfRaw`, `scanPointMm`, `vertexPointMm`, `radiusMm`:
`rounding_errors_are_small_and_cautious`. `timeoutNs`:
`accepted_time_limit_is_used_as_given`.

## Independent review of these changes

**Status:** done on 10 December 2026. A fresh agent on a frozen copy of the
working tree, given the diff and the changed specs, not this log or the
reviews. At the user's request ("just checking your corrections") it was
told to stop its mutation tests part way; what it had finished is included.

**Verdict of the reviewer.** No critical or high finding. The Lean of the
two new specs says what their numbered claims say; the wrappers use the
standard axioms only; every pointer delivers; the counts agree with
`specs.csv` and `dependencies.json` except one; the header caveat is true
(evaluated: a scan with a range limit of 'not a number' gives 'pass' where
the same scan with a limit of 10 gives a stop). For `answer_rule` it
evaluated: a triggered 0.5 slowdown with an approach estimate of 0.25 gives
the approach limit; a tie goes to the earlier zone; a slowdown factor of 1
or 2 gives pass; a zero command passes and is held back after the
stop-repeat time.

| # | Finding | Ruling | What was done |
|---|---|---|---|
| R3-1 (medium) | The anchor fixes the reading only at 1 and −1. Two mutants pass all 62 specs: `F32.shift` wrong for every exponent except those of 0 and 1 (2.0 is read as 4000 mm); `F64.neg` true only for the pattern of −1 (−2.0 is read as +2000 mm). The docstring says "these five inputs only", but `PROVED.md` and the file header said the example "fixes the scale". | Valid. The wording is fixed. The statements that would close it are numerical detail of the kind the user declined in review 2, group 3, so they are not added without a decision. | `PROVED.md`, the header and the section title say "checks the scale at the value 1"; the docstring adds that a reading right at 1 and −1 and wrong elsewhere is not excluded. See "For the user to confirm". |
| R3-2 | `answer_rule` (2), (3): "smaller factor" compares bit patterns (a slowdown factor of −0.5 is not "smaller" than 0.5). | Valid. | Sentence added: factors are compared as stored patterns; negative, minus zero, infinity and 'not a number' count as above 1, with the two specs that say so. |
| R3-3 | `answer_rule` (5): a command that hands over no positions at all gets the stop even for a stored scan without readings. | Valid. | "…or the command hands over no positions, or not exactly one for each reading of the stored scan". |
| R3-4 | `answer_rule`: "(nothing is sent)": a status message can still be sent while the speed decision is held back. | Valid; the wording is older than this rewrite. | "(no speed decision is sent; a status message may still be: `answer_for_one_command` (3))". |
| R3-5 | `answer_rule`: no pointer for the zones as they are for this command, for "zero speed", for the record behind "called for continuously". | Valid. | Pointers to `zones_tested_are_the_configured_zones`, `zero_means_plus_or_minus_zero`, `answer_for_one_command` (6) and (4); each opened and checked. |
| R3-6 | `stronger_fresh_source_wins`: "the earlier one wins" is more than the Lean (the later one is not passed on). | Valid. | Reworded so; `PROVED.md` row likewise. |
| R3-7 | `settings_are_accepted_exactly_when`: (5) of the refused-settings spec was cited for "ends in refusal" but states a mark, which the next sentence called unproved. | Valid. | "(1), (2)" for refusal; "(5)" for the mark of a polygon with a refused corner; "otherwise read from the code". |
| R3-8 | `DEPENDENCY_GRAPH.md`: "51 of them are used by no other spec" is stale. | Valid. | 53. |

**Reviewer's results that needed no change.**

- Mutants killed only by the anchor (the other 61 specs stay proved):
  `F64.bias` off by one with the fast path adjusted, `F32.bias` 149,
  `F32.mant` without its leading bit, `F32.mant` × 1000, the 32-bit corner
  sign always positive, `F64.neg` always false. So the anchor does what it
  is there for.
- `Builder.error` refusing every set with a zone is killed only by part (2)
  of the new acceptance spec; `builderNew` with `stray := true` by its part
  (1) and by `bad_settings_are_never_accepted` (7).
- Part (1) of the acceptance spec follows from part (2) with four parts of
  two other specs (the reviewer proved it). Redundant, harmless; kept,
  because the docstring's chain starts from it.
- Not run (stopped): 15 further mutants of the builder and 3 of the
  conversions.

**Checked after the fixes.** `lake build ROSlean`; `specs.csv` matches;
axioms ok for 62 specs. Counts unchanged: 62 primary (9 promoted), 204
parts, 177 secondary.

**For the user to confirm.**

- R3-1. The reviewer proved four statements against the program that pin the
  reading of every stored number, not only of 1 (the first is already
  `ordinary_number_means_neither_infinite_nor_not_a_number` (2), without
  its side condition):
  `F64.mant b * 2 ^ F64.shift b = 2 * magVal 52 (b % 2^63)`;
  `F32.mant b * 2 ^ F32.shift b = 2 * magVal 23 (b % 2^31)`;
  `F64.neg b = true ↔ 2^63 ≤ b % 2^64`;
  `F32.neg b = true ↔ 2^31 ≤ b % 2^32`.
  The second fails under the `F32.shift` mutant and the third under the
  `F64.neg` mutant. They are bit-level statements about the program's
  helpers, which the decision of review 2, group 3 kept out of the specs in
  favour of disclosure. With them the anchor and the "read from the code"
  notes on sign and size could go or shrink. Not added.
  **Decision (user, 10 December 2026): leave them out.** The anchor stays
  as a check at the value 1, and the disclosures stay as they are. The
  two surviving mutants (a reading right at 1 and −1 and wrong elsewhere)
  remain possible under the 62 specs; the docstring of the anchor, its file
  header and `PROVED.md` say so.

## Not taken up

- The review's question: the upstream sources are not in the repository, so
  port fidelity was not checked by it.
- The secondary specs were outside the review's scope.
