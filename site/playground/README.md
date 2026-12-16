# Playground

`index.html` is a page of the project site: a small simulated robot in the
browser, with the decisions of `twist_mux` and of the collision monitor made
by the Lean code of `SRC/LEAN/CODE/`, compiled to WebAssembly.

Pages publishes `site/` as it is, with no build step, so everything the page
loads is committed here.

| File | What it is |
| --- | --- |
| `roslean_core.wasm`, `roslean_core.js` | The Lean core and Lean's runtime, and beside them the C++ simulation behind the `approach` action, built by `tools/build.sh`. Generated; do not edit |
| `roslean_core.manifest` | What the two files were built from, as hashes |
| `shim.js` | The counterpart of the C++ wrappers and of the parts of the nodes around the core: configure, hand over events, carry out the answers. Computes the scan's points and the multiplication of a slowdown or an approach in floating point, and asks the compiled simulation for the claim of an approach zone. Decides nothing |
| `sim.js` | The toy world: robot, lidar, boxes, planner, joystick, base watchdog, the two wirings and the two sets of zones. No DOM |
| `playground.js`, `playground.css`, `index.html` | The page |
| `tools/` | Build, staleness check, equivalence check, tests; `tools/approach_entry.cpp`, the C entry point around the node's `approach.hpp` |

## What is the Lean code and what is not

Lean, through the C interface of `ros/roslean_core/include/roslean_core/ffi.h`
(the same exported functions the ROS nodes call):

- the mux: `roslean_mux_builder_*`, `roslean_mux_new`, `roslean_mux_on_input`,
  `roslean_mux_on_lock`, `roslean_mux_forward`;
- the monitor: `roslean_cm_builder_*`, `roslean_cm_new`, `roslean_cm_ok`,
  `roslean_cm_on_lifecycle`, `roslean_cm_on_scan`, `roslean_cm_cmd_plan`,
  `roslean_cm_on_cmd` and the five `roslean_cm_out_*` queries.

Both are configured with the values of the Gazebo demo
(`ros/roslean_demos/gazebo/mux/gazebo.yaml`, `gazebo/monitor/monitor.yaml`),
written out again in `sim.js` (`PARAMS`); the page does not read the YAML
files.

The page starts with one **approach zone** ("Which zones the monitor has"):
the action of Nav2's default configuration, with the two times of
`nav2_bringup`'s `nav2_params.yaml` (1.2 s and 0.1 s). The other choice is
the stop zone and the slowdown zone of `monitor.yaml`. Its shape, a square of 0.28 m around
the toy robot, is the page's own and comes from no parameter file of the
project.

Not Lean, and not verified:

- `shim.js`, which plays the part of the C++ shim: the points of a scan in
  the base frame, the three multiplications of a slowdown or an approach,
  which answer means "publish nothing". Here `cos` and `sin` are
  JavaScript's, not the C library's.
- **The simulation behind an approach zone** (the time before a predicted
  collision, handed to the core with each command as the zone's *claim*;
  it is trusted: `docs/collision_monitor/differences.md`, "What is trusted").
  It is not written again in JavaScript: `tools/approach_entry.cpp` includes
  the node's own header,
  `ros/roslean_collision_monitor/include/roslean_collision_monitor/approach.hpp`,
  unchanged, and `build.sh` compiles it into the same `.wasm`, behind
  `roslean_pg_approach_claim` and `roslean_pg_approach_times_usable`. It is
  C++, in the same file as the Lean code, and no theorem is about it. Its
  `cos` and `sin` are those of Emscripten's C library. What Lean proves
  about a claim does not depend on it: points inside the zone's shape give
  zero whatever the claim, a claim that is not a number in [0, 1] counts as
  zero, and no claim gives a ratio above 1.
- The whole of `sim.js`, and the page.

The theorems of the project are about the Lean functions. Nothing is proved
about this page, about the WebAssembly build, or about Emscripten.

## Rebuilding

Needed: elan (the toolchain of `ros/roslean_core/lean/lean-toolchain`), an activated
[Emscripten SDK](https://emscripten.org/docs/getting_started/downloads.html),
git, and a scratch directory outside the repository. The script clones
Lean's sources at the toolchain's commit and libuv at the tag Lean's build
names into the scratch directory unless `LEAN4_SRC` and `LIBUV_SRC` point to
checkouts.

```sh
source <emsdk>/emsdk_env.sh
WORK=/path/to/scratch site/playground/tools/build.sh      # about half a minute after the clones
site/playground/tools/check_fresh.sh --lake               # the artefacts belong to this tree
WORK=/path/to/scratch site/playground/tools/equiv/run.sh  # native and wasm give the same answers
WORK=/path/to/scratch site/playground/tools/test/claims.sh # the simulation: wasm and host give the same claims
node site/playground/tools/test/run_node.mjs              # the scripted scenario on the page's logic
```

Rebuild whenever `SRC/LEAN/CODE/`, the toolchain, `ros/roslean_core/src/runtime.c`, `ffi.h`,
`approach.hpp`, `tools/approach_entry.cpp` or the build scripts change. `tools/check_fresh.sh` fails if the committed files
are stale: without arguments it compares the hashes of the Lean sources, of
the glue and of the two artefacts with the manifest and needs no toolchain;
with `--lake` it also builds the core (in `ros/roslean_core/lean/`) and compares the generated C. It is not
wired into CI.

Built here with Lean 4.37.0-rc1, Emscripten 7.0.1 and libuv v1.53.0 on macOS
arm64. Two builds on that machine gave byte-identical files (checked for the
build of 2026-11; the build of 2026-12-01, with the approach action, was
made once). Not tried: any other host, any other Emscripten version.

`build.sh` compiles every `.c` under `ros/roslean_core/lean/.lake/build/ir/`. A file left
there by a module that no longer exists (a build directory carried over
from an older checkout) makes the link fail with duplicate symbols, and
makes `check_fresh.sh --lake` hash a file that is not part of the core:
remove it, or build `ros/roslean_core/lean/` from a clean `.lake`.

### How the build is put together

Lean compiles to C. `lake build` writes the C of the core to
`ros/roslean_core/lean/.lake/build/ir/`; the ROS package compiles those files and links them
with the runtime and standard library that the toolchain ships for the host.
For the browser, runtime and standard library have to be compiled as well:

- **No ready-made WebAssembly build.** The release of Lean 4.37.0-rc1 has
  assets for Linux, macOS and Windows only, and the toolchain directory has
  no WebAssembly libraries.
- **`Init` (Lean's standard library).** The toolchain ships its sources.
  `build.sh` compiles all 678 modules to C with the toolchain's own `lean -c`
  and the options of Lean's build (17 s). The result is byte for byte the C
  in `stage0/stdlib/Init` of Lean's repository at that commit; the script
  counts the identical files and records the number in the manifest. All of
  `Init` is compiled because the core's initialiser calls `initialize_Init`;
  the linker drops what is unreachable.
- **The runtime** (`src/runtime/*.cpp` of Lean's repository) is compiled with
  `-DLEAN_EMSCRIPTEN`, without `LEAN_MULTI_THREAD` (a page on GitHub Pages
  cannot use shared memory), without `LEAN_USE_GMP` (Lean's own big-number
  code is used) and without mimalloc (the C library's `malloc`).
- **Three accommodations, none of them a change to Lean's sources.** The
  build without threads does not compile as it stands at this version:
  `runtime/thread.h` uses `std::adopt_lock_t` without its header
  (`-include mutex`); `runtime/io.cpp` includes `<linux/fs.h>` and makes a
  Linux system call for one file operation (`tools/wasm_shim/linux/fs.h`
  makes that call fail; nothing here calls it); and the linked code reaches
  one function of libuv, `uv_strerror`, so libuv's `src/uv-common.c` is
  compiled, with empty stand-ins for three clean-up hooks
  (`tools/wasm_shim/uv_stubs.c`).
- **The approach simulation** (`tools/approach_entry.cpp`) is compiled with
  `em++ -O3 -DNDEBUG -ffp-contract=off`, the flags the ROS package gives the
  same header.
- **Link.** Exported: every function named in `ffi.h`, the two functions of
  `approach_entry.cpp`, `malloc`, `free`.
  8 MB of stack (Lean recurses over lists), growable memory, WebAssembly
  exceptions (the legacy form, Emscripten's default).

Size: `roslean_core.wasm` 1,459,292 bytes (257,574 with `gzip -9`, 188,260
with brotli 11); `roslean_core.js` 60,090 bytes (16,807 gzip). Whether Pages
compresses `.wasm` was not checked.

## The equivalence check

`tools/equiv/run.sh` generates seeded random calls of the C interface
(`gen_cases.mjs`), makes them on the native build (`native_driver.c`, linked
against the toolchain's own runtime with GMP and mimalloc) and on the
WebAssembly build under node (`run_wasm.mjs`), and compares the printed
answers byte for byte.

- Mux: random handles (priorities also negative and above 255; timeouts
  zero, negative, positive), input and lock events with indices also out of
  range, clock readings that also go backwards and lie around 2³¹, 2³², 2⁵³,
  2⁶³ and 2⁶⁴.
- Monitor: one scan source, one to three zones (polygons as in the demo,
  also circles and topic zones; stop, slowdown and approach), `min_points`,
  ratio, both timeouts, with ordinary values in half of the configurations
  and values the core must refuse in the rest; then lifecycle transitions,
  scans, shape messages and commands. Points are the page shim's or
  arbitrary doubles, including NaN, infinities and values within a fraction
  of a millimetre of a zone's edge. The claims a command carries are random
  patterns, not the simulation's: "no collision", numbers in [0, 1], and
  what the core must count as zero (above 1, negative, NaN, infinite, any 64
  bits), for one zone more or fewer than there are at times, or none. For
  small scans the reference definition (`roslean_cm_on_cmd_reference`) is
  run as well.

Result on macOS arm64 on 2026-12-01, seeds 1 to 4, 1,500 mux and 1,500
monitor configurations per seed: 617,661 calls, 520,878 answers, no
difference. Among the answers: 268,819 mux decisions; 6,000 configurations;
185,660 answers to scans and commands (33,578 pass, 5,857 slowdown, 24,467
approach, 12,027 stop by a zone, 31,198 stop for an invalid source, 12,259
withheld, 66,274 silent). `run.sh` prints these counts.

The longer run of the earlier build (`MUX=3000 CM=3000`, seeds 5 to 12:
2,469,626 calls, no difference) has not been repeated for this one.

### The simulation, browser against host

`tools/test/claims.sh` is a second, smaller check, of the C++ that is not
Lean: 20,000 random shapes (4, 8 or 16 vertices, or a circle), 1 to 40
points, commands with rotation and at times lateral velocity, `min_points` 1
to 3, three pairs of times. The claim `roslean_core.wasm` returns and the
claim the same header returns when compiled for the host with the ROS
package's flags are compared as bit patterns. Result on macOS arm64: 20,000
claims, identical (13,962 "no collision", 4,200 zero, 1,838 between). The
two builds use different `cos` and `sin`, so this is an observation about
these inputs, not a guarantee. It does not compare with upstream's binary;
the node's scenarios do that for the header.

What differs between the two builds, and was therefore worth checking:

- **Small integers.** Lean keeps a small `Nat` or `Int` inside the pointer:
  63 bits natively, 31 bits on 32-bit WebAssembly. Clock readings in
  nanoseconds and products of millimetres are above 2³¹, so in the browser
  they are heap-allocated big numbers and go through Lean's built-in
  big-number code, where the native build computes in a machine word (and
  uses GMP above 2⁶³). Same arithmetic, different code.
- **`size_t` and pointers** are 32 bits; the 64-bit arguments of the
  interface cross as JavaScript `BigInt`.
- **Allocator and threads.** `malloc` instead of mimalloc; one thread.

The check compares the two builds of the Lean code. It does not check the
JavaScript shim against the C++ shim; the two compute a scan's points with
different `cos` and `sin`. Nor does it run the approach simulation; that is
the next check.

## Tests of the page

- `tools/test/run_node.mjs`: the scripted scenario (`scenario.mjs`: free
  patrol; a box ahead gives slowdown, stop, silent; trapped or not under each
  wiring; box removed; lock engaged and released; joystick priority; then
  with the approach zone: free patrol with every claim "no collision"; a box
  ahead gives pass, approach with a ratio that equals the claim and falls to
  0, then silent, with the robot at rest short of the box; backing away
  passes; box removed) on `sim.js`, `shim.js` and the `.wasm` under node.
  35 checks.
- `tools/test/chrome.mjs <base URL> <output dir>`: the same scenario inside
  the page in headless Chrome, console errors, each state under both
  wirings with screenshots, the approach zone chosen on the page (pass,
  approach with its ratio and state, silent at the box, backing away), arrow
  keys with and without focus, 360 px width, requests and bytes. Serve `site/` first
  (`python3 -m http.server` in `site/`); the page does not load from
  `file://`.

Tried in headless Chrome 158 on macOS only. Firefox and Safari were not
tried. The page needs WebAssembly with exception handling and `BigInt`.

## Third-party code in the committed files

See `THIRD_PARTY.md`.
