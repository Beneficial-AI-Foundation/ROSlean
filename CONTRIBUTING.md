# Contributing to ROSlean

Thanks for your interest in contributing. ROSlean builds ROS 2 nodes whose
decision logic is written and proved in Lean 4. There are two so far: a
`twist_mux`-compatible velocity multiplexer and the stop and slowdown core of
Nav2's collision monitor. This guide covers how to build it,
the standards we hold the proofs to, and how to send a change. It follows the
shared contribution standard used across the
[Beneficial AI Foundation](https://github.com/Beneficial-AI-Foundation) Lean
projects.

This repository is in an exploratory, still unstable phase — expect interfaces
to move.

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
and the Mathlib-backed proofs on Linux and macOS for every push and pull
request — the equivalent of `pixi run prove`. It does **not** run the ROS 2
integration (`pixi run test`, the C++ shims, the comparisons with upstream
`twist_mux` and `nav2_collision_monitor`): that needs a full ROS 2 Jazzy install, which CI does not stand up.
Please run `pixi run test` locally before opening a PR that touches the node.

## Proof discipline

Correctness here comes from machine-checked proofs, so the sources must stay free
of proof escape hatches:

- **No `sorry`, `admit` or `native_decide`.** The theorems in `SRC/LEAN/PROOF/ROSlean/Mux/` and
  `SRC/LEAN/PROOF/ROSlean/CollisionMonitor/` are complete.
- The proofs rely only on Lean's three standard axioms — `propext`,
  `Classical.choice` and `Quot.sound`. Check with `#print axioms <theorem>` if
  you are unsure.
- The executable core (`SRC/LEAN/CODE/ROSleanCore/`) stays free of Mathlib, so building a
  ROS node never needs it; keep new runtime code there, new statements in
  `SRC/LEAN/SPEC/` and new proofs in `SRC/LEAN/PROOF/`
  ([`SRC/LEAN/README.md`](SRC/LEAN/README.md) says how the three fit together).
  After changing a primary spec, run `python3 scripts/specs_csv.py`.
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
