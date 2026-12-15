# Claims that do not follow: README.md and specs.csv

Audit of commit `8bf09d7`, 2026-12-15. Method: the `reverse-lamport` check of
`lamport-proof` 0.2.0, which works backwards from each claim and asks what
the repository supplies for it. It is a procedure carried out by a model, not
a program. The bridge arguments were taken into account:
`docs/FROM_THEOREMS_TO_CODE.md`, `running_program_follows_the_rule`,
`running_program_answers_as_described`, `SPEC_NOTES.md`, the further specs
and both `differences.md` files.

## Result

- **No proof is broken.** A clone of this commit builds, and all 20 specs use
  only the standard axioms. Every finding is about the English: it says more than
  the Lean statement or the code supports.
- **specs.csv: 8 of 20 rows do not follow as worded**, 12 do.
- **README.md: 9 claims do not follow or are not established.**
- **Fix S1 to S3 first.** There a reader can configure a robot that is *less*
  protected than the text promises: a lock set to 300 does not block a source
  set to 255. In most of the other spec findings the node is more cautious
  than the text says.

Most gaps are already disclosed elsewhere in the repository. They are listed
because the README and `specs.csv` are read on their own.

## Decisions

What Ivan decided on each finding. The findings below are left as they were
written, so their texts, line numbers and suggestions are those of `8bf09d7`.
"Notes" is `SRC/LEAN/SPEC/SPEC_NOTES.md`.

| # | Decision | What was done | Commit |
| --- | --- | --- | --- |
| S1 | Accepted, as a NOTES paragraph | Priorities in use and never-heard sources and locks are explained under NOTES in the description | `570fbca` |
| S2 | Accepted | The description says "as in use, capped at 255" and that no lock blocks a source set to 255 or more | `570fbca` |
| S3 | Accepted, as a NOTES paragraph | Sources set to 255 or more count as equal: under NOTES in the description | `570fbca` |
| S4 | (c) accepted; (a) and (b) moved to the notes | (c) The description gives the scan data as a list for (1) to (4) only. (a), (b) The clock wording was added first (`570fbca`) and then taken out again; the notes have a section "When a command has no clock reading" | `7085418` |
| S5 | Wording not changed; explained in the notes | The safety margin and the set number 0 are under `zone_is_triggered_exactly_when` in the notes | `7085418` |
| S6 | Wording not changed; explained in the notes | In the notes' section on commands without a clock reading | `7085418` |
| S7 | Wording not changed; explained in the notes | In the notes' section on commands without a clock reading | `7085418` |
| S8 | (a) accepted in Ivan's wording; (b) and (c) in the notes | (a) The description now says "every zero called for is sent", and the typo is fixed. (b), (c) Under `zero_speed_is_repeated_for_the_stop_repeat_time` in the notes | `bc4f9f6` |
| R1 | Accepted | The README says what Lean decides and what the C++ shim computes | `77d26b7` |
| R2 | Rejected | Nothing: these details are unnecessary in a README. They are in `docs/twist_mux/differences.md` (D3, D5) | – |
| R3 | Rejected | Nothing: the README still says it is a change of the package name, and links to the drop-in guides, which have the details | – |
| R4 | Ivan's own change, by removing text | The item about copying the install tree is gone from the README | `77d26b7` |
| R5 | Checked on 2026-12-15: the README is right. Correcting `DROP_IN.md` accepted | The registry serves 0.1.0, 0.2.0 and 0.3.0 without a login, one image per release, each for amd64 and arm64; `latest` and `jazzy` are 0.3.0. The image was not pulled or run. `docs/twist_mux/DROP_IN.md` said "There is no published image; you build it"; it now names the published one | `77d26b7` |
| R6 | Accepted | The README names the C++ collision prediction and the JavaScript beside the Lean code, and says "the decision cores of both nodes" | `77d26b7` |
| R7 | Rejected | Nothing | – |
| R8 | Mostly rejected | Ivan reworded the README: "The formal checks cover only the stated properties (described in PROVED.md)". Not taken over: saying that the Lean holds where the two differ, and adding the conditions to `clear_surroundings_for_one_command` in `PROVED.md` | `77d26b7` |
| R9 | Accepted, in Ivan's wording | "Most of" is gone from the README's box, so both places now say that AI agents wrote the code and proofs | `77d26b7` |

The smaller wording points were left as they are: Ivan decided to ignore them.

## Claims that do not follow

Verdicts: **False** means there is a counterexample to the sentence as worded.
**Not established** means the repository does not support it, or contradicts itself.
`E1` to `E14` are counterexamples evaluated in Lean, listed in the
[appendix](#appendix-the-counterexamples). "Read" means found by reading the code or
documents, not by running them.

### specs.csv

| # | Row | Claim | Verdict | Why it does not follow | Suggested change |
| --- | --- | --- | --- | --- | --- |
| S1 | 10 `forwarding_rule` | A command is passed on exactly when its priority is above zero, no engaged lock has a higher one, and every other fresh source has a lower one or a later place | False | **(a)** "Priority" is not said to be the one in use, capped at 255. With the values from the parameter file, a lock at 300 says 'on' and a source at 255 is still passed on (E3). **(b)** A source or lock that has never spoken counts as having spoken at clock time 0. On a Unix clock, a never-heard lock with a 1 s limit blocks the first command after start-up, before it has been silent for 1 s (E1). On a simulated clock at 0.3 s, a source that never sent anything blocks another one (E2). | Add: "Priorities are those in use: a negative setting counts as 0, one above 255 as 255. A source or lock that has not sent anything yet counts as having last spoken at clock time 0, and such a lock as 'off'. So on a clock that shows the date, a lock with a time limit blocks from start-up until its first message." |
| S2 | 11 `lock_blocks_weaker_sources` | A lock blocks every source whose priority is below the lock's | False | Lock set to 300, source set to 255: the source's setting is lower, but it is not blocked (E3). `PROVED.md` has the qualifier; this row does not. | "A lock blocks every source whose priority **(as in use, capped at 255)** is below the lock's, …" Add: "So no lock blocks a source set to 255 or more." |
| S3 | 13 `stronger_fresh_source_wins` | A command is not passed on while another source with a higher priority is still fresh | False | Sources set to 256 and 300, in that order, both fresh: the command from 256 is passed on and the one from 300 is not (E4). | Add: "Priorities are those in use, capped at 255: two sources set to 255 or more count as equal, and the earlier one wins." |
| S4 | 16 `answer_rule` | The answer to a driving command follows one exact rule, with one exception | False | **(a)** A command that arrives without a clock reading does not follow it. With no zones and the scanner disabled, (1) says "let through", but the answer is a stop (E8). **(b)** The exception fails too: one clockless command restarts the stop-repeat time, so a zero is sent although zero has been called for continuously for longer (E6). **(c)** The setup says the scan data is a list of points, which makes case (5), unusable scan data, impossible. The Lean statement of (5) has no such condition. | Begin: "The monitor's answer to a driving command **that arrives with a clock reading** …". Limit the setup to the first four cases: "For (1) to (4), the scan data is a list of obstacle points (also an empty one)." End: "… for longer than the stop-repeat time **since the recorded start of the zeros. A command without a clock reading clears that record (no_clock_means_stop, after_the_clock_returns)**." |
| S5 | 17 `zone_is_triggered_exactly_when` | Triggered exactly when at least its set number of the points lie inside that shape | False | **(a)** "Inside" includes a safety margin. A point 2 mm outside a 200 mm square counts as inside (E11), and a configured radius of 0.1 m is tested as 102 mm (E12). **(b)** After an unusable shape message the zone is tested with the number 0: a zone set to 5 points is triggered by none (E13). | "… at least its set number of the points **count as inside** that shape. **A point within √5 mm (about 2.24 mm) of a polygon's edge counts as inside, and a circle is tested with a radius 1 to 2 mm larger than configured (inside_test_is_the_usual_one_plus_the_margin, rounding_errors_are_small_and_cautious). The zone is the one as it is for the command: after an unusable shape message its set number is 0 (unusable_shape_means_stop).**" |
| S6 | 18 `stop_for_one_command` | In any situation, a triggered stop zone means a stop naming it; a stop is held back "then, and only then" | False | Commands without a clock reading are not excluded. For one, the stop is for unusable scan data and names no zone (E10), and it is sent even after the stop-repeat time has passed (E9). | "For one command **that arrives with a clock reading**, in any situation: …" Add: "A command without one always gets a stop that is never held back (no_clock_means_stop)." |
| S7 | 21 `clear_surroundings_for_one_command` | In any situation, with clear surroundings, a command that is not zero is always sent unchanged | False | A moving command without a clock reading gets a stop, with no zones at all and the scanner disabled (E8). | "For one command **that arrives with a clock reading**, in any situation: …" |
| S8 | 30 `zero_speed_is_repeated_for_the_stop_repeat_time` | From the first zero, "zero is sent for **every** command" up to the stop-repeat time; after that, further zeros are held back as long as zero keeps being called for | False | **(a)** If the obstacle goes away inside that time, movement is sent, not zero (E5). **(b)** After a clockless command, a further zero is sent although zero was called for throughout (E6). **(c)** The same if the clock moves back (E7). Detail (1) has the right condition; the opening sentences drop it. | Replace the first two sentences: "**While zero speed keeps being called for**, zero is sent for every command up to and including the stop-repeat time after the first one, whatever the cause (…). After that, a further zero is held back **if its clock reading is later than that time**, until movement is called for, the monitor is switched off, **or a command arrives without a clock reading; then the period starts anew**." In detail (1), write "any events **with a clock reading**", and fix the typo "zero speedw, hich". |

### README.md

| # | Line | Claim | Verdict | Why it does not follow | Suggested change |
| --- | --- | --- | --- | --- | --- |
| R1 | 28–29 | "Every decision is made by a pure Lean function"; the shim does "parameters, subscriptions, the clock, TF, publishing" | False (read) | For `approach` zones, C++ simulates the motion and computes the factor; Lean uses that factor when it is between 0 and 1 and the zone is not already triggered (`approach.hpp:143–184`, `collision_monitor_node.cpp:685`). How early the robot slows is therefore decided in C++. C++ also computes the scan points, decides whether the clock is readable (`collision_monitor_node.cpp:778`) and multiplies the speed. `FROM_THEOREMS_TO_CODE.md` says so; the README does not. | "**Which command passes, and whether it is stopped, slowed or passed unchanged, is decided** by a pure Lean function, compiled to C and linked into the node. **The shim does the ROS work (parameters, subscriptions, the clock, TF, publishing), computes the scan points, predicts the time to collision for `approach` zones, and multiplies the speed by the factor Lean returns. That part is trusted, not proved.**" |
| R2 | 19–20 | The mux "takes the parameter files and topics of upstream `twist_mux`" | False (read) | A timeout that is not finite, or is 9.2·10⁹ s or more, is accepted upstream and refused here at start-up (D5, `twist_mux_node.cpp:164`). The `/diagnostics` topic is not published (D3). | "It takes the parameter files of upstream `twist_mux`, **except for non-finite or extremely large timeouts, and the same command and lock topics. It does not publish `/diagnostics`** (see `docs/twist_mux/differences.md`)." |
| R3 | 129–130 | Replacing the upstream nodes "is a change of the package name in the launch file" | False (read) | For a composed launch, the default of Nav2's `bringup_launch.py`, the plugin name changes too. An installed launch file has to be copied first (`docs/collision_monitor/DROP_IN.md:271`, `284–320`). | "… is a change of the package name in the launch file **(and of the plugin name, if the collision monitor is started as a component)**. **An installed launch file has to be copied first.**" |
| R4 | 136–138 | The install tree "can be copied to a machine … that has ROS 2 Jazzy and no Lean" | False for the monitor; not established for the mux (read) | The collision monitor also needs Nav2 packages on the target (`docs/collision_monitor/DROP_IN.md:228`). Both drop-in guides list copying the install tree under "Not tested" (lines 718 and 185). | "… **is meant to be copyable** to a machine of the same OS and architecture that has ROS 2 Jazzy **(and Nav2, for the collision monitor)** and no Lean. **This has not been tested.**" Or test it once and drop the last sentence. |
| R5 | 143–144 | "Each release publishes an image with both nodes for amd64 and arm64" | Not established (read) | `release.yml` is written to do this on a version tag. `docs/twist_mux/DROP_IN.md:87–88` says "There is no published image; you build it." I did not check the registry. | Check that `ghcr.io/…/roslean:latest` exists for both architectures. If it does, correct `DROP_IN.md`; if not, remove the `docker run` line here. |
| R6 | 163 | Browser simulator: "The decisions are made by the same Lean code, compiled to WebAssembly" | False as worded (read) | It is the same Lean code: the generated C matches the manifest. But the page starts with an `approach` zone, whose factor comes from compiled C++, and `shim.js` stands in for the nodes' C++ (`site/playground/README.md`, "What is the Lean code and what is not"). | "The decisions are made by the same Lean code, compiled to WebAssembly, **with the node's C++ collision prediction for `approach` zones beside it. JavaScript takes the place of the rest of the two nodes.**" Also change "with both nodes" to "with the decision cores of both nodes". |
| R7 | 167 | "Everything the page loads is committed" | False (read) | `site/playground/index.html:10` loads its fonts from Google Fonts. | "Everything the page **needs** is committed **(only its fonts come from Google Fonts)**", or commit the fonts. |
| R8 | 39 | "The formal checks cover the properties as stated in … PROVED.md" | False | `PROVED.md` states some properties without their conditions. For `clear_surroundings_for_one_command` it says the command "is let through unchanged"; a monitor that is not switched on sends nothing (E14). `PROVED.md` itself says that the Lean is what holds. | "The formal checks cover the **Lean statements that PROVED.md summarizes; where the two differ, the Lean holds**." In `PROVED.md`, add to that row: "with the monitor switched on, a command of ordinary numbers that arrives with a clock reading, and usable scan data". |
| R9 | 7–8, 39 | "AI agents wrote the code … and proved all properties" | Not established | Line 39 says AI agents wrote "**most of** the code and proofs". Both cannot be right, and the repository does not settle which is. | Use one version in both places, for example: "**AI agents** wrote most of the code and proofs and suggested additional properties." |

## Smaller wording points

These claims follow on a fair reading, but the text can mislead.

| Where | Point | Suggested change |
| --- | --- | --- |
| README 6 | "we rewrote robot's decision-making code" is broader than two nodes, one of them partial | "we rewrote **the decision-making code of two ROS 2 nodes** in Lean" |
| README 150–151 | The image also holds upstream `twist_mux` and Nav2's lifecycle manager (`docker/Dockerfile`) | "ROS 2 Jazzy, the two nodes **and the packages they run with**" |
| Row 14 `running_program_follows_the_rule` | Does not say which settings the rule is applied to | Add "for those sources and locks, each priority cut to 0–255 and each time limit cut at 0", as `PROVED.md` does |
| Row 20 `slowdown_is_strong_enough_for_one_command` | It is about the decision *called for*. With the monitor off, nothing is sent | "the decision **called for** is a stop, or …" |
| Rows 16, 19 | "Unchanged" is not explained. Only the forward, sideways and turning speeds are kept; the node sends the other three as zero | Reuse the explanation in row 21 |
| Row 23 `unusable_scan_data_for_one_command` | Typo "its lengths differs" | "its length differs" |
| Row 28 `silent_unless_switched_on` | "sends nothing at all" is about speeds and status messages; the node also publishes zone outlines when it is switched on | "sends no speed and no status message unless …" |
| Row 33 `running_program_answers_as_described` | "The other specs speak of the description": rows 6 and 12 are stated on the running program | "**Most** other specs …" |

## Rows that follow

Rows 6 `refused_settings_mean_stop`, 7 `non_numeric_command_is_dropped`,
12 `emergency_lock_blocks_everything`, 14 `running_program_follows_the_rule`,
19 `never_speeds_up_for_one_event`, 20 `slowdown_is_strong_enough_for_one_command`,
23 `unusable_scan_data_for_one_command`, 25 `obstacle_inside_approach_zone_means_stop`,
26 `nonsense_estimate_means_stop`, 28 `silent_unless_switched_on`,
31 `no_clock_means_stop`, 33 `running_program_answers_as_described`.

README claims that held up: the description of what the mux decides on, the list of
what the monitor covers, that the upstream packages are not replaced, that
Mathlib is not needed to build the nodes, and that Lean checked the proofs.

## How to apply the changes

`specs.csv` and `SRC/LEAN/SPEC/Challenge/` are generated from the comments in
`SRC/LEAN/SPEC/SPECS_FOR_HUMANS/`. Edit the comments there, then run
`python3 scripts/specs_csv.py` and `python3 scripts/challenge.py`. No Lean
statement or proof has to change.

## What was checked, and what was not

| Check | Result |
| --- | --- |
| `lake build` in a clone of the working tree, reusing its build cache | passes |
| `check_axioms.py` on `specs.csv` | 20 of 20 use standard axioms only |
| `specs_csv.py --check`, `challenge.py --check` | pass: the CSV matches the Lean comments |
| `site/playground/tools/check_fresh.sh --lake` | exits with "STALE" because the hash of the Lean *sources* changed. The generated C, the glue and both artefacts match, so the browser runs the current code. Rebuilding would update the manifest. |
| Counterexamples E1 to E14 | evaluated with the project's Lean |

Not done: no ROS node, Docker image, browser page or installation step was run;
the registry was not queried; download and disk sizes were not measured. The
C++ was read, not tested.

An earlier audit of commit `e012872` (`reverse-lamport-ROSlean.md`) covered 50 rows. The
text and the list of rows have changed since, so its verdicts were not reused.

## Appendix: the counterexamples

Save as a file outside the repository and run it from `SRC/LEAN`, after `lake build`, with
`lake env lean FILE`. The comments give the results. An answer of `pass` for a zero
command means that the zero is sent.

```lean
import SPEC.ROSleanSpec

namespace AuditMux
open ROSlean.Mux ROSleanCore.Mux ROSleanCore.FFI

def s : Nat := 1000000000
/-- The rule's decision for a command that is the first event since start-up. -/
def first (cfg : Config) (t : Nat) : Bool := (step cfg (State.init cfg) (.input 0 t)).2
/-- The running program's decision on source `i`, after the set-up and one call. -/
def prog (setup : List SetupCall) (c : Call) (i : UInt32) : Bool :=
  muxForward (muxOnInput (c.exec (muxNew (builderAfter setup))) i 10)

-- E1: a lock with a 1 s limit that has never spoken, Unix clock; then the same lock without limit
#eval first ⟨[⟨10, 0⟩], [⟨200, s⟩]⟩ (1765000000 * s)          -- false
#eval first ⟨[⟨10, 0⟩], [⟨200, 0⟩]⟩ (1765000000 * s)          -- true
-- E2: a source (limit 0.5 s) that has never spoken, simulated clock at 0.3 s and at 0.6 s
#eval first ⟨[⟨10, 0⟩, ⟨100, s / 2⟩], []⟩ (3 * s / 10)        -- false
#eval first ⟨[⟨10, 0⟩, ⟨100, s / 2⟩], []⟩ (6 * s / 10)        -- true
-- E3: lock set to 300 says 'on'; source set to 255, then to 254
#eval prog [.addInput 255 0, .addLock 300 0] (.lock 0 true 5) 0  -- true
#eval prog [.addInput 254 0, .addLock 300 0] (.lock 0 true 5) 0  -- false
-- E4: sources set to 256 and 300, both fresh: the command of 256, then that of 300
#eval prog [.addInput 256 0, .addInput 300 0] (.input 1 9) 0     -- true
#eval prog [.addInput 256 0, .addInput 300 0] (.input 0 9) 1     -- false
end AuditMux

namespace AuditMonitor
open ROSleanCore.CollisionMonitor

def s : Nat := 1000000000
def move : Twist := ⟨F64.one, 0, 0, 0, 0, 0⟩
def zero : Twist := ⟨0, 0, 0, 0, 0, 0⟩
/-- Scanner disabled, stop-repeat time 1 s. -/
def cfg (zs : List Zone) : Config := ⟨zs, false, s, s⟩
def on : State := (run (cfg []) (State.init (cfg [])) [.configure, .activate]).1
def off : State := (run (cfg []) (State.init (cfg [])) [.configure]).1
def cmd (tenths : Nat) (v : Twist) : Event := .cmd (tenths * (s / 10)) v none [] []
def after (st : State) (e : Event) : State := (step (cfg []) st e).1
def answer (st : State) (e : Event) : Output := (step (cfg []) st e).2
def z1 : State := after on (cmd 100 zero)    -- zero at 10.0 s
def z2 : State := after z1 (cmd 105 zero)    -- zero again at 10.5 s

-- E5: movement at 10.5 s, inside the stop-repeat time
#eval answer z1 (cmd 105 move)                               -- pass: movement is sent
-- E6: zero at 11.6 s, without and with a clockless command just before it
#eval answer z2 (cmd 116 zero)                               -- held back
#eval answer (stepNoClock z2 zero).1 (cmd 116 zero)          -- sent
-- E7: held back at 12 s, then the clock moves back to 10.5 s
#eval answer z2 (cmd 120 zero)                               -- held back
#eval answer (after z2 (cmd 120 zero)) (cmd 105 zero)        -- sent
-- E8: no zones, scanner disabled, moving command: with and without a clock reading
#eval answer on (cmd 100 move)                               -- pass
#eval (stepNoClock on move).2                              -- stop for unusable scan data
-- E9: a clockless command after zeros have been held back
#eval (stepNoClock (after z2 (cmd 120 zero)) zero).2       -- the stop is sent
-- E10: a triggered stop zone, with and without a clock reading
#eval (step (cfg [⟨.fixed (.circle 100), .stop, 0, true⟩]) on (cmd 100 move)).2  -- stop, zone 0
#eval (stepNoClock on move).2                              -- stop for unusable scan data
-- E11: a 200 mm square, a point 2 mm outside it, and one 3 mm outside it
def sq : List Point := [⟨100, 100⟩, ⟨-100, 100⟩, ⟨-100, -100⟩, ⟨100, -100⟩]
#eval ((Shape.polygon sq).contains ⟨102, 0⟩, (Shape.polygon sq).contains ⟨103, 0⟩)  -- (true, false)
-- E12: the radius used for a configured 0.1 m, and a point at 101 mm
#eval ROSleanCore.CollisionMonitorFFI.radiusMm 0x3FB999999999999A                   -- some 102
#eval (Shape.circle 102).contains ⟨101, 0⟩                                          -- true
-- E13: a zone set to 5 points whose last shape message was unusable, no points at all
#eval ((⟨.topic, .stop, 5, true⟩ : Zone).withShape (some .unusableMark)).triggered []  -- true
-- E14: monitor not switched on, no zones, moving command
#eval answer off (cmd 100 move)                              -- silent
end AuditMonitor
```
