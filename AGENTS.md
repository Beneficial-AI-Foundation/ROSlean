# Conventions for changes to this repository

These rules keep the repository in the VeriApps standard layout, so that VeriLib can check every
proof and certify the specs. Follow them in every change.

- Layout: SRC/LEAN is the Lake project with CODE (implementation), SPEC (statements) and PROOF
  (proofs). CODE imports neither SPEC nor PROOF; SPEC imports CODE only.
  - Here CODE (`SRC/LEAN/CODE`) is a Lake package of its own, `ROSleanCore`, without Mathlib,
    because the ROS build compiles it to C (`lake build ROSleanCore` in `SRC/LEAN/CODE`). Its
    module names are part of the C symbols the nodes link against; do not rename them.
  - SPEC and PROOF are the `lean_lib`s `SPEC` and `PROOF` of the root package in `SRC/LEAN`
    (Lean + Mathlib). SPEC may import CODE and Mathlib; definitions the statements need live in
    `SRC/LEAN/SPEC/ROSleanSpec/Definitions/`.
- Every guarantee is `def <name> : Prop` in SPEC with a `/--PRIMARY SPEC` or `/--SECONDARY SPEC`
  English description, and exactly one `theorem <name> : <Lib>Spec.<name>` in PROOF.
  - Here the spec is `ROSleanSpec.<Mux|CollisionMonitor>.<name>` and its proof
    `ROSleanProofs.<Mux|CollisionMonitor>.<name>` (in `SRC/LEAN/PROOF/ROSleanProofs/`), which is the
    theorem `ROSlean.<Mux|CollisionMonitor>.<name>` in `SRC/LEAN/PROOF/ROSlean/` under the spec's
    type. The spec repeats that theorem's statement word for word.
- PRIMARY = a root of the spec dependency graph (no other spec's proof uses it; isolated specs too):
  SRC/LEAN/SPEC/<Lib>Spec/SPECS_FOR_HUMANS/<Security|Privacy|Stability|Correctness>/<Group>.lean.
  SECONDARY = used by another spec's proof: SRC/LEAN/SPEC/<Lib>Spec/SECONDARY_SPECS/<Group>.lean.
  Regenerate the graph (SRC/TOOLS/SpecGraph.lean) after changing proofs, and reclassify:
  `cd SRC/LEAN && lake env lean --run ../TOOLS/SpecGraph.lean > SPEC/dependencies.json`.
- Each category folder has a README saying what is proved and what is not (open obligations).
- specs.csv at the repository root lists every PRIMARY spec (Folder, Topic, plain-language
  description, Lean name), ordered Security, Privacy, Stability, Correctness. The docstrings and
  specs.csv say the same thing. Regenerate it whenever specs change.
- Never weaken a statement to make it provable; never describe a guarantee as proved without a
  checked proof; no sorry/admit; only the axioms propext, Classical.choice, Quot.sound.
- veriapps-build.toml builds offline from pinned [[source]] files only; no URLs, no downloads.
