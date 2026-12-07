import SPEC.DEFS.CollisionMonitor.Approach
import SPEC.DEFS.CollisionMonitor.Basic
import SPEC.DEFS.CollisionMonitor.Bits
import SPEC.DEFS.CollisionMonitor.Convert
import SPEC.DEFS.CollisionMonitor.FFI
import SPEC.DEFS.CollisionMonitor.Fast
import SPEC.DEFS.CollisionMonitor.Geometry
import SPEC.DEFS.CollisionMonitor.Lifecycle
import SPEC.DEFS.CollisionMonitor.Margin
import SPEC.DEFS.CollisionMonitor.NoClock
import SPEC.DEFS.CollisionMonitor.Trace

set_option linter.unusedVariables false
set_option linter.style.longLine false

/-!
# Secondary specs: `CollisionMonitor.FFI`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.FFI` under the same name, and the proof is tied to
this statement in `ROSlean.Verified.Secondary.CollisionMonitor.FFI`.
-/

namespace ROSlean.CollisionMonitor.FFI.Spec

open ROSleanCore.CollisionMonitor ROSleanCore.CollisionMonitorFFI
open ROSlean.CollisionMonitor.Convert

/-- SECONDARY SPEC. `add_polygon` appends one polygon zone without vertices. -/
def builderAddPolygon_zones : Prop :=
  ∀ (b : Builder) (a : UInt8) (r : UInt64) (mp : Int64) (en : UInt8),
    builderAddPolygon b a r mp en =
      { b with zones := b.zones ++ [zoneOfRaw (.fixed (.polygon [])) a r mp en] }

/-- SECONDARY SPEC. **What "ok" means.** The builder reports no error iff no
timeout was refused, the source was set, no vertex was given to no polygon, no
zone carries a refused value, and every zone passes `Zone.ok`. -/
def error_eq_zero_iff : Prop :=
  ∀ (b : Builder),
    b.error = 0 ↔
      b.sourceErr = 0 ∧ b.stopPubBad = false ∧ b.sourceSet = true ∧ b.stray = false ∧
        ∀ ze ∈ b.zones, ze.2 = 0 ∧ ze.1.ok = true

/-- SECONDARY SPEC. Exactly when a new monitor is ok: no refused source
timeout, no refused stop-publishing timeout, the source was set, no vertex was
given outside a polygon, and every zone was built without a refused value and
passes its own check. -/
def cmOk_iff : Prop :=
  ∀ (b : Builder),
    cmOk (cmNew b) = true ↔
      b.sourceErr = 0 ∧ b.stopPubBad = false ∧ b.sourceSet = true ∧ b.stray = false ∧
        ∀ ze ∈ b.zones, ze.2 = 0 ∧ ze.1.ok = true

/-- SECONDARY SPEC. A refused source timeout (the node's or the source's own)
is recorded, whatever else the builder holds. Without this, a negative
`source_timeout` would become 0, "check disabled". -/
def not_ok_of_source_timeout : Prop :=
  ∀ (b : Builder)
      (enabled : UInt8)
      (node : UInt64)
      (hasOwn : UInt8)
      (own : UInt64)
      (h : timeoutNs node.toNat = none ∨ (hasOwn ≠ 0 ∧ timeoutNs own.toNat = none)),
    (builderSetSource b enabled node hasOwn own).sourceErr ≠ 0

/-- SECONDARY SPEC. A refused stop-publishing timeout is recorded in the
builder. -/
def not_ok_of_stop_pub_timeout : Prop :=
  ∀ (b : Builder) (timeout : UInt64) (h : timeoutNs timeout.toNat = none),
 (builderSetStopPubTimeout b timeout).stopPubBad = true

/-- SECONDARY SPEC. The zone that `add_circle` appends has a non-zero error
code if its radius or its `min_points` is refused. -/
def entryError_addCircle_ne_zero : Prop :=
  ∀ (b : Builder)
      (radius : UInt64)
      (a : UInt8)
      (r : UInt64)
      (mp : Int64)
      (en : UInt8)
      (h : radiusMm radius.toNat = none ∨ minPointsOfRaw mp.toInt = none),
    ∃ ze, (builderAddCircle b radius a r mp en).zones = b.zones ++ [ze] ∧ ze.2 ≠ 0

/-- SECONDARY SPEC. A marked builder gives a monitor that is not ok. -/
def not_ok_of_marked : Prop :=
  ∀ (b : Builder) (h : Marked b),
 cmOk (cmNew b) = false

/-- SECONDARY SPEC. No call removes the mark of a refusal. -/
def exec_marked_mono : Prop :=
  ∀ (b : Builder) (c : BuilderCall) (h : Marked b),
 Marked (c.exec b)

/-- SECONDARY SPEC. A call that carries a refused value marks the builder,
whatever the builder holds. For a vertex: on its polygon if the zone added
last is one, and as a stray vertex otherwise. -/
def exec_marked_of_refused : Prop :=
  ∀ (b : Builder) (c : BuilderCall) (h : c.Refused),
    Marked (c.exec b)

/-- SECONDARY SPEC. A byte array of any length is a scan of `size / 4`
readings; a trailing partial record is ignored. -/
def decodeBeams_length : Prop :=
  ∀ (a : ByteArray),
 (decodeBeams a).length = a.size / 4

/-- SECONDARY SPEC. A byte array of any length is `size / 16` coordinate
pairs. -/
def decodePairs_length : Prop :=
  ∀ (a : ByteArray),
 (decodePairs a).length = a.size / 16

/-- SECONDARY SPEC. Reading `i` of the decoded scan is record `i` of the
array. -/
def getElem_decodeBeams : Prop :=
  ∀ (a : ByteArray) (i : Nat) (h : i < (decodeBeams a).length),
    (decodeBeams a)[i] = beamAt a i

/-- SECONDARY SPEC. Pair `i` of the decoded coordinates is that of record `i`
of the array. -/
def getElem_decodePairs : Prop :=
  ∀ (a : ByteArray) (i : Nat) (h : i < (decodePairs a).length),
    (decodePairs a)[i] = pairAt a i

/-- SECONDARY SPEC. The bytes of a number denote it, up to the size of the
field. -/
def leNat_leBytes : Prop :=
  ∀ (k n : Nat),
 leNat (leBytes k n) = n % 256 ^ k

/-- SECONDARY SPEC. Reading `i` of an encoded scan is range `i`. -/
def u32At_encodeRanges : Prop :=
  ∀ (rs : List Nat) (h : ∀ r ∈ rs, r < 2 ^ 32) (i : Nat) (h2 : i < rs.length),
 u32At (encodeRanges rs) (rangeSize * i) = rs[i]

/-- SECONDARY SPEC. The two fields of pair `i` of an encoded list of pairs are
those of pair `i`. -/
def pairAt_encodePairs : Prop :=
  ∀ (cs : List Coords)
      (h : ∀ c ∈ cs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64)
      (i : Nat)
      (h2 : i < cs.length),
 pairAt (encodePairs cs) i = cs[i]

/-- SECONDARY SPEC. Reading back the bytes written for a list of coordinate
pairs returns those pairs, whatever bytes follow. -/
def takePairs_flatMap : Prop :=
  ∀ (vs : List Coords) (rest : List UInt8) (h : ∀ c ∈ vs, c.1 < 2 ^ 64 ∧ c.2 < 2 ^ 64),
    takePairs vs.length (vs.flatMap pairBytes ++ rest) = vs

/-- SECONDARY SPEC. Reading back the bytes written for a list of zone entries
returns that list, given enough steps and entries that fit their fields. -/
def parseZoneVerts_flatMap : Prop :=
  ∀ (zs : List (Option (List Coords)))
      (fuel : Nat)
      (hfuel : zs.length ≤ fuel)
      (h : ∀ z ∈ zs, ZoneEntryFits z),
    parseZoneVerts fuel (zs.flatMap zoneEntryBytes) = zs

/-- SECONDARY SPEC. An ok monitor does what `step` says. -/
def apply_of_ok : Prop :=
  ∀ (m : Monitor) (e : Event) (h : m.ok = true),
    (m.apply e).st = (step m.cfg m.st e).1 ∧ (m.apply e).out = (step m.cfg m.st e).2

/-- SECONDARY SPEC. A monitor that is not ok keeps its state under scans,
shape messages and commands. -/
def apply_st_of_not_ok : Prop :=
  ∀ (m : Monitor)
      (e : Event)
      (h : m.ok = false)
      (he : (∃ now s, e = .scan now s) ∨ (∃ k verts foreign, e = .shape k verts foreign) ∨
      ∃ now v scanPts zoneVerts claims, e = .cmd now v scanPts zoneVerts claims),
    (m.apply e).st = m.st

/-- SECONDARY SPEC. Every other code is no event. -/
def lifecycleEvent_eq_none : Prop :=
  ∀ (t : UInt8) (h : 4 < t),
 lifecycleEvent t = none

/-- SECONDARY SPEC. **What "accepted" means.** The query after a shape call
returns true iff the monitor is ok and the model accepts the message
(`acceptShape`; characterised by `acceptShape_eq_some_iff`). -/
def cmShapeAccepted_iff : Prop :=
  ∀ (m : Monitor) (zone : UInt32) (foreign hasVerts : UInt8) (verts : ByteArray),
    cmShapeAccepted (cmOnShape m zone foreign hasVerts verts) = true ↔
      m.ok = true ∧ ∃ sh, acceptShape m.cfg m.st zone.toNat (vertsOfRaw hasVerts verts)
        (foreign != 0) = some sh

/-- SECONDARY SPEC. **What the query about the mark returns**: whether the
model's state holds the mark of an unusable message for that zone
(`shapeUnusable`). -/
def cmShapeUnusable_eq : Prop :=
  ∀ (m : Monitor) (zone : UInt32),
    cmShapeUnusable m zone = shapeUnusable m.st.shapes zone.toNat

/-- SECONDARY SPEC. With plan 0 the command is not processed, or its source is
invalid whatever coordinates it carries. -/
def sourcePoints_of_plan_zero : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (h : cmdPlan cfg st now v = 0)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (p : Option (List Coords)),
 sourcePoints cfg st now p = none

/-- SECONDARY SPEC. With plan 1 the source has no points, whatever coordinates
the command carries. -/
def sourcePoints_of_plan_one : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (h : cmdPlan cfg st now v = 1)
      (p : Option (List Coords)),
    sourcePoints cfg st now p = some []

/-- SECONDARY SPEC. **Plan 0: nothing the shim could look up matters.** The
step of a command whose plan is 0 is the same for all scan coordinates, all
zone vertices and all claims, so the shim makes no lookup, as upstream makes
none, and need not run the simulation. -/
def step_cmd_of_plan_zero : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (p p' : Option (List Coords))
      (z z' : List (Option (List Coords)))
      (c c' : List Nat)
      (h : cmdPlan cfg st now v = 0),
    step cfg st (.cmd now v p z c) = step cfg st (.cmd now v p' z' c')

/-- SECONDARY SPEC. **Plan 1: the scan's coordinates do not matter.** The step
of a command whose plan is 1 is the same for all scan coordinates: the shim
looks up the transforms of the topic zones only. -/
def step_cmd_of_plan_one : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (p p' : Option (List Coords))
      (z : List (Option (List Coords)))
      (c : List Nat)
      (h : cmdPlan cfg st now v = 1),
    step cfg st (.cmd now v p z c) = step cfg st (.cmd now v p' z c)

/-- SECONDARY SPEC. The plan query on a monitor that is ok is `cmdPlan`; it
returns a number and no monitor, so it cannot change one. -/
def cmCmdPlan_of_ok : Prop :=
  ∀ (m : Monitor) (now lx ly lz ax ay az : UInt64) (h : m.ok = true),
    cmCmdPlan m now lx ly lz ax ay az =
      cmdPlan m.cfg m.st now.toNat (twistOfRaw lx ly lz ax ay az)

/-- SECONDARY SPEC. No call changes the configuration or whether the monitor
is ok. -/
def exec_cfg : Prop :=
  ∀ (m : Monitor) (c : Call),
 (c.exec m).cfg = m.cfg ∧ (c.exec m).ok = m.ok

/-- SECONDARY SPEC. Every call takes an ok monitor to the state `run` reaches
on the events it delivers. -/
def exec_st : Prop :=
  ∀ (m : Monitor) (c : Call) (h : m.ok = true),
    (c.exec m).st = (run m.cfg m.st c.events).1

/-- SECONDARY SPEC. No sequence of calls changes a monitor's configuration or
whether that configuration was accepted. -/
def foldl_exec_cfg : Prop :=
  ∀ (m : Monitor) (cs : List Call),
    (cs.foldl Call.exec m).cfg = m.cfg ∧ (cs.foldl Call.exec m).ok = m.ok

/-- SECONDARY SPEC. **Any sequence of calls is the sequence of its events.**
After any sequence of lifecycle, scan, shape and command calls, with no
condition on them, an ok monitor has the same configuration and the state
`run` reaches on the events the calls deliver. -/
def foldl_exec_run : Prop :=
  ∀ (m : Monitor) (cs : List Call) (h : m.ok = true),
    (cs.foldl Call.exec m).cfg = m.cfg ∧ (cs.foldl Call.exec m).ok = true ∧
    (cs.foldl Call.exec m).st = (run m.cfg m.st (events cs)).1

/-- SECONDARY SPEC. **Fail closed, on sequences.** If the monitor was not ok
when it was created, then after any calls whatever the answer to a command is
the stop for an invalid source if the node is active, and nothing if it is
not: never a pass and never a slowdown. -/
def foldl_exec_not_ok : Prop :=
  ∀ (m : Monitor)
      (cs : List Call)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (h : m.ok = false),
    (cmOnCmd (cs.foldl Call.exec m) now lx ly lz ax ay az hasPoints points zoneVerts claims).out =
      if (cs.foldl Call.exec m).st.phase = .active then .answer (some .stopSource) none
      else .silent

/-- SECONDARY SPEC. The codes determine the output. -/
def outputOfCodes_codes : Prop :=
  ∀ (o : Output),
    outputOfCodes (kindOf o) (reportOf o) (zoneOf o) (ratioOf o) (reportZoneOf o) = o

/-- SECONDARY SPEC. A published stop names a configured zone. -/
def step_publish_stopZone : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (h : (step cfg st e).2.velocity = some (.stopZone k)),
 k < cfg.zones.length

/-- SECONDARY SPEC. A published slowdown names a configured slowdown zone and
carries that zone's ratio, which is below the pattern of 1.0. -/
def step_publish_slowdown : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k r : Nat)
      (h : (step cfg st e).2.velocity = some (.slowdown k r)),
    r < F64.one ∧ ∃ z, cfg.zones[k]? = some z ∧ z.action = .slowdown r

/-- SECONDARY SPEC. A report names a configured zone. -/
def step_report_zone : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k : Nat)
      (h : (step cfg st e).2.report = some (.stop k) ∨
      (step cfg st e).2.report = some (.slowdown k) ∨
      (step cfg st e).2.report = some (.approach k)),
 k < cfg.zones.length

/-- SECONDARY SPEC. **The node reads back the model's output.** For an ok
monitor with at most 2³² zones, the five numbers that the queries return after
an event determine the output of `step` for that event exactly: the velocity
action, the report, and whether the event was a processed command at all.
Nothing is truncated on the way to C. -/
def readBack_eq : Prop :=
  ∀ (m : Monitor) (e : Event) (hok : m.ok = true) (hz : m.cfg.zones.length ≤ 2 ^ 32),
    outputOfCodes (cmOutKind (m.apply e)) (cmOutReport (m.apply e)) (cmOutZone (m.apply e)).toNat
      (cmOutRatio (m.apply e)).toNat (cmOutReportZone (m.apply e)).toNat =
        (step m.cfg m.st e).2

/-- SECONDARY SPEC. **End to end, as the node sees it.** For at most 2³²
zones, the five numbers the exported queries return after the command
determine the model's output for it: the velocity action, the report, and
whether the command was processed. -/
def cm_readBack_after : Prop :=
  ∀ (b : Builder)
      (cs : List Call)
      (now lx ly lz ax ay az : UInt64)
      (hasPoints : UInt8)
      (points zoneVerts claims : ByteArray)
      (hok : cmOk (cmNew b) = true)
      (hz : b.zones.length ≤ 2 ^ 32),
    let m := cmOnCmd (cs.foldl Call.exec (cmNew b)) now lx ly lz ax ay az hasPoints points
        zoneVerts claims
    outputOfCodes (cmOutKind m) (cmOutReport m) (cmOutZone m).toNat (cmOutRatio m).toNat
        (cmOutReportZone m).toNat =
      (step b.cfg (run b.cfg (State.init b.cfg) (events cs)).1
        (cmdEvent now lx ly lz ax ay az hasPoints points zoneVerts claims)).2

end ROSlean.CollisionMonitor.FFI.Spec
