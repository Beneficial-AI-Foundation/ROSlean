#!/usr/bin/env bash
# Checks the Lean proofs, then builds the ROS packages and the browser
# playground from the same Lean core. Run from anywhere:
#
#     scripts/build_all.sh [--test] [--skip-ros] [--skip-playground]
#
#   1. Lean     builds the executable core (SRC/LEAN/CODE), then the specs and
#               every proof of them (`lake build ROSlean`), and checks that
#               specs.csv and the VeriApps Challenge match the specs.
#   2. ROS      `pixi run build` (colcon). With --test also `pixi run test-quick`.
#   3. Playground  rebuilds site/playground/roslean_core.{js,wasm} if an
#               Emscripten SDK is active (emcc on PATH); otherwise only checks
#               that the committed files still belong to this tree.
#
# Needs: elan (lake, lean); for step 2 pixi; for a playground rebuild emcc,
# em++ and git. Environment:
#   WORK   scratch directory outside the repository for the playground build
#          (default: ${TMPDIR:-/tmp}/roslean-playground)
#
# Stops at the first step that fails, so the ROS packages and the playground
# are never built from a core whose proofs do not check.
set -euo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

run_tests=0; do_ros=1; do_playground=1
for arg in "$@"; do
  case "$arg" in
    --test) run_tests=1 ;;
    --skip-ros) do_ros=0 ;;
    --skip-playground) do_playground=0 ;;
    -h|--help) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

step() { printf '\n== %s\n' "$*"; }
need() { command -v "$1" >/dev/null 2>&1 || { echo "$1 not found on PATH ($2)" >&2; exit 1; }; }

# --- 1. Lean: the core, the specs, the proofs ---------------------------
need lake "install elan: https://lean-lang.org/install"
step "Lean core (SRC/LEAN/CODE)"
(cd SRC/LEAN/CODE && lake build)
step "Mathlib build cache"
(cd SRC/LEAN && lake exe cache get)
step "Specs and proofs (lake build ROSlean in SRC/LEAN)"
(cd SRC/LEAN && lake build ROSlean)
step "specs.csv matches the specs"
python3 scripts/specs_csv.py --check
step "The VeriApps Challenge (SRC/LEAN/SPEC/Challenge.lean) matches the specs"
python3 scripts/challenge.py --check && echo ok
step "Spec graph (SRC/LEAN/SPEC/dependencies.json) is up to date"
(cd SRC/LEAN && lake env lean --run ../../scripts/SpecGraph.lean >/dev/null && git diff --exit-code -- SPEC/dependencies.json) && echo ok
step "Proofs of the specs in specs.csv use only the standard axioms"
(cd SRC/LEAN && python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean)
step "Proofs of the further specs (SPEC/FURTHER_SPECS) use only the standard axioms"
further_csv="$(mktemp)"
python3 scripts/specs_csv.py --further "$further_csv"
(cd SRC/LEAN && python3 ../../scripts/check_axioms.py "$further_csv" ROSlean PROOF.ROSlean)
rm -f "$further_csv"
step "Version numbers agree"
bash scripts/check_version.sh >/dev/null && echo ok
step "veriapps-build.toml agrees with the Lake project"
python3 scripts/check_veriapps.py

# --- 2. ROS packages ----------------------------------------------------
if [ "$do_ros" = 1 ]; then
  need pixi "https://pixi.sh"
  # A build directory made before the core moved to SRC/LEAN/CODE remembers
  # the old path and cannot be reconfigured in place.
  cache=build/roslean_core/CMakeCache.txt
  if [ -f "$cache" ] && ! grep -q "^ROSLEAN_ROOT:PATH=$ROOT/SRC/LEAN/CODE\$" "$cache"; then
    step "Removing a roslean_core build made for another core path"
    rm -rf build/roslean_core install/roslean_core
  fi
  step "ROS packages (pixi run build)"
  pixi run build
  if [ "$run_tests" = 1 ]; then
    step "ROS tests (pixi run test-quick)"
    pixi run test-quick
  fi
fi

# --- 3. Playground ------------------------------------------------------
if [ "$do_playground" = 1 ]; then
  if command -v emcc >/dev/null 2>&1 && command -v em++ >/dev/null 2>&1; then
    step "Playground (site/playground/tools/build.sh)"
    WORK=${WORK:-${TMPDIR:-/tmp}/roslean-playground} site/playground/tools/build.sh
  else
    step "Playground: emcc not on PATH, not rebuilt; checking the committed files"
    echo "(to rebuild: source <emsdk>/emsdk_env.sh and run this script again)"
  fi
  sh site/playground/tools/check_fresh.sh --lake
fi

step "Done"
