# From the main theorems to the running code

Each node has one main theorem: `forwarding_rule` for the twist mux and
`answer_rule` for the collision monitor. Both are stated on a Lean function
called `step`. This document shows, link by link, how a statement about `step`
becomes a statement about the bytes the C++ node reads back from the compiled
library, and where proof ends and trust begins.

[PROVED.md](../PROVED.md) says what the theorems claim. This document says
only how they make contact with the program.

## The problem in one paragraph

The main theorems speak of `step` (what the node does with one message) and
`run` (`step` applied to a list of messages). Theses are Lean functions and that cannot be directly called from C++ nodes.
The C++ holds one opaque object and calls exported C functions such as
`roslean_mux_on_input` and `roslean_cm_on_cmd`. A theorem about `step` says
something about the robot only if a second theorem says that what those
exported functions return is what `step` returns. Those second theorems exist.
They are primary specs themselves, and they are the subject of this document.

## The chain

The same five links hold for both nodes.

| # | Link | How it is established |
| --- | --- | --- |
| 1 | The main theorem holds of `step` and `run` | Proved in Lean |
| 2 | The exported functions return what `step` returns on the state `run` reaches | Proved in Lean (the "running program" specs) |
| 3 | The settings the exported functions were given are the configuration the main theorem speaks of | Proved in Lean (the "settings" specs) |
| 4 | The compiled library computes what the Lean definitions say | Trusted: Lean's compiler and runtime, and the C compiler |
| 5 | The C++ node calls the library once per message, in order, with the message's data, and carries out the answer | Partly checked at build time, partly tested and reviewed. |


## Twist mux

### The pieces

| Piece | Where | Role |
| --- | --- | --- |
| `step`, `run` | [`CODE/ROSleanCore/Mux.lean`](../SRC/LEAN/CODE/ROSleanCore/Mux.lean) | The decision for one message (`step`), and for a list of messages (`run`) |
| `muxNew`, `muxOnInput`, `muxOnLock`, `muxForward`, `Mux.apply` | [`CODE/ROSleanCore/FFI.lean`](../SRC/LEAN/CODE/ROSleanCore/FFI.lean) | The exported functions. The object they pass around holds a configuration, a state and the last decision |
| `Call`, `Call.exec`, `Call.event` | [`SPEC/DEFS/Mux/FFI.lean`](../SRC/LEAN/SPEC/DEFS/Mux/FFI.lean) | A call to `muxOnInput` or `muxOnLock` with its arguments, and the event of the model it delivers |
| `forwarding_rule` | [`SPEC/…/Correctness/TwistMux.lean`](../SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean) | The main theorem |
| `running_program_follows_the_rule`, `settings_keep_their_order` | [`SPEC/…/Correctness/TwistMux.lean`](../SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean) | Links 2 and 3, linking the exported function to `step` and `run`  |
| `mux.hpp`, `twist_mux_node.cpp` | [`ros/roslean_core/include/roslean_core/`](../ros/roslean_core/include/roslean_core/), [`ros/roslean_twist_mux/src/`](../ros/roslean_twist_mux/src/) | The C++ that calls the exported functions |

### Link 1: the main theorem

`forwarding_rule` has this shape:

```lean
(step cfg (run cfg (State.init cfg) es).1 (.input i t)).2 = true ↔ …
```

In words: start from the initial state, process any list of events `es`, then
deliver a message on input `i` at time `t`. The decision is "forward" exactly
when the conditions on the right hold. Nothing here mentions the C interface.

### Link 2: the running program

`running_program_follows_the_rule` has the same right-hand side as the left
of link 1:

```lean
muxForward (muxOnInput (cs.foldl Call.exec (muxNew b)) i t) =
  (step (Config.ofRaw b.inputs b.locks)
    (run (Config.ofRaw b.inputs b.locks) (State.init (Config.ofRaw b.inputs b.locks))
      (cs.map Call.event)).1
    (.input i.toNat t.toNat)).2
```

The left side is the program as C drives it: create the object with
`roslean_mux_new`, make the earlier calls, call `roslean_mux_on_input`,
read `roslean_mux_forward`. The right side is the expression `forwarding_rule`
characterises. Substituting one into the other gives: the boolean the node
reads is `true` exactly when the rule's conditions hold.

The earlier calls are a list `cs` of calls to the two exported functions the
node uses once the mux is built. `Call.exec` performs one of them
(`muxOnInput` or `muxOnLock`) on the object the previous call returned, and
`Call.event` is the event of the model that the call delivers. Both are
defined in
[`SPEC/DEFS/Mux/FFI.lean`](../SRC/LEAN/SPEC/DEFS/Mux/FFI.lean). So the
statement covers the lock handler and the state every call hands to the
next, not only the last command.

### Link 3: the settings

The configuration in link 2 is `Config.ofRaw b.inputs b.locks`: whatever the
builder holds. `settings_keep_their_order` says what that is for the node's
set-up calls (`roslean_mux_builder_new`, then `roslean_mux_builder_add_input`
per source and `…_add_lock` per lock): exactly the given sources and locks, in
the order given, each with its time limit cut at 0 and its priority cut to
0–255. The statement names no helper of the code, so a conversion that
changed a priority or dropped a time limit would make it false.
`unreasonable_settings_made_harmless` says what the running program does with
values of zero or less. So the `cfg` of the main theorem is the list of
sources and locks the node was launched with. The order in which the node
hands them over (that of `list_parameters`) is fixed in C++ and is not proved.

## Collision monitor

### The pieces

| Piece | Where | Role |
| --- | --- | --- |
| `step`, `run`, `stepNoClock` | [`CODE/ROSleanCore/CollisionMonitor.lean`](../SRC/LEAN/CODE/ROSleanCore/CollisionMonitor.lean) | The answer to one event; to a list of events; to a command that arrives without a valid clock |
| `stepCmdFast` | [`CODE/ROSleanCore/CollisionMonitorFast.lean`](../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFast.lean) | A faster way to compute `step` on a command, proved equal to it (`stepCmdFast_eq`). This is what runs |
| `cmNew`, `cmOnLifecycle`, `cmOnScan`, `cmOnShape`, `cmOnCmdFast`, `cmOut…` | [`CODE/ROSleanCore/CollisionMonitorFFI.lean`](../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean) | The exported functions |
| `cmOnCmd` | [`CODE/ROSleanCore/CollisionMonitorFFI.lean`](../SRC/LEAN/CODE/ROSleanCore/CollisionMonitorFFI.lean) | The command call written directly with `step`. Exported for tests only; the node does not call it |
| `answer_rule` | [`SPEC/…/Correctness/CollisionMonitorDecision.lean`](../SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean) | The main theorem, proved over `step` |
| `running_program_answers_as_described`, `settings_are_recorded_as_given` | [`SPEC/…/Correctness/CollisionMonitorRunningProgram.lean`](../SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRunningProgram.lean) | Links 2 and 3 |
| `Call`, `events`, `outputOfCodes` | [`SPEC/DEFS/CollisionMonitor/FFI.lean`](../SRC/LEAN/SPEC/DEFS/CollisionMonitor/FFI.lean), [`Fast.lean`](../SRC/LEAN/SPEC/DEFS/CollisionMonitor/Fast.lean) | Vocabulary for link 2: a call the node makes, the event it delivers, and how five numbers decode to an answer |
| `collision_monitor.hpp`, `collision_monitor_node.cpp` | [`ros/roslean_core/include/roslean_core/`](../ros/roslean_core/include/roslean_core/), [`ros/roslean_collision_monitor/src/`](../ros/roslean_collision_monitor/src/) | The C++ that calls the exported functions |

### Link 1: the main theorem

`answer_rule` is a list of "exactly when" statements, one per kind of answer.
Each has this shape:

```lean
(step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass ↔ …
```

It holds for **every** state `st`, not only for states reached from the
start. That makes the next link easy to apply: whatever state the node is in,
the rule covers it.

### Link 2: the running program

The first part of `running_program_answers_as_described` reads:

```lean
let m := cmOnCmdFast (cs.foldl Call.execFast (cmNew b)) now lx ly lz ax ay az hasPoints points
  zoneVerts claims
outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
    (cmOutReportZone m).toNat =
  (step b.cfg (run b.cfg (State.init b.cfg) (events cs)).1
    (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2
```

under two assumptions: the configuration was accepted (`cmOk (cmNew b)`), and
there are at most 2³² zones.

Read it from the outside in.

- `cs` is any sequence of the four calls the node makes: lifecycle, scan,
  shape, command. `Call.execFast` performs each with the function that is
  actually exported.
- `cmOnCmdFast` is `roslean_cm_on_cmd`, the command call.
- `cmOutKind`, `cmOutReport`, `cmOutZone`, `cmOutRatio`, `cmOutReportZone`
  are the five queries the C++ makes afterwards. `outputOfCodes` decodes the
  five numbers.
- The right side is `step` on a `.cmd` event, in the state `run` reaches on
  the events those calls delivered.

So: the five numbers the node reads decode to the output of `step`, and
`answer_rule` says exactly what that output is.

Five smaller theorems sit under this one, all in
[`PROOF/ROSlean/CollisionMonitor/`](../SRC/LEAN/PROOF/ROSlean/CollisionMonitor/):

| Theorem | What it closes |
| --- | --- |
| `stepCmdFast_eq` (`Fast.lean`) | `stepCmdFast` returns the state and the output that `step` returns on the command event, for every configuration, state, time and velocity. Its one assumption is that the function handing over the scan points agrees with the model's conversion to millimetres |
| `pointAt_eq` (`Fast.lean`) | That assumption holds for the real caller: the point decoded straight from the bytes is the model's point for that coordinate pair |
| `cmOnCmdFast_eq` (`Fast.lean`) | The exported command call returns the same object as `cmOnCmd`, for every input. It follows from the two rows above. The fast path is therefore not a second implementation to trust |
| `foldl_exec_run` (`FFI.lean`) | After any sequence of calls on an accepted monitor, the stored state is the one `run` reaches on the delivered events |
| `readBack_eq` (`FFI.lean`) | Decoding the five query results gives back the stored output |

### Link 3: the settings

`settings_are_recorded_as_given` says each builder call
(`roslean_cm_builder_set_source`, `…_add_circle`, `…_add_polygon`,
`…_add_vertex`, …) changes only what it names, that zones keep their order,
and that an accepted monitor's configuration passes `Config.ok`. That last
part matters because several theorems assume `Config.ok`, and the running
code never evaluates it directly.

`bad_settings_are_never_accepted` and `refused_settings_mean_stop` cover the
other branch: a refused configuration gives a monitor that answers every
command with a stop. Link 2 does not apply to it, and does not need to.

### What the command's data stands for

`answer_rule` speaks of `scanPts`, `zoneVerts` and `claims`. In link 2 these
are decoded from the three byte arrays the C++ passes in. The theorems hold
for whatever bytes arrive. That the bytes are the scan's points in the
robot's frame, and the true time to collision, is the C++'s work and is not
proved
([differences.md](collision_monitor/differences.md#what-is-trusted)).



## Limits of the connection

These are the places where the chain is thinner than the strictest possible version.

- **The reader composes links 1 and 2.** No single theorem says "the value
  the node reads is `true` exactly when the rule's conditions hold". Take the
  mux. The project proves two statements:

  ```lean
  -- link 1, forwarding_rule: about the model
  step ... = true ↔ <conditions>

  -- link 2, running_program_follows_the_rule: the program equals the model
  muxForward ... = step ...      
  ```

  The statement a reader actually wants joins them, and is **not** in the
  project:

  ```lean
  -- not proved as a theorem of its own
  muxForward ... = true ↔ <conditions>
  ```

  It follows at once: rewrite its left side with link 2, and what remains is
  link 1  (This is obvious, but Lean does not check it. I believe this is a good choice for readability of the main theorem.)
  The same holds for `answer_rule` and
  `running_program_answers_as_described` in the collision monitor.
- **Commands without a clock are outside the history.** `roslean_cm_on_cmd_no_clock`
  is not one of the four calls in `Call`. A call history that contains one is
  not covered by `foldl_exec_run`. What is proved instead: each such call
  answers with a stop (`no_clock_means_stop`), and at the level of the model,
  mixing such commands into a history leaves the other guarantees standing
  (`clockless_commands_do_not_escape_the_other_guarantees`). The second is
  stated on `step` and `stepNoClock`, not on the exported functions.
- **Timeout arithmetic is tested, not proved.** The theorems say which
  timeout values are refused. That an accepted value becomes the same number
  of nanoseconds as upstream computes (`nearest`, `mulE9Trunc`,
  `nsViaSeconds`) has no theorem.
- **Link 4 is trusted.** Lean's compiler turns the definitions into C, and a
  C compiler turns that into machine code. Neither is verified.
- **Link 5 is mostly trusted.** What is checked:
  - [`check_signatures.c`](../ros/roslean_core/test/check_signatures.c)
    fails the build if a prototype in `ffi.h` disagrees with what Lean
    exports. It cannot tell `Int64` from `uint64_t`.
  - [`test_mux_ffi.cpp`](../ros/roslean_core/test/test_mux_ffi.cpp) and
    [`test_cm_ffi.cpp`](../ros/roslean_core/test/test_cm_ffi.cpp) exercise
    the wrappers, and the second runs the fast and the reference command
    call side by side.
  - The comparisons with upstream run the whole node.

  What is assumed: one call per message, in arrival order, with one clock
  reading, from a thread the Lean runtime knows; and that the node publishes
  what the answer says. What is trusted in the collision monitor is listed
  in [differences.md](collision_monitor/differences.md#what-is-trusted).

## Checking this yourself

- Every spec named here is a `def … : Prop` under
  [`SRC/LEAN/SPEC/`](../SRC/LEAN/SPEC/). Its proof is the theorem of the same
  name in a `Proved` namespace under
  [`SRC/LEAN/PROOF/ROSlean/Verified/`](../SRC/LEAN/PROOF/ROSlean/Verified/).
  `pixi run prove` checks them all.
- The exported functions are the definitions marked `@[export roslean_…]` in
  `FFI.lean` and `CollisionMonitorFFI.lean`. The functions the node calls are
  the ones named in `mux.hpp` and `collision_monitor.hpp`.
