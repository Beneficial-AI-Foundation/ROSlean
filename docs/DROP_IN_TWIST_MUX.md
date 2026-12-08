# Using the Lean-backed node in place of `twist_mux`

You run upstream [`twist_mux`](https://index.ros.org/p/twist_mux/) on ROS 2
Jazzy today. This page says what to change to run the node of this repository
instead, how to check that it is the one running, how to go back, and what is
different. The same procedure as checkable steps for a coding agent is in
[DROP_IN_TWIST_MUX_AGENTS.md](DROP_IN_TWIST_MUX_AGENTS.md).

The repository is in an exploratory phase. What was actually run is listed
under [What was tested](#what-was-tested); nothing here has been run on a
physical robot.

## What you get

One package, `roslean_twist_mux` (`ros/roslean_twist_mux`), provides the
node. To use it you change the package name where the mux is started, one
line per place; your launch files then say which node runs.

What is the same as upstream 4.5.0:

- the executable name, `twist_mux`, and the node name, `twist_mux`;
- the parameters: `use_stamped`, `topics.<name>.{topic,timeout,priority}`,
  `locks.<name>.{topic,timeout,priority}`, `use_sim_time`; your yaml files
  are used as they are;
- the topics: one subscription per configured input (`TwistStamped`, or
  `Twist` with `use_stamped: false`) and per lock (`std_msgs/Bool`), output on
  `cmd_vel_out` with the same QoS;
- the launch file `twist_mux_launch.py` with the arguments `config_locks`,
  `config_topics`, `config_joy`, `cmd_vel_out`, `use_sim_time` and the same
  defaults;
- the config files `config/twist_mux_locks.yaml`, `config/twist_mux_topics.yaml`
  and `config/joystick.yaml` (copies of upstream's).

What is not there: the `/diagnostics` publisher, and the helper nodes
`twist_marker` and `joystick_relay.py`. For the helpers, upstream's own are
used when upstream is installed; see [Differences](#differences-from-upstream).

Until 2026-12-08 the repository also shipped this node as a package named
`twist_mux`, which took the place of upstream's package when it was built in
a workspace. It was removed so that which node runs is always visible in the
launch file. It is in the git history, last present at commit `d190f19`.

## Install

### From source, in your workspace

You need ROS 2 Jazzy, `colcon`, a C/C++ compiler, and
[elan](https://github.com/leanprover/elan), the Lean version manager. elan
installs into `~/.elan` without root. The first build downloads the Lean
toolchain named in `SRC/LEAN/CODE/lean-toolchain`. Mathlib is not needed.

```sh
curl -sSf https://elan.lean-lang.org/elan-init.sh | sh -s -- -y --default-toolchain none
export PATH="$HOME/.elan/bin:$PATH"

cd ~/ws/src
git clone https://github.com/Beneficial-AI-Foundation/ROSlean.git
cd ~/ws
source /opt/ros/jazzy/setup.bash
colcon build --packages-up-to roslean_twist_mux   # roslean_core and roslean_twist_mux
source install/setup.bash
```

The package depends only on `roslean_core`, `rclcpp`, `geometry_msgs`,
`std_msgs`, `launch_ros` and `ament_index_python`; the demos and their
dependencies (turtlesim, Gazebo, Nav2) are in the package `roslean_demos`.

Lean is needed to build, not to run. The install tree contains the Lean
runtime it uses and can be copied to another machine of the same OS and
architecture with ROS 2 Jazzy, provided it was built without
`--symlink-install`. On Linux this includes `libleanshared.so`, about 190 MB.

The build writes into the checkout (`SRC/LEAN/CODE/.lake`), so the source directory
must be writable.

No package of this repository has the name of an upstream package, so the
workspace may also contain the source of upstream `twist_mux`.

### Docker

```sh
docker build -f docker/Dockerfile -t roslean-twist-mux .
docker run --rm --network host -v $PWD/my.yaml:/cfg.yaml roslean-twist-mux \
  ros2 run roslean_twist_mux twist_mux --ros-args --params-file /cfg.yaml
docker run --rm --network host roslean-twist-mux ros2 launch roslean_twist_mux twist_mux_launch.py
```

The image has ROS 2 Jazzy from apt, upstream `ros-jazzy-twist-mux` (for the
helper nodes), and the packages of this repository. In it, as everywhere,
`ros2 run twist_mux twist_mux` is upstream's node and
`ros2 run roslean_twist_mux twist_mux` is the Lean-backed one. There is no
published image; you build it.

### Binary packages

There is none: no `.deb`, no conda package. What one would take is in
[What is not done](#what-is-not-done).

## The change to make

Change the package name where the mux is started. There is no other way:
ROS 2 cannot make one package name stand for another.

| Where | Before | After |
| --- | --- | --- |
| Command line | `ros2 run twist_mux twist_mux --ros-args --params-file my_mux.yaml` | `ros2 run roslean_twist_mux twist_mux --ros-args --params-file my_mux.yaml` |
| Command line | `ros2 launch twist_mux twist_mux_launch.py ...` | `ros2 launch roslean_twist_mux twist_mux_launch.py ...` |
| Launch file | `Node(package='twist_mux', executable='twist_mux', ...)` | `Node(package='roslean_twist_mux', executable='twist_mux', ...)` |
| Launch file | `get_package_share_directory('twist_mux')` (to include the launch file or to find the default yaml files) | `get_package_share_directory('roslean_twist_mux')` |
| `package.xml` | `<exec_depend>twist_mux</exec_depend>` | `<exec_depend>roslean_twist_mux</exec_depend>` (keep `twist_mux` as well if you use the helper nodes) |

Leave `package='twist_mux'` on `twist_marker` and `joystick_relay.py`: they
stay upstream's. The parameter files need no change. Their top-level key is
the node name, which is still `twist_mux`.

`ros2 launch roslean_twist_mux twist_mux_launch.py` starts the two helper
nodes from the package `twist_mux` if one is installed, and prints a line and
leaves them out if not.

The process that launches must have your workspace sourced. If it has not
(a systemd unit or a start-up script that sources only
`/opt/ros/jazzy/setup.bash`), the launch fails because the package
`roslean_twist_mux` is not found; it does not start upstream's node instead.

### A launch file you cannot edit

Bring-up packages that use `twist_mux` (Clearpath's and TurtleBot 4's do, as
far as I remember; I did not check their current sources) start it with a
`Node(package='twist_mux', executable='twist_mux', ...)` action with their own
yaml file and a remapping of `cmd_vel_out`. Such a launch file, installed
under `/opt/ros` by a vendor's package, cannot be changed in place. Copy it
(or the whole bring-up package) into a package of your own in your
workspace, edit that one `Node` action in the copy, and launch the copy. If
another installed launch file includes the one you copied, it still includes
the installed one: copy that file too, or write a launch file of your own
that includes your copy.

Nav2 itself does not start a `twist_mux`.

## Check which node is running

```sh
ros2 node info /twist_mux | grep diagnostics   # no output: the Lean-backed node
ps -o command= -C twist_mux               # Linux: the path of the executable, …/lib/roslean_twist_mux/twist_mux
```

At start-up, the Lean-backed node writes `Lock handler 'locks.…' subscribed to
topic …` for each lock; upstream writes `Topic handler 'locks.…'`.

## Go back

Change the package name back, in each place where you changed it.

Upstream's package is never modified, removed or hidden: with this
repository built and sourced, `ros2 run twist_mux twist_mux` still starts
upstream's node.

## Differences from upstream

The full list, with reasons, is the table "Deliberate differences in ROSlean"
in [SPEC.md](SPEC.md#deliberate-differences-in-roslean) (D2 to D8; D9, the missing launch file, is withdrawn). Those a
user can meet:

- **No `/diagnostics`** (D3). Upstream publishes
  `diagnostic_msgs/DiagnosticArray` on `/diagnostics` and has the parameters
  `diagnostic_updater.period` and `diagnostic_updater.use_fqn`. This node
  publishes nothing there. A diagnostic aggregator that expects a `twist_mux`
  entry will report it missing or stale.
- **No helper nodes of its own** (D3). `twist_marker` and `joystick_relay.py`
  are upstream's, used as described above.
- **Rejected at start-up** (D5): a timeout that is NaN, infinite, or 9.2e9 s
  or more in magnitude. The node logs FATAL and exits with code 1.
- **Exit on a start-up error** (D7): exit code 1 with a FATAL log line, where
  upstream aborts (SIGABRT).
- **Exact timeout boundaries** (D2, D4): decisions can differ from upstream's
  when a message arrives within about a microsecond of an input's timeout.
- **The ROS 1 launch file** `twist_mux.launch` that upstream still installs is
  not copied. It is not usable with `ros2 launch`.

The decisions (which message is forwarded) are otherwise the same in every
comparison run so far: fixed scenarios and a randomised differential test
against upstream, part of `pixi run test`. That the model matches upstream is
tested, not proved; see "What is not proved" in [PROVED.md](../PROVED.md).

## What was tested

On 2026-11-25, with upstream `twist_mux` 4.5.0:

| What | macOS arm64, ROS from RoboStack (pixi) | Linux arm64, Ubuntu 24.04, ROS from apt (Docker) |
| --- | --- | --- |
| `ros2 run roslean_twist_mux twist_mux` with upstream's `twist_mux_locks.yaml` and `twist_mux_topics.yaml`: same subscriptions, publishers (except `/diagnostics`), parameters (except `diagnostic_updater.*`) and output QoS as upstream; priority, timeout and lock behaviour checked with `ros2 topic pub` | run | not run |
| `ros2 launch roslean_twist_mux twist_mux_launch.py cmd_vel_out:=cmd_vel use_sim_time:=true` | run | not run |
| Upstream's `joystick_relay.py` | fails in this environment (its `#!/usr/bin/python3` line selects the system Python, not the environment's) | run, through the forwarding script of the package named `twist_mux` (since removed) |
| The repository's tests (`pixi run test`; in Docker the build runs them) | run | run |

Not tested: Linux x86-64 for anything on this page (the node itself was built
and tested there earlier, see the README); any ROS distribution other than
Jazzy; a real robot bring-up package; `rosdep install` on these packages;
copying the install tree to another machine; a merged install
(`colcon build --merge-install`); `colcon build --packages-up-to
roslean_twist_mux` in a separate workspace that contains a copy of this
repository (the same was run on both platforms for the package named
`twist_mux`, since removed).

## What is not done

- **Other ROS distributions.** Only Jazzy. Upstream's default for
  `use_stamped`, among other things, differs between distributions; this node
  follows 4.5.0.
- **Building without Lean.** The C files that Lean generates (four, in
  `SRC/LEAN/CODE/.lake/build/ir/`) could be committed, but compiling them also needs
  Lean's headers (`lean/lean.h`) and linking needs Lean's runtime: static
  libraries on macOS, `libleanshared.so` on Linux. A build without elan
  would have to vendor those per platform or build the runtime from Lean's
  sources. Neither was tried.
- **A `.deb`.** `bloom-generate rosdebian` followed by `fakeroot debian/rules
  binary` for `roslean_core` and `roslean_twist_mux` on an Ubuntu 24.04
  machine with elan is the likely route. To be settled: the generated rules
  must not strip or rewrite the bundled `libleanshared.so`; the build needs
  network access for the Lean toolchain unless it is installed beforehand.
  A release
  through the ROS build farm is not possible as long as Lean is not available
  there.
- **A conda package (RoboStack).** Needs a Lean toolchain as a build
  dependency in the recipe. Not tried.
- **`/diagnostics`.** Would be C++ outside the proved core; not written.
