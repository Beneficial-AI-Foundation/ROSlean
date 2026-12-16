# Review request: Lean 4 specifications for a translated program

## Context
I translated a program from ROS 2 packages `twist_mux` and `collision_monitor` to Lean 4 and wrote specifications
(theorem statements and supporting definitions) for it. I need to know whether the
specs actually say what I intend, because a proof of a wrong spec is worthless and
spec errors are easy to miss. Treat the specs as unverified claims, not as ground truth.

In this repository, you can find the info on (start with README.md)
- Original source
- Lean translation
- Specs and proofs
- Lean / Mathlib versions

The intended behavior is to follow what is implemented in the upstream packages. You can find more details about it
in `.dev/collision_monitor/SPEC.md` and `.dev/twist_mux/SPEC.md`.


Your job is to find every way these specs could be proved while the program is still
wrong, unsafe, or different from the original. Do not edit my files; put proposed
changes in the report. Work in the phases below, in order.

## Phase 1: Mechanical ground truth
Build the project and record the result. Then, for every spec theorem:
- Run `#print axioms` and list anything beyond `propext`, `Classical.choice`,
  `Quot.sound`. Flag `sorryAx`, `Lean.ofReduceBool` (from `native_decide`), and any
  user-declared `axiom`.
- Search for `sorry`, `admit`, `axiom`, `unsafe`, `partial`, `opaque`,
  `@[implemented_by]`, `@[extern]`, `@[csimp]`, `native_decide`, and `decreasing_by`
  blocks. For each, say whether the proved statement is about the code that actually
  runs or about a different model of it.
- Check `autoImplicit`. If it is on, look for misspelled identifiers in theorem
  statements that silently became universally quantified variables.
- Run `#check` on each theorem and read the fully elaborated statement, with
  `set_option pp.all true` or `pp.coercions`/`pp.explicit` where coercions, instances
  or implicit arguments could hide meaning. Report what is actually stated, including
  hypotheses pulled in from `variable` declarations.

## Phase 2: Term-by-term reading
Go through every top-level spec (ones in `SPECS_FOR_HUMANS`), one at a time. For each one give:
1. A plain-language restatement of exactly what it claims, no more.
2. Each quantifier, hypothesis and conclusion term: what it constrains and what it
   leaves free.
3. Each definition the statement depends on, unfolded until it reaches primitives.
   A spec is only as good as the predicates it is written in (`Sorted`, `Valid`,
   `WellFormed`, and so on); check those definitions as carefully as the theorems.
4. The gap between this restatement and my intended behavior above.

## Phase 3: Logical consistency and strength
For each spec, test the following and show the Lean code you used:
- **Vacuity.** Are the hypotheses jointly satisfiable? Construct a concrete witness
  that satisfies all of them, or try to derive `False` from them. Check whether any
  precondition excludes the inputs that matter.
- **Triviality.** Is the conclusion true of any function at all (e.g. `∃` satisfied by
  a default value, a conclusion that restates a hypothesis, an `Option`/`Except` spec
  that says nothing on the error branch)?
- **Mutation test.** Write at least three deliberately wrong implementations per
  function (returns a constant, off-by-one, drops an element, ignores an error,
  swaps a comparison) and check whether the specs still hold for them. Every mutant
  that survives is an underspecification finding.
- **Completeness.** Do the specs together determine the output uniquely where they
  should? If not, exhibit two different functions satisfying all of them.
- **Mutual consistency.** Do any two specs contradict each other, or does one make
  another redundant?
- **Missing properties.** List properties a reader would expect that nothing states:
  round-trip, idempotence, invariant preservation, monotonicity, length or size
  bounds, behavior on empty/maximal/malformed input, termination, error behavior.

## Phase 4: Translation fidelity
Compare the Lean code to the original line by line and report every semantic
difference, whether or not a spec covers it. Check at least:
- Integer semantics: `Nat` subtraction truncating at zero, `x / 0 = 0` and `x % 0 = x`,
  `Int` division rounding, fixed-width wraparound (`UInt8`..`UInt64`, `Fin`) versus
  the source language's overflow behavior (undefined, trapping, wrapping, bignum).
- Indexing: `arr[i]!`, `get!`, `getD`, `[i]?` returning defaults where the source
  would throw, crash, or read out of bounds.
- Strings and bytes: UTF-8 `String`/`Char` versus source encoding, byte versus
  code-point indices.
- Floats: NaN, signed zero, rounding, non-reflexive equality.
- Control and effects: exceptions, early returns, mutation and aliasing, evaluation
  order, laziness, I/O, global state, concurrency, nondeterminism.
- Termination: where `partial`, fuel parameters or well-founded recursion changed
  behavior on inputs where the original loops or recurses deeply.
- Anything in the original that the translation dropped, stubbed out, or generalized.
Where practical, run both versions on shared test inputs, including edge cases, and
report differences.

## Phase 5: Adversarial security and safety review
Assume an attacker controls every input and has read the specs. Report:
- Inputs outside the specs' preconditions that the code still accepts, and what
  happens on them.
- Properties relevant to this kind of program that are absent: memory and bounds
  safety, input validation, canonical encodings and parser differentials, resource
  bounds (time, stack, allocation), secret-dependent behavior, injection, state
  machine violations, fail-open error handling.
- The trusted base: what must be believed without proof (Lean kernel, compiler,
  `extern` functions, the runtime, the translation itself, the spec predicates).
- The single most damaging bug that could exist in the implementation while every
  current theorem remains true. Write it out as code.

## Phase 6: Comparison with existing work
Search the web for authoritative descriptions of this kind of program and for prior
formalizations: standards and RFCs, reference implementations, textbook definitions,
Mathlib/Batteries/Std, and verified versions in Lean, Coq/Rocq, Isabelle, F*, Dafny,
or similar. For each source, state which properties it specifies that mine do not,
where my statements differ from its, and whether the difference is a defect or a
legitimate design choice. Cite every source with a link. Say so plainly if you find
nothing comparable; do not invent references.

## Phase 7: Steel-man each finding
For every finding from phases 1-6, write the strongest argument that the spec is
correct as written and the finding is wrong or unimportant (intended precondition,
property enforced elsewhere, deliberate abstraction, standard practice). Then rule:
does the finding survive? Drop the ones that do not, and say which were dropped and
why. Do not soften the ones that survive.

## Phase 8: Overhaul
Propose a revised spec set as Lean code. Each new or changed statement must
type-check; say whether you also proved it, left it as `sorry`, or found it false.
Rerun the Phase 3 mutants against the revised specs and report which now fail.
Order the changes by how much risk each removes.
If needed, suggest dropping some specs.

## Report format
1. Verdict in one paragraph: what the current specs do and do not guarantee.
2. Findings table: ID, severity (critical / high / medium / low), spec or line
   affected, one-line description, evidence type.
3. Detail per finding: the claim, the evidence (Lean snippet, counterexample, mutant,
   or citation), the steel-man, the ruling, the fix.
4. Revised specs.
5. What you could not check and why.

## Rules of evidence
- Label every claim as **machine-checked** (you compiled or ran it and show the
  output), **demonstrated** (concrete counterexample or witness given), or
  **argued** (reasoning only). Never present an argued claim as checked.
- If you cannot build the project or run Lean, say so at the top and mark everything
  accordingly.
- Prefer a counterexample to an opinion. A finding without evidence goes in a separate
  "suspicions" list.
- No praise, no summary of what the code does beyond what the phases ask for, and no
  findings padded to fill a category. "Nothing found" is an acceptable result for a
  phase if you show what you tried.
- If my stated intended behavior is itself ambiguous or contradictory, list the
  questions for me before Phase 2 and proceed under your stated best reading.
