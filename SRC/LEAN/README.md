# The Lean sources

Three layers. Each may depend only on the ones above it.

| Directory | What it holds | Depends on |
| --- | --- | --- |
| `CODE/` | The implementation: the executable models of the two nodes and their C interface (`ROSleanCore`). A lake package of its own, so that building a ROS node needs neither Mathlib nor any proof, and no proof is linked into a node. | nothing |
| `SPEC/` | What is proved, without the proofs: each spec is a Lean statement (a `def … : Prop`) with a description in English. | `CODE` (and Mathlib, for the real numbers) |
| `PROOF/` | Everything that exists only to prove the specs (the library `ROSlean`). | `CODE`, `SPEC` |

This folder is the Lake project (`lakefile.toml`, `lake-manifest.json`,
`lean-toolchain`). `SPEC` and `PROOF` are two of its libraries, `ROSleanSpec`
and `ROSlean`; `CODE` is a package of its own that it requires by path.
`lake build` here builds everything and so checks every proof. The one
exception is the VeriApps Challenge (`SPEC/Challenge.lean`, `SPEC/Challenge/`,
below), which is not a module of this project.

There is no `srcDir`: module `A.B` is the file `A/B.lean` in this folder, so
the modules of `SPEC` and `PROOF` start with their folder (`SPEC.DEFS.Mux.Trace`,
`SPEC.SPECS_FOR_HUMANS.Correctness.TwistMux`, `PROOF.ROSlean.Mux.Basic`,
`import PROOF.ROSlean.Verified`). The namespaces do not include the folder
(`ROSlean.Mux.Spec.forwarding_rule`). VeriLib, which certifies the specs,
reads the project this way.

From this folder, after `lake build`:

    lake env lean --run ../../scripts/SpecGraph.lean   # the spec graph, SPEC/dependencies.json
    python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean   # axioms of the specs.csv proofs

CI runs both on every pull request and every push to `main` (and the axiom
check a second time, on the further specs, which are not in `specs.csv`), and fails if `SPEC/dependencies.json` is not what
the first one writes. `python3 scripts/check_veriapps.py` (at the repository
root) fails if `veriapps-build.toml` no longer matches this project's version,
toolchain or `lake-manifest.json`; the release workflow runs it.

This folder is the Lean project, not the repository root: run `lake` here, and
open this folder (or a file in it) in an editor, so that the Lean server finds
`lean-toolchain` and `lakefile.toml`. A `.lake` folder at the repository root
is left over from before the project moved here and can be deleted.

## SPEC

| Path | Contents |
| --- | --- |
| `SPECS_FOR_HUMANS/<category>/<topic>.lean` | The **primary specs**: the statements a reader should care about. Each is preceded by `/-- PRIMARY SPEC: …`, a description meant for someone who does not program. The categories are `Security`, `Privacy` (both empty; their `README.md` says why), `Stability` (broken input never causes misbehaviour) and `Correctness`. |
| `FURTHER_SPECS/<category>/<topic>.lean` | The **further specs**: proved statements that were primary specs and were moved out (37 on 2026-12-11, four more on 2026-12-13, one on 2026-12-14), and two that were parts of primary specs so that the list for humans holds only the most important ones. Each is preceded by `/-- FURTHER SPEC: …`. They are not in `specs.csv`. [`FURTHER_SPECS/README.md`](SPEC/FURTHER_SPECS/README.md) records where each one stood. |
| `SECONDARY_SPECS/` | The **secondary specs**: proved statements that the proof of some other spec relies on, like lemmas behind a theorem. Nothing here needs to be read to know what the software guarantees. |
| `DEFS/` | Definitions that the statements use and that are not part of the implementation (for example "the scan in force after these events"). |
| [`SPEC_NOTES.md`](SPEC/SPEC_NOTES.md) | Notes on the primary specs for readers who want to dig deeper: how each reaches the running program, which other spec pins down each word, related further and secondary specs, and what is not covered. Written by hand; nothing checks it. |
| `DEPENDENCY_GRAPH.md`, `.dot` | Which spec's proof uses which other spec. A spec in `SPECS_FOR_HUMANS` is primary, whether or not another spec uses it (one that is used is *promoted*, below). |
| `ROSleanSpec.lean` | Imports all of the above. The order of its `SPECS_FOR_HUMANS` imports is the reading order. |
| `Challenge.lean`, `Challenge/<category>/<topic>.lean` | The **VeriApps Challenge**: each primary spec once more, as `theorem X.Proved.name : X.Spec.name := sorry` under its description. These are the claims VeriLib checks against the proofs in `PROOF` when it certifies the project; the `sorry` stands for the proof it looks up. Written by `python3 scripts/challenge.py`, not by hand. Not a module of this project (the globs in `lakefile.toml` leave it out), so `lake build` does not build it and nothing imports it. |

[`specs.csv`](../../specs.csv) at the repository root lists the primary specs
as a table. It is written from the Lean files by `python3 scripts/specs_csv.py`;
change a description in the Lean file and run the script, not the other way
round. The Challenge is written from the same comments by
`python3 scripts/challenge.py`, so run both (each has `--check`, which fails if
its output is out of date; CI runs both checks).

A primary spec often merges several closely related theorems into one
statement (a conjunction), so that the list stays readable: 20 primary specs
cover 45 theorems, and the 44 further specs another 159.

Four of the primary specs are *promoted*: the proofs of other specs use
them, so by the dependency graph alone they would be secondary. Two speak of
a single message in an arbitrary situation (`stop_for_one_command`,
`non_numeric_command_is_dropped`); they are
kept with the primary specs because they are the simplest statements of what
happens to one message.
The other two are the twist mux's rule and its link to the running program
(`forwarding_rule`, `running_program_follows_the_rule`), which the proofs of
`emergency_lock_blocks_everything` and of the further spec
`out_of_range_settings_behavior` use.
`DEPENDENCY_GRAPH.md` marks them.

## PROOF

`ROSlean/Mux/` and `ROSlean/CollisionMonitor/` hold the theorems and their
proofs. `ROSlean/Verified/` ties them to the specs (the further specs under
`Verified/Further/`, the secondary ones under `Verified/Secondary/`): for every spec `X.Spec.name`
there is a theorem `X.Proved.name : X.Spec.name`, so a spec whose statement no
longer matches what is proved fails the build.

## Adding or changing a spec

1. State it in a file under `SPEC/SPECS_FOR_HUMANS/<category>/` as
   `def name : Prop := …` in a namespace ending in `.Spec`, with a
   `/-- PRIMARY SPEC: … -/` comment.
2. Prove it in the matching file under `PROOF/ROSlean/Verified/<category>/`.
3. Run `lake build` in this folder, then `python3 scripts/specs_csv.py` and
   `python3 scripts/challenge.py` at the repository root.
