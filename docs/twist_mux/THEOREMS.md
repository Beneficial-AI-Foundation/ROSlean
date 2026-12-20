# Twist mux: the main theorems

This is the reference list of the theorems in the proof library for the
Lean-backed `twist_mux`, by their Lean names, with a link to each statement.
For a summary in plain English of what is proved about both nodes, read
[PROVED.md](../../PROVED.md) first.

All theorems are in `SRC/LEAN/PROOF/ROSlean/Mux/`, are checked by
`pixi run prove`, and use no `sorry` and no axioms beyond Lean's three
standard ones. The differences `D…` are those of
[differences.md](differences.md).

Links point to line numbers as of 2026-12-14; if a link lands a few lines off,
search the file for the theorem name.

## From the specs to these theorems

The specs in
[`SRC/LEAN/SPEC/MainSpecs`](../../SRC/LEAN/SPEC/MainSpecs)
restate these theorems under descriptive names, without their proofs. The five
specs of
[`TwistMux.lean`](../../SRC/LEAN/SPEC/MainSpecs/Correctness/TwistMux.lean),
which [PROVED.md](../../PROVED.md) walks through, and one of the other specs
(`settings_are_kept_as_given_within_limits`, in
[`SPEC/OtherSpecs`](../../SRC/LEAN/SPEC/OtherSpecs/Correctness/TwistMux.lean)) are these:

| Spec | Theorems below |
| --- | --- |
| `forwarding_rule` | `run_forward_iff_history` |
| `lock_blocks_weaker_sources` | `run_not_forward_of_lock_true`, `run_not_forward_of_silent_lock` |
| `emergency_lock_blocks_everything` | `not_forward_of_top_lock_on` |
| `stronger_fresh_source_wins` | `run_not_forward_of_higher_live`, `run_not_forward_of_earlier_equal_live` |
| `running_program_follows_the_rule` | `muxForward_after_setup` |
| `settings_are_kept_as_given_within_limits` | `configOf_nil`, `configOf_addInput`, `configOf_addLock` |

The [dependency graph](../../SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md) gives the
theorems behind every other spec; how the specs are laid out is in
[`SRC/LEAN/README.md`](../../SRC/LEAN/README.md).

## What the theorems are about

The model is in [`SRC/LEAN/CODE/ROSleanCore/Mux.lean`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean).
The definitions the theorems mention:

| Name | Meaning |
| --- | --- |
| [`Config`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L30) | The inputs and the locks, each with a priority and a timeout. |
| [`State`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L48) | Time of the last message on each input and lock, and each lock's last value. |
| [`Event`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L120) | A command arrived on input *i* at time *t*, or a value arrived on lock *j* at time *t*. |
| [`step`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L130) | Processes one event. Returns the new state and whether to forward the message. This is what the node calls. |
| [`run`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L145) | `step` over a list of events. |
| [`inputLive`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L91) | The input has no timeout, or its last message is at most its timeout old. |
| [`lockActive`](../../SRC/LEAN/CODE/ROSleanCore/Mux.lean#L80) | The lock's last value is `true`, or it has a timeout and its publisher has been silent for longer. |

"Forwarded" below means `step` returned `true` for a message on input *i* at
time *t*.

## The central theorem

**[`forward_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L122)** says exactly when a
message is forwarded. A message on input *i* at time *t* is forwarded if and
only if all three hold:

1. *i* is a configured input with priority above 0;
2. every active lock has priority at most *i*'s;
3. every other live input has lower priority than *i*, or the same priority
   and a later position in the input list.

In the running node the input list is in ASCII order of the input names
(exactly: the byte order of the parameter names `topics.<name>.…`, so `nav-2`
comes before `nav`): the C++ node makes the set-up calls in the order that
`list_parameters` returns, not in the order of the parameter file. That order
is not proved.

Locks and liveness are those of the state just before the message. Everything
in the next section follows from this one statement.

## The property table

One step, from an arbitrary state. Nothing is assumed about the clock.

| Property | Theorem | Statement |
| --- | --- | --- |
| Provenance | [`forward_configured`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L154) | Only a message on a configured input with positive priority is forwarded. The message body never enters Lean, so it cannot be changed there. |
| Priority | [`forward_priority`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L162) | If a message on *i* is forwarded, no live input has higher priority than *i*. |
| Tie-break | [`forward_first_of_equal`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L176) | Among live inputs of equal priority, only the first in list order is forwarded. In the node the list is in ASCII order of the input names. |
| Lock | [`forward_lock`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L190) | If a message on *i* is forwarded, no active lock has higher priority than *i*. |
| Dead lock publisher | [`lockActive_of_silent`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L208), [`not_forward_of_silent_lock`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L216) | A lock whose publisher is silent past its timeout is active, whatever its last value; inputs below it are not forwarded. |
| Liveness | [`forward_of_highest_live`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L230) | If *i* has positive priority, no active lock outranks it, and every other live input ranks below it, its message *is* forwarded. |
| Expiry | [`forward_of_others_expired`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L242) | An input that has timed out never suppresses another. |
| Timeout boundary | [`inputLive_iff_le`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L261) | An input with a timeout is live up to and including `stamp + timeout`, and not after. |
| E-stop | [`not_forward_of_top_lock`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L271) | If a lock with priority strictly above every input has last value `true`, nothing is forwarded. |
| Lock messages | [`step_lock_snd`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L88) | A lock message is never forwarded. |

The first six of these are the two directions of `forward_iff` read
separately: "forwarded only if" (safety) and "if …, then forwarded"
(liveness).

## Over sequences of events

The node runs for a long time, so the single-step statements are lifted to
whole runs in [`Trace.lean`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean).

| Theorem | Statement |
| --- | --- |
| [`run_forward_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L57) | **Trace invariant.** In any run from any state, the *n*-th event is forwarded iff it is an input message satisfying the three conditions of `forward_iff` in the state reached after the first *n* events. |
| [`run_forward_iff_history`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L207) | **Decision from history alone.** After any events since start-up, the decision is characterised without mentioning internal state: only the time of each input's and lock's last message and each lock's last value matter. |
| [`run_not_forward_of_lock_true`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L247) | If the last message on a lock above *i* said `true`, *i* is not forwarded, however long ago that was. |
| [`run_not_forward_of_silent_lock`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L235) | If a lock above *i* with a timeout last spoke (or never spoke) more than its timeout ago, *i* is not forwarded. |
| [`run_not_forward_of_higher_live`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L266) | If a higher-priority input spoke within its timeout, or never expires, *i* is not forwarded. |
| [`run_not_forward_of_earlier_equal_live`](../../SRC/LEAN/PROOF/ROSlean/Mux/Trace.lean#L285) | The same for an earlier input of equal priority. |

`run_forward_iff_history` is the one to read if you want a specification you
could hand to someone who has not seen the code.

## The code that actually runs

The node does not call `step` directly; it calls exported wrappers in
[`SRC/LEAN/CODE/ROSleanCore/FFI.lean`](../../SRC/LEAN/CODE/ROSleanCore/FFI.lean). These theorems,
in [`SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean), tie the wrappers to the
model.

| Theorem | Statement |
| --- | --- |
| [`muxForward_after`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L122) | **End to end.** Build a mux from the handles the node added, make any sequence of calls to the exported `muxOnInput` and `muxOnLock`, deliver a message: the decision the node reads is the model's decision for exactly those handles and the events those calls delivered. |
| [`muxForward_after_setup`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L213) | **End to end, from the raw settings.** After any set-up calls and any message calls, the decision the node reads is the model's decision for the configuration the set-up calls stand for (`configOf`: the sources and locks added, in order, priority cut to 0–255, time limit cut at 0). |
| [`configOf_nil`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L170), [`configOf_addInput`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L175), [`configOf_addLock`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L194) | About the configuration the program decides by, `configOf (sourcesOf s) (locksOf s)`: with no set-up call it has no source and no lock. Each call that adds a source (or a lock) appends exactly one and changes nothing else; its priority is the number handed over, with a negative one as 0 and one above 255 as 255; its time limit is the number of nanoseconds handed over, with a negative one as 0. |
| [`muxNew_builderAfter_cfg`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L153) | Stepping stone: the configuration stored in the mux is that same one. |
| [`not_forward_of_top_lock_on`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L329) | **Emergency lock, on the running program.** If the latest message of a lock said 'on' and every source was set up with a priority below the lock's and below 255, nothing is passed on. |
| [`ofRaw_inputs`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L33), [`builderAddInput_inputs`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L65), [`builderAddLock_locks`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L70) | Stepping stones: one call appends one handle and leaves the rest alone; building the configuration only caps priorities. |
| [`configOf_priority_le`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L222), [`ofRaw_priority_le`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L42) | Stepping stones: every priority in a built configuration is at most 255. |
| [`not_forward_of_priority_nonpos`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L231) | A source set up with a priority of zero or less is never passed on by the running program. |
| [`not_forward_of_stronger_unlimited`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L244) | A source set up with a time limit of zero or less never goes stale: it blocks, at any time, a source whose priority is lower and below 255. |
| [`forward_eq_of_unlimited_lock_off`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L267) | A lock set up with a time limit of zero or less, whose latest message did not say 'on', changes no decision: the set-up that gives it priority 0 decides the same. |
| [`forward_eq_without_locks_of_top_priority`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L291) | No lock blocks a source set up with a priority of 255 or more: the set-up with the same sources and no locks decides its commands the same way. |
| [`not_forward_of_earlier_top_unlimited`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L312) | A source is never passed on if a source set to 255 or more, with a time limit of zero or less, was added before it, however high its own priority was set. |
| [`handleOfRaw_priority_of_nonpos`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L52), [`handleOfRaw_timeout_of_nonpos`](../../SRC/LEAN/PROOF/ROSlean/Mux/FFI.lean#L56) | Stepping stones: a zero or negative priority becomes 0; a zero or negative timeout becomes 0. |

## Supporting results

Used by the proofs above; worth knowing if you extend the model.

| Theorem | Statement |
| --- | --- |
| [`select_eq_some_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Basic.lean#L214) | Characterises upstream's selection loop: input *i* is selected iff it is live, has positive priority, is not below the lock priority, and beats every other live input (with the tie-break). `forward_iff` is this plus the effect of recording the new message. |
| [`lockPriority_le_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Basic.lean#L118) | The lock priority is at most *p* iff every active lock has priority at most *p*. |
| [`lockActive_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L32), [`inputLive_iff`](../../SRC/LEAN/PROOF/ROSlean/Mux/Properties.lean#L42) | The two definitions written out as plain conditions on stamps and timeouts. |
| [`getD_setPad`](../../SRC/LEAN/PROOF/ROSlean/Mux/Basic.lean#L20) | State updates behave as writes to a total map, so no update is ever lost, even from a malformed state. |

## What is not proved

The list for both nodes is in
[PROVED.md, "What is not proved"](../../PROVED.md#what-is-not-proved): that
the model equals upstream `twist_mux`, anything about the C++ shim or about
concurrent callbacks, that time moves forward, and that the mux stops the
robot when all inputs go silent. Three details:

- The comparison with upstream is by test, and the tests exercise ordinary
  arbitration. Timeout arithmetic, clock reads, and clamping very large
  priorities can change decisions ([differences.md](differences.md), D2, D4, D6).
- When all inputs go silent the mux publishes nothing, as upstream.
- If the clock jumps back, expired inputs can become live again. A lock
  active only because of expiry can become inactive. A lock last set to true
  stays active.

Two consequences that are easy to miss: a lock blocks only *strictly* lower
priorities, and priorities are capped at 255, so an input at 255 can never be
blocked. `not_forward_of_top_lock` requires the lock to be strictly above
every input for that reason.
