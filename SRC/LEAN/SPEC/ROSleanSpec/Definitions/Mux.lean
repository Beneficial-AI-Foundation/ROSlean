import ROSleanCore.Mux

/-!
# twist_mux: definitions used to state the specs

The event history, read without the model's state: the time and value of the
last message on each input and lock. Moved here from `PROOF/ROSlean/Mux/Trace.lean`
so that the specs can be stated without importing proofs; the proofs import
this file.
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
