import ROSleanCore

/-!
# Definitions used by the specs: `Mux.FFI`

A history of calls to the exported functions of the mux, as the node makes
them, and the event of the model that each call delivers.
-/

namespace ROSlean.Mux

open ROSleanCore.Mux ROSleanCore.FFI

/-- One set-up call of the C interface: a source or a lock is added, with its
raw priority and its raw time limit in nanoseconds, as the node hands them
over. -/
inductive SetupCall where
  | addInput (priority timeoutNs : Int64)
  | addLock (priority timeoutNs : Int64)

/-- Performs the set-up call. -/
def SetupCall.exec (b : Builder) : SetupCall → Builder
  | .addInput p t => builderAddInput b p t
  | .addLock p t => builderAddLock b p t

/-- The settings after the set-up calls `s`, made in that order on an empty
set of settings (`builderNew`). The node adds every source and then every
lock; any other order is covered too. -/
def builderAfter (s : List SetupCall) : Builder := s.foldl SetupCall.exec (builderNew ())

/-- The sources the set-up calls add, as (raw priority, raw time limit), in
the order of the calls. -/
def sourcesOf : List SetupCall → List (Int64 × Int64)
  | [] => []
  | .addInput p t :: s => (p, t) :: sourcesOf s
  | .addLock _ _ :: s => sourcesOf s

/-- The locks the set-up calls add, as (raw priority, raw time limit), in the
order of the calls. -/
def locksOf : List SetupCall → List (Int64 × Int64)
  | [] => []
  | .addInput _ _ :: s => locksOf s
  | .addLock p t :: s => (p, t) :: locksOf s

/-- The configuration that the raw settings stand for: the sources and the
locks in the order given, each with its priority cut to 0–255 (a negative one
counts as 0, one above 255 as 255) and its time limit in nanoseconds cut at 0
(a negative one counts as 0, which means no time limit). Nothing here is code
of the program: this is what the specs say the program must run with. -/
def configOf (sources locks : List (Int64 × Int64)) : Config :=
  { inputs := sources.map (fun pt =>
      ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)),
    locks := locks.map (fun pt =>
      ({ priority := min pt.1.toInt.toNat 255, timeout := pt.2.toInt.toNat } : Handle)) }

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
