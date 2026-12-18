# ROSlean


A robot may get driving commands from both its navigation software and a person with a joystick. Which command should it follow? And when should it slow down or stop for an obstacle?

ROSlean is a first small step towards vericoding for robotics: we rewrote robot's decision-making code in Lean, a language that can check mathematical proofs about how software behaves. 
**People** wrote or reviewed the required properties,
**AI agents** wrote the code, suggested additional properties, and proved all properties,
and **Lean** checked those proofs.

## What is implemented

ROS 2 nodes whose decision logic is written in [Lean 4](https://lean-lang.org)
and comes with machine-checked proofs of what it decides.

Two ROS 2 Jazzy nodes so far:

- **`roslean_twist_mux`** chooses which velocity command reaches the base, by
  priority, timeout and locks. It takes the parameter files and topics of
  upstream [`twist_mux`](https://index.ros.org/p/twist_mux/).
- **`roslean_collision_monitor`** stops, slows or passes a velocity command
  depending on a laser scan. It covers part of Nav2's
  [`nav2_collision_monitor`](https://docs.nav2.org/configuration/packages/configuring-collision-monitor.html):
  one scan source, circle and polygon zones, and the actions `stop`,
  `slowdown` and `approach`.

Each node is a thin C++ shim around a Lean core. Which command passes, and
whether it is stopped, slowed or passed unchanged, is decided by a pure Lean
function, compiled to C and linked into the node. The proofs are about that
function, so ROS, the shim and the robot are outside them. The shim does the
ROS work: parameters, subscriptions, the clock, TF, publishing. In the
collision monitor it also computes the positions of the scan points, predicts
the time to collision for `approach` zones (which sets how early and how much
they slow the robot), and multiplies the speed by the factor Lean returns.
The shim is tested, not proved.

- **What is proved, and what is trusted:** [PROVED.md](PROVED.md) and [FROM_THEOREMS_TO_CODE.md](docs/FROM_THEOREMS_TO_CODE.md).
- **Website, with videos and a simulator in the browser:**
  <https://beneficial-ai-foundation.github.io/ROSlean/>
- **How the repository is organized, and how to add a node:**
  [CONTRIBUTING.md](CONTRIBUTING.md)

> [!IMPORTANT]
> The project is an exploration in vericoding: AI agents wrote the code and proofs, and humans only guided them and checked theorem statements. The formal checks cover only the stated properties (described in [PROVED.md](PROVED.md)).

## Installation

### Add the nodes to an existing ROS 2 setup

You need ROS 2 Jazzy with `colcon`, a C/C++ compiler, and
[elan](https://github.com/leanprover/elan), the Lean version manager. elan
installs into `~/.elan` without root. Lean is needed to build, not to run.
Mathlib is not needed.

The steps below build three packages: `roslean_core` (the Lean code as a
shared library) and the two nodes. The first build downloads the Lean
toolchain, about 3 GB on disk.

#### Linux (Ubuntu 24.04, ROS 2 Jazzy from apt)

These steps are for Ubuntu 24.04 only: ROS 2 Jazzy has apt packages for no
other Ubuntu version. On another Ubuntu version or another distribution, use
pixi or Docker, both under
[Without an existing ROS setup](#without-an-existing-ros-setup).

The block starts from a standard install of ROS 2 Jazzy from apt
(`ros-jazzy-ros-base` or `ros-jazzy-desktop`) and can be pasted as it is. Its
first three commands add what that install leaves out: `colcon` and `rosdep`
(in `ros-dev-tools`), the one-time `rosdep init`, and the workspace folder.
If your workspace is somewhere else, put its path in place of `~/ros2_ws`.

```sh
# Build tools (colcon, rosdep), rosdep's one-time setup, and a workspace.
# Each of these does nothing if it is already done.
sudo apt update && sudo apt install -y curl git ros-dev-tools
[ -e /etc/ros/rosdep/sources.list.d/20-default.list ] || sudo rosdep init
mkdir -p ~/ros2_ws/src

# Lean, once per machine
curl -sSf https://elan.lean-lang.org/elan-init.sh | sh -s -- -y --default-toolchain none
export PATH="$HOME/.elan/bin:$PATH"

# The sources, into your workspace
cd ~/ros2_ws/src
git clone https://github.com/Beneficial-AI-Foundation/ROSlean.git
cd ~/ros2_ws
source /opt/ros/jazzy/setup.bash

# ROS dependencies of the three packages
rosdep update --rosdistro jazzy
rosdep install -y --ignore-src -t buildtool -t build -t build_export -t exec \
  --from-paths src/ROSlean/ros/roslean_core src/ROSlean/ros/roslean_twist_mux \
               src/ROSlean/ros/roslean_collision_monitor

# Build, then make the packages visible to ros2
colcon build --packages-up-to roslean_twist_mux roslean_collision_monitor
source install/setup.bash
```

#### macOS (Apple silicon, ROS 2 Jazzy from RoboStack)

ROS 2 on a Mac is usually a [RoboStack](https://robostack.github.io)
environment, managed by pixi, conda or mamba. Install the Xcode Command Line
Tools (`xcode-select --install`) and elan as above. Then, in your activated
ROS environment, add what the collision monitor needs. With pixi:

```sh
pixi add colcon-common-extensions compilers cmake make pkg-config \
  ros-jazzy-nav2-util ros-jazzy-nav2-msgs ros-jazzy-nav2-common \
  ros-jazzy-nav2-lifecycle-manager ros-jazzy-tf2-ros ros-jazzy-tf2-geometry-msgs
```

With conda or mamba, `conda install` the same names from the channel
`robostack-jazzy`. The mux alone needs nothing beyond `ros-jazzy-ros-base`
and the build tools.

Clone and build as on Linux, inside that environment (`pixi shell`, or
`conda activate`). There is no `/opt/ros` to source and no `rosdep` step:

```sh
export PATH="$HOME/.elan/bin:$PATH"
cd ~/ros2_ws/src
git clone https://github.com/Beneficial-AI-Foundation/ROSlean.git
cd ~/ros2_ws
colcon build --packages-up-to roslean_twist_mux roslean_collision_monitor
source install/setup.bash    # setup.zsh in zsh
```

#### Check that it works

```sh
# The mux, with the example parameters
ros2 run roslean_twist_mux twist_mux --ros-args --params-file \
  "$(ros2 pkg prefix --share roslean_twist_mux)/config/example.yaml"

# In a second terminal: send a navigation command and see it come out
ros2 topic pub -r 10 /nav_vel geometry_msgs/msg/TwistStamped '{twist: {linear: {x: 0.2}}}' &
ros2 topic echo --once /cmd_vel_out

# The collision monitor, with a lifecycle manager that activates it
ros2 launch roslean_collision_monitor collision_monitor_launch.py
ros2 lifecycle get /collision_monitor     # second terminal: active [3]
```

#### Things to know

- **Nothing is replaced behind your back.** The packages have names of their
  own, so upstream `twist_mux` and `nav2_collision_monitor` keep working next
  to them. A launch file starts the Lean node only where it names
  `roslean_twist_mux` or `roslean_collision_monitor`.
- **Replacing the upstream nodes in a robot's bring-up** is a change of the
  package name in the launch file: [docs/twist_mux/DROP_IN.md](docs/twist_mux/DROP_IN.md)
  and [docs/collision_monitor/DROP_IN.md](docs/collision_monitor/DROP_IN.md).
  Read the second one before you rely on the collision monitor: it lists the
  configurations the node refuses.

#### Without an existing ROS setup

- **Docker.** Each release publishes an image with both nodes for amd64 and
  arm64:

  ```sh
  docker run --rm -it --network host ghcr.io/beneficial-ai-foundation/roslean:latest
  ```

  That starts the mux with the example parameters; Ctrl-C stops it. Keep the
  `-it`: without it Ctrl-C does not reach the node, and the container runs
  until `docker stop`. The image holds ROS 2
  Jazzy and the two nodes, and no simulator: use it to run a node next to a
  ROS system on a Linux host, or to try one with your own parameter file.
  `docker/Dockerfile` builds the same image locally.
- **pixi.** In a clone of this repository, `pixi run build` installs ROS 2
  Jazzy, Nav2 and Gazebo into `.pixi/` and builds everything, including the
  demos. Allow 21 to 24 GB if you run every step. The tutorials start from there:
  [turtlesim](docs/twist_mux/TUTORIAL_TURTLESIM.md), [Gazebo](docs/twist_mux/TUTORIAL_GAZEBO.md),
  [collision monitor with Gazebo and Nav2](docs/collision_monitor/TUTORIAL.md).

### Run the browser simulator

The simulator is a small robot with the decision cores of both nodes between
its commands and its wheels. The decisions are made by the same Lean code,
compiled to WebAssembly, with the node's C++ collision prediction for
`approach` zones beside it. JavaScript takes the place of the rest of the two
nodes. The robot, the laser and the boxes are a toy simulation written for the
page.

- **Online:** <https://beneficial-ai-foundation.github.io/ROSlean/playground/>
- **Locally.** Everything the page loads is committed, so there is nothing to
  build and no ROS or Lean to install. The page does not load from `file://`,
  so serve the `site/` folder:

  ```sh
  git clone https://github.com/Beneficial-AI-Foundation/ROSlean.git
  cd ROSlean
  python3 -m http.server 8000 --directory site
  ```

  Then open <http://localhost:8000/playground/>. Place a box in the robot's
  way, drive with the arrow keys, or press the emergency stop.

It needs a browser with WebAssembly exception handling and `BigInt`. It was
tried in Chrome only. To rebuild the WebAssembly files after changing the
Lean code, see [site/playground/README.md](site/playground/README.md).

## Where to read more

<table>
<thead>
<tr><th></th><th>twist_mux</th><th>Collision monitor</th></tr>
</thead>
<tbody>
<tr><td>Main specifications, for human inspection</td><td colspan="2" align="center"><a href="PROVED.md">PROVED.md</a></td></tr>
<tr><td>How the theorems reach the code that runs</td><td colspan="2" align="center"><a href="docs/FROM_THEOREMS_TO_CODE.md">FROM_THEOREMS_TO_CODE.md</a></td></tr>
<tr><td>Differences from upstream, what is left out, what is trusted</td><td><a href="docs/twist_mux/differences.md">differences.md</a></td><td><a href="docs/collision_monitor/differences.md">differences.md</a></td></tr>
<tr><td>The theorems</td><td><a href="docs/twist_mux/THEOREMS.md">THEOREMS.md</a></td><td><a href="docs/collision_monitor/THEOREMS.md">THEOREMS.md</a></td></tr>
<tr><td>Comparison with upstream</td><td><a href="docs/twist_mux/BENCHMARK.md">BENCHMARK.md</a></td><td><a href="docs/collision_monitor/COMPARISON.md">COMPARISON.md</a></td></tr>
<tr><td>Use in place of upstream</td><td><a href="docs/twist_mux/DROP_IN.md">Drop-in guide</a></td><td><a href="docs/collision_monitor/DROP_IN.md">Drop-in guide</a></td></tr>
</tbody>
</table>

## License

Apache 2.0. See [LICENSE](LICENSE) and [NOTICE](NOTICE).
