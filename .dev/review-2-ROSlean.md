# Spec review: ROSlean, the 50 specs named in specs.csv

```
SPEC ACCEPTANCE SCORE: 52%   (26 points / 50 specs)
KIND: veriapp   (specs about: Lean code that runs)
Verdicts: 2 ACCEPT · 0 ACCEPT WITH MINOR CHANGES · 47 CHANGE LEAN SPEC · 1 CHANGE WRITTEN SPEC · 0 REJECT · 0 NOT REVIEWED
⚠ WARNING: 326 Lean specs not named in specs.csv were not reviewed: this run covers only the specs named in specs.csv (the 135 parts of in-scope specs were read only to judge them).
```

Commit e012872d626831d41f518fde749d30ae364e77cb, reviewed 2026-12-10. 50 of 50 in-scope specs reviewed. Lean checks: run by me on Lean v4.37.0-rc1 (Mathlib v4.37.0-rc1). Reading rule applied: the run's entry-point rule, under which a bridge to the code the node runs counts only if it is part of the spec. Proofs: 50 of 50 in-scope specs have a proof; axioms beyond propext, Classical.choice, Quot.sound: none.

**Pre-review checklist**

- [x] Lean specs are about: Lean code that runs, for both components: the twist mux (`step`/`run`, `CODE/ROSleanCore/Mux.lean`, `FFI.lean`) and the collision monitor (`step`, `stepCmdFast`, `stepNoClock`, `CODE/ROSleanCore/CollisionMonitor*.lean`), compiled to C and linked into thin C++ ROS 2 shims (`ros/roslean_core/CMakeLists.txt:58-84`).  
- [x] Written specs found: `specs.csv` column 3, generated from and identical to the spec docstrings; independent prose in `PROVED.md`, `docs/FROM_THEOREMS_TO_CODE.md`, `docs/*/differences.md`, `twist_mux.md`.  
- [x] Lean specs found: 50 `def … : Prop` in `SRC/LEAN/SPEC/SPECS_FOR_HUMANS/{Stability,Correctness}/`, each proved by `…Proved.…` in `SRC/LEAN/PROOF/ROSlean/Verified/`.

**How to read this:** ACCEPT means the Lean says what the English says and the property is worth having. ACCEPT WITH MINOR CHANGES means a small fix that does not change the claim. CHANGE LEAN SPEC means the Lean does not deliver what the English promises. CHANGE WRITTEN SPEC means the English does not describe what the Lean proves. REJECT means the spec should be removed. **Gap** marks something a user would reasonably expect that no spec covers. Evidence: \[MC\] machine-checked, \[D\] demonstrated, \[A\] argued.

## Summary

The specs state the twist mux's forwarding rule and the collision monitor's decision rule precisely, but mostly about model functions (`step`, `evaluate`, `zonesAction`) and the implementation's own helpers, with the links to the calls the nodes make kept as separate specs. What they leave open is the path from the user's settings and inputs to those helpers: how mux priorities are converted, which zones and scan points a command is judged by, how bytes are decoded at the C interface, and what a command without a clock does to the state. A one-line bug in the mux's priority conversion leaves all 50 theorems true while an emergency-stop lock stops nothing. 12 of the 47 CHANGE LEAN SPEC verdicts follow only from the reading rule (the Lean is otherwise faithful and the fix is to conjoin an existing bridge); the other 35 rest on substantive findings.

## Verdicts

- **CHANGE LEAN SPEC: `settings_keep_their_order`.** The English says the mux runs with exactly the configured sources and locks, in set-up order, with only priorities capped; the Lean says each builder call appends `handleOfRaw p t` and `Config.ofRaw` maps `Handle.clamp`, leaving `builderNew` and both helpers open, so a phantom first input, dropped time limits and collapsed priorities (MH) all survive; "set-up order" is the `list_parameters` order, which `twist_mux.md:94` says is ASCII order, not file order. \[MC\]  
- **CHANGE LEAN SPEC: `running_program_follows_the_rule`.** The English promises the rule's decision for the sources the program was set up with; the Lean equates the program with `step` after `run` on `Config.ofRaw b.inputs b.locks`, which holds for every step function and is blind to how raw settings become `b` (MH survives). \[MC\]  
- **CHANGE LEAN SPEC: `running_program_answers_as_described`.** The English covers any sequence of requests; the Lean's history type omits the clockless command call the node makes, and its events come from the code's own byte decoders, so a clockless call that wipes topic shapes (M47d) and a points decoder reading every position as 2000 m in both command calls (M47c) keep this and all 49 other statements true while a stop becomes a pass. \[MC\]  
- **CHANGE LEAN SPEC: `answer_rule`.** The five "exactly when" clauses are exact, but on `step` over `sourcePoints`/`liveConfig`, which nothing pins: hiding every reading (B), reading every estimate as 1.0 (C) or switching off every fixed zone (D) all satisfy it; the written slowdown clause contradicts the approach clause (a 0.5 slowdown zone and a 0.3 estimate give the approach). \[MC\]  
- **CHANGE LEAN SPEC: `obstacle_inside_approach_zone_means_stop`.** Stated on `evaluate` over unpinned `liveConfig` and `Zone.triggered`: a `Zone.withShape` that ignores a received footprint (M24c) keeps it true while an obstacle inside gives `pass`, and a threshold that never triggers (MT) makes it vacuous. \[MC\]  
- **CHANGE LEAN SPEC: `nonsense_estimate_means_stop`.** The pattern test (above 1, negative, infinite, NaN, zero) is exact, but estimates reach the zone only through `liveConfig`: live zones that ignore the command's estimates (M25e) keep it true while a NaN estimate gives `pass`. \[MC\]  
- **CHANGE LEAN SPEC: `slowdown_is_strong_enough_for_one_command`.** Exact on `evaluate` (largest-ratio, no-approach and later-zone mutants are killed), but B, C and D survive, so a zone that should slow the robot never acts. \[MC\]  
- **CHANGE LEAN SPEC: `stop_for_one_command`.** Exact on `evaluate`/`step`, but B and D survive, so a reading 0.5 m inside a 1 m stop circle gives `pass`. \[MC\]  
- **CHANGE LEAN SPEC: `answer_for_one_command`.** The report clause is false on reachable runs: switching off resets the remembered report to 'normal' (as upstream), so 'source' is reported again and a change back to 'normal' is not; a mutant that never updates the remembered report also satisfies it. \[MC\]  
- **CHANGE LEAN SPEC: `what_a_valid_reading_is`.** "Not NaN" is the implementation's own `F32.isNaN`; one that also flags finite values above 1.0 keeps it true while a 0.1–12 m scanner sees no obstacle; `differences.md:80-81` calls infinite readings invalid, the Lean does not. \[MC\]  
- **CHANGE LEAN SPEC: `polygon_edge_is_covered_by_a_safety_margin`.** The fixed-shape conjunct allows any rounding within 1/2 mm instead of the builder's `vertexMm`, so a `vertexMm` that drops the sign survives it and two other specs \[MC\] (two more \[A\]) and collapses a ±0.25 m square stop zone, passing an obstacle 0.1 m ahead; `PROVED.md:169` and D4 claim the polygon interior, which the docstring disclaims. \[MC\]  
- **CHANGE LEAN SPEC: `rounding_errors_are_small_and_cautious`.** Only the "small" half is stated: positions are not shown cut toward zero, the radius not shown above the configured one, fixed corners bounded only in size and topic corners not at all (MC, MR, MV, MT survive); the missing directions exist as secondary specs. \[MC\]  
- **CHANGE LEAN SPEC: `settings_are_recorded_as_given`.** "Each request changes only what it names" is stated for topic polygons on `.cfg.zones` only: an add-topic-polygon call that also switches the scanner off survives this spec and three others and turns a stop 0.5 m ahead into a pass. \[MC\]  
- **CHANGE LEAN SPEC: `zero_speed_is_repeated_for_the_stop_repeat_time`.** It never states the first zero command's answer and reads "first" from the field `prevZero`, which nothing ties to the last answer: withholding the first stop after movement (MP) and movement not clearing the record (MS) both survive. \[MC\]  
- **CHANGE LEAN SPEC: `after_the_clock_returns`.** Only the settings clause reaches the exported call: a clockless call that wipes the topic shapes and the scan (MB) keeps all 50 statements true; after a clockless command that was not handled (NaN) the next stop is withheld, against the English. \[MC\]  
- **CHANGE LEAN SPEC: `clockless_commands_do_not_escape_the_other_guarantees`.** The Lean gives equal velocity and "processed" only: the state message differs, the stand-in for a clockless command is switching off and on (no single ordinary event), and nothing carries it to the exported calls (MB survives). \[MC\]  
- **CHANGE LEAN SPEC: `unusable_shape_means_stop`.** The run conjunct assumes no later message for the zone at all and no cleanup, where the English says "until a message is taken": an ignored 2-corner message that lifts the mark (MA′) escapes it; "about 1 km" is 999.997 m per axis. \[MC\]  
- **CHANGE LEAN SPEC: `zone_without_shape_never_acts`.** It leaves out approach answers and reports and forbids every message for the zone, not only accepted ones: a shapeless topic approach zone answering `approach 0 0` (MAp) satisfies it. \[MC\]  
- **CHANGE LEAN SPEC: `shape_message_changes_only_its_own_zone`.** The "every other zone as it was" conjunct is a fact about `List.set`, not `step`: a `step` that clears every other zone's shape satisfies the spec, and the refresh conjunct omits the unusable mark (M32b). \[MC\]  
- **CHANGE LEAN SPEC: `first_command_after_switching_on_is_answered`.** Only a command immediately after `activate` is covered, while scans arrive in between: a scan that sets the zero record once a zero period has begun (M30c2) survives and withholds the first stop after re-activation. \[MC\]  
- **CHANGE LEAN SPEC: `refused_settings_mean_stop`.** Proved on `cmOnCmd`, which the node never calls; "switched on" is the refused monitor's own phase record, so a fast call that passes commands (M2) or a monitor that ignores lifecycle calls (M3) survives; latent, since the node never activates a refused monitor. \[MC\]  
- **CHANGE LEAN SPEC: `no_clock_means_stop`.** The iff is proved for the model `stepNoClock` only; at the exported call it gives "conditions ⇒ stop" and "stop or nothing", so a call that also stops NaN commands (MA) satisfies all four conjuncts; with refused settings the English is false. \[MC\]  
- **CHANGE LEAN SPEC: `emergency_lock_blocks_everything`.** It states only the first of three claims, on a lock value stored in an arbitrary state: equal-priority locks blocking (MX1), a lock call dropping the value (MX3) and no 255 cap all survive. \[MC\]  
- **CHANGE LEAN SPEC: `unreasonable_settings_made_harmless`.** It says only that the helpers map ≤ 0 to 0 and `Config.ofRaw` caps at 255; "a priority-0 source is never chosen" and "a time limit of 0 switches expiry off" are missing, and expiring a 0 limit at once (M3) or choosing priority 0 (M4) survive. \[MC\]  
- **CHANGE LEAN SPEC: `bad_settings_are_never_accepted`.** "Unusable" is only "a conversion returns none", so accepting −1 s survives (M4, caught only by an unconjoined spec), and "leaving something out never counts as a default" is false: settings without `stop_pub_timeout` or zones are accepted. \[MC\]  
- **CHANGE LEAN SPEC: `which_values_are_refused`.** "Exactly" fails: a time-limit conversion that also refuses 0 s (M5) and an `F32.finite` that refuses corners of 2 m or more (M1) survive, and the 999.999 m radius cap is missing. \[MC\]  
- **CHANGE LEAN SPEC: `faulty_readings_are_ignored`.** It compares only the immediate output of one `step`: invalid readings that shift the remembered stop time (M3) keep it true while the next answer changes. \[MC\]  
- **CHANGE LEAN SPEC: `non_numeric_command_is_dropped`.** Stated on `step` only, not the fast or clockless calls (M3, M4 survive); "in any situation" is false for a refused, switched-on monitor, which sends a stop. \[MC\]  
- **CHANGE LEAN SPEC: `far_away_points_change_nothing`.** The far-point facts are proved only for `Shape.ok` shapes and `Config.ok`, which a reachable live configuration with a 3-corner topic shape is not: M1 and M2 survive while a far point alone decides a command. \[MC\]  
- **CHANGE LEAN SPEC: `inside_test_is_the_usual_one_plus_the_margin`.** The margin and the edge list are the implementation's own `nearSegment` and `edges`: a band accepting points 100 m from a corner, or edges without the closing one, survive. \[MC\]  
- **CHANGE LEAN SPEC: `estimate_caps_the_speed`.** Monotonicity compares estimates through the implementation's `claimRatio`, so a non-monotone `claimRatio` survives (M26a); read literally, the written clause is false for estimates above 1\. \[MC\]  
- **CHANGE LEAN SPEC: `more_obstacle_points_never_lift_a_stop`.** Only order-preserving superlists are covered, so an order-sensitive phantom stop survives; "set" is wrong (duplicates count) and the estimates are silently held fixed. \[MC\]  
- **CHANGE LEAN SPEC: `with_the_check_off_scan_data_never_causes_a_stop`.** It stops at "no points" and assumes a stored scan: a phantom stop for no points (M23b) or a phantom point without a scan (M23c) survive; the clockless call's 'invalid source' stop with the scanner off is unstated. \[MC\]  
- **CHANGE LEAN SPEC: `shape_request_reports_what_happened`.** One direction and `.st` only: a call that reports "not accepted" whenever the shape is unchanged (M48a) survives every in-scope spec, and the shim then keeps the old message. \[MC\]  
- **CHANGE LEAN SPEC: `approach_zone_without_shape_never_acts`.** It says `evaluate` is no approach for that zone but not that the status report, which also names the zone, is not (M28d survives; only an unconjoined spec rules it out). \[A\]  
- **CHANGE LEAN SPEC: `forwarding_rule`.** Reading rule only: the iff is exact clause for clause on `step` after `run`, but no exported call is mentioned (an index-shift mutant survives); the list order and the clock's zero need stating. \[MC\]  
- **CHANGE LEAN SPEC: `lock_blocks_weaker_sources`.** Reading rule only: exact on `step` after `run` (value-dropping and ignored-time-limit mutants killed). \[MC\]  
- **CHANGE LEAN SPEC: `stronger_fresh_source_wins`.** Reading rule only: exact on `step` after `run` (tie and expiry mutants killed); "earlier-listed" needs the list order stated. \[MC\]  
- **CHANGE LEAN SPEC: `never_speeds_up_for_one_event`.** Reading rule only: exact on `step` for any event (ratio 1.0, mislabelled approach and negative ratio killed), but not on the fast, clockless or refused-monitor calls. \[MC\]  
- **CHANGE LEAN SPEC: `clear_surroundings_for_one_command`.** Reading rule only: exact on `step`, with "zero" as `zero_means_plus_or_minus_zero` defines it (the three planar speeds), which the written spec should say. \[MC\]  
- **CHANGE LEAN SPEC: `unusable_scan_data_for_one_command`.** Reading rule only: exact on `evaluate`/`step`; the written spec should disclose that a positive limit below 1 ns counts as 0 and that a future-stamped scan never ages (both as upstream). \[MC\]  
- **CHANGE LEAN SPEC: `without_approach_zones_estimates_are_irrelevant`.** Reading rule only: exact on the whole `step` result (estimate leaks killed). \[MC\]  
- **CHANGE LEAN SPEC: `silent_unless_switched_on`.** Reading rule only: exact on `run`/`step` (four lifecycle mutants killed), not on the fast or clockless calls. \[MC\]  
- **CHANGE LEAN SPEC: `command_while_switched_off_is_dropped`.** Reading rule only: exact on `step`; the fast and clockless calls are not mentioned. \[MC\]  
- **CHANGE LEAN SPEC: `movement_is_never_held_back`.** Reading rule only: exact on `step` and on runs from start-up (withholding mutants MN and MP killed). \[MC\]  
- **CHANGE LEAN SPEC: `circle_never_misses_an_obstacle`.** Reading rule only: exact on `radiusMm`, `scanPointMm` and `Shape.contains` (shrunk radii killed); the settings call and the command call are not reached. \[MC\]  
- **CHANGE LEAN SPEC: `skipping_unneeded_work_changes_nothing`.** Reading rule only: stated on the test-only `cmOnCmd` and the helper `cmdPlan`, so a fast call that passes commands for a refused monitor (M50d) survives; the plan is always "none" for refused settings, undisclosed. \[MC\]  
- **CHANGE WRITTEN SPEC: `below_one_means_from_zero_up_to_one`.** The English counts −0.0 as "a number from 0 up to 1"; the Lean and the code do not (its pattern is not below that of 1.0), rightly, and every threshold mutant is killed. \[MC\]  
- **Accepted:** `zero_means_plus_or_minus_zero`, `ordinary_number_means_neither_infinite_nor_not_a_number`

## Gaps

- **Gap: mux priorities can collapse unseen. Most damaging.** If `handleOfRaw` maps every positive priority to 1, an emergency-stop lock at priority 100 no longer blocks a source at priority 10, while all 50 theorems stay true: only two statements reach the function (dependency closure) and both hold on the mutant (`scratch/merge/MostDamaging.lean`). The replacement for `settings_keep_their_order` kills it. \[MC\]  
- **Gap: which zones a command is judged by, and when a zone is triggered.** Nothing says the live zones are the configured ones, with the last usable received shape and this command's estimate, or that "triggered" means at least min\_points points inside: one-line changes to helpers both command calls share (fixed zones off, received shapes ignored, estimates ignored) satisfy the decision and approach specs \[MC\] and, as far as read, the rest \[A\], and the robot passes obstacles inside its zones. \[MC\]  
- **Gap: which scan points the zones see.** The points are pinned only through `sourcePoints` and the implementation's `validBeam`/`F32.isNaN`: a classifier that marks finite readings above 1 m invalid (one definition) or zones that see no reading at all (two definitions) blind the monitor while every spec checked still holds. \[MC for six specs, A for the rest\]  
- **Gap: what a scan does to the rest of the state.** A scan that sets the zero record while a slowdown is on record (MG1a′) makes every later stop be withheld, and one that drops usable topic shapes (MG1b) disarms topic stop zones; no spec says a scan changes only the stored scan. \[MC for the behaviour, A for survival\]  
- **Gap: the clockless command call's effect on the state.** A clockless call that also wipes the topic shapes and the scan (MB) keeps all 50 statements true (only two reach the call, both re-proved on the mutant); after one clock glitch a topic stop zone stops nothing until its publisher sends again. \[MC\]  
- **Gap: decisions the C++ shims make before Lean sees them.** Which command call runs (`clock_valid_`), the order of mux sources (`list_parameters`) and the conversion of mux time limits from seconds happen in C++ and reach no spec; a clock flag stuck at valid would evaluate commands at time 0, where no scan ever ages. \[A\]  
- **Gap: accepted time limits are not pinned to their value.** A time-limit conversion that returns 1000 times the right number of nanoseconds keeps `which_values_are_refused` true \[MC\] (and the other specs that use it \[A\]); with `source_timeout` 2 s a silent laser then stops the robot after 33 minutes. Disclosed as tested, not proved (`docs/FROM_THEOREMS_TO_CODE.md:226-229`). \[MC\]  
- **Gap: a point deep inside a polygon zone.** `PROVED.md:169`, D4 and the geometry file header say it is counted after rounding; no spec proves it, as the geometry specs cover polygon edges and circles only. \[A\]  
- **Gap: zones are not bounded from above.** A circle test grown by 1 m, or a margin that accepts points 100 m from a corner, survives the geometry specs \[MC\] and, as far as read, the rest \[A\], so the robot stops or slows for obstacles far outside its zones. \[MC\]  
- **Gap: an approach zone may ignore its estimate.** A decision that demands 0 whenever any collision is predicted satisfies `estimate_caps_the_speed` \[MC\] and the other approach specs \[A\], turning approach zones into early stop zones. \[MC\]

## Questions for you

- `PROVED.md:28-30` says the Lean is what holds when the two disagree; this review takes the written spec and the overall description as intent, as the review prompt does. Should it?  
- A mutant of a function the statement itself uses (`F32.isNaN`, `claimRatio`, `liveConfig`, `Zone.triggered`, `nearSegment`) counted against a spec when the English rules out its effect. Without that reading `what_a_valid_reading_is`, the two approach-zone stop specs and `inside_test_is_the_usual_one_plus_the_margin` would need only small fixes.  
- `zero_means_plus_or_minus_zero` and `below_one_means_from_zero_up_to_one` rely on `magVal`, which only `ordinary_number_means_neither_infinite_nor_not_a_number` ties to the code; I read the reading rule's bridges as entry-point bridges and judged these on the helper. Is that right?  
- `running_program_answers_as_described` says "any sequence of requests"; I read it as including the command call made while the clock is invalid (D15).  
- Should "in any situation" (`non_numeric_command_is_dropped`) and `no_clock_means_stop` exclude refused monitors, which the node never activates? The replacements say "with accepted settings" and state the refused case separately.  
- twist\_mux 4.5.0 (bench, `differences.md`) or 4.5.1 (`twist_mux.md:97`)? I compared against 4.5.0.

## Replacement text

Grouped by component, twist mux first, and within each group ordered by the risk each change removes; shared definitions come first. The blocks are consecutive parts of `scratch/merge/ReportBlocks.lean`, which elaborates on Lean v4.37.0-rc1: the first block of each group opens its namespace and the last closes it (the collision-monitor group closes after the last proposed spec). "Proved" names the shard file (under `runs/ROSlean/scratch/`) with the proof; where the merge only renamed a definition, folded a repeated conjunct into `FastCallIsStep`/`CmNewIsSettings`, or swapped a conjunct for another replacement that is proved, the proof carries over conjunct by conjunct. For every CHANGE LEAN SPEC the same-named proof must change.

**Shared definitions (twist mux).**

```lean
namespace Review.Mux
open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux
def Rule (cfg : Config) (es : List Event) (i t : Nat) : Prop :=   -- the existing right-hand side
  ∃ hi, cfg.inputs[i]? = some hi ∧ 0 < hi.priority ∧
    (∀ j hj, cfg.locks[j]? = some hj →
      ((0 < hj.timeout ∧ lastLockStamp j es 0 + hj.timeout < t) ∨ lastLockValue j es false = true) →
      hj.priority ≤ hi.priority) ∧
    (∀ k hk, cfg.inputs[k]? = some hk → k ≠ i →
      (hk.timeout = 0 ∨ t ≤ lastInputStamp k es 0 + hk.timeout) →
      hk.priority < hi.priority ∨ (hk.priority = hi.priority ∧ i < k))

def programSays (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64) : Bool :=
  muxForward (muxOnInput (cs.foldl Call.exec (muxNew b)) i t)
```

&nbsp;

Status: definitions only, type-checked.

**`settings_keep_their_order`** (CHANGE LEAN SPEC)

```lean
def S14R (bn : Unit → Builder) (ai al : Builder → Int64 → Int64 → Builder)
    (cfgOf : Builder → Config) : Prop :=
  ∀ (ins locks : List (Int64 × Int64)),
    cfgOf (locks.foldl (fun b pt => al b pt.1 pt.2) (ins.foldl (fun b pt => ai b pt.1 pt.2) (bn ()))) =
      { inputs := ins.map (fun pt => ({ priority := min pt.1.toInt.toNat 255,
                                         timeout := pt.2.toInt.toNat } : Handle)),
        locks := locks.map (fun pt => ({ priority := min pt.1.toInt.toNat 255,
                                          timeout := pt.2.toInt.toNat } : Handle)) }

def settings_keep_their_order' : Prop :=
  ROSlean.Mux.Spec.settings_keep_their_order ∧   -- the original per-call statements
  S14R builderNew builderAddInput builderAddLock (fun b => (muxNew b).cfg) ∧
  S14R builderNew builderAddInput builderAddLock (fun b => Config.ofRaw b.inputs b.locks)
```

&nbsp;

Written: "The sources and locks the twist mux runs with are exactly the configured ones, each once, in the order in which the node reads them from its parameters. That is the order of `list_parameters`, as in upstream, which according to `twist_mux.md` is the ASCII order of their names, not the order in the parameter file. None is dropped, added or reordered. Each keeps its time limit to the nanosecond (zero or less means 'no time limit') and its priority, except that a priority is capped to 0–255. The order matters because it decides ties between sources of equal priority. Reading the parameters and handing them over in that order is done by the C++ node and is not proved." Status: type-checked; proved (`shard-03/r14_replacement.lean`); kills M14-1 to M14-5 and MH (`scratch/merge/MostDamaging.lean`).

**`running_program_follows_the_rule`** (CHANGE LEAN SPEC)

```lean
def running_program_follows_the_rule' : Prop :=
  ROSlean.Mux.Spec.running_program_follows_the_rule ∧      -- program = step after run (unchanged)
  (∀ (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64),
    programSays b cs i t = true ↔
      Rule (Config.ofRaw b.inputs b.locks) (cs.map Call.event) i.toNat t.toNat) ∧
  (∀ (p t : Int64), handleOfRaw p t = ⟨p.toInt.toNat, t.toInt.toNat⟩) ∧
  settings_keep_their_order'                                 -- S14's replacement
```

&nbsp;

Written: "The decision the running program reports for a command is exactly the decision of the rule (forwarding\_rule). The rule is applied to the sources and locks the program was set up with, in the order of the set-up calls, and to the messages it has received so far. Each priority and time limit is taken as entered, except that a negative value counts as 0 and a priority above 255 as 255\. The messages are those delivered by the two functions the robot's software actually calls, one for a command and one for a lock message, each call working on what the call before it left behind." Status: type-checked; proved conjunct by conjunct (`shard-02/mux_replacements.lean`, `shard-03/r14_replacement.lean`); kills every rule mutant, MH and MF1–MF3.

**`emergency_lock_blocks_everything`** (CHANGE LEAN SPEC)

```lean
def withoutLock (j : Nat) : List Event → List Event        -- the history without lock j's messages
  | [] => []
  | .lock k v t :: es => if k = j then withoutLock j es else .lock k v t :: withoutLock j es
  | .input i t :: es => .input i t :: withoutLock j es

def emergency_lock_blocks_everything' : Prop :=
  ROSlean.Mux.Spec.emergency_lock_blocks_everything ∧      -- the current statement, any state
  (∀ (b : Builder) (cs : List Call) (j : Nat) (hj : Handle)
      (hgj : (Config.ofRaw b.inputs b.locks).locks[j]? = some hj)
      (hval : lastLockValue j (cs.map Call.event) false = true)
      (htop : ∀ (k : Nat) (hk : Handle),
        (Config.ofRaw b.inputs b.locks).inputs[k]? = some hk → hk.priority < hj.priority)
      (i : UInt32) (t : UInt64),
    programSays b cs i t = false) ∧
  (∀ (cfg : Config) (es : List Event) (i t : Nat) (hi : Handle) (hgi : cfg.inputs[i]? = some hi)
      (j : Nat) (hj : Handle) (hgj : cfg.locks[j]? = some hj) (hle : hj.priority ≤ hi.priority),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 =
      (step cfg (run cfg (State.init cfg) (withoutLock j es)).1 (.input i t)).2) ∧
  (∀ (b : Builder) (i j : Nat) (hi hj : Handle)
      (hgi : (Config.ofRaw b.inputs b.locks).inputs[i]? = some hi) (h255 : hi.priority = 255)
      (hgj : (Config.ofRaw b.inputs b.locks).locks[j]? = some hj),
    hj.priority ≤ hi.priority)
```

&nbsp;

Written: "If the latest message of a lock whose priority is strictly above every source's said 'on', the running program passes nothing at all on to the motors. The lock must be strictly above. A lock never blocks a source of the same or higher priority: with all of its messages removed from the history, that source's commands are decided the same way. Priorities in use are capped at 255, so no lock is above a source at 255, and such a source can never be blocked by a lock." Status: type-checked; proved (`shard-02/mux_replacements.lean`); kills MX1, MX3, the missing cap and MX6.

**`forwarding_rule`** (CHANGE LEAN SPEC)

```lean
def forwarding_rule' : Prop :=
  (∀ (cfg : Config) (es : List Event) (i t : Nat),
    (step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = true ↔ Rule cfg es i t) ∧
  (∀ (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64),
    programSays b cs i t = true ↔
      Rule (Config.ofRaw b.inputs b.locks) (cs.map Call.event) i.toNat t.toNat)
```

&nbsp;

Written: "After any history since start-up, the running program passes a command from a source on to the motors exactly when three things hold. (1) The source is one of the configured sources and its priority is above zero. (2) No engaged lock has a priority above the source's; a lock is engaged if its latest message said 'on', or if it has a time limit and has been silent for longer than that. (3) Every other source that is still fresh has a lower priority, or the same priority and a later place in the list of sources, which is the order in which the node hands its sources over. A source is fresh if it has no time limit, or its latest command is no older than its time limit. Priorities are those in use: a priority above 255 counts as 255\. A source or lock that has not yet sent anything counts as having last spoken at clock time 0, the clock's zero, not the moment the node started. Only the latest message of each source and lock matters, and nothing is assumed about the clock running forwards." Status: type-checked; proved (`shard-02/mux_replacements.lean`); kills the index-shift mutant MF1.

**`lock_blocks_weaker_sources`** (CHANGE LEAN SPEC)

```lean
def lock_blocks_weaker_sources' : Prop :=
  ROSlean.Mux.Spec.lock_blocks_weaker_sources ∧            -- the current statement, unchanged
  (∀ (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64) (hi : Handle)
      (hgi : (Config.ofRaw b.inputs b.locks).inputs[i.toNat]? = some hi)
      (j : Nat) (hj : Handle) (hgj : (Config.ofRaw b.inputs b.locks).locks[j]? = some hj)
      (hlow : hi.priority < hj.priority),
    (lastLockValue j (cs.map Call.event) false = true ∨
      (0 < hj.timeout ∧ lastLockStamp j (cs.map Call.event) 0 + hj.timeout < t.toNat)) →
    programSays b cs i t = false)
```

&nbsp;

Written: "In the running program, a lock blocks every source whose priority is below the lock's, comparing priorities after the cap at 255\. It does so in two cases. The first is when the lock's latest message said 'on', however long ago that was. The second is when the lock has a time limit and has been silent for longer than that, so a lock whose sender has died, or never spoke, blocks too." Status: type-checked; proved (`shard-02/mux_replacements.lean`); kills MF1.

**`stronger_fresh_source_wins`** (CHANGE LEAN SPEC)

```lean
def stronger_fresh_source_wins' : Prop :=
  ROSlean.Mux.Spec.stronger_fresh_source_wins ∧            -- the current statement, unchanged
  (∀ (b : Builder) (cs : List Call) (i : UInt32) (t : UInt64) (hi : Handle)
      (hgi : (Config.ofRaw b.inputs b.locks).inputs[i.toNat]? = some hi)
      (k : Nat) (hk : Handle) (hgk : (Config.ofRaw b.inputs b.locks).inputs[k]? = some hk)
      (hfresh : hk.timeout = 0 ∨ t.toNat ≤ lastInputStamp k (cs.map Call.event) 0 + hk.timeout),
    (hi.priority < hk.priority ∨ (hk.priority = hi.priority ∧ k < i.toNat)) →
    programSays b cs i t = false)
```

&nbsp;

Written: "The running program does not pass on a command while another source with a higher priority is still fresh. Nor does it pass one on while a source with the same priority that comes earlier in the list of sources is still fresh. The list is the order in which the node hands its sources over, which the node fixes outside the proofs." Status: type-checked; proved (`shard-02/mux_replacements.lean`); kills MF1.

**`unreasonable_settings_made_harmless`** (CHANGE LEAN SPEC)

```lean
def unreasonable_settings_made_harmless' : Prop :=
  (∀ (p t : Int64), p.toInt ≤ 0 → (handleOfRaw p t).priority = 0) ∧
  (∀ (p t : Int64), t.toInt ≤ 0 → (handleOfRaw p t).timeout = 0) ∧
  (∀ (ins locks : List Handle),
    (∀ hi ∈ (Config.ofRaw ins locks).inputs, hi.priority ≤ maxPriority) ∧
    (∀ hj ∈ (Config.ofRaw ins locks).locks, hj.priority ≤ maxPriority)) ∧
  (∀ (b : Builder) (p t : Int64),
    (builderAddInput b p t).inputs = b.inputs ++ [handleOfRaw p t] ∧
    (builderAddLock b p t).locks = b.locks ++ [handleOfRaw p t]) ∧
  (∀ (b : Builder) (i : UInt32) (p t : Int64) (cs : List Call) (tt : UInt64),
    b.inputs[i.toNat]? = some (handleOfRaw p t) → p.toInt ≤ 0 →
    muxForward (muxOnInput (cs.foldl Call.exec (muxNew b)) i tt) = false) ∧
  (∀ (b : Builder) (i : Nat) (p t : Int64) (st : State) (now : Nat),
    b.inputs[i]? = some (handleOfRaw p t) → t.toInt ≤ 0 →
    inputLive (muxNew b).cfg st now i = true) ∧
  (∀ (b : Builder) (j : Nat) (p t : Int64) (st : State) (now : Nat),
    b.locks[j]? = some (handleOfRaw p t) → t.toInt ≤ 0 →
    lockActive (muxNew b).cfg st now j = st.lockValue j) ∧
  (∀ (b : Builder),
    (∀ h ∈ (muxNew b).cfg.inputs, h.priority ≤ maxPriority) ∧
    (∀ h ∈ (muxNew b).cfg.locks, h.priority ≤ maxPriority))
end Review.Mux
```

&nbsp;

Written: optionally "A time limit set to zero or less, or below one nanosecond, is treated as 0, …". Status: type-checked; proved (`shard-01/S01_replacement.lean`); kills M3–M6.

**Shared definitions (collision monitor).**

```lean
namespace Review.CM
open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI ROSlean.CollisionMonitor ROSlean.CollisionMonitor.FFI ROSlean.CollisionMonitor.Convert ROSlean.CollisionMonitor.Margin
/-- The command call the node makes (`roslean_cm_on_cmd`) is `step` on the command's
event, for every accepted monitor (repo lemma `cmOnCmdFast_eq`). -/
def FastCallIsStep : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray) (hok : m.ok = true),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      { m with
        st := (step m.cfg m.st (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).1
        out := (step m.cfg m.st (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2 }

/-- A new monitor holds exactly the settings of its builder (repo lemma `cmNew_eq`). -/
def CmNewIsSettings : Prop :=
  ∀ (b : Builder),
    cmNew b = { cfg := b.cfg, ok := b.error == 0, err := b.error,
                zoneErrs := b.zones.map entryError, st := State.init b.cfg, out := .silent,
                accepted := false }

/-- The answer the node reads back from a monitor (the five queries, decoded as in S47). -/
def readBack (m : Monitor) : Output :=
  outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
    (cmOutReportZone m).toNat

/-- Zero speed: a stop, or a slowdown or approach by the ratio 0. -/
def ZeroAction (a : Action) : Prop := a.isStop = true ∨ ∃ k, a = .slowdown k 0 ∨ a = .approach k 0

/-- the node's command call (roslean_cm_on_cmd + the five queries) is `step`,
    for every accepted monitor state -/
def CommandCallIsStep : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    cmOk m = true → m.cfg.zones.length ≤ 2 ^ 32 →
    outputOfCodes
        (cmOutKind (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims))
        (cmOutReport (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims))
        (cmOutZone (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).toNat
        (cmOutRatio (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).toNat
        (cmOutReportZone (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts
          claims)).toNat =
      (step m.cfg m.st (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2

/-- the zones are tested against the stored scan's valid readings (secondary spec
    `sourcePoints_eq_some_iff`, with `Scan.points` written out) -/
def PointsAreReadings : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords)) (pts : List Point),
    sourcePoints cfg st now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ s.fits c = true ∧
            pts = ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map
              (fun bc => scanPointMm bc.2)) ∨
          (NoScanPoints st scanPts ∧ cfg.sourceTimeout = 0 ∧ pts = [])))

/-- approach zone k is judged by the estimate handed over for zone k -/
def ClaimsReachApproachZones : Prop :=
  ∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z : Zone),
    (liveConfig cfg st zoneVerts claims).zones[k]? = some z → z.isApproach = true →
      z.action = .approach (claims.getD k 0)

/-- the live zones are the configured ones (fixed shapes; topic shapes are other specs') -/
def LiveZonesKeepTheirSettings : Prop :=
  ∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z : Zone),
    cfg.zones[k]? = some z →
    ∃ z', (liveConfig cfg st zoneVerts claims).zones[k]? = some z' ∧
      z'.enabled = z.enabled ∧ z'.isApproach = z.isApproach ∧
      (z.isApproach = false → z'.action = z.action) ∧
      (∀ s, z.shape = .fixed s → z'.shape = .fixed s ∧ z'.minPoints = z.minPoints)

/-- The action a configured zone has for a command carrying `claim` for it. -/
def actionFor (a : ZoneAction) (claim : Nat) : ZoneAction :=
  match a with
  | .approach _ => .approach claim
  | .stop => .stop
  | .slowdown r => .slowdown r

def live_zones_are_the_configured_zones : Prop :=
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (liveConfig cfg st zoneVerts claims).zones.length = cfg.zones.length) ∧
  -- a zone with a configured shape: that shape, its own threshold and switch
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone) (s : Shape),
    cfg.zones[k]? = some z0 → z0.shape = .fixed s →
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with action := actionFor z0.action (claims.getD k 0) }) ∧
  -- a zone fed by a topic whose stored shape is usable: that shape, moved with this
  -- command's vertices if the zone is switched on (`TopicShape.refresh`, S32)
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone) (t0 : TopicShape),
    cfg.zones[k]? = some z0 → z0.shape = .topic →
    st.shapes.getD k none = some t0 → t0.unusable = false →
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with
        shape := .fixed (.polygon
          (if z0.enabled then (t0.refresh (zoneVerts.getD k none)).current else t0.current)),
        action := actionFor z0.action (claims.getD k 0) }) ∧
  -- a zone fed by a topic that has no stored shape: no shape
  (∀ (cfg : Config) (st : State) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (k : Nat) (z0 : Zone),
    cfg.zones[k]? = some z0 → z0.shape = .topic → st.shapes.getD k none = none →
    (liveConfig cfg st zoneVerts claims).zones[k]? =
      some { z0 with action := actionFor z0.action (claims.getD k 0) })

def zone_is_triggered_exactly_when : Prop :=
  ∀ (z : Zone) (pts : List Point),
    z.triggered pts = true ↔
      z.enabled = true ∧ ∃ s, z.shape = .fixed s ∧ z.minPoints ≤ pts.countP s.contains

noncomputable def sval32 (b : Nat) : ℝ :=
  if ROSleanCore.CollisionMonitorFFI.F32.neg b = true then -val32 b else val32 b
```

&nbsp;

Status: type-checked. `FastCallIsStep`, `CmNewIsSettings` and `CommandCallIsStep` are proved from the repo lemmas `cmOnCmdFast_eq`, `cmNew_eq` and `readBack_eq` (`shard-05/*_replacement.lean`, `shard-07/s40_replacement.lean`, `shard-03/r_cm_replacements.lean`); `PointsAreReadings` is the repo's secondary spec `sourcePoints_eq_some_iff`; the two zone conjuncts are proved in `shard-03/r_cm_replacements.lean`; `live_zones_are_the_configured_zones` and `zone_is_triggered_exactly_when` in `shard-04/PROPOSED_live_zone_shape.lean` and `shard-04/REPLACEMENTS.lean`.

**`running_program_answers_as_described`** (CHANGE LEAN SPEC)

```lean
inductive XCall where
  | call (c : Call)
  | noClock (lx ly lz ax ay az : UInt64)
def XCall.exec (m : Monitor) : XCall → Monitor
  | .call c => c.execFast m
  | .noClock lx ly lz ax ay az => cmOnCmdNoClock m lx ly lz ax ay az
def XCall.mevents : XCall → List MixedEvent
  | .call c => c.events.map .ev
  | .noClock lx ly lz ax ay az => [.noClock ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩]
def xstate (cfg : Config) (l : List XCall) : State :=
  (l.flatMap XCall.mevents).foldl (mixedStep cfg) (State.init cfg)
def encodeClaims (cs : List Nat) : ByteArray := ⟨(cs.flatMap (leBytes 8)).toArray⟩

def running_program_answers_as_described' : Prop :=
  (∀ (b : Builder) (l : List XCall) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = true) (hz : b.zones.length ≤ 2 ^ 32),
    let m := cmOnCmdFast (l.foldl XCall.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
      zoneVerts claims
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (step b.cfg (xstate b.cfg l) (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2) ∧
  (∀ (b : Builder) (l : List XCall) (hok : cmOk (cmNew b) = true),
    cmPhase (l.foldl XCall.exec (cmNew b)) = phaseCode (xstate b.cfg l).phase) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8) (points zoneVerts claims : ByteArray),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims) ∧
  (∀ (now : UInt64) (stamp : Int64) (rmin rmax : UInt32) (rs : List Nat) (h : ∀ r ∈ rs, r < 2 ^ 32),
    Call.events (.scan now stamp rmin rmax (encodeRanges rs)) =
      [.scan now.toNat { stamp := stamp.toInt.toNat, rangeMin := rmin.toNat, rangeMax := rmax.toNat,
                         beams := rs.map (fun r => { range := r }) }]) ∧
  (∀ (zone : UInt32) (foreign : UInt8) (vs : List Coords) (h : ∀ c ∈ vs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64),
    Call.events (.shape zone foreign 1 (encodePairs vs)) = [.shape zone.toNat (some vs) (foreign != 0)]) ∧
  (∀ (zone : UInt32) (foreign : UInt8) (verts : ByteArray),
    Call.events (.shape zone foreign 0 verts) = [.shape zone.toNat none (foreign != 0)]) ∧
  (∀ (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8) (pts : List Coords) (points : ByteArray)
      (zs : List (Option (List Coords))) (cl : List Nat)
      (hp : hasPoints = 0 ∨ points = encodePairs pts)
      (h1 : ∀ c ∈ pts, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64) (h2 : ∀ z ∈ zs, ZoneEntryFits z)
      (h3 : ∀ c ∈ cl, c < 2 ^ 64),
    cmdEvent now lx ly lz ax ay az hasPoints points (encodeZoneVerts zs) (encodeClaims cl) =
      .cmd now.toNat ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩
        (if hasPoints != 0 then some pts else none) zs cl)
```

&nbsp;

Written: "Create the monitor with accepted settings, then feed it any sequence of the requests the robot's program makes (switch on or off, a new scan, a new zone shape, a driving command, and a driving command that arrives while the clock cannot be read) in any order. The answer the running program reports for the next driving command, and the stage it reports being in, are exactly those of the mathematical description for the same sequence of events (for up to about four billion zones). The command call the robot uses gives the same result as the plain one. The readings, positions, corners and collision estimates a request carries are read exactly as the surrounding program writes them." Status: type-checked; proved (`shard-08/r47_replacement.lean`); kills M47a–M47d.

**`answer_rule`** (CHANGE LEAN SPEC)

```lean
def answer_rule' : Prop :=
  Spec.answer_rule ∧ PointsAreReadings ∧ ClaimsReachApproachZones ∧
    LiveZonesKeepTheirSettings ∧ CommandCallIsStep
```

&nbsp;

Written: "For a command that arrives with a valid clock reading, the monitor's answer, as the running program reports it (for accepted settings and at most 2^32 zones), follows one exact rule. It lets the command through unchanged exactly when the monitor is switched on, the command consists of ordinary numbers, the scan data is usable, and no zone demands a stop or a factor below 1\. It slows the command by a slowdown zone's factor exactly when, in the same situation, no stop zone is triggered, that zone is triggered, and its factor is the smallest factor demanded by any zone, slowdown or approach (the earliest in the list if several tie). It limits the command by an approach zone's factor exactly when, in the same situation, no stop zone is triggered and that approach zone demands the smallest factor of all zones (the earliest if several tie). It orders a stop on behalf of a zone exactly when, in the same situation, that zone is the first triggered stop zone in the list. It orders a stop for unusable scan data exactly when the monitor is switched on, the command consists of ordinary numbers, the scanner is enabled with a time limit above zero, and there is no scan, the scan is too old, or the positions of its readings are missing. The zones are the configured ones, tested against the valid readings of the stored scan at the positions handed over with the command, each approach zone against the estimate handed over for it. The one exception: an answer that amounts to zero speed is held back once zero speed has been called for continuously for longer than the stop-repeat time. A command without a valid clock reading is always answered with a stop (no\_clock\_means\_stop)." Status: type-checked; proved (`shard-03/r_cm_replacements.lean`); kills B, C, D, the fast-call mutant and the clockless-state mutant.

**`obstacle_inside_approach_zone_means_stop`** (CHANGE LEAN SPEC)

```lean
def S24_step : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (pts : List Point) (z : Zone),
    sourcePoints cfg st now scanPts = some pts →
    z ∈ (liveConfig cfg st zoneVerts claims).zones → z.isApproach = true → z.triggered pts = true →
    ZeroAction (evaluate cfg st now scanPts zoneVerts claims)

def S24_entry : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray) (pts : List Point) (z : Zone),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    sourcePoints m.cfg m.st now.toNat (pointsOfRaw hasPoints points) = some pts →
    z ∈ (liveConfig m.cfg m.st (decodeZoneVerts zoneVerts) (decodeClaims claims)).zones →
    z.isApproach = true → z.triggered pts = true →
    ∀ a, (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity =
      some a → ZeroAction a

def obstacle_inside_approach_zone_means_stop' : Prop :=
  S24_step ∧ S24_entry ∧ live_zones_are_the_configured_zones ∧ zone_is_triggered_exactly_when
```

&nbsp;

Written: "Provided the scan data is usable: if an approach zone is triggered (it is switched on, has a shape, and at least its set number of obstacle points lie inside the shape it has for this command, its configured shape or the shape it last received), zero speed is demanded, whatever estimate was handed over. The running program (with accepted settings, at most about four billion zones) then answers either with nothing or with a stop or a factor of exactly 0\. The surrounding program applies that answer to the command; this step is trusted. The inside test is the monitor's own and does not rely on the estimate." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M24a, M24b′, M24c, MT and M\_E3.

**`nonsense_estimate_means_stop`** (CHANGE LEAN SPEC)

```lean
def S25_step : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords))) (claims : List Nat) (pts : List Point) (z : Zone) (c : Nat),
    sourcePoints cfg st now scanPts = some pts →
    z ∈ (liveConfig cfg st zoneVerts claims).zones →
    z.action = .approach c → z.enabled = true → z.shape.isSet = true → (F64.one < c ∨ c = 0) →
    ZeroAction (evaluate cfg st now scanPts zoneVerts claims)

def S25_entry : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray) (pts : List Point) (z : Zone) (c : Nat),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    sourcePoints m.cfg m.st now.toNat (pointsOfRaw hasPoints points) = some pts →
    z ∈ (liveConfig m.cfg m.st (decodeZoneVerts zoneVerts) (decodeClaims claims)).zones →
    z.action = .approach c → z.enabled = true → z.shape.isSet = true → (F64.one < c ∨ c = 0) →
    ∀ a, (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity =
      some a → ZeroAction a

def nonsense_estimate_means_stop' : Prop :=
  S25_step ∧ S25_entry ∧ live_zones_are_the_configured_zones
```

&nbsp;

Written: "Provided the scan data is usable: if the estimate handed over for a switched-on approach zone that has a shape is missing, or is not a factor between 0 and 1 (it is above 1, negative, infinite or 'not a number'), or is zero, zero speed is demanded. The running program (with accepted settings, at most about four billion zones) then answers either with nothing or with a stop or a factor of exactly 0." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M25a–M25c, M25e, M24c and M\_E3.

**`slowdown_is_strong_enough_for_one_command`** (CHANGE LEAN SPEC)

```lean
def slowdown_is_strong_enough_for_one_command' : Prop :=
  Spec.slowdown_is_strong_enough_for_one_command ∧ PointsAreReadings ∧
    ClaimsReachApproachZones ∧ LiveZonesKeepTheirSettings ∧ CommandCallIsStep
```

&nbsp;

Written: append "This holds for what the running program decides for a command with a valid clock reading, for accepted settings. The zones are the configured ones; they are tested against the stored scan's valid readings, and each approach zone against the estimate handed over for it." Status: type-checked; proved (`shard-03/r_cm_replacements.lean`); kills B, C, D and the fast-call mutants.

**`stop_for_one_command`** (CHANGE LEAN SPEC)

```lean
def stop_for_one_command' : Prop :=
  Spec.stop_for_one_command ∧ PointsAreReadings ∧ LiveZonesKeepTheirSettings ∧ CommandCallIsStep
```

&nbsp;

Written: "For one command with a valid clock reading in any situation, as the running program reports it (for accepted settings): if the monitor is switched on, the command consists of ordinary numbers, the scan data is usable, and a configured stop zone is triggered by the stored scan's valid readings, then a stop is called for, naming the first triggered stop zone. Any stop that is called for while the monitor is switched on, for a command of ordinary numbers, whether by a zone or for unusable scan data, is sent, unless zero speed has already been called for longer than the stop-repeat time; then, and only then, it is held back." Status: type-checked; proved (`shard-03/r_cm_replacements.lean`); kills B, D and the fast-call mutants.

**`answer_for_one_command`** (CHANGE LEAN SPEC)

```lean
def ReportMemory : Prop :=
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    st.phase = .active → v.finite = true →
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevReport =
      (evaluate cfg st now scanPts zoneVerts claims).report v) ∧
  (∀ (cfg : Config) (st : State),
    (step cfg st .deactivate).1.prevReport = if st.phase = .active then .normal else st.prevReport)

def answer_for_one_command' : Prop :=
  Spec.answer_for_one_command ∧ ReportMemory ∧ PointsAreReadings ∧ ClaimsReachApproachZones ∧
    LiveZonesKeepTheirSettings ∧ CommandCallIsStep
```

&nbsp;

Written: open with "For a command that arrives with a valid clock reading, as the running program reports it", and replace the third sentence with "It sends a status report exactly when it is switched on, the command consists of ordinary numbers, and the status differs from the last status it remembers. It remembers the status of every command it handles. That memory starts as 'normal' and is set back to 'normal' when the monitor is switched off, so right after switching on any status other than 'normal' is reported, even one reported before." Status: type-checked; proved (`shard-03/r_cm_replacements.lean`); kills the frozen-report mutant, B, C, D and the fast-call mutants.

**`what_a_valid_reading_is`** (CHANGE LEAN SPEC)

```lean
def what_a_valid_reading_is' : Prop :=
  ∀ (s : Scan) (b : Beam),
    s.validBeam b = true ↔
      s.rangeMin % 0x80000000 ≤ 0x7F800000 ∧ b.range % 0x80000000 ≤ 0x7F800000 ∧
        s.rangeMax % 0x80000000 ≤ 0x7F800000 ∧
        f32Value s.rangeMin ≤ f32Value b.range ∧ f32Value b.range ≤ f32Value s.rangeMax
```

&nbsp;

Written: "A laser reading is valid exactly when none of the reading and the scanner's stated shortest and longest range is the special value 'not a number', and the reading lies between those two ranges, ends included. Infinite values count here: with an infinite longest range an infinite reading is valid (its point lies beyond every zone)." Fix `differences.md:80-81` to match. Status: type-checked; proved (`shard-01/S06_probes.lean`); kills the `F32.isNaN` mutant.

**`polygon_edge_is_covered_by_a_safety_margin`** (CHANGE LEAN SPEC)

```lean
def polygon_fixed_edge_covered : Prop :=
  ∀ (δ : ℝ) (hδ0 : 0 ≤ δ) (hδ : δ ≤ 2 / 25) (ps : List (UInt32 × UInt32)) (vs : List Point)
    (hvs : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some)
    (c : Coords) (hx : F64.finite c.1 = true) (hy : F64.finite c.2 = true)
    (hsx : (scanPointMm c).x.natAbs < coordLimit) (hsy : (scanPointMm c).y.natAbs < coordLimit)
    (e : (UInt32 × UInt32) × (UInt32 × UInt32)) (he : e ∈ cyclicPairs ps) (q : ℝ × ℝ) (t : ℝ)
    (ht0 : 0 ≤ t) (ht1 : t ≤ 1)
    (hqx : q.1 = sval32 e.1.1.toNat * 1000 + t * (sval32 e.2.1.toNat * 1000 - sval32 e.1.1.toNat * 1000))
    (hqy : q.2 = sval32 e.1.2.toNat * 1000 + t * (sval32 e.2.2.toNat * 1000 - sval32 e.1.2.toNat * 1000))
    (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ) (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ),
    (Shape.polygon vs).contains (scanPointMm c) = true

def polygon_edge_is_covered_by_a_safety_margin' : Prop :=
  (∀ (δ : ℝ) (hδ0 : 0 ≤ δ) (hδ : δ ≤ 1 / 25) (raw : List Coords)
      (hraw : ∀ v ∈ raw, (vertexPointMm v).inRange (coordLimit - 3) = true)
      (up : Coords → ℝ × ℝ)
      (hup : ∀ v ∈ raw, |(up v).1 - sval64 v.1 * 1000| ≤ δ ∧ |(up v).2 - sval64 v.2 * 1000| ≤ δ)
      (c : Coords) (hx : F64.finite c.1 = true) (hy : F64.finite c.2 = true)
      (hsx : (scanPointMm c).x.natAbs < coordLimit) (hsy : (scanPointMm c).y.natAbs < coordLimit)
      (e : Coords × Coords) (he : e ∈ cyclicPairs raw) (q : ℝ × ℝ) (t : ℝ) (ht0 : 0 ≤ t) (ht1 : t ≤ 1)
      (hqx : q.1 = (up e.1).1 + t * ((up e.2).1 - (up e.1).1))
      (hqy : q.2 = (up e.1).2 + t * ((up e.2).2 - (up e.1).2))
      (hcx : |q.1 - sval64 c.1 * 1000| ≤ δ) (hcy : |q.2 - sval64 c.2 * 1000| ≤ δ),
    (Shape.polygon (raw.map vertexPointMm)).contains (scanPointMm c) = true) ∧
  polygon_fixed_edge_covered ∧
  (∀ {α : Type} (vs : List α) (ex : α → ℝ × ℝ) (rnd : α → Point)
      (hr : ∀ v ∈ vs, |(ex v).1 - (rnd v).x| ≤ 1 / 2 ∧ |(ex v).2 - (rnd v).y| ≤ 1 / 2)
      (e : α × α) (he : e ∈ cyclicPairs vs) (q : ℝ × ℝ) (t : ℝ) (ht0 : 0 ≤ t) (ht1 : t ≤ 1)
      (hqx : q.1 = (ex e.1).1 + t * ((ex e.2).1 - (ex e.1).1))
      (hqy : q.2 = (ex e.1).2 + t * ((ex e.2).2 - (ex e.1).2))
      (p' : Point) (hpx : |q.1 - p'.x| ≤ 1) (hpy : |q.2 - p'.y| ≤ 1),
    (Shape.polygon (vs.map rnd)).contains p' = true)

def polygon_edge_is_covered_by_a_safety_margin'' : Prop :=
  polygon_edge_is_covered_by_a_safety_margin' ∧
  (∀ (b : Builder) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8)
      (ps : List (UInt32 × UInt32)) (vs : List Point)
      (h : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some),
    ps.foldl (fun b xy => builderAddVertex b xy.1 xy.2) (builderAddPolygon b a r mp en) =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.polygon vs)) a r mp en] }) ∧
  (∀ (b : Builder), b.cfg.zones = b.zones.map (·.1)) ∧
  CmNewIsSettings ∧
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true),
    ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
      (cmOnShape m zone foreign hasVerts verts).st =
        { m.st with shapes := m.st.shapes.set zone.toNat (some sh) }) ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (vs : List Coords) (foreign : Bool) (z : Zone)
      (hp : st.phase = .inactive ∨ st.phase = .active) (hz : cfg.zones[k]? = some z)
      (ht : z.shape = .topic) (hn : 3 ≤ vs.length)
      (hr : ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true),
    acceptShape cfg st k (some vs) foreign = some ⟨foreign, vs.map vertexPointMm, false⟩) ∧
  (∀ (sh : TopicShape) (vs : List Coords) (hf : sh.foreign = true)
      (hr : ∀ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = true)
      (hl : vs.length = sh.current.length),
    (sh.refresh (some vs)).current = vs.map vertexPointMm) ∧
  (∀ (z : Zone) (t : TopicShape) (hz : z.shape = .topic) (hu : t.unusable = false),
    z.withShape (some t) = { z with shape := .fixed (.polygon t.current) }) ∧
  FastCallIsStep ∧
  (∀ (z : Zone) (pts : List Point), z.count pts = pts.countP z.shape.contains) ∧
  (∀ (s : Shape) (p : Point), (ZoneShape.fixed s).contains p = s.contains p)
```

&nbsp;

Written: keep the docstring, but say "corners are rounded by at most half a millimetre in each direction (for a fixed shape, the corners as given in the settings, sign included)"; make `PROVED.md:169` say that a point deep inside a polygon is argued, not proved. Status: type-checked; proved (`shard-07/s41_replacement.lean`); kills the sign-dropping `vertexMm`, M2 and M3.

**`rounding_errors_are_small_and_cautious`** (CHANGE LEAN SPEC)

```lean
def rounding_errors_are_small_and_cautious' : Prop :=
  (∀ (b : Nat) (hlt : (coordMm b).natAbs < coordLimit),
    val64 b * 1000 < |((coordMm b : ℤ) : ℝ)| + 1) ∧
  (∀ (b : Nat) (hf : F64.finite b = true), |((coordMm b : ℤ) : ℝ)| ≤ val64 b * 1000) ∧
  (∀ (b : Nat),
    (F64.neg b = false → 0 ≤ coordMm b) ∧
    (F64.neg b = true → F64.isNaN (b % 0x8000000000000000) = false → coordMm b ≤ 0)) ∧
  (∀ (b : Nat) (v : Int) (h : vertexMm b = some v), |sval32 b * 1000 - (v : ℝ)| ≤ 1 / 2) ∧
  (∀ (b : Nat) (h : (vertexCoordMm b).natAbs < coordLimit),
    |sval64 b * 1000 - ((vertexCoordMm b : ℤ) : ℝ)| ≤ 1 / 2) ∧
  (∀ (v : Coords) (h : (vertexPointMm v).inRange (coordLimit - 3) = true),
    F64.finite v.1 = true ∧ F64.finite v.2 = true) ∧
  (∀ (b : Nat), radiusMm (b % 0x8000000000000000) = radiusMm b) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r), r ≤ coordLimit) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r), val64 b * 1000 + 1 ≤ (r : ℝ)) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r), (r : ℝ) < val64 b * 1000 + 2)
```

&nbsp;

Written: "Converting incoming measurements to whole millimetres moves them only slightly, and towards counting more points as inside. A position (below the 1 kilometre cap) is cut short, towards zero, by less than 1 mm and keeps its sign. A polygon corner, from the settings or from a shape message, moves by at most half a millimetre in each direction, and a corner from a message that was accepted came from ordinary numbers. A circle's radius is taken without its sign, never exceeds the cap, and exceeds the configured radius by at least 1 mm and by less than 2 mm." Status: type-checked; proved (`shard-07/s43_probe.lean`); kills MC, MR, MV and MT.

**`settings_are_recorded_as_given`** (CHANGE LEAN SPEC)

```lean
def settings_are_recorded_as_given' : Prop :=
  (∀ (u : Unit),
    (builderNew u).cfg =
      { zones := [], sourceEnabled := true, sourceTimeout := 0, stopPubTimeout := 0 } ∧
    (builderNew u).error = 5) ∧
  (∀ (b : Builder) (enabled : UInt8) (node : UInt64) (hasOwn : UInt8) (own : UInt64) (t : Nat)
      (h : sourceTimeoutNs node.toNat (hasOwn != 0) own.toNat = some t),
    builderSetSource b enabled node hasOwn own =
      { b with sourceEnabled := enabled != 0, sourceTimeout := t, sourceSet := true }) ∧
  (∀ (b : Builder) (timeout : UInt64) (t : Nat) (h : timeoutNs timeout.toNat = some t),
    builderSetStopPubTimeout b timeout = { b with stopPubTimeout := t }) ∧
  (∀ (s : ZoneShape) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8) (n : Nat)
      (h : minPointsOfRaw mp.toInt = some n),
    zoneOfRaw s a r mp en =
      ({ shape := s, action := actionOfRaw a r, minPoints := n, enabled := en != 0 }, 0)) ∧
  (∀ (b : Builder) (radius : UInt64) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8) (rmm : Nat)
      (h : radiusMm radius.toNat = some rmm),
    builderAddCircle b radius a r mp en =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.circle rmm)) a r mp en] }) ∧
  (∀ (b : Builder) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    builderAddTopicPolygon b a r mp en = { b with zones := b.zones ++ [zoneOfRaw .topic a r mp en] }) ∧
  (∀ (b : Builder) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8) (ps : List (UInt32 × UInt32))
      (vs : List Point) (h : ps.map (fun xy => vertexOfRaw xy.1 xy.2) = vs.map some),
    ps.foldl (fun b xy => builderAddVertex b xy.1 xy.2) (builderAddPolygon b a r mp en) =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.polygon vs)) a r mp en] }) ∧
  CmNewIsSettings ∧
  (∀ (b : Builder) (cs : List BuilderCall) (h : ∃ c ∈ cs, c.Refused),
    cmOk (cmNew (cs.foldl BuilderCall.exec b)) = false) ∧
  (∀ (b : Builder) (h : cmOk (cmNew b) = true), (cmNew b).cfg.ok = true)
```

&nbsp;

Written: "Settings are recorded exactly as given. A fresh set of settings has no zones, the scanner switched on and both time limits 0, and is not yet acceptable. Each setting request that is not refused changes only what it names (and the scanner request records that the scanner was set). Zones are kept in the order they were added; a circle gets the radius given, rounded up to whole millimetres plus 1 mm, and a polygon gets exactly the corners given, in order, each rounded to the nearest millimetre. A monitor starts out not set up and silent, with exactly those settings. It counts as acceptable only if no setting was refused, and then every zone passes the acceptance checks: each shape is within the 1 kilometre cap (a polygon at least 3 mm inside it, with at least four corners) and no slowdown factor is negative." Status: type-checked; proved (`shard-08/r48_r49_r50_replacements.lean`); kills M49a–M49c.

**`zero_speed_is_repeated_for_the_stop_repeat_time`** (CHANGE LEAN SPEC)

```lean
def zero_speed_is_repeated_for_the_stop_repeat_time' : Prop :=
  running_program_answers_as_described' ∧
  ROSlean.CollisionMonitor.Spec.zero_speed_is_repeated_for_the_stop_repeat_time ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active) (hf : v.finite = true) (hz : st.prevZero = false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active) (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevZero =
      (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v)
```

&nbsp;

Written: "From the first command for which zero speed is called for (the command handled before it got an answer that is not zero speed; right after the monitor is switched on, see first\_command\_after\_switching\_on\_is\_answered), zero is sent for every command up to and including the stop-repeat time later, whatever the cause (a stop zone, unusable scan data, a command that is itself zero, a slowdown factor of zero). After that, further zeros are held back, as long as zero speed keeps being called for, the monitor is not switched off and the clock can be read. A command that arrives while the clock cannot be read is always answered with a stop, and the stop-repeat time starts anew after it (see after\_the\_clock\_returns). This holds for the running program." Status: type-checked; proved (`shard-06/replacements_and_proposals.lean`; first conjunct as `running_program_answers_as_described`'s replacement); kills MP, MS and MO.

**`after_the_clock_returns`** (CHANGE LEAN SPEC)

```lean
def no_clock_command_changes_only_the_zero_record : Prop :=
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64), m.ok = true →
    (cmOnCmdNoClock m lx ly lz ax ay az).st =
        (stepNoClock m.st ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩).1 ∧
      (cmOnCmdNoClock m lx ly lz ax ay az).out =
        (stepNoClock m.st ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩).2) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64), m.ok = false →
    (cmOnCmdNoClock m lx ly lz ax ay az).st = m.st) ∧
  (∀ (st : State) (v : Twist), st.phase = .active → v.finite = true →
    (stepNoClock st v).1 = { st with prevZero := false, prevReport := .source }) ∧
  (∀ (st : State) (v : Twist), ¬ (st.phase = .active ∧ v.finite = true) →
    stepNoClock st v = (st, .silent))

def after_the_clock_returns' : Prop :=
  ROSlean.CollisionMonitor.FFI.Spec.after_the_clock_returns ∧
  no_clock_command_changes_only_the_zero_record ∧   -- P2
  running_program_answers_as_described'             -- S47's replacement
```

&nbsp;

Written: "A command without a clock reading changes nothing the monitor keeps except its record of repeated zeros, which starts anew, and the status it reported last: the settings, the stored scan and the zone shapes are untouched. If that command was handled (monitor switched on, command made of ordinary numbers), a command that comes right after it, once the clock is back, gets its answer sent, even if it is another stop. The running program answers every command as described, also after commands without a clock reading." Status: type-checked; proved conjunct by conjunct (repo; `shard-06/replacements_and_proposals.lean`; `shard-08/r47_replacement.lean`); kills MB and MA.

**`clockless_commands_do_not_escape_the_other_guarantees`** (CHANGE LEAN SPEC)

```lean
def clockless_commands_do_not_escape_the_other_guarantees' : Prop :=
  (∀ (cfg : Config) (l : List MixedEvent) (e : Event),
    (step cfg (l.foldl (mixedStep cfg) (State.init cfg)) e).2.velocity =
        (step cfg (run cfg (State.init cfg) (substNoClock cfg (State.init cfg) l)).1 e).2.velocity ∧
      (step cfg (l.foldl (mixedStep cfg) (State.init cfg)) e).2.processed =
        (step cfg (run cfg (State.init cfg) (substNoClock cfg (State.init cfg) l)).1
          e).2.processed) ∧
  (∀ (st : State) (v : Twist) (hp : st.phase = .active) (hf : v.finite = true)
      (cfg : Config) (es : List Event),
    (stepNoClock st v).1 ≠ (run cfg (State.init cfg) es).1) ∧
  (∀ (b : Builder) (l : List XCall) (hok : cmOk (cmNew b) = true),
    (l.foldl XCall.exec (cmNew b)).cfg = b.cfg ∧
      (l.foldl XCall.exec (cmNew b)).ok = true ∧
      (l.foldl XCall.exec (cmNew b)).st =
        xstate b.cfg l) ∧
  (∀ (b : Builder) (l : List XCall) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray) (hok : cmOk (cmNew b) = true),
    (cmOnCmdFast (l.foldl XCall.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
        zoneVerts claims).out.velocity =
      (step b.cfg (run b.cfg (State.init b.cfg)
          (substNoClock b.cfg (State.init b.cfg) (l.flatMap XCall.mevents))).1
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2.velocity ∧
    (cmOnCmdFast (l.foldl XCall.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
        zoneVerts claims).out.processed =
      (step b.cfg (run b.cfg (State.init b.cfg)
          (substNoClock b.cfg (State.init b.cfg) (l.flatMap XCall.mevents))).1
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2.processed)
```

&nbsp;

Written: "A run that contains commands without a clock reading is answered, from then on, with the same driving commands, and the same choice between answering and staying silent, as the ordinary run in which each such command that the monitor handles is replaced by switching the monitor off and at once on again, and each one it ignores is left out. So the guarantees about the driving commands of ordinary runs still apply, except those that assume the monitor is not switched off in between (after such a command the stop-repeat period starts again). The state messages can differ. This holds for the running program: with accepted settings, after any sequence of requests, commands without a clock reading included, the monitor holds the records of the description, and its answer to the next command is the one described." Status: type-checked; proved (`shard-07/s39_bridge.lean`, over an identical copy of `XCall`); kills M5 (= MB), M2 and M3; the second conjunct still rejects the harmless M4.

**`unusable_shape_means_stop`** (CHANGE LEAN SPEC)

```lean
def unusable_shape_means_stop' : Prop :=
  running_program_answers_as_described' ∧
  (∀ (cfg : Config) (pre mid : List Event) (e : Event) (k : Nat) (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic) (ha : z0.action = .stop)
      (hen : z0.enabled = true) (verts : Option (List Coords)) (foreign : Bool) (sh : TopicShape)
      (hacc : acceptShape cfg (run cfg (State.init cfg) pre).1 k verts foreign = some sh)
      (hu : sh.unusable = true)
      (hmid : ∀ (j : Nat) (e' : Event), mid[j]? = some e' →
        (∀ verts' foreign', e' = .shape k verts' foreign' →
          acceptShape cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1
            k verts' foreign' = none) ∧
        (e' = .cleanup →
          (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1.phase ≠ .inactive))
      (a : Action)
      (h : (step cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid)).1 e).2.velocity
        = some a),
    a.isStop = true) ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords)) (foreign : Bool),
    (∃ sh, acceptShape cfg st k verts foreign = some sh ∧ sh.unusable = true) ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        ∃ v ∈ vs, (vertexPointMm v).inRange (coordLimit - 3) = false) ∧
  (∀ (z0 : Zone) (o : Option TopicShape) (t : TopicShape) (pts : List Point)
      (h : z0.shape = .topic) (hu : t.unusable = true)
      (ht : (z0.withShape o).triggered pts = true),
    (z0.withShape (some t)).triggered pts = true)
```

&nbsp;

Written: "If a shape message for a switched-on stop zone arrives while the monitor is set up (switched on or off), can be placed in the robot's frame, and has at least three corners of which one is unusable (not an ordinary number, or more than 999.997 m from the robot along either axis), the zone is marked unusable. From then on every answer the monitor sends is a stop, until a later shape message for that zone is taken or the monitor is reset. A message that is ignored (fewer than three corners, or no transform) does not lift the mark, and neither does switching the monitor off and on. Marking a zone unusable never makes it less cautious than any shape it could have had: whatever would have triggered it still does. This holds for the running program." Status: type-checked; proved (`shard-06/replacements_and_proposals.lean`); kills MA′, MB and MD.

**`zone_without_shape_never_acts`** (CHANGE LEAN SPEC)

```lean
def zone_without_shape_never_acts' : Prop :=
  running_program_answers_as_described' ∧
  ∀ (cfg : Config) (pre mid : List Event) (e : Event) (k : Nat) (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
      (hpre : phaseAfter .unconfigured pre = .unconfigured)
      (hmid : ∀ (j : Nat) verts foreign, mid[j]? = some (.shape k verts foreign) →
        acceptShape cfg (run cfg (State.init cfg) (pre ++ mid.take j)).1 k verts foreign = none),
    let o := (step cfg (run cfg (State.init cfg) (pre ++ mid)).1 e).2
    o.velocity ≠ some (.stopZone k) ∧ (∀ r, o.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, o.velocity ≠ some (.approach k r)) ∧
      o.report ≠ some (.stop k) ∧ o.report ≠ some (.slowdown k) ∧ o.report ≠ some (.approach k)
```

&nbsp;

Written: "A caveat, kept from the original software: a zone that takes its shape from messages does nothing until the first such message is accepted (after start-up or a reset); messages that are ignored do not count. It is named in no stop, no slowdown, no approach limit and no status report. So a stop zone that has not yet received a shape does not stop the robot. This holds for the running program." Status: type-checked; proved (`shard-06/replacements_and_proposals.lean`); kills MAp, MT and MCl.

**`shape_message_changes_only_its_own_zone`** (CHANGE LEAN SPEC)

```lean
def shape_message_changes_only_its_own_zone' : Prop :=
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
      (hok : m.ok = true),
    (cmOnShape m zone foreign hasVerts verts).st =
        (step m.cfg m.st (shapeEvent zone foreign hasVerts verts)).1 ∧
      (cmOnShape m zone foreign hasVerts verts).out = .silent) ∧
  FastCallIsStep ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords)) (foreign : Bool)
      (h : (step cfg st (.shape k verts foreign)).1 ≠ st),
    ∃ sh, acceptShape cfg st k verts foreign = some sh) ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords)) (foreign : Bool)
      (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh)
      (hs : st.shapes[k]? = some (some sh)),
    (step cfg st (.shape k verts foreign)).1 = st) ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords)) (foreign : Bool)
      (sh : TopicShape) (h : acceptShape cfg st k verts foreign = some sh),
    step cfg st (.shape k verts foreign) = ({ st with shapes := st.shapes.set k (some sh) }, .silent)) ∧
  (∀ (st : State) (k : Nat) (sh : TopicShape),
    (k < st.shapes.length → (st.shapes.set k (some sh))[k]? = some (some sh)) ∧
      ∀ j, j ≠ k → (st.shapes.set k (some sh))[j]? = st.shapes[j]?) ∧
  (∀ (sh : TopicShape) (verts : Option (List Coords)),
    (sh.refresh verts).foreign = sh.foreign ∧
      (sh.refresh verts).current.length = sh.current.length ∧
      (sh.refresh verts).unusable = sh.unusable) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.shapes[k]? = st.shapes[k]? ∨
      (step cfg st (.cmd now v scanPts zoneVerts claims)).1.shapes[k]? =
        st.shapes[k]?.map (fun o => o.map (·.refresh (zoneVerts.getD k none)))) ∧
  (∀ (cfg : Config) (shapes shapes' : List (Option TopicShape)) (k : Nat) (pts : List Point)
      (hother : ∀ j, j ≠ k → shapes.getD j none = shapes'.getD j none)
      (hk : ∀ z z', (cfg.withShapes shapes).zones[k]? = some z →
        (cfg.withShapes shapes').zones[k]? = some z' →
        z.triggered pts = z'.triggered pts ∧ z.demand pts = z'.demand pts),
    zonesAction (cfg.withShapes shapes) pts = zonesAction (cfg.withShapes shapes') pts) ∧
  (∀ (cfg : Config) (shapes : List (Option TopicShape)) (claims : List Nat),
    (cfg.withShapes shapes).withClaims claims = (cfg.withClaims claims).withShapes shapes)
```

&nbsp;

Written: "A shape message changes something only if it is accepted, and nothing is sent for it. An accepted one replaces the shape of its own zone and changes nothing else that the running program (with accepted settings) remembers: every other zone stays exactly as it was (and nothing changes if it carries the shape the zone already has). A driving command changes a stored shape only by updating its position, which moves its corners and nothing else (its frame, its number of corners and its 'unusable' mark stay). If the shapes of all zones but one are the same, the decision can differ only because that one zone is triggered differently or demands a different factor." Status: type-checked; proved (`shard-05/S32_replacement.lean`); kills M32a, M32b and M32c.

**`first_command_after_switching_on_is_answered`** (CHANGE LEAN SPEC)

```lean
def ScanOrShape (e : Event) : Prop :=
  (∃ now s, e = .scan now s) ∨ ∃ k verts foreign, e = .shape k verts foreign

def first_command_after_switching_on_is_answered' : Prop :=
  FastCallIsStep ∧
  (∀ (m : Monitor) (cs : List Call) (hok : m.ok = true),
    (cs.foldl Call.execFast m).st = (run m.cfg m.st (events cs)).1) ∧
  (∀ (cfg : Config) (es mid : List Event) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hin : phaseAfter .unconfigured es = .inactive) (hmid : ∀ e ∈ mid, ScanOrShape e)
      (hf : v.finite = true),
    let st' := (run cfg (State.init cfg) (es ++ .activate :: mid)).1
    st'.phase = .active ∧
      (step cfg st' (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st' now scanPts zoneVerts claims) ∧
      (step cfg st' (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg st' now scanPts zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg st' now scanPts zoneVerts claims).report v))
```

&nbsp;

Written: "Right after the monitor is switched on, the next command made of ordinary numbers, however many scans and shape messages arrive before it, always gets an answer in the running program (with accepted settings), including a stop: a stop is never held back just because stops had been repeated for a long time before the monitor was switched off. Its status report is sent too, unless the status is 'normal'." Status: type-checked; proved (`shard-05/S30_replacement.lean`); kills M30c and M30c2.

**`refused_settings_mean_stop`** (CHANGE LEAN SPEC)

```lean
def refused_settings_mean_stop' : Prop :=
  (∀ (b : Builder) (cs : List Call) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    cmOk (cmNew b) = false →
    cmOutKind (cmOnCmdFast (cs.foldl Call.execFast (cmNew b)) now lx ly lz ax ay az hasPoints
        points zoneVerts claims) =
      if (run b.cfg (State.init b.cfg) (events cs)).1.phase = .active then 4 else 0) ∧
  (∀ (b : Builder) (cs : List Call) (lx ly lz ax ay az : UInt64),
    cmOk (cmNew b) = false →
    cmOutKind (cmOnCmdNoClock (cs.foldl Call.execFast (cmNew b)) lx ly lz ax ay az) =
      if (run b.cfg (State.init b.cfg) (events cs)).1.phase = .active then 4 else 0) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    m.ok = false →
    (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims).st = m.st ∧
    (cmOnCmdNoClock m lx ly lz ax ay az).st = m.st) ∧
  (∀ (m : Monitor) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    m.ok = false → m.st.phase = .active →
    (m.apply (.cmd now v scanPts zoneVerts claims)).out = .answer (some .stopSource) none) ∧
  (∀ (m : Monitor) (e : Event), m.ok = false →
    (m.apply e).out = .silent ∨ (m.apply e).out = .answer (some .stopSource) none)
```

&nbsp;

Written: add "(The node never switches such a monitor on, because its configure step fails; this is the safeguard if it did.)" Status: type-checked; proved (`shard-01/S03_replacement.lean`); kills M2, M3 and the refused-monitor fast-call mutant M50d.

**`no_clock_means_stop`** (CHANGE LEAN SPEC)

```lean
def no_clock_means_stop' : Prop :=
  ROSlean.CollisionMonitor.FFI.Spec.no_clock_means_stop ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64), m.ok = true →
    (cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 4 ↔
      m.st.phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true) ∧
    (cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 0 ↔
      ¬ (m.st.phase = .active ∧
        Twist.finite ⟨lx.toNat, ly.toNat, lz.toNat, ax.toNat, ay.toNat, az.toNat⟩ = true))) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64), m.ok = false →
    (cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 4 ↔ m.st.phase = .active) ∧
    (cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 0 ↔ m.st.phase ≠ .active))
```

&nbsp;

Written: "A command that arrives when the clock cannot be read is handled under the same two conditions as any other (monitor switched on, command made of ordinary numbers), and the only thing ever sent for it is a stop. With accepted settings the running program reports exactly that: 'send zero' if those conditions hold, and 'send nothing' otherwise; never 'let through' and never 'slow down'. A monitor whose settings were refused, which the node never switches on, answers every command with a stop while switched on." Status: type-checked; proved (`shard-06/replacements_and_proposals.lean`); kills MA.

**`never_speeds_up_for_one_event`** (CHANGE LEAN SPEC)

```lean
def never_speeds_up_for_one_event' : Prop :=
  Spec.never_speeds_up_for_one_event ∧ CommandCallIsStep ∧
    refused_settings_mean_stop' ∧ no_clock_means_stop'
```

&nbsp;

Written: append "This holds for what the running program sends: for accepted settings, through the command call the node makes; and also when the settings were refused or the clock cannot be read, when only a stop is ever sent." Status: type-checked; proved conjunct by conjunct (`shard-03/r_cm_replacements.lean` and the two replacements above); kills the fast-call mutants.

**`bad_settings_are_never_accepted`** (CHANGE LEAN SPEC)

```lean
def TimeOk (b : Nat) : Prop :=
  b % 0x8000000000000000 < 0x7FF0000000000000 ∧
  (b / 0x8000000000000000 % 2 = 1 → b % 0x8000000000000000 = 0) ∧ val64 b < 9200000000

/-- A circle radius (binary64 metres) that is usable: finite and at most 999.999 m. -/
def RadiusOk (b : Nat) : Prop :=
  b % 0x8000000000000000 < 0x7FF0000000000000 ∧ val64 b * 1000 ≤ 999999

/-- A binary32 corner coordinate that is an ordinary number. -/
def Finite32 (b : Nat) : Prop := b % 0x80000000 < 0x7F800000

def MinPointsOk (v : Int) : Prop := -2 ^ 31 ≤ v ∧ v ≤ 2 ^ 31 - 1

/-- A zone the monitor can use, spelled out (what `Zone.ok` means): a circle
of at most 1,000,000 mm; a polygon with at least four corners, each at most
999,997 mm from the robot along either axis; a slowdown factor whose sign bit
is clear. -/
def ZoneUsable (z : Zone) : Prop :=
  (match z.shape with
   | .fixed (.circle r) => r ≤ 1000000
   | .fixed (.polygon vs) => 4 ≤ vs.length ∧ ∀ p ∈ vs, p.x.natAbs ≤ 999997 ∧ p.y.natAbs ≤ 999997
   | .topic => True) ∧
  (match z.action with
   | .slowdown r => r < 0x8000000000000000
   | _ => True)

def bad_settings_are_never_accepted' : Prop :=
  ROSlean.CollisionMonitor.FFI.Spec.bad_settings_are_never_accepted ∧
  (∀ (en : UInt8) (node : UInt64) (hasOwn : UInt8) (own : UInt64),
    (BuilderCall.setSource en node hasOwn own).Refused ↔
      ¬ TimeOk node.toNat ∨ (hasOwn ≠ 0 ∧ ¬ TimeOk own.toNat)) ∧
  (∀ (t : UInt64), (BuilderCall.setStopPubTimeout t).Refused ↔ ¬ TimeOk t.toNat) ∧
  (∀ (radius : UInt64) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    (BuilderCall.addCircle radius a r mp en).Refused ↔
      ¬ RadiusOk radius.toNat ∨ ¬ MinPointsOk mp.toInt) ∧
  (∀ (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    (BuilderCall.addPolygon a r mp en).Refused ↔ ¬ MinPointsOk mp.toInt) ∧
  (∀ (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    (BuilderCall.addTopicPolygon a r mp en).Refused ↔ ¬ MinPointsOk mp.toInt) ∧
  (∀ (x y : UInt32), (BuilderCall.addVertex x y).Refused ↔
      ¬ Finite32 x.toNat ∨ ¬ Finite32 y.toNat) ∧
  (∀ (z : Zone), z.ok = true ↔ ZoneUsable z)
```

&nbsp;

Written: "If any setting is unusable, the whole set of settings is refused, whatever other settings are given before or after it. Unusable means: a time limit (`source_timeout`, the source's own `source_timeout`, `stop_pub_timeout`) that is negative (minus zero is allowed), infinite, not a number, or 9.2 billion seconds or more; a circle radius that is infinite, not a number, or more than 999.999 m; a required number of points outside the range of a 32-bit whole number; a polygon corner with a coordinate that is infinite or not a number; a corner given when the zone before it is not a polygon; a zone whose shape or slowdown factor cannot be used (a polygon with fewer than four corners or with a corner more than 999.997 m from the robot along either axis, a negative slowdown factor or minus zero); or never saying how the laser scanner should be checked, which is refused rather than taken as 'no check'. Other settings the monitor is never given, and the defaults the node fills in for parameters that are not set, are not covered." Status: type-checked; proved (`shard-01/S02_replacement.lean`); kills M4 and a three-corner `Shape.ok`.

**`which_values_are_refused`** (CHANGE LEAN SPEC)

```lean
def which_values_are_refused' : Prop :=
  (∀ (x y : UInt32),
    vertexOfRaw x y = none ↔
      ¬ (x.toNat % 0x80000000 < 0x7F800000) ∨ ¬ (y.toNat % 0x80000000 < 0x7F800000)) ∧
  (∀ (b : Nat),
    radiusMm b = none ↔
      ¬ (b % 0x8000000000000000 < 0x7FF0000000000000) ∨ 999999 < val64 b * 1000) ∧
  (∀ (b : Nat),
    (timeoutNs b).isSome = true ↔
      b % 0x8000000000000000 < 0x7FF0000000000000 ∧
      (b / 0x8000000000000000 % 2 = 1 → b % 0x8000000000000000 = 0) ∧
      val64 b < 9200000000) ∧
  (∀ (node : Nat) (hasOwn : Bool) (own : Nat),
    timeoutNs node = none ∨ (hasOwn = true ∧ timeoutNs own = none) →
    sourceTimeoutNs node hasOwn own = none) ∧
  (∀ (v : Int) (n : Nat),
    minPointsOfRaw v = some n ↔ -2 ^ 31 ≤ v ∧ v ≤ 2 ^ 31 - 1 ∧ n = v.toNat) ∧
  (∀ (b : Builder) (cs : List BuilderCall),
    (∃ c ∈ cs, c.Refused) → cmOk (cmNew (cs.foldl BuilderCall.exec b)) = false)
```

&nbsp;

Written: "Exactly which values are refused. The value of a polygon corner is refused exactly when one of its two coordinates is infinite or 'not a number'; a polygon can also be refused as a whole (see bad\_settings\_are\_never\_accepted). A radius is refused exactly when it is infinite, 'not a number', or more than 999.999 m. A time limit is accepted exactly when it is an ordinary number, not negative (minus zero is allowed), and below 9.2 billion seconds. The scanner's time limit is refused whenever the general one is, or its own if it has one. A required number of points is accepted exactly when it fits a 32-bit whole number, and a negative one then counts as 0\. A setting with a refused value makes the whole set of settings refused." Status: type-checked; proved (`shard-01/S04_replacement.lean`); kills M1 and M5.

**`faulty_readings_are_ignored`** (CHANGE LEAN SPEC)

```lean
def faulty_readings_are_ignored' : Prop :=
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (s : Scan) (c : List Coords)
      (h : s.fits c = true),
    let fs : Scan := { s with
      beams := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.fst }
    let fc := ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map Prod.snd
    (step cfg { st with scan := some fs } (.cmd now v (some fc) zoneVerts claims)).2 =
      (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).2 ∧
    { (step cfg { st with scan := some fs } (.cmd now v (some fc) zoneVerts claims)).1 with
        scan := some s } =
      (step cfg { st with scan := some s } (.cmd now v (some c) zoneVerts claims)).1) ∧
  (∀ (stamp rangeMin rangeMax : Nat) (bs₁ bs₂ : List Beam) (b : Beam) (c₁ c₂ : List Coords)
      (x : Coords) (hlen : c₁.length = bs₁.length)
      (h : (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).validBeam b = false),
    (Scan.mk stamp rangeMin rangeMax (bs₁ ++ b :: bs₂)).points (c₁ ++ x :: c₂) =
      (Scan.mk stamp rangeMin rangeMax (bs₁ ++ bs₂)).points (c₁ ++ c₂)) ∧
  (∀ (s : Scan) (c : List Coords) (p : Point),
    p ∈ s.points c ↔
      ∃ b x, (b, x) ∈ s.beams.zip c ∧ s.validBeam b = true ∧ scanPointMm x = p) ∧
  (∀ (s : Scan) (c : List Coords),
    (s.points c).length ≤ (s.beams.filter s.validBeam).length) ∧
  (∀ (s : Scan) (c : List Coords) (h : s.fits c = true),
    s.points c = [] ↔ ∀ b ∈ s.beams, s.validBeam b = false) ∧
  running_program_answers_as_described'
```

&nbsp;

Written: append "…exactly the same, and leaves everything the monitor remembers, apart from the scan itself, the same." Status: type-checked; proved (`shard-01/S05_replacement.lean`, last conjunct as `running_program_answers_as_described`'s replacement); kills M3.

**`non_numeric_command_is_dropped`** (CHANGE LEAN SPEC)

```lean
def non_numeric_command_is_dropped' : Prop :=
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    v.finite = false → step cfg st (.cmd now v scanPts zoneVerts claims) = (st, .silent)) ∧
  (∀ (st : State) (v : Twist), v.finite = false → stepNoClock st v = (st, .silent)) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray),
    m.ok = true → (twistOfRaw lx ly lz ax ay az).finite = false →
    (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims).st = m.st ∧
    cmOutKind (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims) = 0) ∧
  (∀ (m : Monitor) (lx ly lz ax ay az : UInt64),
    m.ok = true → (twistOfRaw lx ly lz ax ay az).finite = false →
    (cmOnCmdNoClock m lx ly lz ax ay az).st = m.st ∧
    cmOutKind (cmOnCmdNoClock m lx ly lz ax ay az) = 0)
```

&nbsp;

Written: "With accepted settings, in any situation, with or without a clock reading, a driving command in which any of the six numbers is infinite or 'not a number' changes nothing the monitor remembers, and nothing is sent for it. (A monitor whose settings were refused answers every command with a stop while it is switched on: see refused\_settings\_mean\_stop.)" Status: type-checked; proved (`shard-01/S07_probes.lean`); kills M3 and M4.

**`far_away_points_change_nothing`** (CHANGE LEAN SPEC)

```lean
abbrev reached (cfg : Config) (l : List MixedEvent) : State := l.foldl (mixedStep cfg) (State.init cfg)

def far_away_points_change_nothing' : Prop :=
  (∀ (s : Shape) (p : Point) (hb : ShapeBounded s)
      (hfar : coordLimit ≤ p.x.natAbs ∨ coordLimit ≤ p.y.natAbs),
    s.contains p = false) ∧
  (∀ (b : Builder) (h : cmOk (cmNew b) = true), (cmNew b).cfg.ok = true) ∧
  (∀ (cfg : Config) (hok : cfg.ok = true) (l : List MixedEvent) (now : Nat)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    ZonesBounded (liveConfig cfg (reached cfg l) zoneVerts claims) ∧
    evaluate cfg (reached cfg l) now scanPts zoneVerts claims =
      match sourcePoints cfg (reached cfg l) now scanPts with
      | none => .stopSource
      | some pts => zonesAction (liveConfig cfg (reached cfg l) zoneVerts claims)
          (pts.filter (·.inRange (coordLimit - 1)))) ∧
  (∀ (c : Coords), (scanPointMm c).inRange coordLimit = true) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ∨
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg st now scanPts zoneVerts claims)) ∧
  running_program_answers_as_described'
```

&nbsp;

Written: "Positions are capped at 1 kilometre from the robot in each direction. With settings the monitor accepts, every zone lies within that distance in every state the monitor can reach from start-up, with or without clock readings. This includes the shape a topic zone receives while the robot runs, which may be a triangle. A point at or beyond the cap is inside no such zone. When the monitor applies an action to a command, it is the action it would apply with such points removed. (The estimates for approach zones are handed over with the command. The surrounding program computes them from the unrounded points; they are not covered.)" Status: type-checked; proved (`shard-02/cm_s08_replacement.lean`, last conjunct as `running_program_answers_as_described`'s replacement); kills M1, M2, M4 and M5.

**`inside_test_is_the_usual_one_plus_the_margin`** (CHANGE LEAN SPEC)

```lean
def inside_test_is_the_usual_one_plus_the_margin' : Prop :=
  ROSlean.CollisionMonitor.Spec.inside_test_is_the_usual_one_plus_the_margin ∧
  (∀ (p a b : Point),
    nearSegment p a b = true ↔
      ∃ t : ℝ, 0 ≤ t ∧ t ≤ 1 ∧
        ((p.x : ℝ) - (a.x + t * ((b.x : ℝ) - a.x))) ^ 2 +
          ((p.y : ℝ) - (a.y + t * ((b.y : ℝ) - a.y))) ^ 2 ≤ 5) ∧
  (∀ (vs : List Point), edges vs = cyclicPairs vs) ∧
  FastCallIsStep ∧
  (∀ (z : Zone) (pts : List Point), z.count pts = pts.countP z.shape.contains) ∧
  (∀ (s : Shape) (p : Point), (ZoneShape.fixed s).contains p = s.contains p)
```

&nbsp;

Written: "The monitor counts a point as inside a polygon exactly when the standard test says so (a line drawn from the point to the right crosses the polygon's edges, the one from the last corner back to the first included, an odd number of times, calculated without rounding error) or the point is at most √5 mm (about 2.24 mm) from an edge, the safety margin. For a plain rectangle the test gives the expected result: every point strictly inside it is inside." Status: type-checked; proved (`shard-07/s42_probe.lean`); kills the 100 m band and the missing closing edge.

**`circle_never_misses_an_obstacle`** (CHANGE LEAN SPEC)

```lean
def circle_never_misses_an_obstacle' : Prop :=
  ROSlean.CollisionMonitor.Margin.Spec.circle_never_misses_an_obstacle ∧
  (∀ (b : Builder) (radius : UInt64) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8) (rmm : Nat)
      (h : radiusMm radius.toNat = some rmm),
    builderAddCircle b radius a r mp en =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.circle rmm)) a r mp en] }) ∧
  (∀ (b : Builder), b.cfg.zones = b.zones.map (·.1)) ∧
  CmNewIsSettings ∧
  FastCallIsStep ∧
  (∀ (z : Zone) (pts : List Point), z.count pts = pts.countP z.shape.contains) ∧
  (∀ (s : Shape) (p : Point), (ZoneShape.fixed s).contains p = s.contains p) ∧
  (∀ (s : Scan) (c : List Coords),
    s.points c = ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map (fun bc => scanPointMm bc.2))
```

&nbsp;

Written: unchanged. Status: type-checked; proved (`shard-07/s40_replacement.lean`); kills a settings call that ignores the radius; the 1 m growth still survives (gap).

**`estimate_caps_the_speed`** (CHANGE LEAN SPEC)

```lean
def EstLe (x y : Nat) : Prop := (x ≤ y ∧ y ≤ F64.one) ∨ F64.one < x ∨ x = 0

def estimate_caps_the_speed' : Prop :=
  FastCallIsStep ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (a : Action)
      (h : (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some a),
    a = evaluate cfg st now scanPts zoneVerts claims) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (pts : List Point)
      (hpts : sourcePoints cfg st now scanPts = some pts),
    evaluate cfg st now scanPts zoneVerts claims =
      zonesAction ((cfg.withShapes (refreshShapes cfg st.shapes zoneVerts)).withClaims claims) pts) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (pts : List Point) (z : Zone)
      (c : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (ha : z.action = .approach c) (he : z.enabled = true) (hs : z.shape.isSet = true)
      (hc : c < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ c) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ c) ∧
  (∀ (cfg : Config) (cs cs' : List Nat) (pts : List Point)
      (h : ∀ k, EstLe (cs'.getD k 0) (cs.getD k 0)),
    actionRatio (zonesAction (cfg.withClaims cs') pts) ≤
      actionRatio (zonesAction (cfg.withClaims cs) pts))
```

&nbsp;

Written: "Provided the scan data is usable, an estimate below 1 for a switched-on approach zone that has a shape is always honoured: the answer the running program sends for the command (with accepted settings) is a stop, or a slowdown by a factor no larger than the estimate. And a lower estimate never leads to a higher speed: if, zone by zone, each estimate of one command is at most the corresponding estimate of another, where an estimate that is missing or is not a number from 0 to 1 counts as 0, the resulting factor is at most the other's." Status: type-checked; proved (`shard-05/S26_replacement.lean`); kills M26a.

**`more_obstacle_points_never_lift_a_stop`** (CHANGE LEAN SPEC)

```lean
def more_obstacle_points_never_lift_a_stop' : Prop :=
  (∀ (cfg : Config) {pts pts' : List Point} (h : pts.Subperm pts') (k : Nat)
      (hk : zonesAction cfg pts = .stopZone k),
    ∃ k', k' ≤ k ∧ zonesAction cfg pts' = .stopZone k') ∧
  (∀ (cfg : Config) {pts pts' : List Point} (h : pts.Subperm pts') (k r : Nat)
      (hb : IsBest cfg.zones pts k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r) ∧
  (∀ (cfg : Config) {pts pts' : List Point} (h : pts.Subperm pts') (k r : Nat)
      (hk : zonesAction cfg pts = .slowdown k r ∨ zonesAction cfg pts = .approach k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r)
```

&nbsp;

Written: "For the same estimates for the approach zones, adding obstacle points never makes the zones more permissive. If a collection of points leads to a stop naming some zone, every collection that contains those points (each as often, in any order) and possibly more leads to a stop naming that zone or an earlier one. If a collection leads to a limiting factor, every such larger collection leads to a stop or to a factor no larger." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M21a–M21c and the phantom factor.

**`with_the_check_off_scan_data_never_causes_a_stop`** (CHANGE LEAN SPEC)

```lean
def S23_step1 : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (cfg.sourceEnabled = false ∨ cfg.sourceTimeout = 0) →
    evaluate cfg st now scanPts zoneVerts claims ≠ .stopSource

def S23_step2 : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
    (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    cfg.sourceEnabled = true → cfg.sourceTimeout = 0 → NoScanPoints st scanPts →
    sourcePoints cfg st now scanPts = some [] ∧
      evaluate cfg st now scanPts zoneVerts claims = zonesAction (liveConfig cfg st zoneVerts claims) []

def S23_entry : Prop :=
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    (m.cfg.sourceEnabled = false ∨ m.cfg.sourceTimeout = 0) →
    (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity ≠
      some .stopSource) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    m.cfg.sourceEnabled = true → m.cfg.sourceTimeout = 0 →
    NoScanPoints m.st (pointsOfRaw hasPoints points) →
    ∀ a, (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity =
      some a →
      a = zonesAction (liveConfig m.cfg m.st (decodeZoneVerts zoneVerts) (decodeClaims claims)) [])

def with_the_check_off_scan_data_never_causes_a_stop' : Prop :=
  S23_step1 ∧ S23_step2 ∧ S23_entry
```

&nbsp;

Written: "If the scanner is disabled or its time limit is 0 (counted in whole nanoseconds, so a positive setting such as 5e-10 s that converts to 0 counts as 0), the monitor never orders a stop on the grounds of unusable scan data. The running program (with accepted settings, at most about four billion zones) never answers a command that has a clock reading with that stop. A command without a clock reading is answered with the same 'invalid source' stop whatever the settings; see no\_clock\_means\_stop. With a time limit of 0, an enabled scanner and no usable positions (or no scan at all), the zones are tested against no obstacle points at all. The decision, and any answer the running program gives, is then the zones' decision for no points, so an obstacle that would otherwise stop the robot does not." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M23b, M23c and M\_E4.

**`shape_request_reports_what_happened`** (CHANGE LEAN SPEC)

```lean
def shape_request_reports_what_happened' : Prop :=
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray),
    cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true ↔
      m.ok = true ∧
        ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh) ∧
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true),
    ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
      cmOnShape m zone foreign hasVerts verts =
        { m with st := { m.st with shapes := m.st.shapes.set zone.toNat (some sh) }, out := .silent,
                 accepted := true }) ∧
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = false),
    cmOnShape m zone foreign hasVerts verts = { m with out := .silent, accepted := false }) ∧
  (∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
      (h : cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true)
      (hk : zone.toNat < m.st.shapes.length),
    cmShapeUnusable (cmOnShape m zone foreign hasVerts verts) zone = true ↔
      ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts) (foreign != 0) = some sh ∧
        sh.unusable = true)
```

&nbsp;

Written: "After a zone-shape request, the program reports that it was accepted exactly when its settings were accepted and the description accepts the shape. If it was, exactly that zone's shape was replaced and nothing else changed (the request itself sends nothing), and, for a zone the monitor holds a shape for, the 'unusable shape' flag is raised exactly when the zone was marked unusable. If it was not, nothing changed." Status: type-checked; proved (`shard-08/r48_r49_r50_replacements.lean`); kills M48a and M48c.

**`skipping_unneeded_work_changes_nothing`** (CHANGE LEAN SPEC)

```lean
def skipping_unneeded_work_changes_nothing' : Prop :=
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64),
    cmCmdPlan m now lx ly lz ax ay az = 0 ∨ cmCmdPlan m now lx ly lz ax ay az = 1 ∨
      cmCmdPlan m now lx ly lz ax ay az = 3) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hok : m.ok = true),
    cmCmdPlan m now lx ly lz ax ay az = 3 ↔
      m.st.phase = .active ∧ (twistOfRaw lx ly lz ax ay az).finite = true ∧
        m.cfg.sourceEnabled = true ∧
        ∃ s, m.st.scan = some s ∧ ¬ (0 < m.cfg.sourceTimeout ∧ s.stamp + m.cfg.sourceTimeout < now.toNat)) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hok : m.ok = false),
    cmCmdPlan m now lx ly lz ax ay az = 0) ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts zoneVerts' claims claims' : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 0),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts' claims') ∧
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints hasPoints' : UInt8)
      (points points' zoneVerts claims : ByteArray)
      (h : cmCmdPlan m now lx ly lz ax ay az = 1),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints' points' zoneVerts claims)
```

&nbsp;

Written: "Before a command, the program says how much data the answer will need: none, zone shapes only, or everything. When it says 'none', the answer of the command call the robot uses is the same whatever data is handed over; when it says 'zone shapes only', that answer does not depend on the scan positions. With accepted settings it asks for everything exactly when the monitor is switched on, the command consists of ordinary numbers, the scanner is enabled and a scan is stored that is not too old; a monitor whose settings were refused never asks for any data." Status: type-checked; proved (`shard-08/r48_r49_r50_replacements.lean`); kills M50d.

**`clear_surroundings_for_one_command`** (CHANGE LEAN SPEC)

```lean
def S20_entry : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray) (pts : List Point),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    m.st.phase = .active → (twistOfRaw lx ly lz ax ay az).finite = true →
    sourcePoints m.cfg m.st now.toNat (pointsOfRaw hasPoints points) = some pts →
    (∀ z ∈ (liveConfig m.cfg m.st (decodeZoneVerts zoneVerts) (decodeClaims claims)).zones,
      z.triggered pts = false) →
    (∀ z ∈ (liveConfig m.cfg m.st (decodeZoneVerts zoneVerts) (decodeClaims claims)).zones,
      ∀ c, z.action = .approach c → c = F64.one) →
    (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity =
      if (twistOfRaw lx ly lz ax ay az).planarZero = true ∧ m.st.prevZero = true ∧
          m.st.stopStamp + m.cfg.stopPubTimeout < now.toNat
      then none else some .pass

def clear_surroundings_for_one_command' : Prop :=
  ROSlean.CollisionMonitor.Spec.clear_surroundings_for_one_command ∧ S20_entry
```

&nbsp;

Written: "For one command in any situation: if the monitor is switched on, the command consists of ordinary numbers, the scan data is usable, no zone is triggered and every approach zone is told 'no collision expected', then the decision is to let the command through. The running program (with accepted settings, at most about four billion zones, whatever happened before) answers 'let the command through' for it. The surrounding program then sends the forward, sideways and turning speeds as received and the other three components as zero, as the original does; that copying is trusted, not proved. The one exception: if those three speeds are all zero and zero speed has already been called for longer than the stop-repeat time, the answer is to send nothing." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M20a and M\_E1.

**`unusable_scan_data_for_one_command`** (CHANGE LEAN SPEC)

```lean
def S22_entry : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
    (points zoneVerts claims : ByteArray),
    m.ok = true → m.cfg.zones.length ≤ 2 ^ 32 →
    m.st.phase = .active → (twistOfRaw lx ly lz ax ay az).finite = true →
    SourceInvalid m.cfg m.st now.toNat (pointsOfRaw hasPoints points) →
    (readBack (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims)).velocity =
      if m.st.prevZero = true ∧ m.st.stopStamp + m.cfg.stopPubTimeout < now.toNat
      then none else some .stopSource

def unusable_scan_data_for_one_command' : Prop :=
  ROSlean.CollisionMonitor.Spec.unusable_scan_data_for_one_command ∧ S22_entry
```

&nbsp;

Written: "For one command in any situation, with the monitor switched on and the command made of ordinary numbers: if the scanner check is on and no scan is stored, or the stored scan is older than the time limit (whatever positions the command carries), or the command carries no usable positions for it (whatever scan is stored), then a stop is called for. The running program (with accepted settings, at most about four billion zones, whatever happened before) answers with that stop, unless zero speed has already been called for longer than the stop-repeat time; then it answers 'send nothing'. The check is on when the scanner is enabled and its time limit, counted in whole nanoseconds, is above zero; a positive setting that converts to 0 whole nanoseconds (for example 5e-10 s) counts as 0 and turns the check off. A scan stamped in the future is not older than the limit until its stamp plus the limit has passed." Status: type-checked; proved (`shard-04/REPLACEMENTS.lean`); kills M22a–M22c, M22e and M\_E2.

**`without_approach_zones_estimates_are_irrelevant`** (CHANGE LEAN SPEC)

```lean
def without_approach_zones_estimates_are_irrelevant' : Prop :=
  (∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims claims' : ByteArray)
      (h : ∀ z ∈ m.cfg.zones, ∀ c, z.action ≠ .approach c),
    cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims =
      cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims') ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims claims' : List Nat)
      (h : ∀ z ∈ cfg.zones, ∀ c, z.action ≠ .approach c),
    step cfg st (.cmd now v scanPts zoneVerts claims) =
      step cfg st (.cmd now v scanPts zoneVerts claims'))
```

&nbsp;

Written: "If no approach zone is configured, the estimates handed over with a command have no effect whatsoever on what the running program answers or on what it remembers." Status: type-checked; proved (`shard-05/S27_replacement.lean`) for every monitor; a fast call that read the estimates would now be killed.

**`approach_zone_without_shape_never_acts`** (CHANGE LEAN SPEC)

```lean
def approach_zone_without_shape_never_acts' : Prop :=
  FastCallIsStep ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (v : Twist) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none),
    (∀ r, (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity ≠ some (.approach k r)) ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report ≠ some (.approach k)) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat) (k : Nat) (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0) (ht : z0.shape = .topic)
      (hn : st.shapes.getD k none = none) (r : Nat),
    evaluate cfg st now scanPts zoneVerts claims ≠ .approach k r)
```

&nbsp;

Written: "An approach zone whose shape is supplied while running (for example the robot's outline) and has not been supplied yet is never named as the zone behind an approach slowdown, in the velocity the running program sends or in its status report (with accepted settings), whatever its estimate." Status: type-checked; proved (`shard-05/S28_replacement.lean`); kills M28d (argued: the conjunct states exactly what M28d breaks).

**`silent_unless_switched_on`** (CHANGE LEAN SPEC)

```lean
def E1 : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray) (hp : m.st.phase ≠ .active),
    (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims).out = .silent ∧
    (cmOnCmdFast m now lx ly lz ax ay az hasPoints points zoneVerts claims).st = m.st ∧
    (cmOnCmdNoClock m lx ly lz ax ay az).out = .silent ∧
    (cmOnCmdNoClock m lx ly lz ax ay az).st = m.st

def E2 : Prop :=
  ∀ (m : Monitor) (cs : List Call) (hok : m.ok = true),
    (cs.foldl Call.execFast m).st = (run m.cfg m.st (events cs)).1

def E3 : Prop :=
  ∀ (cfg : Config) (st : State) (es : List Event),
    (run cfg st es).1.phase = phaseAfter st.phase es

def silent_unless_switched_on' : Prop :=
  Spec.silent_unless_switched_on ∧ E1 ∧ E2 ∧ E3
```

&nbsp;

Written: append "This holds for the running program: in any state in which the monitor is not switched on, a driving command, with or without a clock reading, gets no answer and changes nothing; and with accepted settings, the program's state after any sequence of requests is the one the description reaches." Status: type-checked; proved (`shard-05/S29_S31_replacement.lean`); kills M29e.

**`command_while_switched_off_is_dropped`** (CHANGE LEAN SPEC)

```lean
def command_while_switched_off_is_dropped' : Prop :=
  E1 ∧ Spec.command_while_switched_off_is_dropped
```

&nbsp;

Written: "In any situation in which the monitor is not switched on, a driving command, with or without a clock reading, changes nothing the running program remembers, and nothing is sent for it." Status: type-checked; proved (`shard-05/S29_S31_replacement.lean`); kills M31c and M31d.

**`movement_is_never_held_back`** (CHANGE LEAN SPEC)

```lean
def movement_is_never_held_back' : Prop :=
  running_program_answers_as_described' ∧ ROSlean.CollisionMonitor.Spec.movement_is_never_held_back
```

&nbsp;

Written: unchanged, with "This holds for the running program." appended. Status: type-checked; proved conjunct by conjunct (repo, `shard-08/r47_replacement.lean`); adds only the link to the exported calls.

**`below_one_means_from_zero_up_to_one`** (CHANGE WRITTEN SPEC) Written: "A slowdown or approach factor is stored as a bit pattern, and the specs say 'below 1' by comparing patterns. A pattern compares below the pattern of 1 exactly when its sign bit is clear and its size is below that of 1.0, that is, when it stands for a number from \+0 up to, but not including, 1\. Minus zero, whose sign bit is set, does not count as below 1." Make the same change at `PROVED.md:170`. Status: no Lean change; the existing proof stands and matches the new English in both directions.

## Proposed new specs

**`live_zones_are_the_configured_zones` and `zone_is_triggered_exactly_when`.** "The zones a command is tested against are the configured zones, in order. A zone with a configured shape keeps it; a zone fed by a topic has the last usable shape it received, moved with the newest transform, or no shape if it has received none. Each keeps its switch and threshold. An approach zone carries the estimate handed over with this command for it, or 0 ('collision now') if none was; any other zone keeps its action. A zone is triggered exactly when it is switched on, has a shape, and at least its set number of the given points lie inside that shape." Lean: in the shared collision-monitor block above. Status: type-checked; proved (`shard-04/PROPOSED_live_zone_shape.lean`, `shard-04/REPLACEMENTS.lean`); kills M24c, M25e and MT, and by its statement the fixed-zone and estimate mutants D and C \[A\].

**`points_tested_are_the_scans_valid_readings`.** "The zones are tested against exactly the valid readings of the stored scan, in scan order, each at the position handed over with the command. There are no points if the scanner is disabled, or if its time limit is 0 and there is no scan or no usable position." Lean: `PointsAreReadings` in the shared block above. Status: type-checked; proved (the repo's secondary spec `sourcePoints_eq_some_iff`); kills B, and with the replacement for `what_a_valid_reading_is` the `F32.isNaN` mutant.

**`scan_changes_only_the_stored_scan`.** "A scan received while the monitor is set up or switched on replaces the stored scan and changes nothing else; in any other stage it changes nothing. Nothing is sent for it. The running program (with accepted settings) does exactly this."

```lean
def scan_changes_only_the_stored_scan : Prop :=
  (∀ (m : Monitor) (nowNs : UInt64) (stampNs : Int64) (rangeMinBits rangeMaxBits : UInt32)
      (ranges : ByteArray) (hok : m.ok = true),
    (cmOnScan m nowNs stampNs rangeMinBits rangeMaxBits ranges).st =
      (step m.cfg m.st (.scan nowNs.toNat (scanOfRaw stampNs rangeMinBits rangeMaxBits ranges))).1) ∧
  (∀ (cfg : Config) (st : State) (now : Nat) (s : Scan),
    step cfg st (.scan now s) =
      (if st.phase = .inactive ∨ st.phase = .active then { st with scan := some s } else st, .silent))
```

&nbsp;

Status: type-checked; proved (`shard-05/Gaps.lean`); kills MG1a, MG1a′ and MG1b.

**`no_clock_command_changes_only_the_zero_record`.** "With accepted settings, a command without a clock reading changes the running monitor exactly as the description says. If the command is handled, only the record of repeated zeros (cleared) and the status reported last ('invalid source') change, and the stage, the stored scan, the zone shapes and the stop time stay as they were. If it is not handled, nothing changes. With refused settings it changes nothing the monitor keeps." Lean: in the replacement for `after_the_clock_returns` above. Status: type-checked; proved (`shard-06/replacements_and_proposals.lean`); kills MB and MA.

**`accepted_time_limit_is_used_as_given`.** "A time limit that is accepted is used as the number of nanoseconds it stands for, up to the rounding of one multiplication in floating point and the cut to whole nanoseconds, as upstream computes it."

```lean
def accepted_time_limit_is_used_as_given : Prop :=
  ∀ (b n : Nat), timeoutNs b = some n →
    (n : ℝ) ≤ val64 b * 1000000000 * (1 + (2 : ℝ)⁻¹ ^ 53) ∧
    val64 b * 1000000000 * (1 - (2 : ℝ)⁻¹ ^ 53) < (n : ℝ) + 1
```

&nbsp;

Status: type-checked; not proved (believed true); kills the ×1000 mutant (`shard-01/G1_timeout_scale.lean`); a matching clause is needed for the default path through `nsViaSeconds`.

**`polygon_interior_is_counted`.** "If an obstacle point lies strictly inside a polygon zone as configured, by the crossing rule calculated exactly, the monitor counts it as inside, given corners rounded by at most half a millimetre and the point by less than one millimetre in each direction."

```lean
def crossesR (p a b : ℝ × ℝ) : Prop :=
  ((p.2 ≤ a.2) ↔ (b.2 < p.2)) ∧ p.1 < a.1 + (p.2 - a.2) * (b.1 - a.1) / (b.2 - a.2)
open Classical in
noncomputable def insideR (vs : List (ℝ × ℝ)) (p : ℝ × ℝ) : Prop :=
  (cyclicPairs vs).countP (fun e => decide (crossesR p e.1 e.2)) % 2 = 1
def polygon_interior_is_counted : Prop :=
  ∀ (vs : List (ℝ × ℝ)) (rnd : ℝ × ℝ → Point)
    (hr : ∀ v ∈ vs, |v.1 - (rnd v).x| ≤ 1 / 2 ∧ |v.2 - (rnd v).y| ≤ 1 / 2)
    (q : ℝ × ℝ) (hin : insideR vs q) (p' : Point) (hpx : |q.1 - p'.x| < 1) (hpy : |q.2 - p'.y| < 1),
    (Shape.polygon (vs.map rnd)).contains p' = true
```

&nbsp;

Status: type-checked; not proved and no counterexample searched; argued from the boundary moving by at most 0.71 mm and the point by less than 1.42 mm, which together stay below the √5 mm margin.

**`zones_are_at_most_slightly_larger`.** "A point the monitor counts as inside a zone is barely outside the zone as configured: a circle counts exactly the points whose squared distance is below its radius, which exceeds the configured radius by less than 2 mm, and a polygon's safety margin is exactly 'at most √5 mm from an edge'."

```lean
def zones_are_at_most_slightly_larger : Prop :=
  (∀ (r : Nat) (p : Point),
    (Shape.circle r).contains p = true ↔ p.x ^ 2 + p.y ^ 2 < (r : Int) ^ 2) ∧
  (∀ (b r : Nat) (h : radiusMm b = some r), (r : ℝ) < val64 b * 1000 + 2) ∧
  (∀ (p a b : Point),
    nearSegment p a b = true ↔
      ∃ t : ℝ, 0 ≤ t ∧ t ≤ 1 ∧
        ((p.x : ℝ) - (a.x + t * ((b.x : ℝ) - a.x))) ^ 2 +
          ((p.y : ℝ) - (a.y + t * ((b.y : ℝ) - a.y))) ^ 2 ≤ 5)
```

&nbsp;

Status: type-checked; proved (`shard-07/s_gaps.lean`, from the secondary specs `contains_circle_iff`, `nearSegment_iff` and `radiusMm_lt`); kills the 1 m circle growth and the 100 m band.

**`approach_zone_applies_its_estimate`.** "A switched-on approach zone that has a shape, and that is not triggered by the obstacle points, asks for exactly its estimate when the estimate is a number from 0 to 1 (with answer\_rule, the answer is then that factor unless another zone asks for less or a stop zone is triggered)."

```lean
def approach_zone_applies_its_estimate : Prop :=
  ∀ (z : Zone) (c : Nat) (pts : List Point)
    (ha : z.action = .approach c) (he : z.enabled = true) (hs : z.shape.isSet = true)
    (ht : z.triggered pts = false) (hc : c ≤ F64.one),
    z.demand pts = some c
end Review.CM
```

&nbsp;

Status: type-checked; proved (`shard-05/Gaps.lean`); kills the "every predicted collision means 0" mutant.

## Not checked

- 326 Lean specs not named in specs.csv were not reviewed, because this run covers only the specs named in specs.csv: 191 secondary specs (`SPEC/SECONDARY_SPECS/CollisionMonitor` 183, `Mux` 8\) and 135 parts of in-scope specs (`PROOF/ROSlean/CollisionMonitor` 122, `Mux` 13), read only to judge their primaries. Several missing links above already exist there (`step_cmd_prevZero`, `applyNoClock_of_ok`, `sourcePoints_eq_some_iff`, `nearSegment_iff`, `coordMm_abs_le`, `radiusMm_ge`).  
- The C++ shims (transforms, the approach simulation, `apply_answer`, the byte encoders, `clock_valid_`), `runtime.c`, the Lean and C compilers and ROS are trusted and were not verified.  
- Survival across the whole set is machine-checked only where marked \[MC\] (dependency closure in `scratch/merge/Deps.lean` and `DepsConj.lean`, plus the shards' re-proofs); elsewhere it is argued.  
- Port fidelity was compared against twist\_mux 4.5.0 and nav2\_collision\_monitor at 6be3614; every difference found is a documented D/ND entry. `nav2_util::validateTwist` (outside the pinned package) and rclcpp's `list_parameters` order were not compared.  
- Phase 6: no formally verified velocity multiplexer was found. Prior collision-avoidance proofs ([Mitsch et al., KeYmaera X](https://arxiv.org/abs/1605.00604); the [SAMS safety component, Isabelle](https://dfki.de/fileadmin/user_upload/import/4425_safecert08.pdf)) prove that the robot stops before a collision, from braking dynamics and sensor uncertainty; these specs claim only decisions about configured zones, a design choice inherited from upstream, so no gap was added. [LeanSafeHRC](https://arxiv.org/abs/2611.37697), a Lean 4 runtime safety monitor, was found but its properties were not compared.  
- Suspicion: `transform_tolerance` is not range-checked, and a NaN reaches `duration_cast` (`collision_monitor_node.cpp:225-226`).  
- Suspicion: the shim's approach simulation may keep upstream's habit of returning the time before the step in which the collision is found; it was not compared with `getCollisionTime`.  
- Suspicion: a command's time is read before the transform waits, so it may be evaluated with a time from before the clock came back.  
- The `.dev/` notes the docs cite were not read (dotfiles).

VERDICT: 52% Spec Acceptance Score (50 of 50 reviewed)