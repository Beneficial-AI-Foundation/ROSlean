# Spec review: ROSlean, the 60 specs named in specs.csv

```text
SPEC ACCEPTANCE SCORE: 98%   (59 points / 60 specs)
KIND: veriapp   (specs about: Lean code that runs)
Verdicts: 57 ACCEPT · 2 ACCEPT WITH MINOR CHANGES · 0 CHANGE LEAN SPEC · 1 CHANGE WRITTEN SPEC · 0 REJECT · 0 NOT REVIEWED
⚠ WARNING: The Lean specs under SPEC/SECONDARY_SPECS are outside this run's scope and were not reviewed.
```

Commit 1a46a163f6997020a4c551ff3d0593ff6deb2869, reviewed 2026-12-10. 60 of 60 in-scope specs reviewed. Lean checks: run by me on Lean v4.37.0-rc1.
Proofs: 60 of 60 in-scope specs have a proof; axioms beyond propext, Classical.choice, Quot.sound: none.

Review prompt: `veriapp-spec-checklist-review-prompt.md`. Scope chosen by the user: the specs named in specs.csv; the secondary specs were read only to judge them.

**Pre-review checklist**

- [x] Lean specs are about: Lean code that runs, for both the twist mux and the collision monitor; the logic is in `SRC/LEAN/CODE/ROSleanCore/` (40 `@[export]` functions, no `extern` or `opaque`), linked into C++ ROS 2 shims.
- [x] Written specs found: the spec docstrings, identical to specs.csv column 3 for all 60 [MC]; independent prose in `PROVED.md` and `docs/`.
- [x] Lean specs found: 60 `def … : Prop` in `SRC/LEAN/SPEC/SPECS_FOR_HUMANS/{Stability,Correctness}/`, each proved by a theorem of exactly that type [MC].

**How to read this:** ACCEPT means the Lean says what the English says and the property is worth having. ACCEPT WITH MINOR CHANGES means a small fix that does not change the claim. CHANGE LEAN SPEC means the Lean does not deliver what the English promises. CHANGE WRITTEN SPEC means the English does not describe what the Lean proves. REJECT means the spec should be removed. **Gap** marks something a user would reasonably expect that no spec covers. Evidence: [MC] machine-checked, [D] demonstrated, [A] argued.

## Summary

The specs pin down the mux's forwarding rule and the collision monitor's answer to every command, and tie both to the exported calls the nodes make, after any set-up and any request history. Specs stated on the description (`step`, `evaluate`) were judged together with their bridges, `running_program_follows_the_rule` and `running_program_answers_as_described`, which carry them to the exported functions. What the specs do not pin is how stored floating-point numbers are read: each affected docstring says this is "read from the code, not proved", so a wrong scale constant would leave every theorem true. The C++ shim (transforms, approach estimates, applying the factor) is outside the specs and disclosed as such.

## Verdicts

- **CHANGE WRITTEN SPEC: `answer_rule`.** The English says a command is slowed "exactly when" the zone is the triggered slowdown zone with the strongest slowdown, and limited "exactly when" an approach zone demands the smallest factor of all zones. For a triggered 0.5 slowdown zone and an approach estimate of 0.3 those two clauses give different answers; the program gives the approach limit [MC]. The Lean is right: it compares each kind against every zone and requires a factor below 1, as `what_the_zones_decide` spells out. The stop clauses also omit "switched on, ordinary numbers, usable scan".
- **ACCEPT WITH MINOR CHANGES: `lock_blocks_weaker_sources`.** The Lean compares priorities as in use, capped at 255; the English says only "below the lock's". A lock set to 300 that is on does not block a source set to 260 [MC]. `forwarding_rule` states the cap, but this spec is read on its own in specs.csv.
- **ACCEPT WITH MINOR CHANGES: `stronger_fresh_source_wins`.** Same unclear clause: "higher priority" is the priority in use, so a source set to 300 does not outrank an earlier one set to 260 [A].
- **Accepted:** `out_of_range_settings_behavior`, `bad_settings_are_never_accepted`, `refused_settings_mean_stop`, `which_values_are_refused`, `faulty_readings_are_ignored`, `what_a_valid_reading_is`, `non_numeric_command_is_dropped`, `far_away_points_change_nothing`, `forwarding_rule`, `emergency_lock_blocks_everything`, `running_program_follows_the_rule`, `settings_are_kept_as_given_within_limits`, `zone_is_triggered_exactly_when`, `what_a_zone_demands`, `what_the_zones_decide`, `zones_tested_are_the_configured_zones`, `answer_for_one_command`, `stop_for_one_command`, `never_speeds_up_for_one_event`, `slowdown_is_strong_enough_for_one_command`, `clear_surroundings_for_one_command`, `more_obstacle_points_never_lift_a_stop`, `unusable_scan_data_for_one_command`, `points_tested_are_the_scans_valid_readings`, `scan_changes_only_the_stored_scan`, `with_the_check_off_unusable_scan_data_never_causes_a_stop`, `obstacle_inside_approach_zone_means_stop`, `nonsense_estimate_means_stop`, `estimate_caps_the_speed`, `without_approach_zones_estimates_are_irrelevant`, `approach_zone_without_shape_never_acts`, `silent_unless_switched_on`, `what_the_stage_requests_do`, `first_command_after_switching_on_is_answered`, `command_while_switched_off_is_dropped`, `shape_message_changes_only_its_own_zone`, `refreshed_shape_has_the_positions_handed_over`, `unusable_shape_means_stop`, `zone_without_shape_never_acts`, `zero_speed_is_repeated_for_the_stop_repeat_time`, `movement_is_never_held_back`, `no_clock_means_stop`, `after_the_clock_returns`, `clockless_commands_do_not_escape_the_other_guarantees`, `circle_never_misses_an_obstacle`, `polygon_edge_is_covered_by_a_safety_margin`, `inside_test_is_the_usual_one_plus_the_margin`, `rounding_errors_are_small_and_cautious`, `zero_means_plus_or_minus_zero`, `below_one_means_from_zero_up_to_one`, `ordinary_number_means_neither_infinite_nor_not_a_number`, `running_program_answers_as_described`, `request_data_is_read_as_written`, `shape_request_stores_and_reports_the_shape`, `settings_are_recorded_as_given`, `accepted_time_limit_is_used_as_given`, `skipping_unneeded_work_changes_nothing`

## Gaps

- **Gap: the scale of stored numbers is unpinned (Most damaging).** If `F32.bias` were 151 instead of 150, every configured polygon corner would be read at half its size, and a ±0.5 m stop square would let an obstacle at 0.4 m pass. All 60 statements would stay true, because `val32` follows the same constant [A]. The docstrings disclose this ("of which no part is proved") and the C++ tests compare the conversions with reference values. A one-line anchor spec closes the gross cases (below).
- **Gap: a scan with a broken range limit hides every obstacle.** With `range_min` set to NaN, a reading 0.5 m inside a 1 m stop circle gives "pass" [MC]. This follows upstream and `differences.md` documents it. But the header of `Stability/CollisionMonitorBadInput.lean` says the monitor "never lets broken input loosen its decision", which this contradicts.
- **Gap: nothing says which settings are accepted.** `bad_settings_are_never_accepted` says when settings are refused and that one zone-free set is accepted. `Builder.error` is "read from the code", so a builder that refuses every set with a zone satisfies all 60 specs; the robot would then never move [A]. Safe, but worth one spec (below).

## Questions for you

- The upstream sources of `twist_mux` and `nav2_collision_monitor` are not in the repository. I treated ROSlean as a port whose intended differences are those listed in `docs/*/differences.md`; port fidelity itself is under "Not checked".

## Replacement text

**`answer_rule`** (written spec): The monitor's answer to a driving command follows one exact rule. 'The situation' below is: the monitor is switched on, the command consists of ordinary numbers, and the scan data is usable. It lets the command through unchanged exactly when, in that situation, no stop zone is triggered and no zone demands a factor below 1. It slows the command by a zone's factor exactly when, in that situation, no stop zone is triggered, that zone is a triggered slowdown zone whose factor is below 1, no zone of either kind (slowdown or approach) demands a smaller factor, and no earlier zone demands the same. It limits the command by an approach zone's factor exactly when, in that situation, no stop zone is triggered, that approach zone demands that factor, the factor is below 1, no zone of either kind demands a smaller one, and no earlier zone demands the same. It orders a stop on behalf of a zone exactly when, in that situation, that zone is the first triggered stop zone in the list. It orders a stop for unusable scan data exactly when the monitor is switched on, the command consists of ordinary numbers, the scanner check is on, and there is no scan, the scan is too old, or the command carries no usable positions for it. The one exception to all five: an answer that amounts to zero speed is held back (nothing is sent) once zero speed has been called for continuously for longer than the configured stop-repeat time. What a zone demands: what_a_zone_demands; 'below 1': below_one_means_from_zero_up_to_one.

Status: written only; checked clause by clause against the five conjuncts; the Lean and its proof are unchanged.

**`lock_blocks_weaker_sources`** (written spec, add at the end): Priorities are those in use: a priority above 255 counts as 255, so a lock set above 255 does not block a source set to 255 or more (out_of_range_settings_behavior (4)).

Status: written only; Lean and proof unchanged.

**`stronger_fresh_source_wins`** (written spec, add at the end): Priorities are those in use: a priority above 255 counts as 255, so two sources set to 255 or more have the same priority and the earlier one wins (out_of_range_settings_behavior (5)).

Status: written only; Lean and proof unchanged.

**Header of `Stability/CollisionMonitorBadInput.lean`** (not a spec; replace the last sentence of the first paragraph): In each case the monitor ignores the broken part or falls back to stopping the robot. One caveat, kept from the original: a laser reading that is not valid counts as free space, so a scan whose range limits are 'not a number' shows no obstacles at all.

## Proposed new specs

**`settings_are_accepted_exactly_when`.** Settings are accepted exactly when no time limit was refused, the scanner was set, no corner was given to no polygon, and every zone is unmarked and passes the zone checks.

```lean
def settings_are_accepted_exactly_when : Prop :=
  ∀ (b : Builder),
    cmOk (cmNew b) = true ↔
      b.sourceErr = 0 ∧ b.stopPubBad = false ∧ b.sourceSet = true ∧ b.stray = false ∧
        ∀ ze ∈ b.zones, ze.2 = 0 ∧ ze.1.ok = true
```

Status: type-checked and proved in a scratch file, standard axioms only [MC]. It kills the "refuse everything with a zone" mutant [A]. The proof used:

```lean
theorem zoneError_eq_zero (z : Zone) : zoneError z = 0 ↔ z.ok = true := by
  unfold zoneError Zone.ok
  cases hs : z.shape.ok <;> cases ha : z.action.ok <;> simp
  all_goals (split <;> decide)

theorem accepted_exactly_when (b : Builder) :
    cmOk (cmNew b) = true ↔
      b.sourceErr = 0 ∧ b.stopPubBad = false ∧ b.sourceSet = true ∧ b.stray = false ∧
        ∀ ze ∈ b.zones, ze.2 = 0 ∧ ze.1.ok = true := by
  have hz : ∀ ze : Zone × UInt8, (entryError ze == 0) = true ↔ ze.2 = 0 ∧ ze.1.ok = true := by
    intro ze
    unfold entryError
    by_cases h : ze.2 = 0
    · simp [h, zoneError_eq_zero]
    · simp [h]
  unfold cmOk cmNew Builder.error
  simp only [beq_iff_eq]
  by_cases h1 : b.sourceErr = 0 <;> by_cases h2 : b.stopPubBad = true <;>
    by_cases h3 : b.sourceSet = true <;> by_cases h4 : b.stray = true <;>
    simp_all [List.all_eq_true]
```

**`one_metre_is_1000_mm`.** The number 1 is read as 1000 mm as a configured corner, a scan position and a received corner (minus 1 as minus 1000 mm), as a radius of 1001 mm, and as a time limit of 1000000000 ns.

```lean
def one_metre_is_1000_mm : Prop :=
  vertexMm 0x3F800000 = some 1000 ∧ coordMm 0x3FF0000000000000 = 1000 ∧
  vertexCoordMm 0xBFF0000000000000 = -1000 ∧ radiusMm 0x3FF0000000000000 = some 1001 ∧
  timeoutNs 0x3FF0000000000000 = some 1000000000
```

Status: type-checked and proved by `decide +kernel`, no axioms [MC]. It kills a wrong `F32.bias` or `F64.bias` and a dropped leading bit [A]. It fixes the scale at one value only; the docstrings would still say the rest is read from the code.

## Not checked

- Mutation tests were argued from the code, not compiled as mutated copies; the bullets marked [MC] are concrete evaluations and proofs I ran.
- Port fidelity against the upstream sources: they are not in the repository.
- The C++ shim: transforms, the approach simulation, applying the factor to the command, and the byte writers. The docstrings list these as not proved.
- The secondary specs: out of scope.
- Comparison with existing work: I found no prior formalization of either node. The [Nav2 documentation](https://docs.ros.org/en/iron/p/nav2_collision_monitor) says that when zones overlap the most aggressive one is used, which agrees with `what_the_zones_decide`; the [Nav2 tutorial](https://docs.nav2.org/tutorials/docs/using_collision_monitor.html) adds nothing the specs lack.

VERDICT: 98% Spec Acceptance Score (60 of 60 reviewed)
