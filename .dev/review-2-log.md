# Review 2: log of gaps, comments and decisions

Working through `review-2-ROSlean.md` (review of commit e012872, 50 specs) on
branch `review-2-gaps`. One entry per group: the gap, the comment and
suggestion, the decision, and what changed.

Note: the proofs the review cites (`shard-0N/…`, `scratch/merge/…`) are not in
this repository, so every accepted replacement is proved again here.

## Planned order

1. Mux settings path (the "most damaging" gap): **done, closed by the user on 10 December 2026**
2. The reading rule (must every spec itself reach the exported calls?): **done**
3. Which zones and scan points a command is judged by (`liveConfig`, `Zone.triggered`, `sourcePoints`, `validBeam`): **done, closed by the user on 10 December 2026**
4. Clockless command and scan effects on state; the collision monitor bridge: **done (implemented in the cloud session; independent review recorded below)**
5. Mux lock specs (`emergency_lock_blocks_everything` and the two consequences): **done within group 1**
6. Settings acceptance (refused values, time-limit scale, "recorded as given"): **done, commit `a597650`; review fixes in `8455012`**
7. Geometry (polygon sign, interior, zones bounded from above, rounding direction): **done, commit `8455012`; review fixes in `fb960f4`**
8. Stop-repeat and lifecycle (first zero, first command after switching on, report memory): **done, commit `3f649f5`; review fixes in `6ffb690`**
9. Topic shapes (unusable, shapeless, own-zone-only, shape request report): **done, commit `6ffb690`; review fixes in `166ef56`**
10. Approach estimates and monotonicity: **done, commit `a28fc4b`; review fixes in `8857496`**
11. Wording-only fixes (`below_one…`, `differences.md`, `PROVED.md:169`): **done, commit `2a2ccbf`; review fixes in `8857496`**
12. C++ shim decisions: disclose only: **done, commit `2a2ccbf`; review fixes in `8857496`**

After the groups: four changes the user asked for, commit `05cf6d4`; run and
reviewed on the user's machine afterwards (last two entries of this log).

---

## Group 1: mux priorities can collapse unseen

**Status:** done, commit `087fa83`.

**Review items covered:** gap "mux priorities can collapse unseen" (most
damaging); verdicts on `settings_keep_their_order`,
`unreasonable_settings_made_harmless`, `running_program_follows_the_rule`.

**The gap.** The three specs about how raw settings become the mux's
configuration were stated in terms of the code's own helper `handleOfRaw`,
and nothing said what it returns for a positive value.

- If `handleOfRaw` mapped every positive priority to 1, all 50 theorems still
  held, and an emergency-stop lock at 100 no longer blocked a source at 10.
- `builderNew` was not pinned, so a phantom first source survived too.
- "A priority-0 source is never chosen" and "a time limit of 0 switches expiry
  off" were in the English but not in the Lean.

**Comment.** The finding is right and the fix is cheap: `handleOfRaw` is one
line, and the proof is unfolding plus a fold over `++`.

**Suggestion.**

- `settings_keep_their_order`: keep the per-call conjuncts (they cover any
  interleaving of calls) and add a closed form that names no helper.
- `unreasonable_settings_made_harmless`: add the two missing claims on the
  running program, phrased through the forwarding rule and not through the
  code's helpers `inputLive`/`lockActive` as the review does.
- `running_program_follows_the_rule`: leave the Lean alone (it is the bridge
  spec); do not nest the settings spec inside it as the review does. Fix the
  English only.
- Docstrings: say that set-up order is the `list_parameters` order (ASCII
  order of names, not file order) and that this step is C++ and not proved.

**Decision (user).** Do as suggested and commit.

**What changed.**

- New spec definition `builderOf ins locks` (`SPEC/DEFS/Mux/FFI.lean`): the
  builder after `builderNew`, one `builderAddInput` per source, then one
  `builderAddLock` per lock. This is the order the node uses
  (`twist_mux_node.cpp:58-64`).
- `settings_keep_their_order`: new first conjunct. For any raw lists,
  `(muxNew (builderOf ins locks)).cfg` is exactly the lists with priority
  `min p.toNat 255` and time limit `t.toNat`. Proved by `muxNew_builderOf_cfg`.
- `unreasonable_settings_made_harmless`: three new conjuncts on the running
  program (`muxForward (muxOnInput (cs.foldl Call.exec (muxNew …)) …)`):
  - a source with priority ≤ 0 is never forwarded
    (`not_forward_of_priority_nonpos`);
  - a source with time limit ≤ 0 blocks a weaker source at any time
    (`not_forward_of_stronger_unlimited`);
  - with all lock time limits ≤ 0, a lone source with positive priority is
    forwarded at any time unless a lock call said "on"
    (`forward_of_unlimited_locks`).
- `running_program_follows_the_rule`: Lean unchanged; English gained "a
  negative value counts as 0 and a priority above 255 as 255".
- Docs updated: `PROVED.md`, `docs/FROM_THEOREMS_TO_CODE.md` (link 3),
  `docs/twist_mux/THEOREMS.md`, `SRC/LEAN/README.md`, the Correctness README,
  `DEPENDENCY_GRAPH.md`/`.dot`, `dependencies.json`, `specs.csv`.

**Worth knowing.**

- The second new conjunct needs the weaker source's raw priority to be
  strictly below the other's and below 255, because two sources at or above
  255 tie after the cap.
- The new proofs use `forwarding_rule`, `running_program_follows_the_rule` and
  `settings_keep_their_order`, so the dependency graph now marks those three
  as promoted: 5 → 8 promoted primaries, 135 → 139 parts.

**Checked.** `scripts/build_all.sh --skip-ros --skip-playground` passes: build,
`specs.csv`, spec graph, axioms of all 50 specs. ROS and playground steps were
skipped because no executable code changed.

### Review of the group 1 fix (received after group 2)

**Status:** done, commit `5e5dad5`.

**Findings, and whether I agree.**

1. *The `.cfg` field is pinned, not the configuration the program runs with.*
   `settings_keep_their_order` speaks of `(muxNew b).cfg`,
   `running_program_follows_the_rule` of `Config.ofRaw b.inputs b.locks`; no
   spec equates them for `b = builderOf …`. A coordinated mutant (time limits
   ×1000 in `handleOfRaw`, a second config that `step` uses, `.cfg` showing the
   right values) satisfies everything. **Agree.** I dropped the review's second
   `S14R` conjunct without asking what it was for.
2. *`running_program_follows_the_rule`: docstring changed, Lean did not.*
   **Agree.** The new sentence promises something the statement, which is for
   an arbitrary builder, does not say.
3. *The lock sentence of `unreasonable_settings_made_harmless` is wider than
   its conjunct* (one source only, every lock unlimited, no lock ever 'on').
   **Agree.**
4. *Wording:* "after the cap" is missing; "to the nanosecond" hides the C++
   seconds-to-nanoseconds conversion (`timeout_to_ns`); conjuncts 2–4 of
   `settings_keep_their_order` are redundant. **Agree with all three.**

**Proposed follow-up.**

- New spec-side definition `configOf ins locks : Config`: the explicit
  configuration (priority `min p.toNat 255`, time limit `t.toNat`, in order).
- `running_program_follows_the_rule`: restate on the raw settings. For any
  `ins locks cs i t`, the decision of the program built by `builderOf ins
  locks` equals `step` after `run` on `configOf ins locks`. This closes
  finding 1 in one statement and makes the docstring sentence of finding 2
  true.
- `settings_keep_their_order`: keep only `(muxNew (builderOf ins locks)).cfg =
  configOf ins locks`; drop the three helper conjuncts. Docstring: the time
  limit is the whole number of nanoseconds the node hands over; reading,
  ordering and the conversion from seconds are C++ and not proved.
- `unreasonable_settings_made_harmless`: replace the lone-source lock conjunct
  by a general one: for any sources, locks and history, a lock with a time
  limit ≤ 0 whose latest message did not say 'on' (or that never spoke) has no
  effect on any decision, stated as "the decision is the same as with that
  lock's priority set to 0". Docstring: "of lower priority after the cap".
- Lessons recorded in `.dev/spec-fix-checklist.md`.

**Open question: the three conjuncts to drop, and interleaving.**

`settings_keep_their_order` has four conjuncts. The first was added in group
1; the other three are the original spec:

```lean
-- 1. the closed form (added in group 1)
(∀ ins locks, (muxNew (builderOf ins locks)).cfg = { inputs := …, locks := … }) ∧
-- 2. Config.ofRaw caps each priority and changes nothing else
(∀ (ins locks : List Handle),
  (Config.ofRaw ins locks).inputs = ins.map Handle.clamp ∧
  (Config.ofRaw ins locks).locks = locks.map Handle.clamp) ∧
-- 3. one add-input call appends one source and leaves the locks alone
(∀ (b : Builder) (p t : Int64),
  (builderAddInput b p t).inputs = b.inputs ++ [handleOfRaw p t] ∧
  (builderAddInput b p t).locks = b.locks) ∧
-- 4. one add-lock call appends one lock and leaves the sources alone
(∀ (b : Builder) (p t : Int64),
  (builderAddLock b p t).locks = b.locks ++ [handleOfRaw p t] ∧
  (builderAddLock b p t).inputs = b.inputs)
```

The proposal drops 2, 3 and 4.

What they say that the closed form does not: conjunct 1 is about one sequence
of calls (`builderNew`, every `builderAddInput`, then every `builderAddLock`),
which is what the node does (`twist_mux_node.cpp:58-66`). Conjuncts 3 and 4
are about a single call on any builder, so they also cover interleaved calls
(input, lock, input, lock) and builders that did not start from `builderNew`.
With conjunct 1 alone, a `builderAddInput` that clears the locks would satisfy
the spec, because in `builderOf` no lock exists yet when sources are added.

Why drop them anyway:

- The node never interleaves; its only call order is the one in `builderOf`.
- They are phrased with the code's own helpers ("appends `handleOfRaw p t`",
  "maps `Handle.clamp`"), which is the weakness the review found: they pin
  order but not values.
- Conjunct 2 becomes unreachable once the link spec is stated on `configOf`.

Alternative that keeps interleaving covered without helpers: define a
spec-side list of set-up calls (`addInput p t` or `addLock p t`, in any
order) and state that after `builderNew` and any such list the configuration
is `configOf` of the sources in the list and the locks in the list, each in
order of appearance. Strictly stronger than conjuncts 1, 3 and 4 together;
costs one small inductive type and a longer proof. The link spec would be
stated over the same call lists.

Recommendation: the simpler version (drop 2–4, keep `builderOf`). Parts count
goes 139 → 136.

**Decision (user).** (b): generalise to any sequence of set-up calls.

**What changed in the follow-up (commit `5e5dad5`).**

- Spec-side definitions (`SPEC/DEFS/Mux/FFI.lean`), replacing `builderOf`:
  - `SetupCall` (`addInput p t` or `addLock p t`) and `builderAfter s`: the
    settings after the set-up calls `s`, in any order, starting from
    `builderNew`.
  - `sourcesOf s`, `locksOf s`: the raw (priority, time limit) pairs the calls
    carried, in order.
  - `configOf sources locks`: the configuration raw settings stand for
    (priority `min p.toNat 255`, time limit `t.toNat`). Not code of the program.
- `running_program_follows_the_rule` (finding 1 and 2): now for any set-up
  calls `s` and message calls `cs`: the decision of the program built by
  `builderAfter s` equals `step` after `run` on
  `configOf (sourcesOf s) (locksOf s)`. The link itself says which
  configuration the program decides by, so a program that shows one
  configuration and uses another makes it false. Proved by
  `muxForward_after_setup`.
- `settings_keep_their_order` (finding 4c, option b): one statement,
  `(muxNew (builderAfter s)).cfg = configOf (sourcesOf s) (locksOf s)` for any
  `s`. The three helper conjuncts are gone; interleaved calls are covered.
  Docstring: names reading, the seconds-to-nanoseconds conversion and the call
  order as C++ and not proved (finding 4b).
- `unreasonable_settings_made_harmless` (finding 3 and 4a), all over any
  set-up calls `s`:
  - no priority of `configOf …` is above 255 (replaces the three helper
    conjuncts on `handleOfRaw` and `Config.ofRaw`);
  - a source with priority ≤ 0 is never forwarded;
  - a source with time limit ≤ 0 blocks, at any time, a source whose raw
    priority is lower and below 255 (docstring now says so);
  - general lock statement: for any sources, locks and history, if lock `j`
    has time limit ≤ 0 and its latest message did not say 'on'
    (`lastLockValue j … false = false`), the decision equals that of the
    set-up `s'` with the same sources and the same locks except that lock
    `j` has priority 0. Proved by `forward_eq_of_unlimited_lock_off`.
- Counts: 134 parts (was 139); 7 promoted primaries (was 8:
  `settings_keep_their_order` is no longer used by another spec's proof).
- Docs: `PROVED.md`, `docs/FROM_THEOREMS_TO_CODE.md` (links 2 and 3),
  `docs/twist_mux/THEOREMS.md`, READMEs, dependency graph files, `specs.csv`.

**Checked against `.dev/spec-fix-checklist.md`.** The link, the settings spec
and the ≤ 0 statements all meet on `configOf (sourcesOf s) (locksOf s)` or
speak of the program's calls directly; each docstring sentence has a conjunct
of the same generality. `scripts/build_all.sh --skip-ros --skip-playground`
passes (axioms ok for 50 specs).

### Docstring and content of `settings_keep_their_order` (user feedback)

**Status:** done, commit `38b7e2a`. Group 1 stays open until the user says it
is done.

**Feedback 1 (user).** The docstring is confusing: it does not make clear what
is not proved (done by C++), and it lists conditions that the Lean does not
state explicitly but only through helper definitions. Name the properties,
then refer to the helper so that a reader can check it there.

**Feedback 2 (user).** "Where are all those properties of `configOf` proven?"
Answer: nowhere. The spec proved one equation, `cfg = configOf (sourcesOf s)
(locksOf s)`; the listed properties were a reading of three definitions. A
wrong `configOf` with matching code would keep the theorem true.

**Options offered.** (1) say so honestly in the docstring; (2) prove the
properties as conjuncts in elementary terms; (3) inline the explicit
configuration. **Decision (user): option 2.**

**What changed.** `settings_keep_their_order` now has four conjuncts:

1. Before any set-up call the mux holds no source and no lock.
2. For any set-up calls `s` and any `p t`: after `s ++ [addInput p t]` the
   sources are those after `s` plus exactly one handle `h` at the end, the
   locks are unchanged, and `h` satisfies: `p < 0 → priority 0`;
   `0 ≤ p ≤ 255 → priority p`; `255 < p → priority 255`;
   `t < 0 → time limit 0`; `0 ≤ t → time limit t`.
3. The same for `addLock`, with sources and locks swapped.
4. The one-formula form used by the other specs:
   `(muxNew (builderAfter s)).cfg = configOf (sourcesOf s) (locksOf s)`.

Conjuncts 1–3 name no spec-side definition except `builderAfter`; together
with 4 they pin `configOf (sourcesOf s) (locksOf s)` by proof. Docstring:
five numbered proved things, then the three unproved C++ steps.
`running_program_follows_the_rule`: docstring names the formula and points to
`settings_keep_their_order` for what it is and for the unproved steps.
Parts: 137. Checklist point 8 extended ("read" is not "proved").

### "Proven" only if proven and needed (user rule)

**Status:** done, commit `e6424c3`. Group 1 stays open until the user says it
is done.

**Rule (user).** Whenever we say something is proven, it needs to be proven.
And only say something is proven if it is actually needed. In this case: does
it matter that no priority in use is above 255? It may matter.

**Answer.** The bare fact does not matter to anyone by itself; two
consequences do, and the second is a hazard for whoever configures an
emergency stop:

- two sources set above the cap tie, so list order decides between them;
- a lock set to 255 or more does not block a source set to 255 or more,
  because a lock blocks only strictly lower priorities.

**What changed in `unreasonable_settings_made_harmless`.**

- Removed: the conjunct "no priority of `configOf …` is above 255" (a bare
  fact, and stated on a spec-side definition).
- Added: no lock blocks a source set to 255 or more. For any set-ups `s`, `s'`
  with the same sources where `s'` has no locks, and a source `i` of `s` with
  raw priority ≥ 255, the two programs decide source `i`'s commands the same
  way after any history (`forward_eq_without_locks_of_top_priority`).
- Added: a source is never passed on if a source with raw priority ≥ 255 and
  time limit ≤ 0 was added before it, whatever its own priority
  (`not_forward_of_earlier_top_unlimited`).
- Docstring rewritten as five numbered points, one per conjunct, each saying
  exactly what its conjunct says. The cap itself is proved in
  `settings_keep_their_order` (`255 < p → priority 255`), which the docstring
  cites.
- Parts: 138.

### Renames (user decision)

**Status:** done, commit `b9c2bf2`. Group 1 stays open until the user says it
is done.

- `settings_keep_their_order` → **`settings_are_kept_as_given_within_limits`**:
  the spec now covers the empty start, "each once", the order, the priority
  rule and the time-limit rule, so "keep their order" was too narrow.
- `unreasonable_settings_made_harmless` → **`out_of_range_settings_behavior`**:
  points (4) and (5) are not "made harmless".

Earlier entries of this log use the old names.

**Question (user).** Is point (4) (no lock blocks a source set to 255 or more)
a bug in the original? Should priorities above 255 be forbidden? Are they not
also clamped to 255, in which case the claim of harm is false?

**Answer.** Not a bug; it is the original's design, and the port matches it.

- The original clamps every priority, of sources and of locks, to 0–255 and
  logs a warning (`topic_handle.hpp:83,96`); a lock masks only strictly lower
  priorities. So both a lock set to 1000 and a source set to 300 are 255, and
  the lock does not block the source. Point (4) is true of both programs.
- Our node logs the same clamping warning and an extra one for a source at
  255 or more: "no lock can block it" (`twist_mux_node.cpp:83-86,151-154`).
  The warnings are C++ and not proved.
- Calling it a "hazard" in chat was too strong. It is documented behaviour
  (range 0–255, `twist_mux.md:85`; R10a in `.dev/twist_mux/SPEC.md`) that
  surprises only someone who sets values above the range and expects them to
  be ordered. The docstring does not use the word.
- Forbidding priorities above 255 would be a new difference from the
  original (which accepts and clamps them). Not recommended; not done.

### Second review of the group 1 fixes

**Status:** done, commit `0fc70b3`. Group 1 stays open until the user says it
is done.

**Finding A.** `settings_are_kept_as_given_within_limits` was about the `.cfg`
field: all conjuncts spoke of `(muxNew …).cfg`, which no spec shows the
program reads. Not a soundness problem (the link spec pins the behaviour).
Reviewer's fixes: state the conjuncts on `configOf (sourcesOf s) (locksOf s)`
and keep the tie to the field, or explain "holds" in the docstring.

**Agree.** Done as the first option, with one deviation: the tie to the
`.cfg` field is dropped, not kept. By the "only if needed" rule: the node
never reads that field, and nothing depends on it. The chain is now: the
program decides by `configOf (sourcesOf s) (locksOf s)`
(`running_program_follows_the_rule`), and this spec proves what that
configuration is.

- Conjuncts: (1) `configOf (sourcesOf []) (locksOf []) = {[], []}`;
  (2) after `s ++ [addInput p t]` its sources are those for `s` plus exactly
  one handle `h`, locks unchanged, with the priority and time-limit cases for
  `h`; (3) the same for `addLock`.
- A wrong `configOf` (with code changed to match) fails (2) or (3); wrong code
  alone fails the link spec.
- Docstring opens with "the sources and locks that the running program
  decides by", names the link spec, then the four proved things, then the
  three unproved C++ steps.

**Finding B (listed as "still open, not part of this fix").**
`emergency_lock_blocks_everything` made three claims in its docstring with
one in the Lean, stated on an arbitrary `st.lockValue`. "A source with the
same priority as the lock is not blocked" had no conjunct anywhere.

**Agree.** Fixed now, since it breaks the "proven only if proven" rule. This
was planned as group 5; with it, group 5 has nothing left (the two lock
consequences `lock_blocks_weaker_sources` and `stronger_fresh_source_wins`
were settled by the group 2 decision).

- Conjunct 1 (replaces the old one): for any set-up calls and history, if
  lock `j`'s latest message said 'on' (`lastLockValue j … = true`) and every
  source's raw priority is below lock `j`'s and below 255, the running
  program forwards nothing (`not_forward_of_top_lock_on`).
- Conjunct 2 (new): if source `i`'s raw priority is at least lock `j`'s, or
  is 255 or more, every decision about source `i` equals that of the set-up
  in which lock `j` has priority 0 (`forward_eq_of_lock_not_above`). This
  covers the lock being on and being silent past its time limit.
- The old model-level statement on an arbitrary state is no longer part of
  the spec; the theorem `not_forward_of_top_lock` stays in the proof library.
- Docstring: two numbered points, one per conjunct; the 255 case is part of
  point (2).
- `PROVED.md` quoted the old Lean as its example of a spec; updated.
- Parts: 138 (settings 4 → 3, emergency lock 1 → 2).

### `emergency_lock_blocks_everything`: point (2) removed (user question)

**Status:** done, commit `fe7da03`. Group 1 stays open until the user says it
is done.

**Question (user).** Why is there a point (2)? Point (1) seems enough for the
spec's name. If (2) is really necessary, make it a separate property.

**Answer.** Not necessary. It was added to back an unproved sentence of the
old docstring, without asking whether the spec needs the sentence.

- It does not belong under the name: it is about when a lock does not block.
- It is covered: `forwarding_rule` is an "exactly when" (passed on exactly
  when no engaged lock has a priority above the source's, …), and
  `running_program_follows_the_rule` carries it to the program. The 255 case
  is point (4) of `out_of_range_settings_behavior`.
- What a user needs for an emergency stop is in the conditions of point (1).

**What changed.** The spec is one statement again (the program-level one):
lock `j`'s latest message said 'on', every source's raw priority is below
lock `j`'s and below 255, then nothing is forwarded. The docstring says the
spec says nothing about a lock that is not above every source and points to
`forwarding_rule`. Theorem `forward_eq_of_lock_not_above` removed. Parts: 137.

**Lesson (added to the checklist).** When a docstring sentence has no
conjunct, first ask whether the sentence is needed; cut it if not.

---

## Group 2: the reading rule

**Status:** done, commit `6aacae9`.

**Review items covered:** the 12 verdicts that follow "only from the reading
rule" (`forwarding_rule`, `lock_blocks_weaker_sources`,
`stronger_fresh_source_wins`, `never_speeds_up_for_one_event`,
`clear_surroundings_for_one_command`, `unusable_scan_data_for_one_command`,
`without_approach_zones_estimates_are_irrelevant`, `silent_unless_switched_on`,
`command_while_switched_off_is_dropped`, `movement_is_never_held_back`,
`circle_never_misses_an_obstacle`, `skipping_unneeded_work_changes_nothing`),
and the bridge conjuncts in most other replacements.

**The gap.** The review counts a spec as reaching the robot only if the spec
itself contains the link to an exported call. Its fix is to conjoin a bridge
(`CommandCallIsStep`, `FastCallIsStep`, or all of
`running_program_answers_as_described'`) into each spec.

**Comment.** Reject the rule as stated. Conjoining the same bridge into 12–30
specs makes each statement longer and harder to read and adds no proved
content: the bridge specs already exist as primaries and compose with the
model specs. What the rule does expose is real: the bridges have holes.

- The collision monitor bridge leaves out the clockless command call.
- It reads events through the code's own byte decoders.
- Some specs are stated on `cmOnCmd`, which the node never calls, instead of
  `cmOnCmdFast`.

**Suggestion.**

- Do not conjoin bridges into model specs. For the 12 reading-rule-only specs
  change only the English where the review found a real wording gap (list
  order, the clock's zero, what "zero" means, the sub-nanosecond limit).
- Add one sentence to each spec file's header saying the specs there are about
  the description, and naming the bridge spec that carries them to the program.
- Fix the bridge itself once, in group 4 (clockless call, decoders), and move
  `cmOnCmd`-based statements to `cmOnCmdFast` as they come up.
- The mux consequences stay as they are; the mux bridge is complete after
  group 1.

**Decision (user).** Accepted, with one addition: when naming the bridge spec,
be absolutely concise; put more detail, if needed, into `PROVED.md`.

**What changed.**

- One line at the end of the header of each spec file about the description:
  "Link to the running program: `running_program_answers_as_described`."
  (seven collision monitor files) or "…`running_program_follows_the_rule`."
  (`TwistMux.lean`). Not added to `CollisionMonitorRunningProgram.lean` (it is
  the link), `CollisionMonitorNumberFormats.lean` (it defines terms) and
  `TwistMuxSettings.lean` (its spec already speaks of the program's calls).
- `PROVED.md`, "How the theorems reach the code": a table of the two link
  specs, how a spec about the description is read together with its link,
  which specs need no link, and that the collision monitor's link covers
  requests with a clock reading only.
- English only, no Lean change:
  - `forwarding_rule`: the list of sources is the set-up order; priorities are
    those in use (capped at 255); "time 0" is the clock's zero, not the moment
    the node started.
  - `stronger_fresh_source_wins`: "earlier in the list" is the set-up order.
  - `clear_surroundings_for_one_command`: a command is zero when its forward,
    sideways and turning speeds are zero; the other three do not count.
  - `unusable_scan_data_for_one_command`: a positive time limit below one
    nanosecond counts as 0; a scan stamped in the future is not too old until
    its stamp plus the limit has passed.
- The other reading-rule-only specs are unchanged.

**Left for group 4.** `skipping_unneeded_work_changes_nothing` and
`refused_settings_mean_stop` are stated on `cmOnCmd`, which the node never
calls; they move to `cmOnCmdFast` together with the bridge fix.

**Checked.** `lake build ROSlean` passes; `specs.csv` regenerated.

---

## Group 3: which zones and scan points a command is judged by

**Status:** done, commit `2a85076`. Stays open until the user says it is done.

**Gap (review).** `answer_rule` and the specs around it speak through four
functions of the program that no primary spec described. A changed function
left every primary spec true:

- `sourcePoints` (which points): always "no points" makes the monitor blind;
- `liveConfig` (which zones): ignoring a received shape or the estimates;
- `Zone.triggered`: never triggering makes "triggered means…" specs empty;
- `F32.isNaN` inside `validBeam`: `what_a_valid_reading_is` defined "valid"
  with the program's own `F32.isNaN`.

**Comment.** Agree. Same pattern as `configOf` in group 1, but these are
program code. Needed: the file headers define "triggered" and "obstacle
points" in English only.

**Decision (user).** Accept three new primary specs and one replacement, with
the proposed names; do the proofs locally. Two deviations from the review
accepted with it: include the unusable topic shape in the zones spec; do not
claim that an infinite reading's point lies beyond every zone.

**What changed.** Primary specs 50 → 53, parts 137 → 143.

- `points_tested_are_the_scans_valid_readings` (new, ScanData file):
  `sourcePoints … = some pts` exactly in the listed cases, with the scan's
  points written out as the valid readings zipped with the positions, and
  "one position per reading" written as a length equation (no `Scan.fits`,
  `Scan.points` or `NoScanPoints` in the statement). Proof
  `sourcePoints_eq_some_iff_readings`, from the secondary
  `sourcePoints_eq_some_iff`.
- `zone_is_triggered_exactly_when` (new, Decision file): enabled, shape is
  `.fixed s`, and `minPoints ≤ pts.countP s.contains`. Proof
  `triggered_iff_shape`, from the secondary `triggered_iff`.
- `zones_tested_are_the_configured_zones` (new, Decision file), four
  conjuncts: same number of zones; zone with a configured shape; topic zone
  with nothing stored; topic zone with a stored shape (polygon as stored if
  the zone is off, refreshed if on; threshold 0 if marked unusable). Each
  gives the whole zone as a record, the action written as an inline `match`
  (no helper definition). New proofs `liveConfig_zones_length`,
  `liveConfig_zone_of_fixed`, `liveConfig_zone_of_topic_none`,
  `liveConfig_zone_of_topic_some`.
- `what_a_valid_reading_is` (replaced): "not a number" is now
  `x % 0x80000000 ≤ 0x7F800000` on the pattern. Proof `validBeam_iff_pattern`.
- `f32Value` (spec-side definition, not in the review): it was written with
  the program's `F32.neg` and `F32.mag`, so a changed `F32.mag` would have
  moved the spec with the code. Now written on the pattern
  (`b / 2³¹`, `b % 2³¹`). Same value; one proof adapted (`le_iff_value`).
- `differences.md`: infinite readings are not invalid as such.

**Still spoken through program functions (later groups).**
`Shape.contains` (group 7), `TopicShape.refresh` (group 9), `scanPointMm`
(group 7, rounding).

### Review of the group 3 fix (user-supplied)

**Status:** done, commit `d02f834`. Group 3 stays open until the user says
it is done.

**Findings and judgement.**

1. *`TopicShape.refresh` is named, not described.* Case (3) of
   `zones_tested_are_the_configured_zones` follows `refresh` wherever it
   goes; the only primary statement about it was "keeps the frame flag and
   the number of corners". **Valid.**
2. *Points spec wording.* The sentence about the valid readings was false for
   a disabled scanner. **Valid.**
3. *Functions named with no pointer* (`Shape.contains`, `scanPointMm`), and
   "the shortest is a number" wrong (an infinite shortest range is allowed).
   **Valid.**
4. *Out of scope: `Zone.demand` is a fifth unpinned function.* **Partly
   valid.** The mutant given (nothing for an untriggered approach zone) is
   caught by `estimate_caps_the_speed`. But `answer_rule` speaks through
   `demand`, and nothing stopped, for example, a triggered slowdown zone from
   demanding a smaller factor than configured.

**Decision (user).** Do all of it in group 3.

**What changed.** Primary specs 53 → 55, parts 143 → 148.

- `refreshed_shape_has_the_positions_handed_over` (new, SwitchingOnAndOff
  file), two conjuncts: foreign shape, as many positions as corners, all in
  range → `refresh (some vs) = { sh with current := vs.map vertexPointMm }`;
  in every other case `refresh verts = sh`. Proofs `refresh_eq_of_foreign`,
  `refresh_eq_self`.
- `shape_message_changes_only_its_own_zone`: the conjunct "the refresh keeps
  the frame flag and the number of corners" and its docstring sentence are
  removed; the new spec implies it. (This spec is otherwise group 9's.)
- `what_a_zone_demands` (new, Decision file), four conjuncts: stop zone →
  none; slowdown zone → `if triggered then some r else none`; approach zone,
  enabled, with a shape → `some (if triggered then 0 else if c ≤ F64.one then
  c else 0)`; approach zone disabled or without shape → none. The estimate
  rule is written out, not through `claimRatio`. Planned for group 10; moved
  here.
- Docstrings: points spec starts with "If the scanner is enabled" and names
  the conditions of each no-points case; pointers added for "inside a shape"
  (the two geometry specs), the millimetre conversions (the rounding spec)
  and the refresh; `what_a_valid_reading_is` says "is not 'not a number'".

**Lesson (added to the checklist).** After stating a spec, list every program
function left in the statement; each needs either its own description or a
pointer, and "a later group covers it" is not a pointer.

### Second review of the group 3 fix (user-supplied)

**Status:** done, commit `1248349`. Group 3 stays open until the user says
it is done.

**Findings and judgement.**

1. *The pointer for "rounded to whole millimetres" does not deliver.*
   `rounding_errors_are_small_and_cautious` proved the half-millimetre bound
   only for `vertexMm` (configured shapes); about `vertexPointMm` (topic
   corners) it proved only "came from ordinary numbers". **Valid.** That
   spec's own docstring had the same flaw. Found by the same check: the
   points spec's pointer for `scanPointMm` relied on reading that it applies
   `coordMm` to each coordinate.
2. *"Within 999.997 m" is read off the program.* The hypothesis was
   `(vertexPointMm v).inRange (coordLimit - 3)`. **Valid, minor.**

**Decision (user).** Do all of it now, in all five places.

**What changed.** Primary specs 55, parts 148 → 150.

- `rounding_errors_are_small_and_cautious`: two new conjuncts. A topic corner
  whose rounded position is within the limit is within half a millimetre of
  the number handed over, along each axis (`vertexPointMm_sub_le_mm`). The x
  and y of `scanPointMm c` are `coordMm` of the two coordinates
  (`scanPointMm_coords`). Docstring now distinguishes configured corners,
  topic corners and reading points.
- The range condition is written as
  `x.natAbs ≤ 999997 ∧ y.natAbs ≤ 999997` (negated:
  `999997 < x.natAbs ∨ 999997 < y.natAbs`) in all five places:
  `refreshed_shape_has_the_positions_handed_over` (2),
  `unusable_shape_means_stop` (1),
  `polygon_edge_is_covered_by_a_safety_margin` (1),
  `rounding_errors_are_small_and_cautious` (1). New theorems with the suffix
  `_mm` restate the library theorems with the condition written out.
- Docstrings: the refresh spec points to the rounding spec (half a
  millimetre) and to the edge spec, and says the limit is on the rounded
  position; `unusable_shape_means_stop` gives the limit as a number.

**Not changed.** Other uses of `coordLimit` (the bound of 1,000,000 mm on
scan points) are left for group 7.

**Lesson (added to the checklist).** A pointer must deliver: open the spec
pointed to and check that it states the property about the same function. A
number in the English must be a number in the Lean.

### Numbers read through the program's helpers (user decision)

**Status:** done, commit `3a6d6e7`. Group 3 stays open until the user says
it is done.

**Observation (review, for the geometry group).** The new half-millimetre
conjunct compares against `sval64`, which is built from the program's
`F64.neg`, `F64.mant`, `F64.shift`, `F64.bias`. Only `mant * 2^shift` is tied
to the spec-side `magVal`. A sign test that always answers "positive" would
move `sval64`, `vertexCoordMm` and `coordMm` together. Proposed fix: write
`sval64` and `val64` on the bit pattern, as done for `f32Value`.

**Decision (user).** No. "At this point, I don't believe it makes sense to
add numerical details to the spec. Instead, be explicit in the docstring
about the claims that are referring to the code."

**What changed (docstrings only, no Lean statement).**

- `circle_never_misses_an_obstacle`,
  `polygon_edge_is_covered_by_a_safety_margin`,
  `rounding_errors_are_small_and_cautious`: a sentence "Read from the code,
  not proved" naming `sval64`/`val64` and the four `F64` functions, and the
  one part that is proved (the size before scaling, in
  `ordinary_number_means_neither_infinite_nor_not_a_number`). The rounding
  spec also names `val32` (nothing proved) and its direct uses of `F64.neg`
  and `F64.isNaN`.
- `which_values_are_refused` (group 6's spec, same pattern): names
  `F32.finite`, `F64.finite`, `F64.neg`, `F64.mant`, `val64`.
- Header of the geometry file: a caveat on how numbers are read.
- `val64`, `val32`, `sval64` in `SPEC/DEFS`: docstrings say they read the
  pattern with the program's functions and what is and is not proved.

**For the remaining groups.** When a statement reads a number through a
program helper, do not rewrite it on the bit pattern; say in the docstring
that the reading is taken from the code.

### The two bit-pattern rewrites are reverted (user decision)

**Status:** done, commit `254e58b`. Group 3 stays open until the user says
it is done.

**Question (mine).** `f32Value` and `what_a_valid_reading_is` were rewritten
on the bit pattern earlier in this group, before the decision above. Leave
them or revert?

**Decision (user).** Revert them to the helper form with a disclosure.

**What changed.**

- `f32Value` (SPEC/DEFS): back to `F32.neg` and `F32.mag`; its docstring says
  the reading is taken from the code.
- `what_a_valid_reading_is`: back to `F32.isNaN … = false`. Docstring: keeps
  the sentence that infinity is not excluded; drops the sentence describing
  the bit pattern; adds "Read from the code, not proved" naming `F32.isNaN`
  and `f32Value` (`F32.neg`, `F32.mag`).
- Proofs: the spec is proved by `validBeam_iff_value` again; the theorem
  `validBeam_iff_pattern` is removed; `le_iff_value` is as before.

**Consequence, stated for the record.** The group 3 table listed four
unpinned functions. Three are now described by primary specs
(`sourcePoints`, `liveConfig`, `Zone.triggered`). The fourth, `F32.isNaN`
inside `validBeam`, is disclosed, not pinned: a wrong `F32.isNaN` would still
leave `what_a_valid_reading_is` true.

### `isNaN_iff`: proved in the library, not in a spec (user question)

**Status:** done, commit `32e554c`.

**Question (user).** `Bits.lean` has a theorem `isNaN_iff`. How does it
relate to the discussion?

**Answer.** It states `F32.isNaN b = true ↔ 0x7F800000 < b % 0x80000000`,
the fact the review wanted pinned. It is proved in the library, but no
primary or secondary spec states it and no other proof uses it. So the
review's `F32.isNaN` mutant does break the build; the review counted only the
50 spec statements. And my disclosure in `what_a_valid_reading_is` ("not
proved: 'not a number' is the program's own test") was wrong.

**Decision (user).** Option A: correct the docstring only (not: lift the
theorem into a spec). Check the other disclosures for the same mistake.

**What changed.** The docstring of `what_a_valid_reading_is` now says that
what `F32.isNaN` tests is proved in the proof library (`isNaN_iff`) but is
not part of a primary spec; "read from the code, not proved" remains for
`F32.neg` and `F32.mag` in `f32Value`.

**Check of the other disclosures.** Searched the proof library for a theorem
that ties each named helper to the stored bits.

- `F64.mant`, `F64.shift`: `mant_shift_eq_magVal`, which is part of a primary
  spec; the disclosures already say so.
- `F64.neg`, `F64.bias`, `F64.finite`, `F64.isNaN`, `F32.finite`, `F32.mant`,
  `F32.shift`, `F32.bias`, `F32.neg`, `F32.mag`: no such theorem. They appear
  only as hypotheses or inside proofs. The disclosures stand.
- Close but not the same: `isFinite_iff` (a secondary spec) is about
  `F64.isFinite`, a second function written like `F64.finite`; no theorem
  says the two agree, so `F64.finite` stays "read from the code".

## Group 4: the clockless command, what a scan leaves alone, the bridge

**Status:** decided by the user on 10 December 2026; implemented the same day in the cloud session (see "What changed" below).

**Gaps (from the review), and whether I agree.**

1. *The bridge leaves out one call.* `running_program_answers_as_described`
   says "any sequence of requests"; its history type `Call` has no case for
   the command without a clock reading (`roslean_cm_on_cmd_no_clock`), which
   the node makes. No theorem in the repo covers mixed histories at the
   exported calls. **Agree.**
2. *Nothing says what a scan or a clockless command leaves alone.* The facts
   are secondary specs (`step_scan`, `noClock_state`, `noClock_keeps`), so
   the review's mutants break the build, but no primary spec states them;
   `after_the_clock_returns` only says the records stay "consistent" (`Inv`).
   **Agree, in the weaker form "proved, not stated by a primary spec".**
3. *Specs stated on calls the node does not make.*
   `skipping_unneeded_work_changes_nothing` and `refused_settings_mean_stop`
   use `cmOnCmd` (C++ header: "Not for the node") and the helper `cmdPlan`;
   `no_clock_means_stop` has the exact rule for the description only;
   `non_numeric_command_is_dropped` says "in any situation" (false for a
   refused, switched-on monitor) and omits the clockless call;
   `clockless_commands_do_not_escape_the_other_guarantees` says "replaced by
   an ordinary one" where the Lean uses switching off and on. **Agree.**
4. *The bridge's events come from the program's byte decoders*
   (`scanOfRaw`, `shapeEvent`, `cmdEvent`, `decodeBeams`, `decodePairs`,
   `decodeZoneVerts`, `decodeClaims`, `twistOfRaw`, `lifecycleEvent`). No
   primary spec states any. Round trips for readings, positions and zone
   corners are library theorems; nothing is proved for `decodeClaims`.
   **Agree.**

**Decision (user): "Agree - follow your recommendations."**

- For 1: a spec-side history type with two cases (one of the four calls, or a
  clockless command); the bridge restated over it, description side on
  `mixedStep`; the old statement replaced, not kept beside it; the separate
  `cmOnCmd` conjunct replaced by the equation `cmOnCmdFast = cmOnCmd`. The
  spec keeps its name.
- For 2: new primary `scan_changes_only_the_stored_scan` (lifts `step_scan`);
  in `after_the_clock_returns` the `Inv` conjunct is replaced by the exact
  effect of `stepNoClock`. No extra "the running program does this"
  conjuncts: with the wider bridge they are consequences.
- For 3: `skipping_unneeded_work_changes_nothing` onto `cmOnCmdFast` and
  `cmCmdPlan`, plus "a refused monitor never asks for data";
  `refused_settings_mean_stop` onto `cmOnCmdFast` and `cmOnCmdNoClock`;
  `no_clock_means_stop` exact at the exported call for accepted settings;
  `non_numeric_command_is_dropped` "with accepted settings" plus a clockless
  conjunct; `clockless_commands_…` docstring only.
- For 4: option A, a separate small primary spec (working name
  `request_data_is_read_as_written`) with the round trips against the
  spec-side encoders; a new encoder and proof for `decodeClaims`. The
  docstring says that the C++ writing the bytes this way is not proved.

Expected count: 55 → 57 primary specs.

**Deferred.** The clockless stop being sent with the scan check off
(`with_the_check_off_scan_data_never_causes_a_stop`): group 8.

**What changed (implementation).** The proofs written on the user's machine
were never pushed, so everything was proved again here.

- *New spec-side definitions* (`SPEC/DEFS/CollisionMonitor/Fast.lean`):
  `Request` (one of the four calls of `Call`, or a command without a clock
  reading), `Request.exec` (the exported function for each), `Request.told`
  (what the description is told: the call's events, or a clockless command
  with the six numbers), `describedState cfg rs` (the description's state
  after the requests from start-up). `encodeClaims` in
  `SPEC/DEFS/CollisionMonitor/FFI.lean`.
- *New proof file* `PROOF/ROSlean/CollisionMonitor/Requests.lean`.
- `running_program_answers_as_described` (gap 1): four conjuncts over any
  `rs : List Request`: (1) read-back of `cmOnCmdFast` = `step` on
  `describedState`; (2) read-back of `cmOnCmdNoClock` = `stepNoClock` on
  `describedState`; (3) the phase; (4) `cmOnCmdFast = cmOnCmd` on every
  monitor. The old statement over `List Call` is gone (it is the special case
  without clockless requests).
- `request_data_is_read_as_written` (gap 4, new primary): for byte arrays
  built by the spec-side encoders, `Call.events` of each of the four calls is
  the event carrying exactly the values encoded; lifecycle codes 0–4 and
  "any other code is nothing". Stated on `Call.events`, the term the bridge
  is built from (checklist 1). The docstring gives the layout in words, names
  the encoders' file, and says the C++ side is tested, not proved.
- `scan_changes_only_the_stored_scan` (gap 2, new primary): the statement of
  the former secondary spec `step_scan`, which is removed (one theorem cannot
  be the proof of two specs). It is promoted: four secondary proofs use it.
- `after_the_clock_returns` (gap 2): the `Inv` conjunct is replaced by two:
  a handled clockless command gives exactly
  `{ st with prevZero := false, prevReport := .source }`; one that is not
  handled gives `(st, .silent)`. Docstring: (3) is about the first command
  after a *handled* clockless command (the review's point that after an
  unhandled one a stop may still be withheld).
- `skipping_unneeded_work_changes_nothing` (gap 3): on `cmCmdPlan` and
  `cmOnCmdFast`. The "asks for everything exactly when" conjunct is stated
  for the program after any requests, with "switched on" and "a scan is
  stored" read off `describedState` (not off a monitor's fields, checklist
  1). New conjunct: a refused monitor always says 'none'.
- `refused_settings_mean_stop` (gap 3): two conjuncts, on `cmOnCmdFast` and
  `cmOnCmdNoClock`, after any requests, with "switched on" =
  `describedState`'s phase (a refused monitor follows lifecycle requests;
  `foldl_request_phase`).
- `no_clock_means_stop` (gap 3): the two conjuncts on an arbitrary monitor
  are replaced by one for accepted settings after any requests: kind 4 iff
  (switched on and ordinary numbers), kind 0 iff not.
- `non_numeric_command_is_dropped` (gap 3): "With accepted settings"; second
  conjunct for the clockless step. Both on the description; the docstring
  points to the bridge and to `refused_settings_mean_stop`.
- `clockless_commands_do_not_escape_the_other_guarantees`: docstring only.
  It now says what the replacement is (off and on again for a handled
  command, nothing otherwise) and that the status message is not covered.

**Conjuncts dropped, and what they were for (checklist 2).**

- `refused_settings_mean_stop`, old conjuncts 2 and 3 (on `Monitor.apply`):
  "a refused monitor in the active phase answers a command event with a
  stop" and "every event's output is silent or a stop". They covered a
  monitor in an arbitrary state and the outputs of scan, shape and lifecycle
  events. Dropped because `Monitor.apply` is a helper, the node reads the
  output only after a command call, and the new conjuncts give the exact
  answer for both command calls after any requests.
- `no_clock_means_stop`, old conjuncts 3 and 4 (any monitor: active and
  finite gives kind 4; kind is 0 or 4). They covered refused monitors and
  monitors not made by `cmNew`. The refused case is now exact in
  `refused_settings_mean_stop`; a monitor not made by `cmNew` does not occur.
- `after_the_clock_returns`, the `Inv` conjunct: it let theorems with the
  hypothesis `Inv` apply after a clockless command. The exact effect is
  stronger for a reader; `inv_noClock` stays in the proof library.
- `skipping_unneeded_work_changes_nothing`, the two conjuncts on the helper
  `cmdPlan`: replaced by the same facts on the exported query.

**Secondary specs removed** because no spec's proof uses them any more (the
theorems stay in the proof library): `cm_readBack_after`, `execFast_eq`,
`foldl_exec_not_ok`, `foldl_exec_cfg`, `foldl_exec_run`; and `step_scan`,
now the primary `scan_changes_only_the_stored_scan`.

**Counts.** 57 primary specs (9 promoted: `scan_changes_only_the_stored_scan`
and `after_the_clock_returns` are new), 157 parts, 185 secondary.

**Program functions left in the changed statements, and where each is
described (checklist 3).** `cmNew`, `Builder.cfg`, `cmOk`:
`settings_are_recorded_as_given`. `cmOutKind` and the other four queries,
`outputOfCodes`: the bridge itself decodes them (spec-side `outputOfCodes`).
`cmdEvent`: `request_data_is_read_as_written`. `Twist.finite`:
`ordinary_number_means_neither_infinite_nor_not_a_number` (docstrings point
to it). `step`, `stepNoClock`: the description. `cmOnCmd` (bridge, conjunct
4): test-only; the docstring says so.

**Tooling note.** `DEPENDENCY_GRAPH.md` and `.dot` are now regenerated from
`dependencies.json` by `.dev/gen_dependency_graph.py` (the header of the
`.md` is kept by hand). Run on the old `dependencies.json` it reproduced the
committed files except for three stale spots in them (two node colours, one
missing "→" line).

**For the user to confirm.**

- `site/details.html` ("The code that runs") still says the end-to-end
  theorem's history excludes no-clock commands, and links to `main`. Left
  alone because the site points at `main`; to update when this branch is
  merged.
- Conjunct (4) of the bridge (`cmOnCmdFast = cmOnCmd`) is kept as decided,
  although only tests call `cmOnCmd`. If "only state what is needed" should
  win, it can go.
- The five unused end-to-end theorems of the old bridge (`cm_out_after`,
  `cm_readBack_after`, `cm_readBack_after_fast`, `cm_phase_after`,
  `cm_not_ok_after`) are kept in the proof library because
  `docs/collision_monitor/THEOREMS.md` and the site cite them.

### Independent review of the group 4 fix

**Status:** done on 10 December 2026. Reviewer: a fresh agent on a frozen
snapshot of commit `015994d`, given the nine changed specs and
`lean4-spec-review-prompt.md`, not this log. Its scratch files (mutants that
survive, mutants that are killed, proved fixes) were checked here before use.

**Verdict of the reviewer.** No critical or high finding; nothing found that
changes a velocity. The nine specs reach the calls the node makes
(`roslean_cm_on_cmd` with a valid clock, `roslean_cm_on_cmd_no_clock`
without, `roslean_cm_cmd_plan` only with a valid clock). 22 mutants killed,
among them the review's MB, M2, M3, MA, M47c and MG1a′. Axioms: the standard
three.

**Findings and judgement.**

| ID | Finding | Judgement | What changed |
| --- | --- | --- | --- |
| G4-1 (medium) | The status message of a handled clockless command is in no primary spec: a `stepNoClock` that never reports a status keeps every conjunct. | Valid. | `no_clock_means_stop` (1) is now the whole answer (`noClock_answer`): the stop, and the status 'source' unless it was the status reported last. |
| G4-2 (medium) | `outputOfCodes` is lossy: kind 0 with any status code reads as "nothing", kinds 5 and 7–255 as "withheld". A status-4 on a dropped command, or kind 7 for a withheld answer (the node then publishes zero), survive the bridge. | Valid, and the most useful finding. | New conjunct (5) of the bridge (`cm_out_codes`): kind ≤ 6, status ≤ 5, kind 0 has status 0. |
| G4-3 (low) | (a) The plan is characterised only for "everything"; saying "zone shapes" for "none" survives. (b) The node makes a third skip (no zone corners or estimates when the scan's transform is missing and the time limit is not 0) that no conjunct covers. | (b) valid: a skip the node makes must be shown harmless. (a) declined: it costs a needless wait, never an answer, and conjuncts (4), (5) make any plan value safe. | New conjunct (6) of `skipping_unneeded_work_changes_nothing` (`cmOnCmdFast_without_points`). |
| G4-4 (low) | The stage is compared through the program's own `phaseCode`; a constant `phaseCode` makes conjunct (3) true by `rfl`. | Valid. | Conjunct (3) is now four iffs (`cm_phase_cases_after_requests`), no `phaseCode`. |
| G4-5 (low) | The docstring of `request_data_is_read_as_written` cites `test_cm_ffi.cpp`, which builds its own arrays and does not test the node's writers. | Valid (checked: the writers are tested in `smoke_conversions.cpp` and `smoke_transforms.cpp`; `zone_vertices` and `approach_claims` have no test of their own). | Docstring corrected. |
| G4-6 (low) | `Request`'s docstring says "all the exported calls that change a monitor", which omits the test-only call. | Valid. | Docstring corrected. |
| G4-7 (low, latent) | For a refused monitor only the kind code is stated; the status code is free. | Valid and cheap. | Both conjuncts of `refused_settings_mean_stop` now also give status code 0. |

**Conjunct replaced, and what it was for.** `no_clock_means_stop` (1) was
`noClock_velocity_isStop` (whatever speed is sent is the stop for unusable
scan data). It follows from the new (1) and from (2). The secondary spec
`noClock_velocity` had no other user and was removed; the library theorems
stay.

**Counts.** 58 primary specs (9 promoted), 165 parts, 184 secondary specs.

**For the user to confirm.**

- G4-3 (a) was declined (when exactly the plan says "zone shapes only").
  The reviewer has a proved statement for it; it can be added if exactness of
  the plan is wanted for its own sake.
- The node's two writers `zone_vertices` and `approach_claims` have no C++
  test of their own (found while checking G4-5). Not a spec matter; a test
  could be added on the ROS side.

## Standing instruction for the rest of the walkthrough (user, 10 December 2026)

The user closed their machine and asked for the work to continue in the
cloud: "continue with other groups as well, following your recommended
paths. In that case, after each group, ask for an independent review."

So, from group 4 on, and until the user says otherwise:

- do not wait for the user to close a group; for each group, state the gap,
  my comment and my recommendation in this log, then implement the
  recommendation;
- after each group, have an independent reviewer (a fresh agent that has not
  seen my reasoning, given the changed specs and the review prompt) review
  the fix; judge its findings, fix the valid ones, and record both here;
- where a choice is the user's (widening a rule, publishing something, a
  trade-off I would have asked about), take the recommended path and list it
  under "For the user to confirm" in that group's entry;
- the earlier rules still hold: proven only if proven and needed; numeric
  helpers disclosed in the docstring; the three levels; concise bridge names.

## Group 6: which settings are accepted, and what an accepted one becomes

**Status:** implemented on 10 December 2026 in the cloud session, under the
standing instruction above. Independent review: see the end of this entry.

**Gaps (from the review), and whether I agree.**

1. `which_values_are_refused` says "exactly" but three of its five parts were
   one direction only: a radius, a time limit and the scanner's time limit.
   A conversion that also refuses 0 s, or that accepts a radius of 2 km,
   kept the spec true. The 999.999 m cap on a radius was not stated at all.
   Agree.
2. `bad_settings_are_never_accepted`: "unusable" was nowhere tied to exact
   values, the sentence "leaving something out never counts as agreeing to a
   default" is false (settings without a stop-repeat time or without zones
   are accepted), and "fails the zone checks" (`Zone.ok`) was a program
   function with no primary spec saying what it is. Agree.
3. `settings_are_recorded_as_given`: "each request changes only what it
   names" was proved on `.cfg` for the scanner and stop-repeat requests and
   on `.cfg.zones` for the topic polygon, so a topic-polygon request that
   also switches the scanner check off kept the spec true. `actionOfRaw`
   (which action code means what) had no spec. The last part said "within
   the 1 kilometre cap" where Lean said `Config.ok`. Agree.
4. Gap: an accepted time limit was not pinned to its value. A conversion
   returning 1000 times too many nanoseconds kept every spec true; the docs
   disclosed it as tested, not proved. Agree, and this one matters: the
   scanner's time limit is what turns a silent laser into a stop.

**Recommendation taken.**

- (1) Make the three parts exact (iff). Keep the program's helpers
  (`F64.finite`, `F64.neg`, `F64.mant`, `val64`) with the existing
  disclosure; not the review's bit-pattern forms (user rule).
- (2) Docstring: numbered properties; "unusable" points to
  `which_values_are_refused`; the false sentence is replaced by what is
  proved (never setting the scanner is refused) and what is not claimed. Add
  one conjunct that says what the zone checks are (`Zone.ok` iff), on the
  same term conjunct (4) uses.
- (3) Whole-builder equations for the scanner, stop-repeat and topic-polygon
  requests; a conjunct for the action codes; the last conjunct gives both
  `Config.ok` (the hypothesis later specs take) and `Zone.ok` for every
  zone (the term `bad_settings_are_never_accepted` spells out).
- (4) Prove it instead of disclosing it: new primary spec
  `accepted_time_limit_is_used_as_given`.

**What changed.**

- New proof file `PROOF/ROSlean/CollisionMonitor/Timeout.lean`:
  `nearest_rel` (the rounded quotient is within one part in 2⁵³ of the exact
  one, and its first component is positive), `truncDyadic_bounds`,
  `mulE9Trunc_bounds`, `timeoutNs_value`, `nsViaSeconds_bounds`.
- `Convert.lean` (proofs): `radiusMm_eq_none_iff`, `timeoutNs_isSome_iff`,
  `sourceTimeoutNs_eq_none_iff`, `sourceTimeoutNs_default`.
- `FFI.lean` (proofs): `builderSetSource_eq`, `builderSetStopPubTimeout_eq`,
  `builderAddTopicPolygon_eq` (replaces `builderAddTopicPolygon_zones`),
  `actionOfRaw_cases`, `cmOk_zones_ok`. `Geometry.lean`: `zone_ok_iff`.
- `which_values_are_refused`: parts 2, 3, 4 are now iffs; the radius part
  states the cap (`999999 < val64 b * 1000`).
- `bad_settings_are_never_accepted`: docstring rewritten; sixth conjunct
  `zone_ok_iff`.
- `settings_are_recorded_as_given`: 9 → 10 conjuncts as described above.
- New primary spec `accepted_time_limit_is_used_as_given` (4 parts):
  nanoseconds = seconds × 1000000000 up to one part in 2⁵³ and the cut to a
  whole number; the scanner's own time limit; the default path; the default
  conversion changes a number by at most 3 such roundings and the cut.

**Conjuncts replaced, and what they were for.** `builderSetSource_cfg`,
`builderSetStopPubTimeout_cfg` (equations on `.cfg`) and
`builderAddTopicPolygon_zones` (on `.cfg.zones`) are implied by the new
whole-builder equations. `radiusMm_of_not_finite`, `timeoutNs_isSome`,
`sourceTimeoutNs_eq_none` are one direction of the new iffs. `cmOk_cfg_ok` is
the first half of `cmOk_zones_ok`. Nothing they said is lost.

**Counts.** 58 primary specs (9 promoted, unchanged), 163 parts, 185
secondary specs.

**Program functions left in the changed statements, and where each is
stated.** `timeoutNs`, `radiusMm`, `minPointsOfRaw`, `vertexOfRaw`,
`sourceTimeoutNs`: accepted/refused in `which_values_are_refused`; value in
`accepted_time_limit_is_used_as_given` (time limits),
`rounding_errors_are_small_and_cautious` (radius, corners). `nsViaSeconds`:
bounded in `accepted_time_limit_is_used_as_given`. `actionOfRaw`,
`zoneOfRaw`, the builder requests, `cmNew`: `settings_are_recorded_as_given`.
`Zone.ok`: `bad_settings_are_never_accepted` (6). `Config.ok`: by definition
`Zone.ok` for every zone (`cfg.zones.all Zone.ok`); the spec gives both.
`entryError`, `Builder.error` (in the `cmNew` equation): error codes for
messages; read from the code. `F64.*`, `F32.finite`, `val64`: disclosed in
the docstrings as read from the code.

**Tooling.** New helper `.dev/fix_line_anchors.py`: re-points the
`[`name`](File.lean#L123)` links of the Markdown docs at the line where
`name` is declared now. Its first run corrected 131 anchors, most of them
already stale before this group.

**Not done, on purpose.**

- No statement of when settings *are* accepted as a whole (an iff over a
  sequence of requests). A monitor that refuses too much only ever stops, so
  nothing unsafe hides there; `cmOk_iff` in the proof library says it on the
  builder's internal fields.
- The review's bit-pattern forms (`b % 0x8000… < 0x7FF0…`) were not adopted
  (user rule: helpers are disclosed, not rewritten).

**For the user to confirm.**

- The time-limit bound is "one part in 2⁵³ plus the cut to whole
  nanoseconds", and three such roundings on the default path. That rules out
  a wrong scale but is weaker than "equal to upstream's number", which stays
  tested, not proved. (An earlier version of this item cited the code
  comment's "the same number or 1 less" for the default path; the independent
  review showed that comment to be false, see G6-5 below.) If the sharper statement is wanted, it needs a formal IEEE-754
  multiplication to compare against.
- The slowdown-factor check is stated as the program has it, "stored pattern
  below 2 to the power 63", with a read-from-code note that this means not
  negative and not minus zero. It could instead be stated with `F64.neg`,
  but then only for patterns below 2⁶⁴.

### Independent review of the group 6 fix

A fresh agent got the changed specs and `lean4-spec-review-prompt.md`, and
neither `.dev/` nor `review-2-ROSlean.md`. It reported one blocking finding
and ten smaller ones. All eleven are valid; all are fixed.

| # | Finding | Ruling and fix |
| --- | --- | --- |
| G6-1 | `Builder.cfg` is in the `cmNew` equation but nowhere stated: a `cfg` that drops a zone or swaps the two time limits keeps the spec true. | Valid, blocking. New part (9) of `settings_are_recorded_as_given`: `b.cfg` is the zones in order, the scanner flag and the two time limits (`builder_cfg_eq`, by `rfl`). |
| G6-2, G6-3 | The pointers "what a radius and a corner become: `rounding_errors_are_small_and_cautious`" pointed at a spec that dropped the corner's sign and gave no lower bound for the radius. | Valid. The target is fixed in group 7 (signed corner, radius at least 1 mm more); the pointer now says what it gives. |
| G6-4 | "which the program computes as upstream does" stood inside "Proved (1)" of `accepted_time_limit_is_used_as_given`. | Valid. Moved out: "Tested, not proved: that the nanoseconds are exactly the number upstream computes". |
| G6-5 | The remark "the default path returns the same number or 1 less" is false. | Valid, checked with `#eval`: `nsViaSeconds 8585487919789576 = 8585487919789577`. The remark is removed; (4) now says "smaller or larger". The comment on `nsViaSeconds` in `CODE/ROSleanCore/CollisionMonitorConvert.lean` said the same and is corrected (comment only, no code change). |
| G6-6 | "Settings without a stop-repeat time or without zones are accepted" had no conjunct. | Valid. New part (7) of `bad_settings_are_never_accepted`: fresh settings plus one scanner request with accepted time limits are accepted (`cmOk_of_source_only`). |
| G6-7 | `Builder.error`, `entryError`, `State.init`, `Config.ok` undisclosed. | Valid. `State.init` is now stated (part (11), `state_init_eq`, by `rfl`); the error codes and `Config.ok` are disclosed as read from the code. |
| G6-8 | "2 is approach" hides that the zone is stored with the estimate 0. | Valid. Said, with a pointer to `zones_tested_are_the_configured_zones`. |
| G6-9 | `lastIsPolygon = false` also covers "no zone at all". | Valid. (2) now reads "no zone before it or the zone before it is not a polygon", and names `lastIsPolygon`. |
| G6-10 | "a pattern below 2⁶³" was glossed as if it bounded the factor. | Valid. Now: the sign is not set; the factor may be 1 or more, infinite or not a number. |
| G6-11 | "(more than 999.999 m)" misleads: the stored number nearest 999.999 m is refused. | Valid. Reworded with that example. |

`settings_are_recorded_as_given` has 12 parts now (was 10),
`bad_settings_are_never_accepted` 7 (was 6).

**For the user to confirm (added).** The comment on `nsViaSeconds` in the
program's source was wrong and is corrected; only the comment changed.

## Group 7: geometry and rounding

**Status:** implemented on 10 December 2026 in the cloud session.
Independent review: see the end of this entry.

**Gaps (from the review), and whether I agree.**

1. A configured corner was compared with `val32`, which has no sign: a
   conversion that mirrors every corner kept
   `rounding_errors_are_small_and_cautious` true. The polygon headline for a
   shape from the settings (`contains_of_shim_fixed`) took corners as real
   numbers and a rounding function, not the request data. Agree.
2. "A position toward the robot, a radius upward" had no conjunct for the
   direction: "cut by less than 1 mm" and "less than 2 mm more" are both
   true of a conversion that rounds the other way. Agree.
3. The margin (`nearSegment`) and the edge list (`edges`) were program
   functions without a statement in a primary spec; the circle test was not
   stated at all, so "never counts a point beyond the radius" was open.
   Agree.
4. `far_away_points_change_nothing` assumed `s.ok`, `cfg.ok` and `Inv`,
   which no primary spec gave for the zones a running monitor tests against
   (`liveConfig` with the command's corners). Agree.
5. The file header and PROVED.md said "a point inside a zone as configured
   is counted as inside". For polygons only the edge and its neighbourhood
   are proved. Agree.

**Recommendation taken.** State the missing facts (1 to 4); for 5, say in
the header, the polygon spec and PROVED.md that the interior of a polygon is
argued, not proved.

**What changed.**

- `SPEC/DEFS/CollisionMonitor/Margin.lean`: `sval32`, the 32-bit number with
  its sign (read with `F32.neg`; disclosed as read from the code).
- New library file `PROOF/ROSlean/CollisionMonitor/Rounding.lean`:
  `vertexMm_sub_le`, `vertexOfRaw_sub_le` (signed corner),
  `contains_of_shim_settings` (edge margin on the request data),
  `described_live_zones_bounded` with `inv_foldl_mixedStep`,
  `far_point_in_no_bounded_shape`, `bounded_zones_ignore_far_points`, and
  restatements for the specs (`coordMm_toward_zero`,
  `radiusMm_at_least_one_more`, `circle_test_exact`, `margin_is_sqrt5`,
  `edges_are_cyclic_pairs`).
- `circle_never_misses_an_obstacle`: 2 → 3 parts (the circle test as an
  iff).
- `polygon_edge_is_covered_by_a_safety_margin`: 4 → 3 parts. (2) is now on
  the corners as the settings give them, sign included, and the polygon the
  requests build.
- `inside_test_is_the_usual_one_plus_the_margin`: 3 → 5 parts (the margin
  is "some point of the edge at squared distance at most 5"; the edges are
  the consecutive pairs, closed).
- `rounding_errors_are_small_and_cautious`: 8 → 11 parts (toward zero;
  signed corner; radius at least 1 mm more).
- `far_away_points_change_nothing`: restated with `ShapeBounded` and
  `ZonesBounded` (written out in SPEC/DEFS), and a new part: with accepted
  settings, after any requests, the zones a command is tested against are
  within the limit, whatever the command hands over.
- Header of `CollisionMonitorGeometry.lean`, PROVED.md, the Correctness
  README: no longer claim the polygon interior.

**Conjuncts dropped, and what they were for.** `contains_of_shim_fixed`
(polygon from the settings, on real-number corners and a rounding function):
replaced by `contains_of_shim_settings`, which says it on the request data.
`nearBoundary_of_rounded`: the special case of `contains_of_rounded` without
the polygon; implied. `vertexMm_abs_sub_le` (unsigned corner): implied by the
signed one. The three old far-away parts with `s.ok`, `cfg.ok` and `Inv`:
replaced by the parts on bounded shapes and on `liveConfig`. All of these
remain in the library.

**Counts.** 58 primary specs (9 promoted), 172 parts (with the group 6
review fixes), 184 secondary specs.

**One-wrapper rule.** A theorem wrapped by one spec and used in the proof of
another makes the first spec "promoted". Three such cases came up
(`vertexMm_sub_le`, `vertexOfRaw_sub_le`, `edges_eq_cyclicPairs`); each is
solved by proving the fact under an auxiliary name and wrapping a
restatement.

**Program functions left in the changed statements, and where each is
stated.** `coordMm`, `radiusMm`, `vertexMm`, `vertexOfRaw`, `vertexPointMm`,
`scanPointMm`: `rounding_errors_are_small_and_cautious`. `Shape.contains`:
circle in `circle_never_misses_an_obstacle` (3), polygon in
`inside_test_is_the_usual_one_plus_the_margin` (1). `nearSegment`, `edges`,
`crosses`: the same spec, (3), (4), (2). `liveConfig`:
`zones_tested_are_the_configured_zones`. `describedState`:
`running_program_answers_as_described`. `zonesAction` (the
decision on given zones and points): no primary spec ties it to the answer
to a command yet; the link (`evaluate_of_sourcePoints`) and its four iffs
(`zonesAction_eq_stopZone_iff` and the others) are in secondary specs. This
is the same open point as in the monotonicity specs and is taken up in group
10. `sval64`, `val64`, `sval32`, `val32`,
`F64.finite`, `F64.neg`, `F64.isNaN`: disclosed as read from the code.

**For the user to confirm.**

- The polygon interior ("a point well inside a polygon as configured is
  counted as inside after rounding") stays unproved and is now said so in
  three places. Proving it needs a formal statement of "inside the real
  polygon" and a crossing argument; I did not start it.
- `sval32` is a new definition in SPEC/DEFS that uses the program's
  `F32.neg`; like `sval64` it is disclosed, not proved against the
  standard.

### Independent review of the group 7 fix

A fresh agent got the five changed specs and `lean4-spec-review-prompt.md`,
and neither `.dev/` nor `review-2-ROSlean.md`. It found nothing that lets an
obstacle be missed, one English claim that was false as written, and
thirteen smaller points; 23 mutants tried, 15 killed by the five specs, 1 by
another spec, 7 survived.

| # | Finding | Ruling and fix |
| --- | --- | --- |
| G7-1 | `polygon_edge…` (2): the Lean assumes the handed-over position is below the cap, the English did not say so; counterexample with corners at 2000 m. | Valid, blocking. "(and is below the cap of 1000000 mm)" added to (2). |
| G7-2 | `Point.inRange` in `far_away…` (2), (4) was neither stated nor disclosed; `inRange ≡ true` survived. | Valid. New part (5): `p.inRange n = true ↔ p.x.natAbs ≤ n ∧ p.y.natAbs ≤ n`. |
| G7-3 | "1000000 mm" in English is `coordLimit` in Lean; a cap of 2000000 survived. | Valid. New part (6): `coordLimit = 1000000`. |
| G7-4 | `far_away…` (2) was on `zonesAction`, which no primary spec ties to the answer. | Valid (the point I had deferred to group 10). (2) is restated per zone on `Zone.triggered` and `Zone.demand`, which `answer_rule` uses and two primary specs state. `zonesAction` no longer appears in this spec. |
| G7-5 | Nothing says a run-time corner is ever within the 999997 bound; a conversion that refuses everything survived. | Valid. New part (7) of `rounding_errors…`: numbers of at most 999997 mm in size give a rounded corner within the bound (`vertexPointMm_small`, new proof). |
| G7-6 | `inside_test…` (4): `cyclicPairs` is a copy of `edges`, so "proved" restated the code. | Valid. (4) now says only that the edges are `cyclicPairs`; what `cyclicPairs` is, is marked "read from the definition, not proved". Same note in the polygon spec. |
| G7-7 | `rounding_errors…` (4) was on `vertexMm`, which no spec links to the settings. | Valid. (4) is now `vertexOfRaw_sub_le`, on the function the settings specs use. |
| G7-8 | Circle spec: "accepted radius" and "ordinary numbers" were hypotheses not in the English; `F64.finite` undisclosed. | Valid. Both said, with the pointer to `which_values_are_refused`; `F64.finite` added to the read-from-code note of all four geometry specs. |
| G7-9 | `polygon_edge…` (1) had no pointer for "the polygon the monitor makes". | Valid. Pointer to `refreshed_shape_has_the_positions_handed_over`. |
| G7-10 | "within the rounding error of it" was vague; "between two of them" should be consecutive corners. | Valid. Title and header give 1/25 mm and 2/25 mm; edges are described once. |
| G7-11 | `inside_test…` (5) was on `insidePolygon`, used nowhere else; `insidePolygon ≡ true` survived. | Valid. (5) is restated on the crossing count that (1) uses (`box_crossings_odd`); it is called a check on an example, with "sides along the axes". |
| G7-12 | "the usual formula" cannot be checked by a reader. | Valid. Spelled out. |
| G7-13 | The pointer to `ordinary_number…` left out the factor 2 and `magVal`; header omitted `sval32`. | Valid. Reworded; header fixed. |
| G7-14 | The sign of a sign-set NaN and the tie direction at .5 are left free. | No action: neither is claimed in the English. |

Dropped from the specs by these fixes: `vertexMm_sub_le` (replaced by the
`vertexOfRaw` form), `insidePolygon_box` (replaced by the crossing-count
form). Secondary specs removed because nothing uses them any more:
`zonesAction_filter_inRange'`, `zonesAction_congr`. All four theorems stay in
the library. New helper `.dev/remove_secondary.py` does the removal.

`rounding_errors_are_small_and_cautious` has 12 parts,
`far_away_points_change_nothing` 6. Counts after these fixes and group 8: 58
primary specs (9 promoted), 182 parts, 180 secondary specs.

## Group 8: stop-repeat, switching on, and what a command leaves in memory

**Status:** implemented on 10 December 2026 in the cloud session.
Independent review: see the end of this entry.

**Gaps (from the review), and whether I agree.**

1. `zero_speed_is_repeated_for_the_stop_repeat_time` reads "first" from the
   field `prevZero`, and no primary spec said what a command writes there. A
   command that leaves the record set after movement kept every spec true and
   withholds the next stop. The first zero's own answer was not stated in
   this spec. Agree.
2. `answer_for_one_command`: "the status differs from the one it reported
   last" is `prevReport`, equally unpinned: a monitor that never updates it
   kept the spec true. The English was also wrong after switching off (the
   memory is reset to 'normal'). Agree.
3. `first_command_after_switching_on_is_answered` covered only a command
   immediately after the switch-on request; in the node, scans arrive in
   between. Agree.
4. `with_the_check_off_scan_data_never_causes_a_stop`: the second part
   assumed a stored scan and stopped at "no points" without the decision; the
   clockless stop with the scanner off was not mentioned. Agree.
5. `faulty_readings_are_ignored` compared only the immediate output. Agree.
6. What the five stage requests do was stated in secondary specs only.
   (Found while fixing 1 and 2: the reset on switching off is one of them.)

**Recommendation taken.** State the state after a handled command as one
equation, and the five stage requests as one conjunct; generalise the
first-command spec; restate the check-off spec without the stored-scan
assumption and with the decision; add the state half to the faulty-readings
spec. No bridge conjuncts to the exported calls (group 2 decision: the specs
point to `running_program_answers_as_described`).

**What changed.**

- `SPEC/DEFS/CollisionMonitor/Basic.lean`: `ScanOrShape`.
- New library file `PROOF/ROSlean/CollisionMonitor/StopRepeat.lean`:
  `handled_command_state`, `moved_shapes`, `lifecycle_steps`,
  `first_zero_is_sent`, `run_first_command` (with
  `step_scan_or_shape_keeps`, `run_scans_shapes_keep`),
  `no_points_when_limit_zero`, `state_filter_validBeam`.
- `answer_for_one_command`: 3 → 7 parts. (4) the whole state after a handled
  command; (5) the refreshed shapes entry by entry, written with the zone's
  own fields instead of `Config.refreshes`; (6) when zero speed is called
  for (`Action.yieldsZero`, written without `Action.isStop`); (7) the status
  of a decision (`Action.report`). Docstring numbered; the report
  sentence corrected.
- `zero_speed_is_repeated_for_the_stop_repeat_time`: 2 → 3 parts (with no
  zero on record the answer is sent). Docstring says what each part is, what
  "no zero on record" means and where that is proved, and the clockless case.
- `silent_unless_switched_on`: 5 → 6 parts (the five stage requests).
- `first_command_after_switching_on_is_answered`: restated with any number
  of scans and shape messages between the switch-on request and the command;
  the decision is the one for the state at that moment.
- `with_the_check_off_scan_data_never_causes_a_stop`: part (2) no longer
  assumes a stored scan and gives the decision (`zonesAction` of the live
  zones on no points).
- `faulty_readings_are_ignored`: 5 → 6 parts (the state after the command,
  apart from the stored scan).

**Conjuncts replaced, and what they were for.** `run_after_activation` (the
command immediately after the switch-on request, decision taken on the state
before it): the special case without messages in between; implied by the new
statement together with (6) of `silent_unless_switched_on`.
`sourcePoints_of_no_transform_timeout_zero` (no points, given a stored
scan): implied by the new part. Both stay in the library.

**Secondary specs removed.** `after_activation` and
`after_activation_of_inv`: only the old first-command proof used them, so
the spec graph flagged them as unused. The theorems stay in the library.

**Counts.** 58 primary specs (9 promoted), 179 parts, 182 secondary specs.

**Program functions left in the changed statements, and where each is
stated.** `step` on a command: `answer_for_one_command` (1) to (4), and the
two "dropped" specs for a command that is not handled. `step` on the stage
requests: `silent_unless_switched_on` (6); on a scan:
`scan_changes_only_the_stored_scan`; on a shape message:
`shape_message_changes_only_its_own_zone` (group 9). `refreshShapes`:
`answer_for_one_command` (5). `TopicShape.refresh`:
`refreshed_shape_has_the_positions_handed_over`. `sourcePoints`:
`points_tested_are_the_scans_valid_readings`. `evaluate`: `answer_rule`.
`Action.yieldsZero`, `Action.report`: `answer_for_one_command` (6), (7);
`Twist.planarZero`, `F64.isZero`: `zero_means_plus_or_minus_zero`. `phaseAfter` (SPEC/DEFS): a fold of the stage rule, named in the
docstring. `zonesAction`: in part (2) of the check-off spec; no primary spec ties it
to `evaluate` yet (group 10).

**For the user to confirm.**

- `silent_unless_switched_on` now also carries "what the five stage requests
  do". It fits the file (switching on and off) but stretches the spec's
  name; a separate primary spec would be the alternative.
- `first_command_after_switching_on_is_answered` allows scans and shape
  messages before the command, not other commands or stage requests (after
  another command it is no longer the first).


### Independent review of the group 8 fix

A fresh agent reviewed the six specs of group 8 from a snapshot without
`.dev/` and without the review. No false or empty conjunct; 16 mutants, 14
killed, 2 survived. Nine findings, all judged valid.

| # | Finding | Judgement | What was done |
|---|---|---|---|
| G8-1 | No primary spec says what `evaluate` is; a mutant that changes the decision only when the velocity is withheld keeps every spec but reports a different status | valid | `answer_for_one_command` (8): `evaluate` written out (`sourcePoints`, then `zonesAction` of the live zones). New library theorem `decision_called_for` (holds by definition). |
| G8-2 | Nothing says a handled command is acknowledged (`answer none none` against `silent`); the node publishes zone outlines on that difference | valid | `answer_for_one_command` (9): the output is other than `silent` exactly when the command is handled (`command_acknowledged`). |
| G8-3 | `faulty_readings_are_ignored`: "so no later answer changes either" has no conjunct and is false as read | valid | Sentence removed; the docstring says a later command is covered by (1) again, with its positions thinned out the same way. |
| G8-4 | The name `with_the_check_off_scan_data_never_causes_a_stop` says more than the Lean (zones still stop on scan data) | valid | Renamed to `with_the_check_off_unusable_scan_data_never_causes_a_stop`; docstring says a zone can still order a stop, that the zones' decision for no points can be a stop, and points to the spec for the disabled scanner. |
| G8-5 | Program functions without a spec, pointer or disclosure (`evaluate`, `zonesAction`, `liveConfig`, `run`, `Output.velocity`/`report`, `sourcePoints`, `Twist.finite`, `State.init`, `ScanOrShape`, `NoScanPoints`, `Scan.fits`, `Scan.validBeam`, `Scan.points`, `scanPointMm`, `nextPhase`) | valid | Pointers added in all six docstrings; `run`, `zonesAction`, `Output.velocity`/`report`, `Scan.fits`, `Scan.points` disclosed as read from the code. Open: no primary spec states that the stage after a run is `phaseAfter` of its events (see below). |
| G8-6 | `faulty_readings_are_ignored` omits two hypotheses in English (one position per reading; same estimates) | valid | Docstring rewritten with numbered parts and both conditions; says the estimates come from the surrounding program and are not covered. |
| G8-7 | `silent_unless_switched_on` (1), (2) speak of requests, the English of successful switches; the headline is not a conjunct | valid | English says "request"; new part (7): anything sent or acknowledged in a run is for a command of ordinary numbers that arrived while switched on (`sent_only_when_switched_on`, restating `run_processed`). |
| G8-8 | `answer_for_one_command` (4)/(5) wording ("moved", "usable", "one per zone") | valid | Reworded: refreshed if the scan gives a list of points (also an empty one); the refreshed list has as many entries as before. |
| G8-9 | Glosses without a conjunct ("right after switching on any status…", "no zero on record", "always answered with a stop") | valid | First one replaced by a pointer to `first_command_after_switching_on_is_answered` (3); the second is now said to follow from three named statements and not to be proved as one; "if it is handled" added. |

**Counts after these fixes** are given with group 9 below (same commit).

**For the user to confirm.**

- The rename in G8-4. The old name appears in `review-2-ROSlean.md` and in
  `.dev/issues/primary-specs-pruning.md`, which were left as they are.
- Open from G8-5: `phaseAfter` (SPEC/DEFS) is used in hypotheses of three
  specs and named with its file, but no primary spec states
  `(run cfg (State.init cfg) es).1.phase = phaseAfter .unconfigured es`.
  Recommended: add it as a part of `silent_unless_switched_on` if the
  library has it (not done yet).

## Group 9: shapes that arrive as messages

**Gaps (from the review).** `shape_message_changes_only_its_own_zone` did not
say when a message is accepted or what is stored. `unusable_shape_means_stop`
and `zone_without_shape_never_acts` excluded every shape message for the
zone in the events that follow, although an ignored message changes nothing.
`zone_without_shape_never_acts` did not cover the approach limit or the
reports. `shape_request_reports_what_happened` spoke only of the remembered
state, not of the rest of the monitor.

**What changed.**

- New library file `PROOF/ROSlean/CollisionMonitor/Shapes.lean`:
  `shape_message_step`, `shape_message_accepted_iff`, `shapeless_zone_output`,
  `run_shapeless_zone`, `run_stop_after_unusable'` (with their step and run
  lemmas), `approach_decision_without_shape`,
  `approach_never_named_without_shape`, `shape_request_accepted_iff`,
  `cmOnShape_of_accepted`, `cmOnShape_of_refused`.
- `shape_message_changes_only_its_own_zone`: 4 → 5 parts. (1) the step for a
  shape message, accepted or not; (2) exactly when a message is accepted and
  what is stored (rounded corners with the frame note, or the mark
  'unusable' past 999997 mm).
- `unusable_shape_means_stop`: part (1) now allows, after the marking
  message, messages for the zone that are not accepted and clean-up requests
  that do not take effect.
- `zone_without_shape_never_acts`: messages that are not accepted are
  allowed; the conclusion also covers the approach limit and the three
  reports.
- `approach_zone_without_shape_never_acts`: 1 → 2 parts (no velocity sent
  and no report names the zone as an approach zone, for any event).
- `shape_request_reports_what_happened`: 3 → 4 parts. (1) when 'accepted' is
  reported; (2), (3) the whole monitor after the request as one equation.

**Conjuncts replaced, and what they were for.** `step_shape_changes` (a
message that changes anything is accepted and changes only the shapes):
implied by the new (1). `run_stop_after_unusable` and
`run_output_of_no_shape`: the special cases with no message for the zone at
all. `cmOnShape_st_of_accepted`, `cmOnShape_st_of_refused` (the state after
the request): implied by the equations on the whole monitor. All stay in the
library.

**Secondary specs removed** (flagged as unused by the spec graph; the
theorems stay in the library): `apply_st_of_not_ok`, `run_keeps_unusable`,
`run_no_shape`.

**Counts.** 58 primary specs (9 promoted), 188 parts, 177 secondary specs
(with the group 8 review fixes: `answer_for_one_command` 7 → 9,
`silent_unless_switched_on` 6 → 7).

**Program functions left in the changed statements, and where each is
stated.** `step` on a shape message: (1) of
`shape_message_changes_only_its_own_zone`. `acceptShape`: (2) there.
`vertexPointMm`: `rounding_errors_are_small_and_cautious` (5) to (7).
`zonesAction`, `triggered`, `demand` in (5): `zonesAction` disclosed (group
10); the other two in `zone_is_triggered_exactly_when`, `what_a_zone_demands`.
`cmOnShape`, `cmShapeAccepted`: `shape_request_reports_what_happened` (1) to
(3). `vertsOfRaw`: `request_data_is_read_as_written`. `run`, `phaseAfter`:
disclosed.

**For the user to confirm.**

- "Positions handed over" is `verts = some vs`; that the node hands over
  none when the message cannot be placed in the robot's frame is the C++
  shim's doing and is only disclosed (group 12).
- In `unusable_shape_means_stop` the condition on later events is stated per
  position in the run ("no message for the zone is accepted there"), which
  is exact but refers to the situation at that position; the simpler old
  wording ("no message for that zone at all") was stronger than needed.

## Group 10: approach estimates and "more never lifts"

**Gaps (from the review).** `estimate_caps_the_speed` compared estimates
through the program's `claimRatio`, so a wrong `claimRatio` kept it true; an
approach zone that ignores its estimate and demands 0 survived the approach
specs. `more_obstacle_points_never_lift_a_stop` covered only lists in the
same order, said "set", and did not say the estimates are held fixed. And
(open since group 3) no primary spec said what `zonesAction` is, although
five specs use it.

**What changed.**

- New primary spec `what_the_zones_decide` (Decision file), 5 parts:
  `zonesAction` case by case, with the same conditions as `answer_rule`
  (`IsFirstStop`, `NoStop`, `IsBestSlowdown`, `IsBestApproach`,
  `NoSlowdown`), and never the stop for unusable scan data. With
  `answer_for_one_command` (8) this ties the decision for a command to
  `Zone.triggered` and `Zone.demand`, which have their own specs; with
  `what_a_zone_demands` (3) it closes "an approach zone may ignore its
  estimate". Wraps restating aliases (`zones_decide_*`) so that no spec is
  newly promoted.
- `estimate_caps_the_speed` (2): now on `evaluate` for two commands that
  differ only in their estimates, with the comparison written out
  (`(c' ≤ c ∧ c ≤ 1) ∨ 1 < c' ∨ c' = 0`); no `claimRatio`, `withClaims` or
  `zonesAction` in the statement. Proof `lower_estimates_lower_factor`.
- `more_obstacle_points_never_lift_a_stop`: `List.Subperm` instead of
  `List.Sublist` (any order, each point at least as often); (2) is stated on
  the decision itself (a slowdown or approach limit) instead of `IsBest`.
  Proofs `more_points_keep_a_stop`, `more_points_keep_a_factor`, with
  `zonesAction_perm`.
- Docstrings of `obstacle_inside_approach_zone_means_stop` and
  `nonsense_estimate_means_stop`: "the scan gives a list of points" instead
  of "usable", pointers for the live zones, "triggered", the points and
  "zero speed is called for"; the missing estimate counts as zero.
- The three docstrings that disclosed `zonesAction` as read from the code
  now point to `what_the_zones_decide`.
- New library file `PROOF/ROSlean/CollisionMonitor/Monotone.lean`.

**Conjuncts replaced, and what they were for.** `zonesAction_ratio_claims_mono`
(monotone in the estimates, through `claimRatio`, on `zonesAction` of
`withClaims`): implied by the new part for the zones of a command.
`zonesAction_stop_mono`, `zonesAction_ratio_mono` (order-preserving
sublists; the second from `IsBest`): special cases of the new parts. All
stay in the library.

**Counts.** 59 primary specs (9 promoted), 193 parts, 177 secondary specs.

**Program functions left in the changed statements, and where each is
stated.** `zonesAction`: `what_the_zones_decide`. `evaluate`:
`answer_for_one_command` (8). `liveConfig`:
`zones_tested_are_the_configured_zones`. `sourcePoints`:
`points_tested_are_the_scans_valid_readings`. `Zone.triggered`,
`Zone.demand`: their two specs. `Action.yieldsZero`:
`answer_for_one_command` (6). `actionRatio` (SPEC/DEFS): described in the
docstring. `F64.one`: `below_one_means_from_zero_up_to_one`.

**For the user to confirm.**

- A new primary spec (59 now) rather than five more parts of `answer_rule`.
  Recommended because five other specs point to it by name.
- `more_obstacle_points_never_lift_a_stop` stays on the zones' decision for
  two lists of points; it does not say that a scan with more valid readings
  gives a larger list (that is `faulty_readings_are_ignored` (4), by hand).
- The docstrings say that the order of bit patterns is the order of the
  numbers on 0 to 1 "is a property of the number format and is not proved
  here". Only the threshold at 1 is proved
  (`below_one_means_from_zero_up_to_one`).

## Group 11: wording only

- `below_one_means_from_zero_up_to_one`: the docstring said "at least 0 and
  strictly below 1", which reads as including minus zero; the Lean (sign bit
  clear) does not. Now: "from plus zero up to, but not including, 1. Minus
  zero … does not count as below 1, and neither does any other negative
  number, an infinity or 'not a number'." No Lean change. Same wording in
  the `PROVED.md` row for the number-format file.
- `docs/collision_monitor/differences.md` on infinite readings: already
  corrected with group 3 ("valid only if the limit on its side is infinite
  too"); checked against `what_a_valid_reading_is`.
- `PROVED.md` on a point deep inside a polygon: already corrected with group
  7 (said to be argued, not proved); checked.
- Left open from the group 8 review (G8-5) and closed here:
  `silent_unless_switched_on` (8) ties `phaseAfter` (SPEC/DEFS), which three
  specs use in their hypotheses, to the program: the stage after a run is
  `phaseAfter` of the stage before and the events, and `phaseAfter` unfolds
  along `step`. Proof `stage_after_run` (restating `run_phase`). 7 → 8 parts.

**Counts.** 59 primary specs (9 promoted), 194 parts, 177 secondary specs.

## Group 12: what the C++ shim decides (disclosure only)

Nothing here can be proved in Lean; the task was to make sure each decision
is disclosed where a reader looks. Checked against the node sources:

| Decision in C++ | Where it was already disclosed | Added |
|---|---|---|
| Which command call is made (`clock_valid_`, `collision_monitor_node.cpp`) | `differences.md`, "Whether the clock is valid" | one sentence in the docstring of `no_clock_means_stop`; bullet in `FROM_THEOREMS_TO_CODE.md` |
| A shape message without transform is handed over without positions (`on_shape`) | `differences.md`, "The transforms" | docstring of `shape_message_changes_only_its_own_zone` (group 9); bullet |
| Estimates for approach zones, positions of readings | `differences.md`, first two items | docstring of `faulty_readings_are_ignored` (group 8 review); bullet |
| Zone outlines published for every acknowledged command; `apply_answer` | `differences.md`, "The shim as a messenger" | `answer_for_one_command` (9) docstring; bullet |
| Mux: order of set-up calls (`list_parameters`), seconds to nanoseconds (`timeout_to_ns`) | `FROM_THEOREMS_TO_CODE.md` link 3; mux `differences.md` | bullet |

New bullet "What the C++ decides before Lean is asked" under "Limits of the
connection" in `docs/FROM_THEOREMS_TO_CODE.md`, with pointers to the two
"What is trusted" lists.

**For the user to confirm.** Whether disclosure is enough for the clock
flag. The alternative would be to move the decision into Lean (hand over the
raw clock reading and let the core decide), which changes the exported
interface.

### Independent review of the group 9 fix

(Recorded after groups 10 to 12, in the order the review arrived.) A fresh
agent reviewed the five specs of group 9 and the parts added by the group 8
review. No false or empty conjunct; 25 mutants, 20 killed, 4 survived (all
in the two query functions, the `accepted` note and `Action.isStop`), 1 was
the program's disclosed behaviour. Six findings, all judged valid.

| # | Finding | What was done |
|---|---|---|
| G9-1 | `shape_request_reports_what_happened` speaks of an arbitrary monitor; nothing ties it to "the monitor after these requests", and "an existing zone" in (4) is really "the shapes list has a slot" (shown with a monitor without slots) | New part (6): with accepted settings, after any requests, the settings are the recorded ones, the state is `describedState`, and there is one slot per zone (`monitor_after_requests`). (4) reworded to "a zone that has a slot". |
| G9-2 | "An accepted message replaces the stored shape of its zone" is conditional on a slot | `shape_message_changes_only_its_own_zone` (6): one slot per zone in every run from start-up (`run_shapes_length`); (4) and the docstring state the condition and what happens without a slot. |
| G9-3 | The two queries are specified only right after an accepted request; two mutants of the queries survive | New part (5): `cmShapeAccepted` reads the note; the unusable flag is raised exactly when the stored entry carries the mark (`shape_queries_read`). Disclosed as not proved: that no other request changes the note (except the clockless call, `after_the_clock_returns` (4)). |
| G9-4 | The approach spec pointed to `zone_without_shape_never_acts` for "how long no shape is stored", which that spec did not say; its part (2) covered only the approach naming | `zone_without_shape_never_acts` (2): no shape is stored under its hypotheses (`run_shapeless_state`). `approach_zone_without_shape_never_acts` (2) now has all six "not named" statements for any situation without a stored shape (`named_nowhere_without_shape`). |
| G9-5 | `Action.isStop`, `Config.withShapes`, `Zone.withShape`, `run`, `State.init`, `evaluate`, `phaseAfter` without spec, pointer or disclosure | Conclusion of `unusable_shape_means_stop` (1) written out (`a = .stopSource ∨ ∃ k', a = .stopZone k'`); pointers and disclosures added; `phaseAfter` now points to `silent_unless_switched_on` (8). |
| G9-6 | Wording: the gloss of "not set up" was wrong both ways; "switched-on zone" against "switched-on monitor"; marked slowdown and approach zones; "rounded" for the cut toward zero; refused settings in the check-off spec | All reworded as suggested. |

**Counts.** 59 primary specs (9 promoted), 198 parts, 177 secondary specs.

**For the user to confirm.** (5) and (6) were added to
`shape_request_reports_what_happened`; (6) is a general fact about the
monitor after requests and could instead be a part of
`running_program_answers_as_described`.

### Independent review of the group 10 fix

A fresh agent reviewed the five specs of group 10. No false or empty
conjunct; 22 mutants: every behaviour-changing one is killed by some primary
spec (two unobservable ones survive). It also proved that
`what_the_zones_decide`, `what_a_zone_demands`, `answer_for_one_command` (8),
`zones_tested_are_the_configured_zones` and `zone_is_triggered_exactly_when`
each determine their program function uniquely. Seven findings, all valid.

| # | Finding | What was done |
|---|---|---|
| G10-1 | "So the order of the points does not matter either" is not a conjunct and does not follow (a mutant that renames the slowdown zone by point order satisfies both parts) | `more_obstacle_points_never_lift_a_stop` (3): `pts.Perm pts' → zonesAction cfg pts = zonesAction cfg pts'` (`zonesAction_perm`). |
| G10-2 | `estimate_caps_the_speed` (2) asks the comparison of every list position, the English only "zone by zone" | (2) now asks it only of approach zones (`cfg.zones[k]? = some z → z.action = .approach c → …`); proof `lower_estimates_lower_factor`, from the reviewer's proof. |
| G10-3 | "that one is at most 1" ambiguous, wrong reading false | "the second command's is itself at most 1". |
| G10-4 | "above 1" covers negatives, minus zero, infinities, NaN without saying so | Spelled out, with pointer to `nonsense_estimate_means_stop`. |
| G10-5 | `Zone.isApproach`, `ZoneShape.isSet` not stated or disclosed | `what_the_zones_decide` (6) writes both out (`has_shape_and_is_approach`); the three approach docstrings point to it. |
| G10-6 | Pointer to `faulty_readings_are_ignored` (4) gives membership only | Points to `points_tested_are_the_scans_valid_readings`. |
| G10-7 | "No zone demands a smaller factor" is about patterns | One sentence added to `what_the_zones_decide`. |

### Independent review of groups 11 and 12

A fresh agent checked the `below_one` wording on 21 bit patterns (agrees),
part (8) of `silent_unless_switched_on` (determines `phaseAfter` uniquely;
four mutants of `nextPhase` killed), and the disclosure of C++ decisions
against the two node sources. Nine findings; all valid; I checked each
quoted C++ line before writing it into the docs.

| # | Finding | What was done |
|---|---|---|
| G12-1 | The plan call and what the C++ withholds because of it are in none of the documents; "with each command, one coordinate pair per reading" is inaccurate | Described in `differences.md` ("The scan's points") and in the new bullet of `FROM_THEOREMS_TO_CODE.md`, with the covering spec and what stays trusted. |
| G12-2 | Clock validity before the first `configure`: a negative `/clock` message then does not clear the flag | Disclosed in `differences.md` as read from the code, not tested. **Not fixed in C++; see below.** |
| G12-3 | Mux "What is trusted" lacked the conversion and refusal of time limits in C++ and the clamp of a negative clock | Both added. "The full lists" → "More is listed". |
| G12-4 | "every refusal of a value are in Lean" is false | Reworded; the C++ refusals listed. |
| G12-5 | The published velocity has only three of six components; state topic optional | Added under "The shim as a messenger". |
| G12-6 | A shape message with fewer than three corners is handed over without lookup; the `foreign` flag is a C++ decision | Both stated. |
| G12-7 | Two specs pointed to (6) for `phaseAfter` instead of (8) | Both point to (8). |
| G12-8 | Other shim decisions: monitor rebuilt at configure; outlines at activation; exceptions swallowed between answer and publication; `vertices_placeable` differs from the core within 0.5 mm | Listed under "The shim as a messenger". |
| G12-9 | Two code comments are imprecise (`node.cpp` "values are 0 to 5", "for messages only"; `mux.hpp` "raw parameter values") | Not changed (C++ sources left alone); listed here. |

**Counts.** 59 primary specs (9 promoted), 200 parts, 177 secondary specs.

**For the user to confirm.**

- G12-2 may be a real defect of the node, not of the specs: under simulated
  time, a negative `/clock` message before the first `configure` leaves the
  clock flag at "valid". It is read from the code and not reproduced.
  Recommended: read `use_sim_time` and subscribe to `/clock` in the
  constructor. I did not change the C++.
- G12-8: an exception between the core's answer and the publication leaves
  the core remembering something as sent that was not. Disclosed only.
- G12-9: the three code comments.

## After the groups: four changes the user asked for (10 Dec 2026)

The user, on the "For you to confirm" list: "I want all of them, as
recommended".

1. `silent_unless_switched_on` split. It keeps the silence parts (1) to (5)
   and the old (7), now (6). New primary spec `what_the_stage_requests_do`
   in the same file: (1) the five stage requests (`lifecycle_steps`, old
   (6)), (2) the stage after a run (`stage_after_run`, old (8)). Every
   pointer "silent_unless_switched_on (6)/(8)" in the specs now points to
   `what_the_stage_requests_do (1)/(2)`.
2. `monitor_after_requests` moved from the shape-request spec to
   `running_program_answers_as_described` as part (6); the shape-request
   spec points to it and is renamed
   `shape_request_stores_and_reports_the_shape` (5 parts).
3. `more_obstacle_points_never_lift_a_stop` (4): readings added to a scan,
   same stated ranges, only add points. New library theorem
   `more_readings_more_points` (`points_sublist` with `Subperm` as
   conclusion, so that it chains with (1) and (2)).
4. C++ (`collision_monitor_node.cpp`): `sim_time_` is read in the
   constructor, so an exception caught before the first `configure` clears
   the clock flag under simulated time. New fault case
   `clock-negative-before-configure` (node alone; added to ctest
   `roslean_fault_clock_negative`, skipped in `roslean_fault_injection`).
   `differences.md` updated.

Counts: 60 primary (9 promoted), 201 parts, 177 secondary.

Not run: the C++ change and the new fault case. This container has no ROS
toolchain (`build_all.sh` is run with `--skip-ros`). They must be built and
run (`ctest -R roslean_fault_clock_negative`) before the case counts in
COMPARISON.md (23 cases, 129 checks) are changed; those numbers are
measured results and were left as they are.

### The node change and the new fault case, run on the user's machine

**Status:** done on 10 December 2026 (macOS, pixi environment), on commit
`05cf6d4`.

- `scripts/build_all.sh --skip-ros --skip-playground` passes here too: build,
  `specs.csv`, spec graph, axioms ok for 60 specs.
- `pixi run build` passes. `ctest -R roslean_fault_clock_negative`: 0
  failures in 13 checks, 2 cases (`clock-negative` 8, beside upstream;
  `clock-negative-before-configure` 5, the node alone). (14 and 6 after the
  review fix C3 below; the numbers in this entry are those of the first
  run.)
- Does the new case test the fix? Yes. With the line
  `get_parameter_or("use_sim_time", sim_time_, false);` taken out of the
  constructor and the node rebuilt, the case fails 2 of 5 checks: both
  commands after the early negative `/clock` message pass at full speed
  (0.5, 0.25, 1.0) where zero is expected. So G12-2 was a real defect of the
  node, now reproduced, not only read from the code.
- `pixi run test-quick`: 20 tests, 0 errors, 0 failures.
- All fault cases beside upstream (`fault_injection.py NODE UPSTREAM --big`):
  0 failures in 134 checks, 24 cases (was 129 checks, 23 cases).
- Logs kept: `bench/results/cm_comparison/review2/fault_injection.log` and
  `…/fault_injection_without_fix.log`.
- `docs/collision_monitor/COMPARISON.md`: the fault-injection section and
  the test note of D15 give the new case and the new numbers. The table row
  and the sentence that describe the runs made when the document was written
  (23 cases, 124 checks) are history and were left.

**Not run.** The Linux container (`bench/cm_linux/run.sh OUT faults`): the
image `roslean-cm-linux` is not built on this machine. `pixi run test` (the
tests labelled `long`, about forty minutes).

### Independent review of the four changes (commit `05cf6d4`)

**Status:** done on 10 December 2026, on the user's machine. Reviewer: a
fresh agent on a frozen copy of the commit, given the diff, the changed
specs and `lean4-spec-review-prompt.md`; neither this log nor
`review-2-ROSlean.md`. I checked each finding against the files before
acting on it.

**Verdict of the reviewer.** No way found to prove the changed specs while
the program is wrong in a way the robot could show. Build, axioms (the
standard three), `specs.csv` and the spec graph reproduce. Nothing was lost
in the move: it proved old `silent_unless_switched_on` ↔ new
`silent_unless_switched_on` ∧ `what_the_stage_requests_do`; old bridge ∧ old
shape spec ↔ new bridge ∧ new shape spec; new decision spec → old. No stale
pointer to the old part numbers or the old name. 33 mutants (15 on the stage
rule, 10 on the scan's points, 8 on the monitor after requests): every one
that changes behaviour is killed by some primary spec, except E2 (see F4).
The C++ was judged by reading only; it was built and run here (previous
entry and C3 below).

| # | Finding | Ruling | What was done |
|---|---|---|---|
| F1 | `more_obstacle_points_never_lift_a_stop` (4) is on `Scan.points`; the spec it points to for "the points a command is tested against" writes the list out and never names `Scan.points`, so the two meet only by unfolding | Valid (checklist 1: chain on the same term) | (4) is restated on the list as `points_tested_are_the_scans_valid_readings` writes it (filter by `validBeam`, map `scanPointMm`). `Scan.points` is no longer in the spec and the "read from the code" sentence is gone. `more_readings_more_points` restated the same way; same proof term. |
| F2 | "(4) does not compare two scans of different age" is wrong: (4) holds for two different stamps | Valid | Now: "The time stamps of the two scans play no part in (4): they may differ"; whether a scan is too old is said to be in the other spec. |
| F3 | Headline of `shape_request_stores_and_reports_the_shape` omits "with accepted settings" (counterexample: refused settings, the description accepts, nothing is stored) | Valid | Headline: with accepted settings … exactly when; with refused settings it stores nothing. Covered by (1) to (3). |
| F4 | Bridge (6) pins the settings and what is remembered; `ok`, `err`, `zoneErrs` after scan, stage and command requests are stated by no primary spec (mutant E2 survives) | Declined ("only if needed"): the node reads `ok()` and the error codes only right after creating the monitor (`collision_monitor_node.cpp:244`, `:1372`, `:1403`), and the specs for refused settings take `cmOk (cmNew b)` as their condition, not the flag after requests. The English of (6) lists exactly what the Lean says. | Nothing. See "For the user to confirm". |
| F5 | No pointer for "ordinary numbers" in `silent_unless_switched_on`, nor for "accepted settings" and "the recorded ones" in the bridge | Valid | Pointers to `ordinary_number_means_neither_infinite_nor_not_a_number` and `settings_are_recorded_as_given` added. |
| F6 | `PROVED.md`: "16 of the 60 … the other 44" contradicts the same file (6 + 11 = 17; the table sums to 43) | Valid; older than this commit | "17 of the 60 … the other 43". |
| F7 | `COMPARISON.md` not updated for the new case | Valid | Done with the run (previous entry); the ctest table row now names the second case. |
| C1 | "Until the next usable `/clock` message" is inexact: a usable message that arrives while the node is not configured does not set the flag again (the node's own subscription exists only while it is configured) | Valid; errs on the cautious side | `differences.md` and the comment on `clock_valid_` say so (comment only). |
| C2 | Under simulated time any exception that leaves a callback before the first configure now marks the clock as not valid | Valid as a note; it is what already held after configure | One sentence in `differences.md`. |
| C3 | The new case can fail on a correct node if the early message is lost, and pass on a wrong one if the first scan is lost (no scan gives zero too) | Valid | New check in the case: the node's log has "no valid clock reading" after the early message. Rerun: 6 checks in the case, `roslean_fault_clock_negative` 14 checks, all cases 135 checks, 0 failures. Without the constructor line: 3 of 6 fail (nothing logged, both commands pass). Logs replaced in `bench/results/cm_comparison/review2/`. |

**Reviewer's notes that needed no change.** `run` is stated by no primary
spec (mutant M14: `run` zeroes `stopStamp` after every event); both specs
disclose `run` as read from the code. The test is not in CI
(`.github/workflows/ci.yml` runs the Lean checks only).

**Counts.** Unchanged: 60 primary specs (9 promoted), 201 parts, 177
secondary specs; `dependencies.json` is byte-identical.

**Checked.** `scripts/build_all.sh --skip-ros --skip-playground` passes
(axioms ok: 60 specs). `pixi run build`; `ctest -R
roslean_fault_clock_negative` passes. `pixi run test-quick` was run before
these fixes (20 tests, 0 failures) and not again after them; since then only
a comment in the node, the fault script and documents changed.

**For the user to confirm.**

- F4 declined. **Decision (user, 10 December 2026): leave it out.** The
  statement the reviewer proved, for the record:
  `(rs.foldl Request.exec (cmNew b)).ok = (cmNew b).ok`, and the same for
  `.err` and `.zoneErrs`, for any builder and any requests. The decline
  rests on the node reading `ok()` and the error codes only right after
  `builder.build()` (`collision_monitor_node.cpp:244`, and
  `explain_refusal`, after which a refused monitor is discarded); if the
  node ever reads them later, take this up again. Not tested: a request
  that flips `ok` itself (the reviewer's mutant E2 changed `accepted`,
  `err` and `zoneErrs` only); the core's calls branch on `ok`, so the
  bridge (1), (2) and `refused_settings_mean_stop` should catch it.
- On offer from the reviewer, not taken: a statement for the answer to a
  command, not only the zones' decision (same stamp, both position lists
  fit, more readings: a stop stays a stop by that zone or an earlier one, a
  factor never grows, unusable scan data stays unusable). The spec's English
  claims only the zones' decision. The library has the stop half
  (`evaluate_isStop_mono`), used by no spec.
- On offer, not taken: a primary statement of what `run` is (events handled
  one after the other); it is disclosed as read from the code.
- Still open from the earlier entries: `site/details.html` (to update when
  this branch is merged), and the Linux container run of the fault cases.
