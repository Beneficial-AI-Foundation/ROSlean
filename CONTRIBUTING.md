# Contributing to ROSlean

Thanks for your interest in contributing. ROSlean builds ROS 2 nodes whose
decision logic is written and proved in Lean 4. There are two so far: a
`twist_mux`-compatible velocity multiplexer and the stop and slowdown core of
Nav2's collision monitor. This guide covers how the
repository is organized, how to build it, how to package a new node, the
standards we hold the proofs to, and how to send a change. It follows the
shared contribution standard used across the
[Beneficial AI Foundation](https://github.com/Beneficial-AI-Foundation) Lean
projects.

This repository is in an exploratory, still unstable phase — expect interfaces
to move.

## How the repository is organized

A node has three parts, and the directories follow them:

1. **The Lean core** decides which command passes and whether it is stopped,
   slowed or passed unchanged. It is a pure function from events
   (a message arrived, the clock reads this) to answers (forward it, stop,
   slow by this ratio). It is compiled to C.
2. **The specs and proofs** state what the core guarantees and prove it. They
   are checked by `lake build` and never linked into a node.
3. **The C++ shim** is the ROS node. It reads parameters, subscribes, reads
   the clock and TF, calls the core once per event, and publishes what the
   core answers. It should compute as little as possible, because what it
   computes is trusted, not proved. In the collision monitor that includes
   the positions of the scan points, the predicted time to collision for
   `approach` zones, and the multiplication of the speed by the core's factor.

```
SRC/LEAN/            the Lake project: run lake here, open this folder in an editor
  CODE/              the Lean core (package ROSleanCore, no dependencies)
  SPEC/              what is proved, without the proofs
  PROOF/             the proofs (library ROSlean, needs Mathlib)
ros/                 the ROS 2 packages that pixi run build builds
docs/                differences from upstream, theorem lists, tutorials, drop-in guides
site/                the project website and the browser simulator
docker/  bench/  scripts/  .github/workflows/
.dev/                development records; not needed to use or check the project
```

### Lean: `SRC/LEAN/`

| Path | Contents |
| --- | --- |
| `CODE/ROSleanCore/` | The executable models: `Mux.lean`; `CollisionMonitor.lean` with `CollisionMonitorPoint.lean`, `CollisionMonitorConvert.lean` and `CollisionMonitorFast.lean`. Their C interfaces: `FFI.lean` (mux) and `CollisionMonitorFFI.lean`, whose functions carry `@[export roslean_…]`. `Noop.lean` is the smallest example. No Mathlib, so that building a node never needs it. |
| `SPEC/SPECS_FOR_HUMANS/` | The primary specs: the statements a reader should care about, each a Lean `def … : Prop` with a description in plain English. Sorted into `Security`, `Privacy`, `Stability` and `Correctness`. [PROVED.md](PROVED.md) is the guided tour. |
| `SPEC/FURTHER_SPECS/` | Proved statements that were primary specs and were moved out to keep the list for humans short. Not in `specs.csv`. Its `README.md` records where each stood. |
| `SPEC/SECONDARY_SPECS/` | Proved statements that the proofs of other specs rest on. |
| `SPEC/DEFS/` | Definitions the statements use and the implementation does not, such as "the scan in force after these events". |
| `SPEC/Challenge.lean`, `SPEC/Challenge/` | The VeriApps Challenge: the primary specs once more, as theorems ending in `:= sorry`, for VeriLib to check against the proofs. Written by `scripts/challenge.py`; not part of `lake build`. |
| `SPEC/DEPENDENCY_GRAPH.md`, `SPEC/dependencies.json` | Which spec's proof uses which other spec. Written by `scripts/SpecGraph.lean`. |
| `PROOF/ROSlean/Mux/`, `PROOF/ROSlean/CollisionMonitor/` | The theorems about the core and their proofs. |
| `PROOF/ROSlean/Verified/` | For every spec `X.Spec.name` a theorem `X.Proved.name : X.Spec.name`. A spec whose statement no longer matches what is proved fails the build. |

[`SRC/LEAN/README.md`](SRC/LEAN/README.md) has the details: module names, the
difference between primary, further, secondary and promoted specs, and how to add a
spec. [`specs.csv`](specs.csv) at the root lists the primary specs as a
table; `scripts/specs_csv.py` writes it from the Lean files, and
`scripts/challenge.py` writes the Challenge from them.

### ROS packages: `ros/`

| Package | Contents |
| --- | --- |
| `roslean_core` | Compiles the C that Lean generates into `libroslean_core` and installs the Lean runtime it needs next to it. `include/roslean_core/ffi.h` declares the exported functions; `mux.hpp`, `collision_monitor.hpp` and `runtime.hpp` are the C++ wrappers. Every node depends on this package. |
| `roslean_twist_mux` | The mux node: `src/twist_mux_node.cpp`, upstream's launch file and config files, tests that run it beside upstream. |
| `roslean_collision_monitor` | The collision monitor, as an executable and as a component. The shim also holds the transform of scan points (`transforms.hpp`) and the approach simulation (`approach.hpp`), both trusted and not proved. `test/` is the harness that runs it beside upstream. |
| `roslean_nav2_bringup` | Launch and parameter files that start Nav2 with the collision monitor above. No node. |
| `roslean_demos` | Every demo and every simulator dependency: turtlesim, and a TurtleBot3 in Gazebo with and without Nav2. No node. The node packages do not depend on it. |
| `roslean_noop` | A minimal node that calls one Lean function. The template for a new node. |

### Everything else

| Path | Contents |
| --- | --- |
| `docs/` | Per node, in `docs/twist_mux/` and `docs/collision_monitor/`: how the node differs from upstream, what is left out and what is trusted (`differences.md`), the theorem list (`THEOREMS.md`), the comparison with upstream. Also tutorials and the drop-in guides. |
| `site/` | The website, published as it is by GitHub Pages. `site/playground/` is the browser simulator: the Lean core compiled to WebAssembly, with the compiled files committed. |
| `docker/` | The image with both nodes on Ubuntu 24.04, and `check_install.sh`, which fails if the install tree still refers to the Lean toolchain. |
| `bench/` | Benchmarks against upstream and their recorded results. Not part of the normal build. |
| `scripts/` | `build_all.sh` (everything in order), and the checks CI runs: `specs_csv.py`, `SpecGraph.lean`, `check_axioms.py`, `check_version.sh`, `check_veriapps.py`. |
| `veriapps-build.toml` | What VeriLib needs to certify a release. |
| `video/` | The scripts behind the site's videos. |
| `.dev/` | Development records: our reading of upstream, task briefs and reports, findings, reviews, issue drafts; not needed to use or check the project. |

## Prerequisites

- [`elan`](https://github.com/leanprover/elan), the Lean toolchain manager. It
  reads `SRC/LEAN/lean-toolchain` (and `SRC/LEAN/CODE/lean-toolchain`, the same) and fetches the exact Lean/Lake version this project
  uses, so you don't install Lean by hand:

  ```sh
  curl https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh -sSf | sh
  ```

- [`pixi`](https://pixi.sh), used to build and test the ROS 2 side. On first use
  it installs a ROS 2 Jazzy environment (RoboStack, about 1 GB) into `.pixi/`.

Only `elan` is needed to build and check the Lean library and its proofs; `pixi`
(and, through it, ROS 2) is needed to build the node, run the comparison tests
and run the demos.

## Building

Everything in one go (proofs first, then the ROS packages and the playground;
`--help` lists the options):

```sh
scripts/build_all.sh --test
```

Or step by step:

```sh
# The Lean side (no ROS, no pixi needed):
(cd SRC/LEAN/CODE && lake build)   # the Mathlib-free executable core (ROSleanCore)
cd SRC/LEAN           # the Lake project of the specs and proofs
lake exe cache get    # Mathlib's build cache (first proof build only)
lake build ROSlean    # the specs (SRC/LEAN/SPEC) and the proofs of all of them
cd ../..

# The ROS 2 side (needs pixi / ROS 2 Jazzy):
pixi run build        # colcon build of the core + the ROS packages
```

## Testing

```sh
pixi run prove        # check all theorems (fetches or builds Mathlib first)
pixi run test-quick   # the ROS tests without the long comparisons, about 6 minutes
pixi run test         # everything, including the long comparisons with upstream
                      # twist_mux and nav2_collision_monitor, about 30 minutes
pixi run demo         # turtlesim driven through the Lean-backed mux
pixi run cm-check     # the collision monitor's Gazebo demo, checked without a window
```

Use `test-quick` while you work and `test` once before you open a pull request.
The times are from one Apple-silicon Mac.

Continuous integration (`.github/workflows/ci.yml`) builds the executable core
and the Mathlib-backed proofs on Linux and macOS for every pull request and
every push to `main` — the equivalent of `pixi run prove`. It does **not** run the ROS 2
integration (`pixi run test`, the C++ shims, the comparisons with upstream
`twist_mux` and `nav2_collision_monitor`): that needs a full ROS 2 Jazzy install, which CI does not stand up.
Please run `pixi run test` locally before opening a PR that touches the node.

## Packaging a new node

`ros/roslean_noop` with `SRC/LEAN/CODE/ROSleanCore/Noop.lean` is the whole
path in its smallest form: one Lean function, exported to C, called from an
rclcpp node. Copy from it. The steps for a node called `foo`:

### 1. Write the core in Lean

Add `SRC/LEAN/CODE/ROSleanCore/Foo.lean` with the model: a configuration, a
state, and a function that takes one event and returns the new state and the
answer. Import it in `SRC/LEAN/CODE/ROSleanCore.lean`. Keep it free of
Mathlib, `partial`, `unsafe` and `@[extern]`.

Decide here what the shim hands over. The less the shim computes, the more
the proofs cover: pass parameter values as read (a `double` as its bit
pattern, for example) and let Lean convert and refuse them.

### 2. Export a C interface

Put the exported functions in `SRC/LEAN/CODE/ROSleanCore/FooFFI.lean`, each
with `@[export roslean_foo_…]`. `FFI.lean` is the model to follow: a builder
for the configuration, one function per kind of event, and queries for the
answer, with opaque objects and scalars only.

- The name must start with `roslean_`. The library exports only `roslean_*`
  (`ros/roslean_core/cmake/exports.map` on Linux, a linker option on macOS).
- Exported functions consume their object arguments. A caller that keeps
  using an object after a query must `lean_inc` it first.
- Lean passes `Int64` as `uint64_t`. Cast at the call site.

### 3. Add it to `roslean_core`

- In `ros/roslean_core/CMakeLists.txt`, add `ROSleanCore/Foo` and
  `ROSleanCore/FooFFI` to `ROSLEAN_MODULES`.
- Declare the functions in `ros/roslean_core/include/roslean_core/ffi.h`. The
  build compiles Lean's generated C against this header and fails if a
  signature disagrees (signedness of `Int64` aside).
- Optionally add a C++ wrapper, `include/roslean_core/foo.hpp`, that owns the
  Lean objects and hides reference counting, as `mux.hpp` does, and a test
  beside `test/test_mux_ffi.cpp`.

### 4. Create the ROS package

`ros/roslean_foo/` with:

- `package.xml`: `<depend>roslean_core</depend>` and the ROS packages the
  shim uses. The `<version>` must be the project's; `scripts/check_version.sh`
  checks every `package.xml`.
- `CMakeLists.txt`, copied from `ros/roslean_noop/CMakeLists.txt`:
  `find_package(roslean_core REQUIRED)`, link `roslean_core::roslean_core`,
  and keep the `INSTALL_RPATH` lines. They let the executable find
  `libroslean_core` relative to itself, so the install tree works wherever it
  is copied.
- `src/foo_node.cpp`: call `roslean::initialize()` before `rclcpp::init`, then
  call the core once per message, in order, and publish what it answers. Two
  threads must never be inside the core with the same object at once: use a
  single-threaded executor, or one mutually exclusive callback group.
- `config/` and `launch/` if the node has them, installed to
  `share/roslean_foo`.

`pixi run build` finds the package by itself, since it builds everything
under `ros/`. Add new ROS dependencies to `pixi.toml`.

### 5. State and prove what it guarantees

Statements go in `SRC/LEAN/SPEC/`, proofs in `SRC/LEAN/PROOF/`, and
[`SRC/LEAN/README.md`](SRC/LEAN/README.md) says how to add a spec. Prove one
statement about the exported functions themselves ("the decision the node
reads from the C interface is the model's"), as `running_program_follows_the_rule`
does for the mux. Without it the proofs are about a model the node may not run.
Then run `python3 scripts/specs_csv.py`, and add the node to
[PROVED.md](PROVED.md).

Write down what the shim is trusted to do. Each thing it computes is
something no theorem covers.

### 6. Test and ship it

- Tests under `ros/roslean_foo/test/`, registered in its `CMakeLists.txt`.
  If the node replaces an upstream one, run both on the same inputs and
  compare, as the two existing nodes do. Label the long ones `long` so that
  `pixi run test-quick` skips them.
- Docker: add the apt dependencies to both stages of `docker/Dockerfile` and
  the executable to the `nodes` list in `docker/check_install.sh`.
- Browser simulator: `site/playground/tools/build.sh` exports every function
  named in `ffi.h`, so a rebuild picks the new ones up. Any change under
  `SRC/LEAN/CODE/` makes the committed WebAssembly files stale; see
  [Proof discipline](#proof-discipline).
- If the node replaces an upstream one, keep upstream's executable, node,
  parameter and launch file names, so that a user changes only the package
  name. Do not give the package upstream's name: which node runs should be
  visible in the launch file.
- Add the install and run commands to [README.md](README.md).

## Proof discipline

Correctness here comes from machine-checked proofs, so the sources must stay free
of proof escape hatches:

- **No `sorry`, `admit` or `native_decide`.** The theorems in `SRC/LEAN/PROOF/ROSlean/Mux/` and
  `SRC/LEAN/PROOF/ROSlean/CollisionMonitor/` are complete. (The `sorry`s under
  `SRC/LEAN/SPEC/Challenge` are the one intended exception: those files list the claims for
  VeriLib and are not built here.)
- The proofs rely only on Lean's three standard axioms — `propext`,
  `Classical.choice` and `Quot.sound`. Check with `#print axioms <theorem>` if
  you are unsure.
- The executable core (`SRC/LEAN/CODE/ROSleanCore/`) stays free of Mathlib, so building a
  ROS node never needs it; keep new runtime code there, new statements in
  `SRC/LEAN/SPEC/` and new proofs in `SRC/LEAN/PROOF/`
  ([`SRC/LEAN/README.md`](SRC/LEAN/README.md) says how the three fit together).
  After changing a primary spec, run `python3 scripts/specs_csv.py` and
  `python3 scripts/challenge.py`.
- The playground on the project site runs `SRC/LEAN/CODE/` compiled to WebAssembly, and
  the compiled files are committed under `site/playground/`. If you change
  `SRC/LEAN/CODE/`, run `site/playground/tools/check_fresh.sh`; it fails when those files
  no longer match, and `site/playground/README.md` says how to rebuild them.

## Submitting a change

1. **Branch** off `main` (or fork the repository).
2. Keep each pull request focused, and add or update a spec/theorem for
   behaviour you change — tests are theorems here.
3. Make sure `lake build ROSlean` in `SRC/LEAN` (and `pixi run test`, when you touch the node)
   pass, and that CI is green.
4. Write a clear PR description: what changed, why, and how you verified it.
5. By contributing, you agree your contribution is licensed under this
   repository's license (see `LICENSE` and `NOTICE`).

## Cutting a release

A release is a tag `vX.Y.Z` on `main`. Its version is the project's own, not
Lean's: the one in every `package.xml`, in `SRC/LEAN/lakefile.toml`, `SRC/LEAN/CODE/lakefile.toml`,
`pixi.toml` and `veriapps-build.toml`.

1. In a pull request, set the new version in those files.
   `scripts/check_version.sh` lists them and fails if they disagree.
   `python3 scripts/check_veriapps.py --hashes` fails if `veriapps-build.toml`
   has fallen behind the toolchain or `SRC/LEAN/lake-manifest.json` (after a
   Mathlib update, for example).
2. After the merge, tag that commit and push the tag:
   `git tag -a v0.2.0 -m "ROSlean 0.2.0" && git push origin v0.2.0`.
3. Have VeriLib certify that tag, and add the link to the certificate to the
   GitHub release. A certificate is about one commit: cite it only together
   with the tag it was issued for.

The tag starts `.github/workflows/release.yml`. It checks that the tag and the
files agree, builds the proofs, and builds `docker/Dockerfile` with its tests on
amd64 and arm64. Only if all of that passes does it publish the image as
`ghcr.io/beneficial-ai-foundation/roslean:X.Y.Z` (and move `jazzy` and `latest`
to it) and create the GitHub release. A tag with a suffix, such as `v0.2.0-rc1`,
gives a pre-release and leaves `jazzy` and `latest` alone.

A pull request that changes `docker/` or the workflow runs the same checks and
builds without publishing.

## Reporting issues

Open a GitHub issue with a clear title, what you expected, what happened, and the
smallest configuration, request or scenario that reproduces it. Security-sensitive
reports can be sent privately to **support@beneficialaifoundation.org** instead
of a public issue.

## Code of conduct

Be respectful and constructive. Harassment or abuse is not tolerated. Maintainers
may remove comments, commits or contributions that don't meet this standard.
