import ROSleanCore

/-!
# Definitions used by the specs: `Mux.FFI`

A history of calls to the exported functions of the mux, as the node makes
them, and the event of the model that each call delivers.
-/

namespace ROSlean.Mux

open ROSleanCore.Mux ROSleanCore.FFI

/-- The settings as the node hands them over: starting from an empty set
(`builderNew`), one `builderAddInput` call per source and then one
`builderAddLock` call per lock, each with the raw priority and the raw time
limit in nanoseconds, in the order of the two lists. -/
def builderOf (ins locks : List (Int64 × Int64)) : Builder :=
  locks.foldl (fun b pt => builderAddLock b pt.1 pt.2)
    (ins.foldl (fun b pt => builderAddInput b pt.1 pt.2) (builderNew ()))

/-- One call of the C interface that changes a running mux, with its
arguments: the two exported functions the node calls after it has built the
mux. -/
inductive Call where
  | input (i : UInt32) (tNs : UInt64)
  | lock (j : UInt32) (value : Bool) (tNs : UInt64)

/-- Performs the call. -/
def Call.exec (m : Mux) : Call → Mux
  | .input i t => muxOnInput m i t
  | .lock j v t => muxOnLock m j v t

/-- The event of the model that a call delivers. Everything an event carries
is an argument of its call: the interface keeps nothing between calls but the
mux. -/
def Call.event : Call → Event
  | .input i t => .input i.toNat t.toNat
  | .lock j v t => .lock j.toNat v t.toNat

end ROSlean.Mux
