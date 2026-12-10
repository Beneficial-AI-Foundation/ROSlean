# Review 2: log of gaps, comments and decisions

Working through `review-2-ROSlean.md` (review of commit e012872, 50 specs) on
branch `review-2-gaps`. One entry per group: the gap, the comment and
suggestion, the decision, and what changed.

Note: the proofs the review cites (`shard-0N/…`, `scratch/merge/…`) are not in
this repository, so every accepted replacement is proved again here.

## Planned order

1. Mux settings path (the "most damaging" gap): **done**
2. The reading rule (must every spec itself reach the exported calls?): **done**
3. Which zones and scan points a command is judged by (`liveConfig`, `Zone.triggered`, `sourcePoints`, `validBeam`)
4. Clockless command and scan effects on state; the collision monitor bridge
5. Mux lock specs (`emergency_lock_blocks_everything` and the two consequences)
6. Settings acceptance (refused values, time-limit scale, "recorded as given")
7. Geometry (polygon sign, interior, zones bounded from above, rounding direction)
8. Stop-repeat and lifecycle (first zero, first command after switching on, report memory)
9. Topic shapes (unusable, shapeless, own-zone-only, shape request report)
10. Approach estimates and monotonicity
11. Wording-only fixes (`below_one…`, `differences.md`, `PROVED.md:169`)
12. C++ shim decisions: disclose only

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
