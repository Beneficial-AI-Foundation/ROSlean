import Lean
open Lean

/-!
# The spec dependency graph

Run from `SRC/LEAN`: `lake env lean --run ../TOOLS/SpecGraph.lean > SPEC/dependencies.json`.

For every spec `ROSleanSpec.<C>.<name>` it lists the specs whose proofs the proof of `<name>`
uses, read from the elaborated proof terms (not from the source text). There is an edge A → B
when the proof of A uses the proof of B, directly or through helper lemmas that are not
themselves spec proofs.

The proof of a spec, `ROSleanProofs.<C>.<name>`, is the original theorem `ROSlean.<C>.<name>`
under the spec's type (`:= @ROSlean.<C>.<name>`). Other proofs use the original theorem, not the
wrapper, so the original counts as the spec's proof too: reaching it is an edge to that spec.
-/

def proofRoot : Name := `PROOF.ROSleanProofs
def specNs : Name := `ROSleanSpec
def ourRoots : List Name := [`ROSleanSpec, `ROSleanProofs, `ROSlean]

def ours (n : Name) : Bool := ourRoots.any (·.isPrefixOf n)

/-- The constants a declaration's type and value mention. (`ConstantInfo.getUsedConstants` no longer
exists in recent Lean versions.) -/
def valueOf : ConstantInfo → Option Expr
  | .defnInfo d => some d.value
  | .thmInfo t => some t.value
  | .opaqueInfo o => some o.value
  | _ => none

def usedConsts (ci : ConstantInfo) : List Name :=
  (ci.type.getUsedConstants ++ ((valueOf ci).map (·.getUsedConstants) |>.getD #[])).toList

/-- spec name ↦ proof name: theorems whose type is a spec constant `ROSleanSpec.….x`. -/
def specProofs (env : Environment) : Std.HashMap Name Name := Id.run do
  let mut m := {}
  for (n, ci) in env.constants.toList do
    if let .thmInfo t := ci then
      if let .const s _ := t.type then
        if specNs.isPrefixOf s && ours n then m := m.insert s n
  return m

/-- The constant a wrapper proof stands for: its value with leading lambdas removed, if that is
a constant (`@ROSlean.<C>.<name>`). -/
partial def aliasOf (e : Expr) : Option Name :=
  match e with
  | .lam _ _ b _ => aliasOf b
  | .mdata _ b => aliasOf b
  | .const n _ => some n
  | _ => none

/-- constant ↦ spec, for every spec proof and the original theorem it stands for. -/
def specOfMap (env : Environment) (proofOf : Std.HashMap Name Name) : Std.HashMap Name Name :=
  proofOf.fold (init := {}) fun acc s p =>
    let acc := acc.insert p s
    match env.find? p with
    | some (.thmInfo t) => match aliasOf t.value with
      | some a => acc.insert a s
      | none => acc
    | _ => acc

/-- The specs whose proofs the proof of `self` uses, looking through helpers that are not spec
proofs. -/
partial def usedSpecs (env : Environment) (specOf : Std.HashMap Name Name) (self start : Name) :
    Array Name := Id.run do
  let mut seen : Std.HashSet Name := {}
  let mut todo := (env.find? start).map usedConsts |>.getD []
  let mut out := #[]
  while !todo.isEmpty do
    let c := todo.head!
    todo := todo.tail!
    if seen.contains c || !ours c then continue
    seen := seen.insert c
    match specOf.get? c with
    | some s =>
      if s != self then
        if !out.contains s then out := out.push s   -- another spec's proof: an edge, stop here
        continue
      -- the original theorem of this very spec: look inside
      if let some ci := env.find? c then todo := usedConsts ci ++ todo
    | none =>
      if let some ci := env.find? c then
        todo := usedConsts ci ++ todo   -- a helper: look inside
  return out

def main : IO Unit := do
  initSearchPath (← findSysroot)
  let env ← importModules #[{ module := proofRoot }] {} 0
  let proofOf := specProofs env
  let specOf := specOfMap env proofOf
  let specs := proofOf.toList.map (·.1) |>.toArray |>.qsort (·.toString < ·.toString)
  let mut lines := #[]
  for s in specs do
    let deps := usedSpecs env specOf s (proofOf.get! s) |>.qsort (·.toString < ·.toString)
    let ds := ", ".intercalate (deps.toList.map fun d => s!"\"{d}\"")
    lines := lines.push s!"  \"{s}\": [{ds}]"
  IO.println ("{\n" ++ ",\n".intercalate lines.toList ++ "\n}")
