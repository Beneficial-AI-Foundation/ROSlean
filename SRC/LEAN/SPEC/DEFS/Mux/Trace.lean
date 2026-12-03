import ROSleanCore

/-!
# Definitions used by the specs: `Mux.Trace`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.Mux.Trace`; the names and namespaces are the same.
-/

namespace ROSlean.Mux

open ROSleanCore.Mux

/-- Time of the last message on input `k` in `es`, or `d` if there is none. -/
def lastInputStamp (k : Nat) : List Event → Nat → Nat
  | [], d => d
  | .input i t :: es, d => lastInputStamp k es (if i = k then t else d)
  | .lock _ _ _ :: es, d => lastInputStamp k es d

/-- Time of the last message on lock `k` in `es`, or `d` if there is none. -/
def lastLockStamp (k : Nat) : List Event → Nat → Nat
  | [], d => d
  | .input _ _ :: es, d => lastLockStamp k es d
  | .lock j _ t :: es, d => lastLockStamp k es (if j = k then t else d)

/-- Value of the last message on lock `k` in `es`, or `d` if there is none. -/
def lastLockValue (k : Nat) : List Event → Bool → Bool
  | [], d => d
  | .input _ _ :: es, d => lastLockValue k es d
  | .lock j v _ :: es, d => lastLockValue k es (if j = k then v else d)

end ROSlean.Mux
