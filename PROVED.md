# What is proved

This is a guided tour of the specifications that are meant to be read by
people. There are 50 of them, in eleven files under
[`SRC/LEAN/SPEC/SPECS_FOR_HUMANS/`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/). Each is
a Lean statement with a description in plain English above it, and each has a
proof that Lean checks on every build.

If you read only two files, read
[`TwistMux.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean)
and
[`CollisionMonitorDecision.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean).
Each opens with one rule that says exactly what the node decides. The rest of
the specs are consequences of those rules, or say that the rules survive bad
input and the trip through the compiled program.

## How to read a spec

A spec looks like this (shortened, from `TwistMux.lean`):

```lean
/-- PRIMARY SPEC: If a lock whose priority is strictly above every source's is
'on', nothing at all is passed on to the motors. … -/
def emergency_lock_blocks_everything : Prop :=
  ∀ (cfg : Config) (st : State) (j : Nat) (hj : Handle)
      (hgj : cfg.locks[j]? = some hj)
      (hval : st.lockValue j = true)
      (htop : ∀ (k : Nat) (hk : Handle), cfg.inputs[k]? = some hk → hk.priority < hj.priority)
      (e : Event),
    (step cfg st e).2 = false
```

- The comment is the claim in English, written for someone who does not
  program. The `def … : Prop` under it is the same claim in Lean, and it is
  the Lean that is proved. If the two disagree, the Lean is what holds.
- The files are written to be read top to bottom. Each starts with what the
  node is for and the words it uses (source, lock, zone, fresh, triggered).
- [`specs.csv`](specs.csv) has all 50 descriptions as one table, without the
  Lean.
- A spec named `X.Spec.name` is proved by the theorem `X.Proved.name` in
  [`SRC/LEAN/PROOF/ROSlean/Verified/`](SRC/LEAN/PROOF/ROSlean/Verified/). You
  do not need to read a proof to trust it. That is Lean's job.

Sections called "One command at a time, in any situation" hold the simplest
form of a claim: what happens to a single message, whatever came before. Where
a spec about whole runs says the same, it is proved from them.

## Why these statements matter

A test shows what a node does on the inputs someone thought of. These
statements hold for **every** configuration, every sequence of messages and
every clock reading. Two examples of what that bought:

- The first attempt at "when a stop is needed, a stop command is sent" could
  not be proved, because it is false. After repeating zero for a while, the
  monitor goes quiet, as upstream's does. The spec that was proved,
  `zero_speed_is_repeated_for_the_stop_repeat_time`, says exactly when zero
  is sent and when it is held back
  ([the account](findings/stop_pub_timeout_theorem.md)).
- Reasoning about every input showed that a scan with broken range limits is
  read as "nothing in the way". `what_a_valid_reading_is` states the rule
  ([the account](https://beneficial-ai-foundation.github.io/ROSlean/lessons.html#scan-limits)).

Several specs are caveats, not reassurances. They are kept in the list on
purpose: `zone_without_shape_never_acts`,
`with_the_check_off_scan_data_never_causes_a_stop` and the "strictly above"
in `emergency_lock_blocks_everything` each describe a way to configure a
robot that does less than its owner may expect.

## The tour

The specs are sorted into four folders. Two are empty and say why.

### Twist mux

The mux is a switch between the motors and everything that wants to steer:
navigation, a joystick, an emergency stop.

| File | Specs | What it tells you |
| --- | ---: | --- |
| [`Correctness/TwistMux.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean) | 6 | **The rule**: a command is passed on exactly when its source is configured, no engaged lock outranks it, and no fresher source of higher priority exists (`forwarding_rule`). It is an "exactly when", so it also says the mux never blocks without cause. Then the consequences an integrator relies on: a lock blocks weaker sources, a lock whose sender has died blocks too, and a stronger fresh source wins. Last, `running_program_follows_the_rule`: the compiled function the node calls decides as the rule says. |
| [`Stability/TwistMuxSettings.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Stability/TwistMuxSettings.lean) | 1 | Priorities and time limits of zero or less are made harmless, and no priority in use is above 255. |

Worth knowing before you configure one: a lock blocks only sources of
*strictly* lower priority, and priorities are capped at 255. An emergency
stop lock must sit above every source, and a source at 255 can never be
blocked.

### Collision monitor

The monitor sits between the planner and the base. For each velocity command
it looks at the latest laser scan and lets the command through, slows it, or
answers with a stop.

| File | Specs | What it tells you |
| --- | ---: | --- |
| [`Correctness/CollisionMonitorDecision.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorDecision.lean) | 7 | **The rule** (`answer_rule`): exactly when a command is let through, slowed by which factor, or stopped. Then the properties that make it a safety function, each for one command in any situation: a triggered stop zone means stop, the monitor never speeds the robot up, a slowdown is strong enough for every zone that asks for one, and more obstacle points never relax the answer. |
| [`Correctness/CollisionMonitorScanData.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorScanData.lean) | 2 | No scan, an old scan, or no position for the scanner means stop. One caveat: with the time limit set to 0 this check is off. |
| [`Correctness/CollisionMonitorApproachZones.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorApproachZones.lean) | 5 | An approach zone slows the robot by a time-to-collision estimate that is computed in C++ and **not proved**. These specs bound the damage a wrong estimate can do: points inside the zone mean zero speed whatever the estimate says, a nonsense estimate means zero, and no estimate can raise the speed. |
| [`Correctness/CollisionMonitorSwitchingOnAndOff.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorSwitchingOnAndOff.lean) | 6 | The monitor sends nothing unless it is switched on (it is a lifecycle node). Zones whose shape arrives on a topic: an unusable shape for a stop zone means stop. One caveat: such a zone does nothing before its first shape arrives. |
| [`Correctness/CollisionMonitorRepeatedStops.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRepeatedStops.lean) | 5 | How long zero speed is repeated before the monitor goes quiet, and that movement is never held back. A command that arrives while the clock cannot be read is answered with a stop. |
| [`Correctness/CollisionMonitorGeometry.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorGeometry.lean) | 4 | The core works in whole millimetres. Rounding never loses an obstacle: a point inside a zone as configured, or on its edge, is counted as inside. |
| [`Correctness/CollisionMonitorNumberFormats.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorNumberFormats.lean) | 3 | Infinity, "not a number" and minus zero are read as the floating-point standard prescribes, and a stored factor "below 1" is a number from 0 up to 1. |
| [`Correctness/CollisionMonitorRunningProgram.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorRunningProgram.lean) | 4 | The compiled program, fed raw bytes through its C interface, answers as the rule says, and settings arrive intact. This ties the other specs to the code that runs. |
| [`Stability/CollisionMonitorBadInput.lean`](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Stability/CollisionMonitorBadInput.lean) | 7 | Unusable settings are refused as a whole, and a monitor whose settings were refused only ever answers with a stop. Faulty laser readings, commands that are not numbers and far-away points never change a decision. |

### Security and Privacy

Both folders hold no specs, and a README that says so:
[Security](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Security/README.md),
[Privacy](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Privacy/README.md). The verified
code is a pure function that opens no connection and writes no file. All
communication is done by the C++ node and by ROS, which are outside the
proofs.

## What is not proved

The proofs are about the Lean core. A robot that does not collide needs much
more than that. The READMEs of the two folders with specs list the open
obligations in full
([Correctness](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Correctness/README.md),
[Stability](SRC/LEAN/SPEC/SPECS_FOR_HUMANS/Stability/README.md)). The main
ones:

- **That the nodes behave like upstream's.** The Lean models are readings of
  the C++ sources of `twist_mux` and `nav2_collision_monitor`. They are
  compared with the upstream binaries by running both on the same inputs
  ([mux](docs/BENCHMARK.md),
  [collision monitor](docs/collision_monitor/COMPARISON.md)). The known
  differences are numbered in [docs/SPEC.md](docs/SPEC.md) and
  [docs/collision_monitor/SPEC.md](docs/collision_monitor/SPEC.md).
- **The C++ shim.** Reading parameters, the clock and TF, computing the
  points of a scan, calling the core once per message in order, and
  publishing its answer are tested, not proved. The trusted parts of the
  collision monitor are numbered T1 to T11 in
  [docs/collision_monitor/SPEC.md](docs/collision_monitor/SPEC.md), "Where
  the velocity is computed".
- **The approach simulation** (T11). No theorem says that an approach zone
  slows the robot early enough.
- **The final multiplication.** The core returns a ratio below 1, which is
  proved. The shim multiplies the command by it in `double` (T1).
- **One event at a time.** The proofs take events in order. That no two
  callbacks are in the core at once is ensured by the node's executor or
  callback group.
- **The clock.** No spec assumes time runs forwards. If the clock jumps back,
  an expired source can become fresh again.
- **That an accepted configuration protects anything.** The monitor accepts
  no zones, a disabled source, or a circle of radius 0.
- The Lean compiler and runtime, ROS, tf2 and the middleware.

## Check it yourself

Only [elan](https://github.com/leanprover/elan) is needed.

```sh
cd SRC/LEAN
lake exe cache get      # Mathlib's build cache, first time only
lake build              # checks every proof
python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean
```

The last command confirms that the proofs of all the specs in `specs.csv`
use only Lean's three standard axioms (`propext`, `Classical.choice`,
`Quot.sound`). There is no `sorry`, no `native_decide`, and no `@[extern]`,
`@[implemented_by]`, `unsafe` or `opaque` code in the core. CI runs these
checks on every push.

## Going deeper

- The technical theorem lists, with theorem names and what each assumes:
  [mux](docs/THEOREMS.md),
  [collision monitor](docs/collision_monitor/THEOREMS.md).
- The stepping stones behind the primary specs:
  [`SECONDARY_SPECS/`](SRC/LEAN/SPEC/SECONDARY_SPECS/) and the
  [dependency graph](SRC/LEAN/SPEC/DEPENDENCY_GRAPH.md). The 50 primary specs
  cover 135 theorems.
- How the Lean sources are laid out, and how to add a spec:
  [SRC/LEAN/README.md](SRC/LEAN/README.md).
