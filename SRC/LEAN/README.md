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
`lake build` here builds everything and so checks every proof.

There is no `srcDir`: module `A.B` is the file `A/B.lean` in this folder, so
the modules of `SPEC` and `PROOF` start with their folder (`SPEC.DEFS.Mux.Trace`,
`SPEC.SPECS_FOR_HUMANS.Correctness.TwistMux`, `PROOF.ROSlean.Mux.Basic`,
`import PROOF.ROSlean.Verified`). The namespaces do not include the folder
(`ROSlean.Mux.Spec.forwarding_rule`). VeriLib, which certifies the specs,
reads the project this way.

From this folder, after `lake build`:

    lake env lean --run ../../scripts/SpecGraph.lean   # the spec graph, SPEC/dependencies.json
    python3 ../../scripts/check_axioms.py ../../specs.csv ROSlean PROOF.ROSlean   # axioms of the specs.csv proofs

CI runs both on every push, and fails if `SPEC/dependencies.json` is not what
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
| `SECONDARY_SPECS/` | The **secondary specs**: proved statements that the proof of some other spec relies on, like lemmas behind a theorem. Nothing here needs to be read to know what the software guarantees. |
| `DEFS/` | Definitions that the statements use and that are not part of the implementation (for example "the scan in force after these events"). |
| `DEPENDENCY_GRAPH.md`, `.dot` | Which spec's proof uses which other spec. A spec that no other spec uses is primary; so are the promoted ones (below). |
| `ROSleanSpec.lean` | Imports all of the above. The order of its `SPECS_FOR_HUMANS` imports is the reading order. |

[`specs.csv`](../../specs.csv) at the repository root lists the primary specs
as a table. It is written from the Lean files by `python3 scripts/specs_csv.py`;
change a description in the Lean file and run the script, not the other way
round.

A primary spec often merges several closely related theorems into one
statement (a conjunction), so that the list stays readable: 59 primary specs
cover 193 theorems.

Nine of the primary specs are *promoted*: the proofs of other specs use
them, so by the dependency graph alone they would be secondary. Seven speak of
a single message in an arbitrary situation (among them
`scan_changes_only_the_stored_scan` and `after_the_clock_returns`); they are
kept with the primary specs because they are the simplest statements of what
happens to one message.
The other two are the twist mux's rule and its link to the running program
(`forwarding_rule`, `running_program_follows_the_rule`), which the proofs of
`out_of_range_settings_behavior` and `emergency_lock_blocks_everything` use.
`DEPENDENCY_GRAPH.md` marks them.

## PROOF

`ROSlean/Mux/` and `ROSlean/CollisionMonitor/` hold the theorems and their
proofs. `ROSlean/Verified/` ties them to the specs: for every spec `X.Spec.name`
there is a theorem `X.Proved.name : X.Spec.name`, so a spec whose statement no
longer matches what is proved fails the build.

## Adding or changing a spec

1. State it in a file under `SPEC/SPECS_FOR_HUMANS/<category>/` as
   `def name : Prop := …` in a namespace ending in `.Spec`, with a
   `/-- PRIMARY SPEC: … -/` comment.
2. Prove it in the matching file under `PROOF/ROSlean/Verified/<category>/`.
3. Run `lake build` in this folder and `python3 scripts/specs_csv.py` at the
   repository root.
