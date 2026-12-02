# Collision monitor: measure whether `approach` simulated in the Lean core (option A) is too slow

A proposal for a measurement. Nothing here is built, and the work is not to start until it is asked for.

## Why

Adding Nav2's `approach` action needs a decision on where the motion simulation runs (`docs/collision_monitor/SPEC_NAV2.md`, section 14.2):

- **Option A:** in the Lean core, in exact arithmetic, with `cos` and `sin` in rational enclosures. Everything about `approach` could then be proved, including that the robot is slowed in proportion to the time before a predicted collision.
- **Option C:** in the C++ shim in `double`, as upstream does it; the core checks the ratio it is handed, does the static test itself and decides. The lookahead is then trusted, not proved.

The plan chose C. One of its two reasons is cost, and that reason is an extrapolation, not a measurement of `approach`:

- The scan transform done in the core in exact arithmetic took about 20 times upstream's time per command, and was moved to C++ for that reason (`docs/PLAN.md`).
- The node already takes 6 to 9 times upstream's time per command, against a budget of 150 µs at 1080 readings (`roslean_cmd_cost`).
- `approach` tests every point against the footprint once per simulation step: 13 steps with Nav2's parameters (`time_before_collision: 1.2`, `simulation_time_step: 0.1`), 20 with the defaults.

If option A fits the budget, or comes close enough that the budget is worth revisiting, the argument for trusting the lookahead is much weaker.

## What to measure

A prototype of the simulation of N38 in the core, without proofs and without the node: enough to time, not to ship.

1. The per-command time of the simulation alone, at 360 and 1080 readings, for a 4-vertex and a 16-vertex footprint, at 13 and 20 steps (Nav2's parameters and upstream's defaults), with `min_points` 1 and 6. Worst case: no collision, so every step runs.
2. The same in C++ in `double` (option C), and upstream's `Polygon::getCollisionTime`, on the same machine, back to back.
3. For option A, at least two representations, since the result depends on them:
   - rationals throughout, with the pose accumulated exactly (denominators grow with every step);
   - fixed-point integers with outward rounding at each step, which keeps the numbers small and gives an enclosure instead of an exact value.
4. How `cos` and `sin` are obtained: an enclosure computed in the core (a truncated series with a proved remainder), against one supplied by the shim and checked in the core (for example `c² + s² ≤ 1` up to a stated error). Time each.
5. The same figures in the WebAssembly build of the playground.

## What counts as prohibitive

To be agreed before measuring. Proposed:

- Within the existing budget (150 µs per command at 1080 readings, whole command): option A is feasible on cost, and the choice between A and C is about the size of the proof alone.
- Up to 1 ms (5 % of a 20 ms command period, the node's own warning threshold): feasible with a raised budget; a decision for the maintainers.
- Above 1 ms: prohibitive for the default configuration.

## What it does not answer

- How large the proof for option A is. Section 12 of `SPEC_NAV2.md` estimates the whole of `approach` done that way at about half of the collision monitor work so far.
- Whether an enclosure can agree with upstream's `double`s closely enough for the comparison tests, or whether every scenario would become a numbered difference.
- Anything on Linux or x86-64 (see the issue on running the tests and benchmarks there).

## Done when

- The table of items 1 to 5 exists, with the machine, the build flags and the spread stated, and the prototype is kept in `review/` or `bench/` so that the figures can be repeated.
- Section 14.2 of `SPEC_NAV2.md` cites the measurement in place of the extrapolation, whatever it shows, and the choice between A and C is confirmed or reopened on that basis.

## Related

`docs/collision_monitor/SPEC_NAV2.md`, sections 12 and 14; `issues/performance.md` (the cost of a command today); `issues/nav2-bringup-zones.md` (why `approach` is wanted); `site/gaps.html#approach`.
