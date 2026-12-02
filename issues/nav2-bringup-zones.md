# Nav2 bring-up with the Lean collision monitor: no zone set behaves like stock Nav2

Measurements and the decision they led to. Since 2026-12-02 the default of `roslean_nav2_bringup` is `zones:=approach`: Nav2's own parameter file, not edited, with its one `approach` zone. `zones:=stop_slowdown` and `zones:=slowdown` remain selectable. The sections down to "Done when" were written while the node had no `approach` and the default was stop + slowdown; they are kept as written. The measurement that decided the default and what is still open are at the end.

## The problem (as of 2026-11-25, before the node had `approach`)

Stock Nav2 configures its collision monitor with one zone of action `approach`: the command is scaled by the time to collision, so the robot slows smoothly near an obstacle and a command that turns away from it passes. The Lean node has `stop` and `slowdown` only (`site/gaps.html#approach`). `roslean_nav2_bringup` therefore replaces that zone, and has two parameter files to choose from:

| `zones:=` | Zones | Protection | Known cost |
| --- | --- | --- | --- |
| `stop_slowdown` (default) | a stop polygon with a slowdown polygon around it | the robot is stopped before the footprint | every command is zeroed while a point is in the stop zone, including the turn or retreat that would clear it and Nav2's recovery behaviours |
| `slowdown` | the slowdown polygon alone | commands are scaled by 0.4 near obstacles; nothing stops the robot | the monitor never prevents contact |

## Measured

Nav2 planning and driving a tour of the demo apartment for 300 simulated seconds per run (`nav2_observe.py tour`, Gazebo, TurtleBot3, macOS arm64, one Apple M5 Pro; TurtleBot3-sized zones of the demo, not the package's example zones for a 0.22 m robot).

| Zones, node | Run | Places reached | Distance | Monitor answered a non-zero command with zero or nothing | At the end | Closest |
| --- | --- | ---: | ---: | ---: | --- | --- |
| slowdown, Lean | 1 | 3 | 21.3 m | 0 s | standing; localisation 3.7 m off, planner found no path | lidar at its lower limit of 0.12 m; outline over map-occupied cells for 50 s |
| | 2 | 1 | 14.6 m | 0 s | 0.3 m from a goal, 0.50 m in the last 30 s; planner failed 88 times | outline 0.10 m from the nearest occupied cell |
| | 3 | 6 | 27.9 m | 0 s | driving | lidar at its lower limit; outline 0.01 m from the nearest occupied cell |
| stop + slowdown, Lean | 1–3 | 1, 1, 8 | 10.1, 10.8, 38.6 m | 51.5, 39.0, 0 s | stood for good in two | not recorded |
| stop + slowdown, upstream's node | 1–3 | 8, 2, 5 | 38.9, 13.5, 28.9 m | 0.5, 11.0, 0.5 s | stood for good in one | not recorded |
| `approach`, upstream's node (stock Nav2) | 1 | 11 | 47.4 m | 0.5 s | driving | not recorded |

The slowdown runs were made on 2026-11-25 through `roslean_nav2_bringup`'s `bringup_launch.py`; the other rows are the earlier runs of the collision monitor tutorial, section 7.5.

What the numbers say:

- With slowdown only the monitor never held the robot. Two of three runs still ended stuck, for Nav2's own reasons (lost localisation; no plan), with the robot close to obstacles.
- With the stop zone the robot ended standing for good in three runs of six, with either node.
- Neither comes near the one stock run.

## Not known

- **Contact.** The simulation has no contact sensor. "Outline over map-occupied cells" is computed from the true pose and a map with 5 cm cells; the lidar reports nothing below 0.12 m, where the body is 3 to 5 cm from the obstacle. No run had a second in which the monitor published at least 0.03 m/s and the robot did not move.
- **A baseline for closeness.** No stock or stop-zone run recorded these figures, so it is not known whether slowdown-only comes closer to obstacles than stock Nav2 does.
- **Spread.** Three runs per variant, one stock run, one machine, under varying load. Places reached range from 1 to 8 within one variant.
- **Other robots and zone sizes.** Everything used the TurtleBot3 and the demo's zones.

## What would settle the default

1. The same tour, on a machine that stays awake, at least five runs each of: stock `approach`, `stop_slowdown` and `slowdown` with the Lean node, all recording the closeness figures.
2. A contact sensor on the robot model, or ground-truth distance to obstacle geometry instead of the map.
3. The package's own example zones on a robot of that size.

## What would remove the problem

An `approach` action in the Lean node. It is the largest missing item: a simulation of the robot's motion with trigonometry inside the decision, and a computed scale factor instead of one of three cases (`site/gaps.html#approach`).

A smaller step that may help the stop zone: Nav2's recovery behaviours publish on the same velocity path and are zeroed too. Whether a narrower stop zone, or one that lets pure rotation pass, would free the robot without giving up the stop is untested, and the second would be a change of the node's rules, not of its parameters.

## Done when

- The table above has the runs of item 1 with closeness for every row, and the default is confirmed or changed on that basis; or
- the node has `approach` and the bring-up package uses Nav2's parameters unchanged.

The second item is met since 2026-12-02 (see "Decided on 2026-12-02" below).

## Note of 2026-12-01

The node has `approach` now (`docs/collision_monitor/SPEC_NAV2.md`, section 14): Nav2's `nav2_params.yaml` configures unedited, and three scenarios beside upstream's binary give the same answers from both nodes. The simulation of the robot's motion runs in the C++ shim and is trusted, not proved; Lean proves what the node does with its result.

The second item of "Done when" is therefore half met: the node has `approach`, and the bring-up package still uses the stop and slowdown zones. Nothing in the table above has been measured with `approach` in the Lean node, and the node has not been run with it in the simulator at all. What is left of this issue: the tour of "What would settle the default", item 1, with the Lean node and Nav2's own zone beside stock Nav2 and the two zone sets, and then the decision on the package's default.

## Measured on 2026-12-01: the tour with `approach` in the Lean node

The tour of "What would settle the default", item 1, in rounds of three runs one after the other (stock Nav2, the Lean node with Nav2's `approach` zone, the Lean node with stop + slowdown), 300 simulated seconds each, 16:24 to 20:50 on one Apple M5 Pro kept awake, with other work on the machine (load average 1.6 to 5.9 at the starts). Every run came up and ran its full time. The summaries of all 49 runs, the runner and the script that made this table are in `bench/results/cm_tour/`.

| Node, zones | Runs | Places reached: least, median, most | Distance: least, median, most | Longest hold of non-zero commands: median, most | Moved under 0.5 m in the last 30 s | Runs with the outline over map-occupied cells |
| --- | ---: | --- | --- | --- | ---: | ---: |
| upstream's node, `approach` (stock Nav2) | 17 | 2, 9, 11 | 14.3, 45.3, 48.0 m | 0.5, 0.5 s | 0 | 1 (41.5 s) |
| Lean node, `approach` | 16 | 5, 8.5, 11 | 33.6, 42.6, 47.4 m | 0.5, 0.5 s | 0 | 2 (83.1 s, 65.4 s) |
| Lean node, stop + slowdown | 16 | 1, 6, 11 | 9.4, 31.8, 46.8 m | 0.5, 61.5 s | 7 | 0 |

What the numbers say:

- With `approach` the Lean node never held the robot for longer than half a second and no run ended standing, as with stock Nav2. Places reached and distance driven are in the same range as stock Nav2's; the medians are slightly lower (8.5 against 9 places, 42.6 against 45.3 m), which 16 and 17 runs with this spread do not separate.
- With stop + slowdown 7 runs of 16 ended with the robot standing (under 0.5 m in the last 30 s), four of them held by the monitor for 28 s or longer. This repeats the earlier finding with more runs.
- Closeness: the smallest distance between the outline and an occupied map cell had a median of 0.244 m (stock), 0.172 m (Lean `approach`) and 0.229 m (Lean stop + slowdown). In three `approach` runs the outline, at the true pose, lay over map-occupied cells for 40 s or longer: one with upstream's node, two with the Lean node. No stop + slowdown run showed it. What a later look at the logs found is under "The three runs over occupied cells" below.

Not known after this: whether the Lean node comes closer to obstacles than upstream's under `approach` (the medians differ, the ranges overlap; see below); anything on another robot, other zones or another machine. The state topic recorded nothing in the `approach` runs with either node, so which zone was named is not in these summaries; the cause was not looked into.

### The three runs over occupied cells (from the logs, looked at afterwards)

This is inference from the logs. The true track of each run was not saved, only the summaries.

- The map-occupied cells in question are rectangles that `make_map.py` draws from the known layout for furniture of which the lidar sees only the legs: the sofa, the armchair, the bed, the dining table and its chairs. All three runs were at the rectangle of the dining table or of the sofa.
- In one of the three the smallest lidar reading of the whole run was 0.267 m. There was nothing for either monitor to react to.
- Nav2's planner logged "failed to plan from (x, y)" with its own position estimate inside one of those rectangles in 13 of the 49 runs: 5 of 17 stock, 4 of 16 Lean `approach`, 4 of 16 Lean stop + slowdown. Often the rectangle was the bed's, which the tour never goes near. In stock run 15 there were 123 such plans while the true robot stayed at least 0.17 m from every occupied cell.
- The likely cause is therefore that Nav2's localisation was off, with all three variants alike. It is not established.

### Closeness of the two nodes under `approach`

The medians differ: outline to the nearest occupied map cell 0.244 m (stock) against 0.172 m (Lean); smallest lidar reading of a run 0.360 m against 0.282 m. A permutation test on the medians gives 7% and 17%. The two measures were picked after the fact from several that were looked at. This is weak evidence, and whether the Lean node comes closer is not established.

A run in which both nodes get the same inputs inside the loop (a shadow run) would compare them directly. It has not been made.

`approach` scales the linear and the angular velocity by the same factor, so the monitor changes the speed along the path and not the path.

## Decided on 2026-12-02

The default of `roslean_nav2_bringup` was changed to `zones:=approach` on the basis of the table above: with `approach` no run of 16 ended standing and the longest hold was 0.5 s, as with stock Nav2 (17 runs), while with stop + slowdown 7 of 16 ended standing. The default parameter file is `nav2_bringup`'s installed `nav2_params.yaml`, not edited. `zones:=stop_slowdown` (`params/nav2_params_stop_slowdown.yaml`, renamed from `params/nav2_params.yaml`) and `zones:=slowdown` (`params/nav2_params_slowdown.yaml`) are still selectable, for those who want fixed zones whose decision is proved in full.

What `approach` rests on: the prediction of the time to a collision is C++ in the shim, trusted and tested beside upstream's binary, not proved. Lean proves what is done with it: zero when points are inside the footprint, no amplification, zero for an unusable prediction.

The 49 tours above went through the demo's launch file, not through the package. One tour through the package was made on 2026-12-02: Nav2 started by `roslean_nav2_bringup`'s `bringup_launch.py` with the Lean node and the approach zone (`nav2_observe.py tour --bringup roslean_nav2_bringup --zones approach`, 300 simulated seconds). The parameters were given as `params_file`: the demo's TurtleBot3 copy of Nav2's file with the approach zone. So the package's launch files and its parameter check ran, and its default file itself did not. Result: 7 places reached, 33.07 m, the monitor never answered a non-zero command with zero or nothing (0.0 s), smallest outline-to-map-cell distance 0.107 m, smallest lidar reading 0.308 m, 0.76 m moved in the last 30 s; Nav2 logged 5 failed goals and ran spin 10 times and backup 5 times. The state topic recorded nothing in this run either. One run, no statistic. Summary: `bench/results/cm_tour/package_bringup_approach_2026-12-02.txt`.

Still open:

- The package with its own default file (`nav2_bringup`'s `nav2_params.yaml`, for a 0.22 m robot) on a robot of that size: not run.

- A shadow run of the two nodes on the same inputs.
- Why the state topic recorded nothing in the `approach` tours, with either node.
- A footprint that could never be placed should demand zero: decided, not built (after the PR).
- The budget of 10% of the command period has not been measured on robot hardware.
- The cost of simulating in the Lean core (issue 20, `issues/approach-exact-cost.md`): not started.
- Items 2 and 3 of "What would settle the default": a contact sensor or ground-truth distance, and the package's example zones on a robot of that size.
