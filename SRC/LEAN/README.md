# The Lean sources

Three layers. Each may depend only on the ones above it.

| Directory | What it holds | Depends on |
| --- | --- | --- |
| `CODE/` | The implementation: the executable models of the two nodes and their C interface (library `ROSleanCore`). It uses neither Mathlib nor any proof, and no proof is linked into a node. | nothing |
| `SPEC/` | What is proved, without the proofs: each spec is a Lean statement (a `def … : Prop`) with a description in English (library `ROSleanSpec`). | `CODE` (and Mathlib, for the real numbers) |
| `PROOF/` | Everything that exists only to prove the specs (library `ROSlean`). | `CODE`, `SPEC` |

This folder is the Lake project (`lakefile.toml`, `lake-manifest.json`,
`lean-toolchain`), and the three layers are its libraries. `lake build` here
builds everything and so checks every proof. The one exception is the VeriApps
Challenge (`SPEC/Challenge.lean`, `SPEC/Challenge/`, below), which is not a
module of this project.

The ROS nodes do not build `CODE` from here, because this project requires
Mathlib. [`ros/roslean_core/lean`](../../ros/roslean_core/lean) is a small Lake
project outside this folder whose only library has `CODE` as its source
directory. It is kept outside because VeriLib, which certifies the specs, reads
only `SRC/LEAN` and accepts no second `lakefile` in it.

The modules of `SPEC` and `PROOF` start with their folder (`SPEC.DEFS.Mux.Trace`,
`SPEC.MainSpecs.Correctness.TwistMux`, `PROOF.ROSlean.Mux.Basic`,
`import PROOF.ROSlean.Verified`); those of `CODE` do not (`ROSleanCore.Mux`). The
namespaces do not include the folder (`ROSlean.Mux.Spec.forwarding_rule`).

This folder is the Lean project, not the repository root: run `lake` here, and
open this folder (or a file in it) in an editor, so that the Lean server finds
`lean-toolchain` and `lakefile.toml`. A `.lake` folder at the repository root or
in `CODE/` is left over from an older layout and can be deleted.

## SPEC

| Path | Contents |
| --- | --- |
| `MainSpecs/<category>/<topic>.lean` | The **main specs**, 20 of them: the statements a reader should care about, and the claims a certificate lists. Each is preceded by `/-- MAIN SPEC: …`, a description meant for someone who does not program. The categories are `Security`, `Privacy` (both empty; their `README.md` says why), `Stability` (broken input never causes misbehaviour) and `Correctness`. |
| `OtherSpecs/<category>/<topic>.lean` | The **other specs**, 44 of them, marked `/-- OTHER SPEC: …`: proved statements that are more technical, or follow closely from the main ones. |
| `OtherSpecs/Supporting/` | The **supporting specs**, 179 of them, marked `/-- SUPPORTING SPEC. …`: statements that the proof of some other spec relies on, like lemmas behind a theorem. Nothing here needs to be read to know what the software guarantees. |
| `DEFS/` | Definitions that the statements use and that are not part of the implementation (for example "the scan in force after these events"). |
| [`SPEC_NOTES.md`](SPEC/SPEC_NOTES.md) | Notes on the main specs for readers who want to dig deeper: how each reaches the running program, which other spec pins down each word, related specs, and what is not covered. Written by hand; nothing checks it. |
| `dependencies.json`, `DEPENDENCY_GRAPH.md`, `.dot` | Which spec's proof uses which other spec. `scripts/SpecGraph.lean` writes the first from the compiled proofs; the other two are its readable forms. |
| `ROSleanSpec.lean` | Imports all of the above. The order of its `MainSpecs` imports is the reading order. |
| `Challenge.lean`, `Challenge/<category>/<topic>.lean` | The **VeriApps Challenge**: each main spec once more, as `theorem X.Proved.name : X.Spec.name := sorry` under its description. These are the claims VeriLib checks against the proofs in `PROOF` and states on the certificate; the `sorry` stands for the proof it looks up. Written by `python3 scripts/challenge.py` from `MainSpecs`, not by hand. Not a module of this project, so `lake build` does not build it and nothing imports it. |

The Challenge files import the files of `MainSpecs` instead of copying the
definitions: the statements speak of the implementation itself (`step`, the
exported functions), so a copy would be a second implementation to keep equal.
No module they import contains a proof of a claim. The certificate names these
imports in a warning.

A main spec often merges several closely related theorems into one
statement (a conjunction), so that the list stays readable: 20 main specs
cover 45 theorems, and the 44 other specs another 159.

## PROOF

`ROSlean/Mux/` and `ROSlean/CollisionMonitor/` hold the theorems and their
proofs. `ROSlean/Verified/` ties them to the specs, in the same folders as
`SPEC` (`MainSpecs/`, `OtherSpecs/`, `OtherSpecs/Supporting/`): for every spec
`X.Spec.name` there is a theorem `X.Proved.name : X.Spec.name`, so a spec whose
statement no longer matches what is proved fails the build.

## Adding or changing a spec

1. State it in a file under `SPEC/MainSpecs/<category>/` as
   `def name : Prop := …` in a namespace ending in `.Spec`, with a
   `/-- MAIN SPEC: … -/` comment (or under `SPEC/OtherSpecs/<category>/`, with
   `/-- OTHER SPEC: … -/`).
2. Prove it in the matching file under `PROOF/ROSlean/Verified/`.
3. In this folder:

       lake build
       lake env lean --run ../../scripts/SpecGraph.lean   # the spec graph, SPEC/dependencies.json
       python3 ../../scripts/check_axioms.py              # axioms of every spec's proof
       python3 ../../scripts/challenge.py                 # the Challenge

CI runs these on every pull request and every push to `main`, and fails if
`SPEC/dependencies.json` or the Challenge is not what the scripts write.
