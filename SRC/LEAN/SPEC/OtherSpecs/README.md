# Other specs

Everything that is stated and proved but is not one of the 20 main specs
([`MainSpecs`](../MainSpecs)). These specs are proved and checked like the main
ones. They are not claims of the VeriApps Challenge, so a certificate does not
list them.

| Folder | What it holds |
| --- | --- |
| `Stability/`, `Correctness/` | 44 specs that say something about the software on their own, marked `/-- OTHER SPEC: …`. They are more technical than the main specs of the same topic, or follow closely from them. The files have the names of the files in `MainSpecs`, plus `TwistMuxSettings`, `CollisionMonitorGeometry` and `CollisionMonitorNumberFormats`. |
| `Supporting/` | 179 specs that are here because the proof of another spec uses them, like lemmas behind a theorem, marked `/-- SUPPORTING SPEC. …`. Nothing here needs to be read to know what the software guarantees. |

The descriptions of the main specs refer to some of these by name (for example
`settings_are_kept_as_given_within_limits`).

## Making one of these a main spec

1. Move its `def`, with its comment, to the file of its topic in
   `MainSpecs/<category>/`, inside a `namespace … .Spec` block, and change
   `OTHER SPEC:` to `MAIN SPEC:`. A new file also needs an import in
   `SPEC/ROSleanSpec.lean`, at its place in the reading order.
2. Move its theorem `X.Proved.name` from `PROOF/ROSlean/Verified/OtherSpecs/…` to
   the file of the same name under `PROOF/ROSlean/Verified/MainSpecs/…` (imports
   in `PROOF/ROSlean/Verified.lean`).
3. Run the commands under "Adding or changing a spec" in
   [`SRC/LEAN/README.md`](../../README.md), and correct the counts there, above
   and in `DEPENDENCY_GRAPH.md`.

The other direction works the same way. Either way the claims of the next
certificate change.
