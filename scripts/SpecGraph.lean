import Lean
open Lean

/-!
# SpecGraph: the dependency graph of the specs

Run from `SRC/LEAN`, the Lake project, after `lake build` there:

    lake env lean --run ../../scripts/SpecGraph.lean

It reads the elaborated proofs (not the text of the files), writes `SPEC/dependencies.json`
and prints the classification. `SPEC/DEPENDENCY_GRAPH.md` stays the readable form of the graph.
It exits with 1 when a spec has no proof or two, when a spec's docstring marker (`MAIN SPEC`,
`OTHER SPEC`, `SUPPORTING SPEC`) disagrees with its folder, or when a supporting spec supports
nothing.

* A spec is a `def X.Spec.name : Prop` in a module of `SPEC.MainSpecs` or `SPEC.OtherSpecs`;
  its proof is the theorem `X.Proved.name`, whose type is that constant.
* A proof may wrap theorems that already existed: `@ROSlean.Mux.x`, or `⟨@a, @b⟩` for a merged
  spec. A wrapped theorem counts as the spec's proof too, because the other proofs use it and not
  the wrapper. (A wrapper passes its arguments through unchanged; `x 0` is a use of `x`, not a
  wrapper.)
* There is an edge A → B when the proof of A uses the proof of B, directly or through helper
  theorems that are not themselves a spec's proof. Only proof terms are followed: statements
  (types) and definitions are not, because mentioning a definition is not using a proof.
* A constant is ours when its module starts with one of `ourLibs`; Lean, Std, Mathlib and other
  Lake dependencies are never looked inside.
* MAIN: a spec in `SPEC.MainSpecs`, one of the claims of the VeriApps Challenge.
* OTHER: a spec in `SPEC.OtherSpecs`. SUPPORTING: one in `SPEC.OtherSpecs.Supporting`, there only
  because another spec's proof uses it. Main and other specs may be used by other proofs too.
-/

def proofRoot : Name := `PROOF.ROSlean              -- imports every spec proof (PROOF.ROSlean.Verified)
def ourLibs : List Name :=                          -- module prefixes of this project's libraries
  [`ROSleanCore, `SPEC, `PROOF]

/-- The last component of `n`'s namespace: `Spec` for `ROSlean.Mux.Spec.forwarding_rule`. -/
def nsLast (n : Name) : String :=
  match n.getPrefix with
  | .str _ s => s
  | _ => ""

/-- `ROSlean.Mux.Spec.forwarding_rule` ↦ `Mux.forwarding_rule`. -/
def shortName (n : Name) : String :=
  let ns := (n.getPrefix.getPrefix.replacePrefix `ROSlean .anonymous).toString
  let last := match n with | .str _ s => s | _ => n.toString
  if ns.isEmpty || ns == "[anonymous]" then last else s!"{ns}.{last}"

def moduleOf (env : Environment) (n : Name) : Option Name := do
  let i ← env.getModuleIdxFor? n
  env.header.moduleNames[i.toNat]?

/-- The class of a spec in module `m`, from its folder; `none` outside the spec folders. -/
def classOf (m : Name) : Option String :=
  if (`SPEC.MainSpecs).isPrefixOf m then some "MAIN"
  else if (`SPEC.OtherSpecs.Supporting).isPrefixOf m then some "SUPPORTING"
  else if (`SPEC.OtherSpecs).isPrefixOf m then some "OTHER"
  else none

def ours (env : Environment) (n : Name) : Bool :=
  match moduleOf env n with
  | some m => ourLibs.any (·.isPrefixOf m)
  | none => false

/-- The proof term of a theorem; `none` for anything else. -/
def proofTerm? (env : Environment) (n : Name) : Option Expr :=
  match env.find? n with
  | some (.thmInfo t) => some t.value
  | _ => none

/-- The theorems a wrapper proof stands for: under `fun`s, the casts that `unfold` and `show`
    leave (`id`, `Eq.mpr`), and `And.intro`, the head constant of each part, when it is applied
    to bound variables only. -/
partial def wrapped (e : Expr) : List Name :=
  match e.consumeMData with
  | .lam _ _ b _ => wrapped b
  | e =>
    let args := e.getAppArgs
    if e.isAppOfArity ``And.intro 4 then wrapped args[2]! ++ wrapped args[3]!
    else if e.isAppOfArity ``id 2 then wrapped args[1]!
    else if e.isAppOfArity ``Eq.mpr 4 || e.isAppOfArity ``Eq.mp 4 then wrapped args[3]!
    else match e.getAppFn.consumeMData with
      | .const c _ => if args.all (·.consumeMData.isBVar) then [c] else []
      | _ => []

/-- The specs other than `self` whose proofs the proof `p` of `self` uses. -/
def usedSpecs (env : Environment) (owner : Std.HashMap Name Name) (self p : Name) : Array Name := Id.run do
  let mut seen : Std.HashSet Name := {}
  let mut todo : List Name := ((proofTerm? env p).map (·.getUsedConstants.toList)).getD []
  let mut out : Array Name := #[]
  while !todo.isEmpty do
    let c := todo.head!
    todo := todo.tail!
    if seen.contains c || !ours env c then continue
    seen := seen.insert c
    match owner.get? c with
    | some s =>
      if s != self then
        unless out.contains s do out := out.push s    -- another spec's proof: an edge, stop here
        continue
    | none => pure ()
    if let some v := proofTerm? env c then          -- a helper theorem, or our own: look inside
      todo := v.getUsedConstants.toList ++ todo
  return out

def sortNames (xs : Array Name) : Array Name := xs.qsort (·.toString < ·.toString)

def main : IO UInt32 := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := proofRoot }] {} 0
  let mut problems : Array String := #[]
  -- the specs, and their proofs (theorems X.Proved.name whose type is the spec X.Spec.name)
  let mut specs : Array Name := #[]
  let mut proofOf : Std.HashMap Name Name := {}
  for (n, ci) in env.constants.toList do
    match ci with
    | .defnInfo d =>
      if nsLast n == "Spec" && d.type.isProp && ((moduleOf env n).bind classOf).isSome then
        specs := specs.push n
    | .thmInfo t =>
      if let .const s _ := t.type then
        if nsLast s == "Spec" && nsLast n == "Proved" && ours env n then
          if let some q := proofOf.get? s then problems := problems.push s!"{s} has two proofs: {q} and {n}"
          proofOf := proofOf.insert s n
    | _ => pure ()
  specs := sortNames specs
  -- owner: each spec's proof, and the theorems it wraps, stand for the spec
  let mut owner : Std.HashMap Name Name := {}
  let mut wraps : Std.HashMap Name (Array Name) := {}
  for s in specs do
    match proofOf.get? s with
    | none => problems := problems.push s!"{s} has no proof (a theorem X.Proved.name of type {s})"
    | some p =>
      owner := owner.insert p s
      let ws := ((proofTerm? env p).map wrapped).getD [] |>.filter fun c =>
        c != p && ours env c && (proofTerm? env c).isSome
      for c in ws do
        if let some t := owner.get? c then
          if t != s then problems := problems.push s!"{c} is wrapped by the proofs of both {t} and {s}"
        owner := owner.insert c s
      wraps := wraps.insert s ws.toArray
  -- edges
  let mut uses : Std.HashMap Name (Array Name) := {}
  for s in specs do
    if let some p := proofOf.get? s then
      uses := uses.insert s (sortNames (usedSpecs env owner s p))
  let usedBy (s : Name) : Array Name := specs.filter fun a => (uses.getD a #[]).contains s
  let short (n : Name) : String := shortName n
  -- classify by folder, and check each spec's docstring marker against it
  let mut entries : List (String × Json) := []
  let mut count : Std.HashMap String Nat := {}
  for s in specs do
    let doc := String.ofList ((((← findDocString? env s).getD "").toList).dropWhile Char.isWhitespace)
    let m := (moduleOf env s).getD .anonymous
    let cls := (classOf m).getD "?"
    unless doc.startsWith s!"{cls} SPEC" do
      problems := problems.push s!"{s}: in module {m}, but its docstring does not start with {cls} SPEC"
    if cls == "SUPPORTING" && (usedBy s).isEmpty then
      problems := problems.push s!"{s}: marked SUPPORTING SPEC, but no other spec's proof uses it"
    count := count.insert cls (count.getD cls 0 + 1)
    let names (xs : Array Name) (f : Name → String) : Json := Json.arr (xs.map (Json.str ∘ f))
    entries := entries ++ [(short s, Json.mkObj [
      ("class", Json.str cls), ("module", Json.str m.toString), ("proof", Json.str ((proofOf.get? s).map toString |>.getD "")),
      ("wraps", names (wraps.getD s #[]) toString),
      ("uses", names (uses.getD s #[]) short), ("used_by", names (usedBy s) short)])]
  IO.FS.writeFile "SPEC/dependencies.json"
    ("{\n" ++ ",\n".intercalate (entries.map fun (k, v) => s!"  {(Json.str k).compress}: {v.compress}") ++ "\n}\n")
  IO.println s!"{specs.size} specs: {count.getD "MAIN" 0} MAIN, {count.getD "OTHER" 0} OTHER, {count.getD "SUPPORTING" 0} SUPPORTING"
  if specs.size > 1 && specs.all (fun s => (uses.getD s #[]).isEmpty) then
    IO.eprintln "note: no spec uses another. If some proofs do build on others, the tool is not seeing them."
  for p in problems do IO.eprintln s!"problem: {p}"
  return if problems.isEmpty then 0 else 1
