# Checklist for changing a spec

**The rule (user, 10 December 2026), which overrides everything below:**
whenever we say something is proven, it must be proven: a conjunct of a proved
Lean statement says it, at the same generality. And only say that something is
proven if the claim is actually needed: for a bare fact, ask what depends on
it, and state and prove that instead. Example: "no priority in use is above
255" matters only through its consequences (no lock blocks a source set to
255 or more; a source set above 255 does not outrank one set to 255), so
those are what `out_of_range_settings_behavior` states.

**Numeric helpers (user, 10 December 2026).** When a statement reads a stored
number through a helper of the program (sign, size, "not a number"), do not
add bit-level detail to the spec to remove the helper. Say in the docstring,
in a sentence starting "Read from the code, not proved:", which helpers the
claim relies on and what, if anything, is proved about them. (Earlier in the
same review `f32Value` and `what_a_valid_reading_is` were rewritten on the
bit pattern; the user had them reverted to the helper form with a
disclosure.)

**Three levels, do not mix them up.** (1) Stated by a primary spec. (2) Proved
in the proof library but stated by no spec (for example `isNaN_iff`). (3) Only
read from the code. Before writing "not proved" about a helper, search the
proof library for a theorem about it; if one exists, say "proved in the proof
library (name), not part of a primary spec".

Written after the review of the group 1 fix (review 2, `review-2-log.md`).
Go through it before committing any change to a primary spec.

## 1. Chain the statements on the same term

When two specs are meant to compose (settings → link to the program → rule),
the term one ends on must be literally the term the next starts from.

- Mistake made: `settings_are_kept_as_given_within_limits` pinned `(muxNew b).cfg`, while
  `running_program_follows_the_rule` speaks of `Config.ofRaw b.inputs b.locks`.
  Nothing said the two are equal, so a program that shows one configuration
  and runs with another satisfied every spec.
- Check: write the chain down as `A = B`, `B = C` and look for a step where
  the middle terms differ. A struct field (`.cfg`, `.st`, `.out`) is not "what
  the program runs with" unless a spec says the calls use it.
- Prefer one closed statement over a chain: state the link spec directly on
  the raw inputs with the explicit value as the rule's argument.

## 2. When dropping part of a proposed replacement, say what it was for

If a review proposes conjuncts and the fix takes only some, find the mutant
each dropped conjunct kills before dropping it, and record the reason in the
log.

## 3. A docstring may not promise more than its Lean

- Never change only the English of a spec to add a promise. If the sentence
  is new, a conjunct must carry it. A cross-reference in brackets conjoins
  nothing.
- Read each docstring sentence and point to the conjunct that states it, at
  the same generality: same quantifiers, same number of sources, locks or
  zones, same history ("latest message" is not "no message ever").
- If the Lean covers a special case, the English names the special case.
- After stating a spec, list every program function left in the statement.
  Each needs its own description in a primary spec, or a pointer in the
  docstring to the spec that says what is proved about it. "A later review
  group covers it" is not a pointer.
- A pointer must deliver. Open the spec pointed to and check that it states
  the property about the same function, not a similar one (`vertexMm` is not
  `vertexPointMm`).
- A number in the English must be a number in the Lean, not the value of a
  program constant.
- When a sentence has no conjunct, first ask whether the sentence is needed
  under this spec's name and is not already said by another spec. If not, cut
  the sentence; do not prove it just because it was there.

## 4. State hypotheses the way the Lean has them

If the Lean needs a side condition (for example "below 255", because of the
cap), the English says it ("after the cap").

## 5. Name every unproved step on the path

A caveat such as "done by the C++ node and not proved" lists all such steps
on the path the sentence describes, not only the one that prompted it. For
settings: reading, ordering and unit conversion (seconds to nanoseconds).
"To the nanosecond" is about the integer handed over, not the user's value.

## 6. Do not keep conjuncts that only restate the code's helpers

Once a closed statement exists, conjuncts phrased with the code's own helpers
(`handleOfRaw`, `Handle.clamp`) are redundant. Remove them or say why they
stay.

## 7. Test the fix with a coordinated mutant, not only one-line ones

Ask: could the code keep two copies of something (a shown value and a used
value) and satisfy every statement? If yes, the chain has a gap (point 1).

## 8. Write the docstring as: properties, then where to check, then what is not proved

(User feedback on `settings_are_kept_as_given_within_limits`, group 1.)

- Name each property the spec proves explicitly, one sentence each, numbered
  if there are several. Do not leave them implicit in a phrase such as "the
  configuration those calls stand for".
- When the Lean states a property through a spec-side definition (`configOf`,
  `sourcesOf`), name the definition and say which file it is in, so a reader
  can check it there.
- A property that holds only because a spec-side definition is written a
  certain way is not proved: it is read. Do not write "proved" for it. Either
  say so, or (preferred where the bug class lives, as for priorities and time
  limits) add conjuncts that state the property in elementary terms on the
  program's own values, so that a wrong definition would fail the proof.
- Keep what is not proved in a separate, final part: say who does it (the C++
  node), when (before the set-up calls) and list each step.
- The docstring is flattened into one `specs.csv` cell, so use sentences and
  "(1) … (2) …", not bullet lists.

## 9. Lessons from groups 6 to 12 (cloud session, 10 December 2026)

- **One wrapper per library theorem.** A library theorem wrapped by one
  primary spec and used in the proof of a theorem wrapped by another makes
  the first spec "promoted". To avoid a new promotion, wrap a restating
  alias (or an `_aux`/primed version) that nothing else uses.
- **Orphaned secondary specs.** Replacing a conjunct can leave a secondary
  spec that no spec uses; `SpecGraph` reports it as "problem:". Remove it
  with `python3 ../../.dev/remove_secondary.py NAME` from `SRC/LEAN`,
  rebuild and run the graph again (removal can cascade). The theorem stays
  in the library. Record the removal in the log.
- **Pin the constants and helpers a statement leans on.** If a spec says
  "within the limit", a part of some primary spec gives the limit as a
  number (`coordLimit`, `Point.inRange`).
- **A definition in SPEC/DEFS used in a hypothesis needs a part that ties it
  to the program** (`phaseAfter` → `silent_unless_switched_on` (8)), or the
  hypothesis may not mean what the English says.
- **Write the top-level function out once** (`evaluate` →
  `answer_for_one_command` (8); `zonesAction` → `what_the_zones_decide`).
  Statements about the output being sent do not pin a function in the cases
  where nothing is sent.
- **State hypotheses in English.** Every Lean hypothesis (one position per
  reading, same estimates, "request" rather than "switch") appears in the
  docstring.
- **A sentence starting "so …" needs its own conjunct or goes.** ("so no
  later answer changes either" was false as read.)
- **A spec name is a claim too.** Check it against the Lean like any
  sentence.
- **Verify a code comment before citing it** in a docstring or the log.
- **Do not use `git stash` around `SpecGraph`**: it rewrites
  `dependencies.json` and the pop conflicts.
- **After renaming or adding a primary spec**, grep the docs for the count
  of primary specs and for the old name (`PROVED.md`, `SRC/LEAN/README.md`,
  `DEPENDENCY_GRAPH.md`, `THEOREMS.md`).
