# Using the Lean-backed node in place of `nav2_collision_monitor`

> **Changed on 2026-12-01: the node has `approach`.** This guide was written
> when the node refused Nav2's default zone, and most of it still describes
> how to replace that zone by a `stop` zone. What is true now:
>
> - The node accepts `action_type: approach` with `time_before_collision`,
>   `simulation_time_step` and `footprint_topic`. Nav2's own
>   `nav2_params.yaml` configures as it is (tested: scenario
>   `footprint-approach-unchanged`). The edit of the zones described below
>   is no longer needed to make the node configure; how the node is started
>   in the place of upstream's is unchanged.
> - **What `approach` is here.** The prediction of a collision is a
>   simulation that runs in C++ (`approach.hpp`, upstream's code of Nav2
>   1.3.12 statement for statement) and is trusted, not proved. Lean proves
>   what the node does with the result: zero if points are inside the
>   footprint, a ratio below 1, zero for a result that is not a number in
>   [0, 1] ([collision_monitor/SPEC_NAV2.md](collision_monitor/SPEC_NAV2.md),
>   section 14; [site/gaps.html](../site/gaps.html#approach)).
> - **What was done.** Twelve scenarios beside upstream's binary (48 checks
>   there, 45 on this node; run of 2026-12-02 for the approach family: five
>   answers differ, each by a numbered decision, ND15 or ND16) and, on
>   2026-12-01, 40 random cases with 2,096 commands on which a model of
>   upstream, upstream's binary and this node agree. Since 2026-12-02 the
>   footprint is placed as upstream places it, by the position and the yaw
>   of the base (ND17, closed); after that change the full scenario suite
>   of the Nav2 extension (336 checks in 57 runs on this node, 0 failures)
>   and the random comparison (0 of 40 cases disagree, 2,096 commands) were
>   run again on 2026-12-02. In a simulator: 16
>   tours of 300 simulated seconds with Nav2 driving and this node with
>   Nav2's `approach` zone, beside 17 with stock Nav2 (2026-12-01; the
>   table is under
>   [Which zones, and what was measured](#which-zones-and-what-was-measured)).
> - **What has not been done.** A run in which both nodes get the same
>   inputs inside the loop; any run on a physical robot; the measurement of
>   the node's cost on robot hardware.
> - **Changed on 2026-12-02: the bring-up package starts Nav2
>   with Nav2's own parameters**, that is with the `approach` zone. The stop
>   and slowdown zones it started before are still selectable
>   (`zones:=stop_slowdown`, `zones:=slowdown`). Sections that describe a
>   refusal of `approach` carry a note.

## Read this first: what it does and does not replace

The node of this repository provides the `stop`, `slowdown` and `approach`
actions on
**one laser scan**, with zones that are circles, polygons, or polygons whose
shape arrives on a topic. It is a replacement for `nav2_collision_monitor`
only for configurations that use nothing else.

- **Nav2's own parameter file is accepted** since 2026-12-01 (see the note
  above). Before that it was refused, because its one zone,
  `FootprintApproach`, has `action_type: approach`.
- **Refused:** `action_type: limit` and `none`; zones of type
  `velocity_polygon`; a circle whose radius arrives on a topic; sources of
  type `pointcloud`, `range` or `polygon`; more than one source; `max_points`;
  `use_realtime_priority: true`. The whole list is the table "Excluded
  features" in [collision_monitor/SPEC.md](collision_monitor/SPEC.md#excluded-features).
- **If you put a `stop` zone in the place of `approach`, that changes what the robot does.**
  `approach` slows the robot in proportion to the time before a predicted
  collision and lets a command that leads away from the obstacle pass. A
  stop zone turns every command into zero while it is triggered, including
  the turn or the retreat that would clear it, and including Nav2's recovery
  behaviours. With Nav2 driving a simulated robot through such zones, the
  robot ended standing for good in three runs of six, with this node and
  with upstream's node on the same zones
  ([TUTORIAL_COLLISION_MONITOR.md](TUTORIAL_COLLISION_MONITOR.md), section
  7.6; [site/gaps.html](../site/gaps.html)), and on 2026-12-01 in 7 runs of
  16 with this node, against none of 16 with this node and `approach`
  ([the table](#which-zones-and-what-was-measured)).

So the first step is to look at your parameters
([Check your parameters first](#check-your-parameters-first)). If they use
only what the node provides, the rest of this page says what to change to
run it instead of upstream's node, how to check that it is the one running,
how to go back, and what is different. The same procedure as checkable steps
for a coding agent is in
[DROP_IN_COLLISION_MONITOR_AGENTS.md](DROP_IN_COLLISION_MONITOR_AGENTS.md).

If you have no bring-up of your own yet and want Nav2 started with this node
by one command, that is
[the bring-up package](#the-bring-up-package). Since
2026-12-02 it uses Nav2's own parameter file, with the `approach` zone.

The repository is in an exploratory phase. What was actually run is listed
under [What was tested](#what-was-tested); nothing here has been run on a
physical robot.

## What you get

One package, `roslean_collision_monitor` (`ros/roslean_collision_monitor`),
provides the node. To use it you change the package name where the monitor
is started (and, for a composed bring-up, the plugin name); your launch
files then say which node runs.

A second package, `roslean_nav2_bringup` (`ros/roslean_nav2_bringup`), has
no node. It has the launch files that start Nav2 with the node of
`roslean_collision_monitor`, by default on Nav2's own parameter file, and
two parameter files with fixed zones:
[the bring-up package](#the-bring-up-package).

Until 2026-12-08 the repository also shipped this node as a package named
`nav2_collision_monitor`, which took the place of Nav2's package when it
was built in a workspace. It was removed so that which node runs is always
visible in the launch file. It is in the git history, last present at
commit `d190f19`.

What is the same as upstream 1.3.12:

- the executable name, `collision_monitor`, and the node name,
  `collision_monitor`;
- it is a lifecycle node built on `nav2_util::LifecycleNode`, with the same
  transitions and the same bond: Nav2's lifecycle manager configures it,
  activates it and watches it, and `collision_monitor` stays in the
  manager's `node_names` as it is;
- the parameters of the supported subset, under upstream's names and with
  upstream's meaning; your yaml file is used as it is;
- the topics: the command in on `cmd_vel_in_topic` and out on
  `cmd_vel_out_topic` (`Twist`, or `TwistStamped` with
  `enable_stamped_cmd_vel: true`), the scan, `state_topic`
  (`nav2_msgs/CollisionMonitorState`), one `PolygonStamped` per zone with
  `visualize: true`, a subscription per zone with `polygon_sub_topic`, and
  TF;
- the launch file `collision_monitor_node.launch.py` with the arguments
  `namespace`, `use_sim_time`, `params_file`, `use_composition` and
  `container_name` and the same defaults;
- the parameter file `params/collision_monitor_params.yaml`: upstream's
  example, with the same active zone (`PolygonStop`) and source, without the
  example zones and the example source that this node would refuse.

The component has its own name,
`roslean_collision_monitor::CollisionMonitorNode`, not upstream's
`nav2_collision_monitor::CollisionMonitor`, which is what Nav2's launch
files load with `use_composition:=True`.

What is not there: the `~/toggle` service, changing
parameters while the node runs, the `~/collision_points_marker` topic, and
everything listed at the top of this page. The collision detector
(`collision_detector`) is not reimplemented; see
[The collision detector](#the-collision-detector).

## Check your parameters first

Before anything is built:

```sh
python3 ros/roslean_collision_monitor/scripts/check_params.py my_nav2_params.yaml
```

(the script needs only PyYAML; run it from a checkout of this repository).
It reads every collision monitor section of the file and prints either
`nothing unsupported found` or the parameters the node would refuse, for
example for a file whose zone has `action_type: limit`:

```
my_nav2_params.yaml: /collision_monitor: NOT ACCEPTED by the Lean-backed node:
    PolygonLimit.action_type: limit (only stop, slowdown and approach)
```

(For Nav2's own file it prints `nothing unsupported found` since
2026-12-01.)

The script is a first look. It does not see values set from a launch file
or the command line, and it does not check numbers. The authority is the
node itself: after the build, start it on your file in a ROS domain that
nothing else uses, and configure it without activating it:

```sh
export ROS_DOMAIN_ID=99        # a domain your robot does not use
ros2 run roslean_collision_monitor collision_monitor --ros-args --params-file my_nav2_params.yaml &
ros2 lifecycle set /collision_monitor configure
```

`Transitioning successful` means the file is accepted. `Transitioning
failed` comes with one error line in the node's output that names every
refused parameter. Stop the node afterwards (`kill %1`). A node that is
configured and not activated publishes no velocity.

An `approach` zone is accepted since 2026-12-01. If you want a `stop` zone
in its place all the same (for instance because you do not want the
trusted simulation in the path), the edit this repository documents is to
put a fixed `stop` polygon (and, if you want, a `slowdown` polygon) there:
[collision_monitor/SPEC_NAV2.md](collision_monitor/SPEC_NAV2.md), section
8.6, and [TUTORIAL_COLLISION_MONITOR.md](TUTORIAL_COLLISION_MONITOR.md),
sections 7.1 and 7.2. Changing only the word `approach` to `stop` does not
configure, with upstream's node or with this one, because `footprint_topic`
is read for `approach` only. Whether a stop zone is acceptable for your
robot is your decision; read section 7.6 of the tutorial before you take it.
The same edited file works with upstream's node, so you can try the zones
with upstream first and change the node afterwards.

## Install

### From source, in your workspace

You need ROS 2 Jazzy with Nav2 (`nav2_util`, `nav2_msgs`, `nav2_common`,
`nav2_lifecycle_manager`; with `ros-jazzy-navigation2` you have them),
`colcon`, a C/C++ compiler, and [elan](https://github.com/leanprover/elan),
the Lean version manager. elan installs into `~/.elan` without root. The
first build downloads the Lean toolchain named in `SRC/LEAN/CODE/lean-toolchain`. Mathlib
is not needed.

```sh
curl -sSf https://elan.lean-lang.org/elan-init.sh | sh -s -- -y --default-toolchain none
export PATH="$HOME/.elan/bin:$PATH"

cd ~/ws/src
git clone https://github.com/Beneficial-AI-Foundation/ROSlean.git
cd ~/ws
source /opt/ros/jazzy/setup.bash
colcon build --packages-up-to roslean_collision_monitor   # roslean_core, roslean_collision_monitor
source install/setup.bash
```

For the bring-up package:

```sh
colcon build --packages-up-to roslean_nav2_bringup   # the two above and roslean_nav2_bringup
```

`roslean_collision_monitor` also holds the node's tests; its `package.xml`
names, as test dependencies, upstream's `nav2_collision_monitor` and
`nav2_bringup` (one test reads Nav2's parameter file). The demos, with the
simulator and the TurtleBot3 packages, are in a package of their own,
`roslean_demos`, which none of the commands above builds.

Lean is needed to build, not to run. The install tree contains the Lean
runtime it uses and can be copied to another machine of the same OS and
architecture with ROS 2 Jazzy and Nav2, provided it was built without
`--symlink-install`. On Linux this includes `libleanshared.so`, about
190 MB.

The build writes into the checkout (`SRC/LEAN/CODE/.lake`), so the source directory
must be writable.

No package of this repository has the name of a Nav2 package, so the
workspace may also contain the source of Nav2. That was not tried.

### Docker

`docker/Dockerfile` builds an image with `roslean_collision_monitor` and
Nav2's lifecycle manager; in it,
`ros2 launch roslean_collision_monitor collision_monitor_launch.py` starts
the node. The image does not have `nav2_common`, which
`collision_monitor_node.launch.py` imports (`ros-jazzy-nav2-common` would
add it), nor the rest of Nav2.

### Binary packages

There is none: no `.deb`, no conda package.

## The change to make

There are two ways:

- [change the package name](#change-the-package-name) where the monitor is
  started, on the command line or in your launch files;
- or, if you start Nav2 with `nav2_bringup`'s own launch files, launch
  [the bring-up package](#the-bring-up-package) in their place.

There is no way that leaves every launch file as it is: ROS 2 cannot make
one package name stand for another.

### Change the package name

| Where | Before | After |
| --- | --- | --- |
| Command line | `ros2 run nav2_collision_monitor collision_monitor --ros-args --params-file my_params.yaml` | `ros2 run roslean_collision_monitor collision_monitor --ros-args --params-file my_params.yaml` |
| Command line | `ros2 launch nav2_collision_monitor collision_monitor_node.launch.py ...` | `ros2 launch roslean_collision_monitor collision_monitor_node.launch.py ...` |
| Launch file | `Node(package='nav2_collision_monitor', executable='collision_monitor', ...)` | `Node(package='roslean_collision_monitor', executable='collision_monitor', ...)` |
| Launch file, composed | `ComposableNode(package='nav2_collision_monitor', plugin='nav2_collision_monitor::CollisionMonitor', ...)` | `ComposableNode(package='roslean_collision_monitor', plugin='roslean_collision_monitor::CollisionMonitorNode', ...)` |
| Launch file | `get_package_share_directory('nav2_collision_monitor')` (to include the launch file or to find the default yaml file) | `get_package_share_directory('roslean_collision_monitor')` |
| `package.xml` | `<exec_depend>nav2_collision_monitor</exec_depend>` | `<exec_depend>roslean_collision_monitor</exec_depend>` (keep `nav2_collision_monitor` as well if you use the collision detector) |

`executable`, `name`, `namespace`, `parameters`, `remappings` and the
lifecycle manager's `node_names` stay. The parameter files need no change
for the change of node: their top-level key is the node name, which is still
`collision_monitor`. Leave `package='nav2_collision_monitor'` on anything
that starts `collision_detector`.

The process that launches must have your workspace sourced. If it has not
(a systemd unit or a start-up script that sources only
`/opt/ros/jazzy/setup.bash`), the launch fails because the package
`roslean_collision_monitor` is not found; it does not start upstream's node
instead.

**A launch file you cannot edit.** A launch file installed under `/opt/ros`
(Nav2's, or a vendor's bring-up) cannot be changed in place. Copy it into a
package of your own in your workspace, change the places above in the copy,
and launch the copy. If another installed launch file includes the one you
copied, it still includes the installed one: copy that file too, or write a
launch file of your own that includes your copy.

For Nav2's own bring-up this means a copy of
`nav2_bringup/launch/navigation_launch.py` with the two places above
changed (the `Node` action for `use_composition:=False`, the
`ComposableNode`, package and plugin, for `True`), and, because
`bringup_launch.py` names the
installed `navigation_launch.py`, a copy of that file too or a launch file
of your own that includes the two. The diff of the one line is in
[TUTORIAL_COLLISION_MONITOR.md](TUTORIAL_COLLISION_MONITOR.md), section 7.1.
[The bring-up package](#the-bring-up-package) does this for you, without
copies.

**Composition.** With `use_composition:=True` (the default of Nav2's
`bringup_launch.py` and of `collision_monitor_node.launch.py`; the default
of `navigation_launch.py` is `False`) the node is loaded as a component
into `nav2_container`. That works, under the plugin name
`roslean_collision_monitor::CollisionMonitorNode`. The stand-alone
executable is the form that has every property claimed for the node: only
it survives a `/clock` message with a negative time
([SPEC.md](collision_monitor/SPEC.md#deliberate-differences-in-roslean),
D15 and ND10; upstream's node survives it in neither form). Prefer
`use_composition:=False`.

`ros2 launch roslean_collision_monitor collision_monitor_launch.py` is an
older, shorter launch file of this package (the node and a lifecycle
manager, no composition); it stays.

### The bring-up package

**What it starts by default (since 2026-12-02).** Nav2 with Nav2's own
parameter file, `nav2_bringup`'s installed `nav2_params.yaml`, not edited.
The collision monitor then has the one zone of stock Nav2,
`FootprintApproach`, with `action_type: approach`. The package was made
when this node did not have `approach` and until 2026-12-02 started Nav2
with a stop zone inside a slowdown zone instead; the default was changed
after the tours of 2026-12-01
([Which zones, and what was measured](#which-zones-and-what-was-measured)).

**What that rests on.** The prediction of the time to a collision is C++ in
the shim: trusted, and tested beside upstream's binary, not proved. Lean
proves what is done with it: zero when points are inside the footprint, no
amplification, zero for a prediction that is unusable. The two files with
fixed zones remain for those who want a decision that is proved in full
(`zones:=stop_slowdown`, `zones:=slowdown`); they protect the robot
differently from stock Nav2. The zone coordinates in those two files are an
example for the robot Nav2's default parameters assume (a circle of radius
0.22 m); they are not fitted to your robot. Nothing here was run on a
physical robot.

**What it is.** `ros/roslean_nav2_bringup`: two launch files and two
parameter files. No package is shadowed, no launch file of yours is edited,
and stock Nav2 stays installed beside it: `ros2 launch nav2_bringup …`
starts upstream's monitor as before, `ros2 launch roslean_nav2_bringup …`
starts the Lean-backed one.

```sh
ros2 launch roslean_nav2_bringup bringup_launch.py map:=my_map.yaml
ros2 launch roslean_nav2_bringup bringup_launch.py slam:=True
ros2 launch roslean_nav2_bringup navigation_launch.py
```

| File | What it is |
| --- | --- |
| `launch/navigation_launch.py` | `nav2_bringup`'s `navigation_launch.py` with the collision monitor taken from `roslean_collision_monitor`, as an executable and as a component |
| `launch/bringup_launch.py` | `nav2_bringup`'s `bringup_launch.py` (localisation or SLAM, and navigation) including the file above. Localisation and SLAM are Nav2's launch files, unchanged |
| (none: `nav2_bringup`'s installed `params/nav2_params.yaml`) | The default parameter file, `zones:=approach`. Not a file of this package and not edited |
| `params/nav2_params_stop_slowdown.yaml` | `nav2_bringup`'s `nav2_params.yaml` with another `collision_monitor` section: a stop zone inside a slowdown zone. `zones:=stop_slowdown`. (Until 2026-12-02 this file was `params/nav2_params.yaml` and the default) |
| `params/nav2_params_slowdown.yaml` | the same with the slowdown zone only. `zones:=slowdown` |

The launch files take the arguments of Nav2's files of the same name, with
the same meaning (`namespace`, `use_sim_time`, `autostart`, `params_file`,
`use_composition`, `use_respawn`, `log_level`, `container_name`, and for
`bringup_launch.py` `map`, `slam`, `use_namespace`, `use_localization`).
`ros2 launch roslean_nav2_bringup bringup_launch.py --show-args` lists them.
What differs from Nav2's:

| Argument | Here | Why |
| --- | --- | --- |
| `params_file` | default: the file chosen by `zones` | With the default of `zones` that is Nav2's own file, as in Nav2's launch files. Nav2's own file given as `params_file` is accepted |
| `zones` (new) | `approach` (default): `nav2_bringup`'s `nav2_params.yaml`, not edited. `stop_slowdown` or `slowdown`: one of this package's two files. Used when `params_file` is not given; without effect when it is | see [Which zones](#which-zones-and-what-was-measured) |
| `use_composition` | default `False`, also in `bringup_launch.py` (Nav2: `True` there) | the stand-alone executable is the form that has every property claimed for the node: only it survives a `/clock` message with a negative time ([SPEC.md](collision_monitor/SPEC.md#deliberate-differences-in-roslean), D15 and ND10). `use_composition:=True` works: the component `roslean_collision_monitor::CollisionMonitorNode` is loaded into `nav2_container` |
| `check_params` (new) | `true` (default): the parameter file is looked at before anything is started | see [Your own parameter file](#your-own-parameter-file) |

**How the launch files are made.** They are not copies of Nav2's. Each reads
the installed `nav2_bringup` file of the same name when it is launched,
changes the package (and, for the component, the plugin) of the collision
monitor in its text, or the path of the included `navigation_launch.py`, and
runs the result. A Nav2 update is therefore followed without a change here.
If a place that is edited is not found exactly once, or the edited text
still names `nav2_collision_monitor`, the launch stops with a message that
says so and starts nothing; it does not fall back to upstream's monitor. The
edits are in `roslean_nav2_bringup/derive.py`. They were written for
`nav2_bringup` 1.3.12.

**The two parameter files of the package** (fixed zones) are Nav2's
`nav2_params.yaml`, line for line, outside
the `collision_monitor` section; a comment at the top of that section says
what was changed. `ros2 run roslean_nav2_bringup sync_params.py` checks this
against the installed `nav2_bringup`, and the package's test
`params_follow_nav2` fails when the two differ anywhere else, which is how a
change of Nav2's defaults is noticed (`sync_params.py SOURCE_DIR --update`
takes it over and keeps the section).

#### Your own parameter file

With `params_file:=my_nav2_params.yaml` the launch file runs
`check_params.py` ([Check your parameters first](#check-your-parameters-first))
on the file before it starts anything. If the node would refuse the file,
the launch ends with exit code 1 and a message of this form, and no process
was started. The example is for a file whose zone has `action_type: limit`.
It is put together from the texts in `derive.py` and `check_params.py` as
they are since 2026-12-02 and was not copied from a run. (Before 2026-12-01
the same message was given for Nav2's own `nav2_params.yaml`; that file is
accepted now.)

```
[ERROR] [launch]: Caught exception in launch (see debug for traceback): roslean_nav2_bringup: the
  collision monitor of this bring-up (roslean_collision_monitor) would refuse the parameter file
  …/my_nav2_params.yaml:
    /collision_monitor: PolygonLimit.action_type: limit (only stop, slowdown and approach)
It provides the actions stop, slowdown and approach, zones of type polygon and circle, and one
  laser scan. Nothing was started. What to do: take the collision_monitor section of
  …/nav2_bringup/params/nav2_params.yaml into your file and fit the zones to your robot,
  or start stock Nav2 (ros2 launch nav2_bringup ...) to keep upstream's monitor. …
```

Otherwise one line
says which file is used and that nothing unsupported was found. The check
is the first look described above, not the node's own: what it does not see
(numbers, values set elsewhere) the node still refuses when it is
configured; Nav2's lifecycle manager then aborts the bring-up.
`check_params:=false` skips it.

To start from your own Nav2 file: if its `collision_monitor` section is
Nav2's, nothing needs to change. For fixed zones, replace the section by
the one of `params/nav2_params_stop_slowdown.yaml` or
`params/nav2_params_slowdown.yaml` and fit the zones.

#### Which zones, and what was measured

The choice between the three:

- **`zones:=approach`** (default since 2026-12-02). Nav2's own zone: the
  command is scaled by the time before a predicted collision of the
  footprint, linear and angular velocity by the same factor, so the monitor
  changes the speed along the path and not the path. The prediction is
  trusted C++, not proved (see above). In the tours of 2026-12-01 below, no
  run of 16 ended standing.
- **`zones:=stop_slowdown`** (the default until 2026-12-02). A stop zone, 0.20 m beyond the
  assumed footprint ahead and 0.05 m to the sides and behind, inside a
  slowdown zone, 0.60 m ahead and 0.10 m to the sides and behind. While six
  readings are in the slowdown zone every command is multiplied by 0.4;
  while six are in the stop zone every command becomes zero. That stops the
  robot before an obstacle, and it also answers with zero the turn or the
  retreat that would clear the zone, and Nav2's recovery behaviours. Under
  a planner the robot can end up standing for good: in the tours of
  [TUTORIAL_COLLISION_MONITOR.md](TUTORIAL_COLLISION_MONITOR.md), section
  7.5, it did in three runs of six (this node: 1, 1 and 8 places reached,
  standing at the end of two runs; upstream's node on the same zones: 8, 2
  and 5, standing in one; stock Nav2 with `approach`, one run: 11 places,
  never standing), and in the tours of 2026-12-01 below in 7 runs of 16.
- **`zones:=slowdown`**. The slowdown zone alone. The monitor never stops
  the robot. Keeping it off obstacles is left to Nav2's planner and
  controller (the costmaps). If they command a collision, the monitor lets
  it happen at 0.4 times the speed.

**What was measured on 2026-12-01: the three variants beside each other.**
The tour described below, 300 simulated seconds per run, in rounds of three
runs one after the other, on one Apple M5 Pro with other work on it. The
runs used the demo's launch file and the demo's parameters for the
TurtleBot3, not this package's launch files (one run through them was
made the next day; below). The summaries of all 49 runs
are in `bench/results/cm_tour/`; the full account, with what is not known,
is in [issues/nav2-bringup-zones.md](../issues/nav2-bringup-zones.md).

| Node, zones | Runs | Places reached: least, median, most | Longest hold of non-zero commands: most | Ended standing (under 0.5 m in the last 30 s) |
| --- | ---: | --- | ---: | ---: |
| upstream's node, `approach` (stock Nav2) | 17 | 2, 9, 11 | 0.5 s | 0 |
| this node, `approach` | 16 | 5, 8.5, 11 | 0.5 s | 0 |
| this node, stop + slowdown | 16 | 1, 6, 11 | 61.5 s | 7 |

The default was changed to `approach` on the basis of this table. What it
does not establish: whether this node comes closer to obstacles than
upstream's under `approach`. The medians differ (outline to the nearest
occupied map cell 0.244 m with stock Nav2, 0.172 m with this node; smallest
lidar reading 0.360 m and 0.282 m); a permutation test on the medians gives
7% and 17%, on measures picked after the fact from several, which is weak
evidence. A run in which both nodes get the same inputs inside the loop has
not been made. In three `approach` runs (one stock, two with this node) the
robot's outline lay over cells the map marks as occupied for 40 s or
longer; the logs point to Nav2's localisation being off, alike in all three
variants, and the issue has the details. The state topic recorded nothing
in the `approach` runs with either node; the cause was not looked into.

**One tour through this package (2026-12-02).** Nav2 started by this
package's `bringup_launch.py`, with this node and the `approach` zone
(`nav2_observe.py tour --bringup roslean_nav2_bringup --zones approach`,
300 simulated seconds). The parameters were given as `params_file`: the
demo's TurtleBot3 copy of Nav2's file with the `approach` zone. So the
package's launch files and its parameter check ran, and its default file
itself did not. Result: 7 places reached, 33.07 m driven; the monitor never
answered a non-zero command with zero or nothing (0.0 s); smallest distance
between the outline and an occupied map cell 0.107 m; smallest lidar
reading 0.308 m; 0.76 m moved in the last 30 s; Nav2 logged 5 failed goals
and ran spin 10 times and backup 5 times. One run is no statistic. The
summary is `bench/results/cm_tour/package_bringup_approach_2026-12-02.txt`.
Not run: the package with its own default file (`nav2_bringup`'s
`nav2_params.yaml`, for a robot of radius 0.22 m) on a robot of that size.

**What was measured with the slowdown zone alone (2026-11-25).** In the simulated
apartment of the tutorial, Nav2 drove a TurtleBot3 on the tour of five
places for 300 simulated seconds per run, started by this package's
`bringup_launch.py` (`pixi run nav2-bringup-tour --zones slowdown`, which is
`nav2_observe.py tour --bringup roslean_nav2_bringup --zones slowdown`). The
parameters were the demo's for that robot (radius 0.105 m, the slowdown
zone of the demo's `nav2_monitor.yaml`), not this package's example file.
Three runs, one after the other:

| Run | Places reached | Distance driven | Time the monitor answered non-zero commands with zero | At the end | Closest to obstacles |
| --- | --- | --- | --- | --- | --- |
| 1 | 3 | 21.3 m | 0 s | standing (0.03 m in the last 30 s) at (0.91, 1.84), at the edge of the dining table and its chairs; Nav2's localisation had the robot at (2.2, −1.7), 3.7 m from where it was, and the planner found no path | smallest lidar reading 0.120 m, the lidar's lower limit; for 50 s the robot's outline lay over cells the map marks as occupied |
| 2 | 1 | 14.6 m | 0 s | at (0.14, 2.69), 0.3 m from the second place, 0.50 m in the last 30 s: the planner failed 88 times to find a path to it | smallest lidar reading 0.154 m; outline 0.10 m from the nearest occupied cell |
| 3 | 6 | 27.9 m | 0 s | driving | smallest lidar reading 0.120 m; outline 0.01 m from the nearest occupied cell |

What the three runs show, and what they do not:

- The monitor never held the robot. Two runs of three still ended with the
  robot stuck, for Nav2's own reasons: lost localisation in the first, no
  path in the second.
- The robot came within centimetres of obstacles with nothing to stop it.
  In two runs something was at the lidar's lower limit of 0.12 m, where the
  body is 0.03 to 0.05 m from it, and in the first run the robot ended
  inside the area the map reserves for the table and chairs.
- Whether the robot touched anything is not known: the simulation has no
  contact sensor. In no run was it driven for a second without moving.
- There is no baseline. The last column is new; no run with `approach` or
  with the stop zone has it, so it is not known how close those let the
  robot come on this tour. The runs with the stop zone and with `approach`
  quoted above were made earlier, on another day.
- Three runs, one machine (macOS arm64, load average 2.5 to 6.5 while
  another session used it), the TurtleBot3's zones.

#### Check that it is this node

The launch prints
`[roslean_nav2_bringup] collision monitor: roslean_collision_monitor; parameters: …`,
and everything under [Check which node is running](#check-which-node-is-running)
applies: the node's line `Monitoring 'cmd_vel_smoothed' -> 'cmd_vel' …`, the
path of the executable
(`…/lib/roslean_collision_monitor/collision_monitor`), and composed the
container's `Load Library: …/libcollision_monitor_component.so` (`.dylib` on
macOS).

#### What the package depends on

`package.xml` names `nav2_bringup`, `roslean_collision_monitor` and what the
launch files import. `colcon build --packages-up-to roslean_nav2_bringup`
builds `roslean_core`, `roslean_collision_monitor` and this package; no
simulator is among the dependencies.

### Nav2's default parameters: the expected refusal

**Outdated since 2026-12-01.** The node now configures with Nav2's unedited
`nav2_params.yaml`, and the output below is no longer produced. The section
is kept as the record of what the node did before, and its heading is kept
because other documents link to it.

Nav2's unedited `nav2_params.yaml` gave this, and it was what should
happen:

```
[lifecycle_manager_navigation]: Configuring velocity_smoother
[lifecycle_manager_navigation]: Configuring collision_monitor
[collision_monitor]: 2 parameters refused: parameter 'FootprintApproach.action_type': only 'stop'
  and 'slowdown' are supported; got 'approach'. (To use Nav2's footprint zone, give it 'points', or
  'action_type: stop' together with 'polygon_sub_topic'; 'footprint_topic' is read for 'approach'
  only.); parameter 'FootprintApproach.polygon_sub_topic': is not initialized, and the zone has no
  'points': static points and sub topic both not defined. 'footprint_topic' is read for
  'action_type: approach' only, which this node does not provide; give the zone 'points'
  (recommended), or set 'polygon_sub_topic' to the topic the footprint is published on
[lifecycle_manager_navigation]: Failed to change state for node: collision_monitor
[lifecycle_manager_navigation]: Failed to bring up all requested nodes. Aborting bringup.
```

(`ros2 launch nav2_bringup navigation_launch.py` with no `params_file`,
through the package named `nav2_collision_monitor`, since removed; the
error is one line, wrapped here.) The node stays
unconfigured and its process stays up. The lifecycle manager gives up: the
six nodes before `collision_monitor` in its list have been configured and
none is activated, and the nodes after it (`bt_navigator`,
`waypoint_follower`, `docking_server`) are never configured. Upstream's node
accepts the same file. The way out is the edit of the parameters described under
[Check your parameters first](#check-your-parameters-first), or going back
to upstream's node.

### The collision detector

`nav2_collision_monitor` also contains a second node, the collision
detector (`collision_detector`, component
`nav2_collision_monitor::CollisionDetector`, launch file
`collision_detector_node.launch.py`). This repository has no such node.

Nothing changes for it: it is upstream's, started from the package
`nav2_collision_monitor` as before, which this repository does not hide.
Leave its package name as it is.

## Check which node is running

```sh
ros2 node info /collision_monitor | grep -e collision_points_marker -e toggle   # no output: the Lean-backed node
ps -o command= -C collision_monitor         # Linux, not composed: the path of the executable, …/lib/roslean_collision_monitor/collision_monitor
```

When it is configured, the Lean-backed node writes one line,

```
[collision_monitor]: Monitoring 'cmd_vel_smoothed' -> 'cmd_vel' (Twist) with scans from 'scan' and 1 zone(s).
```

where upstream writes `Configuring` and a line `[<name>]: Creating …` for
each source and zone. In a composed bring-up the container names the library
it loads: `Load Library: …/libcollision_monitor_component.so`
(`roslean_collision_monitor`) or `…/libcollision_monitor_core.so`
(upstream); `.dylib` on macOS.

`ros2 param list /collision_monitor` differs too: this node lists the
parameters your file sets, upstream lists the ones it reads, including those
your file leaves at their defaults (`<zone>.max_points`,
`<zone>.sources_names`, `<zone>.polygon_subscribe_transient_local`,
`<source>.source_timeout`, `enable_stamped_cmd_vel`,
`use_realtime_priority`).

Nav2's route server logs `Created route operation CollisionMonitor of type
nav2_route::CollisionMonitor`. That is a plugin of `nav2_route` with the same
class name, not this node, and nothing here touches it.

## Go back

- If you changed the package name: change the names back.
- If you launch the bring-up package: launch `nav2_bringup` instead of
  `roslean_nav2_bringup`.

Upstream's package is never modified, removed or hidden: with this
repository built and sourced, `ros2 run nav2_collision_monitor
collision_monitor` still starts upstream's node. The edit
of the parameters (a stop zone in the place of `approach`), if you made it,
is separate: it is in your file, and upstream's node accepts the edited file as well as the
original.

## Differences from upstream

They are not repeated here. Where to read them:

- what is not provided, and what the node does when asked for it:
  [collision_monitor/SPEC.md, "Excluded features"](collision_monitor/SPEC.md#excluded-features);
- what is done differently on purpose, D1 to D15 and ND1 to ND13 (zones
  grown by up to 4.4 mm, negative slowdown ratios refused, a zone fed by a
  topic after an unusable message, no output after shutdown, and others):
  [collision_monitor/SPEC.md, "Deliberate differences in ROSlean"](collision_monitor/SPEC.md#deliberate-differences-in-roslean);
- what separates the node from Nav2's default configuration, feature by
  feature, with what closing each gap would take:
  [collision_monitor/SPEC_NAV2.md](collision_monitor/SPEC_NAV2.md), section 12;
- a stop zone under Nav2's planner, measured:
  [TUTORIAL_COLLISION_MONITOR.md](TUTORIAL_COLLISION_MONITOR.md), sections
  7.5 and 7.6;
- how the node compares with upstream's in the tests and in run time:
  [collision_monitor/COMPARISON.md](collision_monitor/COMPARISON.md);
- a summary for readers: [site/gaps.html](../site/gaps.html).

Differences of the packaging only:

- **The package and the component have other names:**
  `roslean_collision_monitor` and
  `roslean_collision_monitor::CollisionMonitorNode`.
- **The example parameter file** lacks upstream's unused example zones
  (`PolygonLimit`, `FootprintApproach`, `VelocityPolygonStop`) and the
  unused `pointcloud` source.

## What was tested

On 2026-11-25, and where a row says so on a later day, on macOS arm64 with ROS 2 Jazzy from RoboStack (pixi) and
upstream `nav2_collision_monitor` and `nav2_bringup` 1.3.12. Nothing on this
page was run on Linux. The rows of 2026-11-25 and 2026-11-26 were made when
the node refused `approach` and the bring-up package had two parameter
files, the stop and slowdown file being `params/nav2_params.yaml` and the
default; they are kept as written. No simulator and no robot, except where a row names the simulator: where Nav2 was started,
the transforms were static (`map` → `odom` → `base_footprint` → `base_link`
→ `base_scan`), there was no scan, no map, no localisation and no goal, so
"active" below means that Nav2's lifecycle manager configured and activated
the node and formed the bond with it, not that a robot was protected.

| What | Result |
| --- | --- |
| `ros2 run <package> collision_monitor` with a file of one stop polygon, one slowdown polygon and one slowdown circle on one scan; `configure`, `activate`, `deactivate`, `cleanup` by `ros2 lifecycle set`: upstream, `roslean_collision_monitor`, and the package named `nav2_collision_monitor` (the overlay package, since removed) | All transitions successful in all three. `ros2 node info`: the two Lean-backed packages identical; against upstream, `~/collision_points_marker` and `~/toggle` are missing and nothing else differs (topics, types, bond, lifecycle services). `ros2 topic info -v` of the output topic: identical QoS. `ros2 param list`: as described under [Check which node is running](#check-which-node-is-running) |
| `ros2 launch <package> collision_monitor_node.launch.py use_composition:=False`, with that file and with the package's default file: upstream (that file only), `roslean_collision_monitor`, and the overlay package (since removed) | Lifecycle manager: `Managed nodes are active`; node active and bonded |
| The same launch file with `use_composition:=True` and a `nav2_container` started by hand: `roslean_collision_monitor`, and the overlay package (since removed) | Component loaded under each package's plugin name; active and bonded |
| `colcon build --packages-up-to roslean_collision_monitor` in a separate workspace that contains a copy of this repository | 3 packages (the third was `roslean_twist_mux`, while the demos were in `roslean_collision_monitor`; not repeated since) |
| `check_params.py` on Nav2's `nav2_params.yaml` and `nav2_multirobot_params_1.yaml`, upstream's `collision_monitor_params.yaml`, and the parameter files of this repository | Refusal reported for the first two, none for the others, as the node decides |
| `roslean_nav2_bringup`: `ros2 launch roslean_nav2_bringup navigation_launch.py`, with each of the two parameter files, each with `use_composition` `False` (default) and `True` (with a `nav2_container` started by hand) | `[roslean_nav2_bringup] collision monitor: roslean_collision_monitor; parameters: …; nothing unsupported found`; `Managed nodes are active`; the node's `Monitoring …` line with 1 and 2 zones; stand-alone: the process is `…/lib/roslean_collision_monitor/collision_monitor`, `active`, bonded; composed: `Load Library: …/libcollision_monitor_component.dylib` |
| `ros2 launch roslean_nav2_bringup bringup_launch.py map:=…` with the demo's map (static transforms, no scan): with the slowdown file; with `use_composition:=True` and the stop and slowdown file; `slam:=True` without a map | `lifecycle_manager_localization` (with `slam:=True`: `lifecycle_manager_slam`) and `lifecycle_manager_navigation`: `Managed nodes are active`; the monitor as in the row above |
| The same two launch files with Nav2's own `nav2_params.yaml` as `params_file` | The message under [Your own parameter file](#your-own-parameter-file), exit code 1, no node started. With `check_params:=false`: the node's own refusal and `Aborting bringup`, as under [Nav2's default parameters](#nav2s-default-parameters-the-expected-refusal) |
| `bringup_launch.py` of `roslean_nav2_bringup` in the simulated apartment (Gazebo without a window, TurtleBot3, the demo's parameters for that robot), Nav2 driving the tour, 300 simulated seconds, slowdown zone only, three runs | The table under [Which zones, and what was measured](#which-zones-and-what-was-measured) |
| The tests of `roslean_nav2_bringup` (`params_follow_nav2`, `derive`): the parameter files against the installed `nav2_params.yaml`; the edits on the installed launch files, and on altered texts | Passed; an altered text is refused |
| On 2026-11-26, with the demos in `roslean_demos`: `colcon build --packages-up-to roslean_nav2_bringup` in a separate workspace that contains a copy of this repository | 3 packages: `roslean_core`, `roslean_collision_monitor`, `roslean_nav2_bringup` |
| The same day: `ros2 launch roslean_nav2_bringup navigation_launch.py` without `zones`, and with `zones:=slowdown` | `Monitoring … 2 zone(s)` and `… 1 zone(s)`; `Managed nodes are active`; the node `active` |
| The same day, the demos from `roslean_demos`: `pixi run demo` (turtlesim without a window, 25 s), `pixi run cm-check`, `pixi run cm-check --nav2`, `pixi run nav2-bringup-sim gui:=false` (90 s) | The narrator's `planner drives` line; `PASSED` twice; Nav2 from `roslean_nav2_bringup` active with 2 zones and the tour reaching its first place |
| The same day: the repository's short test set (`pixi run test-quick`), six packages | 19 of 19 passed, in 5 min 37 s |
| The same day: the repository's tests (`pixi run test`), six packages | 31 of 31 passed, in 31 min 18 s |
| On 2026-12-01: Nav2 driving the tour in the simulated apartment, 300 simulated seconds per run, through the demo's launch file (`nav2_observe.py tour`, an edited copy of `navigation_launch.py`, not `roslean_nav2_bringup`): 17 runs with upstream's node and `approach`, 16 with this node and `approach`, 16 with this node and stop + slowdown | The table of 2026-12-01 under [Which zones, and what was measured](#which-zones-and-what-was-measured); `bench/results/cm_tour/` |
| On 2026-12-02, after the footprint was placed as upstream places it and the bring-up default was changed: the scenario suite of the Nav2 extension on this node; the random comparison of this node and upstream's against the reference model (`random_nav2.py`); `pixi run test-quick` | 0 failures in 336 checks, 57 scenario runs, 1 not run (`shift-interpolation`); differences ND4 2, ND5 1, ND6 4, ND11 3, ND15 2, ND16 3. 0 of 40 cases disagree, 2,096 commands (1,103 + 993), no case retried. 20 tests, 0 failures. The long suite (`pixi run test`, 32 tests) was not run again |
| The same day: one tour with Nav2 started by `bringup_launch.py` of `roslean_nav2_bringup`, this node, the `approach` zone, the demo's TurtleBot3 parameters given as `params_file`, 300 simulated seconds | 7 places, 33.07 m, no hold by the monitor (0.0 s); the paragraph "One tour through this package" under [Which zones, and what was measured](#which-zones-and-what-was-measured) |
| The repository's tests (`pixi run test`), after the change | 28 of 29 passed, among them all 25 of `roslean_collision_monitor`. The one failure was the `scenario` test of `roslean_twist_mux`, which this change does not touch: one message was missing while another program had the machine at a load of about 40; run again alone it passed twice. In an earlier run of the short set (`pixi run test-quick`), `upstream_probes`, which drives upstream's node alone, failed on a source timeout probe; repeated, it failed once more and passed four times |

Not tested: Linux (the node itself and its tests were run on Linux arm64
earlier, see the [README](../README.md); the new launch
file and this procedure were not); any ROS distribution other than Jazzy;
of `roslean_nav2_bringup`: its own default file (`nav2_bringup`'s
`nav2_params.yaml`, for a robot of radius 0.22 m) with a robot or a
simulator (the one tour through its launch files, on 2026-12-02, was given
the demo's parameters as `params_file`; the 49 tours of 2026-12-01 went
through the demo's launch file), `slam:=True` with a scan, a namespace, `use_respawn`, the
package's own parameter files (the example zones for a radius of 0.22 m)
with a robot or a simulator, the stop zone in the simulator through
this package, any `nav2_bringup` other than 1.3.12;
a namespaced bring-up; `rosdep install` on these
packages; copying the install tree to another machine; a merged install
(`colcon build --merge-install`); a workspace that contains Nav2's sources;
the Docker image.

## What is not done

- **For `approach`:** a run in which this node and upstream's get the same
  inputs inside the loop (a shadow run); the cause of the empty state topic
  in the `approach` tours, with either node, was not looked into; a
  footprint that could never be placed should demand zero (decided, not
  built); the budget of 10% of the command period has not been measured on
  robot hardware; simulating in the Lean core, so that the prediction is
  proved too, has not been started (issue 20,
  `issues/approach-exact-cost.md`). After the footprint was placed as
  upstream places it (2026-12-02, ND17 closed), the full Nav2 scenario
  suite, the random comparison and the quick test suite were run again
  ([What was tested](#what-was-tested)); the long test suite
  (`pixi run test`) was not.
- **Not provided:** `limit`,
  velocity polygons, point cloud, range and polygon sources, several
  sources, `~/toggle`, run-time parameters. What each would take:
  [collision_monitor/SPEC_NAV2.md](collision_monitor/SPEC_NAV2.md), section 12.
- **The collision detector.** Not reimplemented; upstream's is used.
- **Other ROS distributions.** Only Jazzy; the node follows
  `nav2_collision_monitor` 1.3.12.
- **Building without Lean, a `.deb`, a conda package.** Not tried. Compiling
  the C that Lean generates also needs Lean's headers and its runtime, so a
  build without elan would have to carry those per platform; a release
  through the ROS build farm is not possible as long as Lean is not
  available there.
