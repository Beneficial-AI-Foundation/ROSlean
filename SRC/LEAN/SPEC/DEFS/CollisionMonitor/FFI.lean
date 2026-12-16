import ROSleanCore
import Mathlib.Tactic
import SPEC.DEFS.CollisionMonitor.Convert

/-!
# Definitions used by the specs: `CollisionMonitor.FFI`

These definitions are part of what the specs *say* (they appear in spec
statements), so they live on the SPEC side. They were moved here unchanged from
the proof file `ROSlean.CollisionMonitor.FFI`; the names and namespaces are the same.
-/

namespace ROSlean.CollisionMonitor.FFI

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI
open ROSlean.CollisionMonitor.Convert

/-- One call of the C interface that changes a builder, with its arguments. -/
inductive BuilderCall where
  | setSource (enabled : UInt8) (nodeTimeout : UInt64) (hasOwn : UInt8) (ownTimeout : UInt64)
  | setStopPubTimeout (timeout : UInt64)
  | addCircle (radius : UInt64) (action : UInt8) (ratio : UInt64) (minPoints : Int64)
      (enabled : UInt8)
  | addPolygon (action : UInt8) (ratio : UInt64) (minPoints : Int64) (enabled : UInt8)
  | addTopicPolygon (action : UInt8) (ratio : UInt64) (minPoints : Int64) (enabled : UInt8)
  | addVertex (x y : UInt32)

/-- Performs the call. -/
def BuilderCall.exec (b : Builder) : BuilderCall → Builder
  | .setSource en node hasOwn own => builderSetSource b en node hasOwn own
  | .setStopPubTimeout t => builderSetStopPubTimeout b t
  | .addCircle radius a r mp en => builderAddCircle b radius a r mp en
  | .addPolygon a r mp en => builderAddPolygon b a r mp en
  | .addTopicPolygon a r mp en => builderAddTopicPolygon b a r mp en
  | .addVertex x y => builderAddVertex b x y

/-- The call carries a value that the conversions refuse: a timeout, a
radius, `min_points`, or a coordinate of a vertex. -/
def BuilderCall.Refused : BuilderCall → Prop
  | .setSource _ node hasOwn own =>
    timeoutNs node.toNat = none ∨ (hasOwn ≠ 0 ∧ timeoutNs own.toNat = none)
  | .setStopPubTimeout t => timeoutNs t.toNat = none
  | .addCircle radius _ _ mp _ => radiusMm radius.toNat = none ∨ minPointsOfRaw mp.toInt = none
  | .addPolygon _ _ mp _ => minPointsOfRaw mp.toInt = none
  | .addTopicPolygon _ _ mp _ => minPointsOfRaw mp.toInt = none
  | .addVertex x y => vertexOfRaw x y = none

/-- The builder carries the mark of a refusal: a refused timeout, a vertex
given to no polygon, or a zone with a non-zero code. -/
def Marked (b : Builder) : Prop :=
  b.sourceErr ≠ 0 ∨ b.stopPubBad = true ∨ b.stray = true ∨ ∃ ze ∈ b.zones, ze.2 ≠ 0

/-- The `k` little-endian bytes of a number. -/
def leBytes : Nat → Nat → List UInt8
  | 0, _ => []
  | k + 1, n => (n % 256).toUInt8 :: leBytes k (n / 256)

/-- The 4 bytes the shim writes for a reading: its range pattern. -/
def rangeBytes (r : Nat) : List UInt8 := leBytes 4 r

/-- The 16 bytes the shim writes for a coordinate pair. -/
def pairBytes (c : Coords) : List UInt8 := leBytes 8 c.1 ++ leBytes 8 c.2

/-- The byte array the shim builds for the ranges of a scan. -/
def encodeRanges (rs : List Nat) : ByteArray := ⟨(rs.flatMap rangeBytes).toArray⟩

/-- The byte array the shim builds for a list of coordinate pairs: the
points of a command, or the vertices of a shape message. -/
def encodePairs (cs : List Coords) : ByteArray := ⟨(cs.flatMap pairBytes).toArray⟩

/-- The bytes the shim writes for one zone in the array of zone vertices: a
count and the vertices, or the count `0xFFFFFFFF` for "none". -/
def zoneEntryBytes : Option (List Coords) → List UInt8
  | none => leBytes 4 0xFFFFFFFF
  | some vs => leBytes 4 vs.length ++ vs.flatMap pairBytes

/-- The byte array the shim builds for the zone vertices of a command. -/
def encodeZoneVerts (zs : List (Option (List Coords))) : ByteArray :=
  ⟨(zs.flatMap zoneEntryBytes).toArray⟩

/-- The byte array the shim builds for the estimates (claims) of a command:
8 bytes per zone, the pattern little-endian. -/
def encodeClaims (cs : List Nat) : ByteArray := ⟨(cs.flatMap (leBytes 8)).toArray⟩

/-- An entry of the zone vertices that the encoding can carry: a list of
fewer than 2³² − 1 vertices whose patterns fit 64 bits, or none. -/
def ZoneEntryFits : Option (List Coords) → Prop
  | none => True
  | some vs => vs.length < 0xFFFFFFFF ∧ ∀ c ∈ vs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64

/-- One call of the C interface that delivers an event, with its arguments:
the four exported functions the node calls after it has built the monitor.
(The command without a clock reading, `cmOnCmdNoClock`, is not an event of
the model; `Request` in `SPEC/DEFS/CollisionMonitor/Fast.lean` adds it.) -/
inductive Call where
  | lifecycle (transition : UInt8)
  | scan (now : UInt64) (stamp : Int64) (rangeMin rangeMax : UInt32) (ranges : ByteArray)
  | shape (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray)
  | cmd (now linX linY linZ angX angY angZ : UInt64) (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)

/-- Performs the call. -/
def Call.exec (m : Monitor) : Call → Monitor
  | .lifecycle t => cmOnLifecycle m t
  | .scan now stamp rmin rmax a => cmOnScan m now stamp rmin rmax a
  | .shape zone foreign hasVerts verts => cmOnShape m zone foreign hasVerts verts
  | .cmd now lx ly lz ax ay az hasPoints points zoneVerts claims =>
    cmOnCmd m now lx ly lz ax ay az hasPoints points zoneVerts claims

/-- The events of the model that a call delivers: one, or none for a
lifecycle call with an unknown code. Everything an event carries is an
argument of its call: the interface keeps nothing between calls but the
monitor. -/
def Call.events : Call → List Event
  | .lifecycle t => (lifecycleEvent t).toList
  | .scan now stamp rmin rmax a => [.scan now.toNat (scanOfRaw stamp rmin rmax a)]
  | .shape zone foreign hasVerts verts => [shapeEvent zone foreign hasVerts verts]
  | .cmd now lx ly lz ax ay az hasPoints points zoneVerts claims =>
    [cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims]

/-- The events a sequence of calls delivers. -/
def events (cs : List Call) : List Event := cs.flatMap Call.events

/-- The velocity action denoted by the numbers the node reads; `none` for
kinds 0 and 5 and for every unknown kind. -/
def actionOfCodes (kind : UInt8) (zone ratio : Nat) : Option Action :=
  if kind = 1 then some .pass
  else if kind = 2 then some (.slowdown zone ratio)
  else if kind = 3 then some (.stopZone zone)
  else if kind = 4 then some .stopSource
  else if kind = 6 then some (.approach zone ratio)
  else none

/-- The report denoted by the numbers the node reads; `none` for code 0 and
for every unknown code. -/
def reportOfCodes (report : UInt8) (zone : Nat) : Option Report :=
  if report = 1 then some .normal
  else if report = 2 then some (.stop zone)
  else if report = 3 then some (.slowdown zone)
  else if report = 4 then some .source
  else if report = 5 then some (.approach zone)
  else none

/-- The output denoted by the five numbers the node reads: kind 0 is
`silent`, every other kind a processed command. -/
def outputOfCodes (kind report : UInt8) (zone ratio reportZone : Nat) : Output :=
  if kind = 0 then .silent
  else .answer (actionOfCodes kind zone ratio) (reportOfCodes report reportZone)

end ROSlean.CollisionMonitor.FFI
