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
# Secondary specs: `CollisionMonitor.Basic`

A *secondary spec* is a proved statement that some other spec's proof relies
on: a stepping stone, like a lemma behind a theorem. Nothing here needs to be
read to know what the software guarantees; the specs for humans are in
`SPECS_FOR_HUMANS`. Each statement below is proved in
`ROSlean.CollisionMonitor.Basic` under the same name, and the proof is tied to
this statement in `ROSlean.Verified.Secondary.CollisionMonitor.Basic`.
-/

namespace ROSlean.CollisionMonitor.Spec

open ROSleanCore.CollisionMonitor

/-- SECONDARY SPEC. R11, N32: a zone triggers iff it is enabled, has a shape,
and at least `minPoints` of the points are inside its shape. -/
def triggered_iff : Prop :=
  ∀ (z : Zone) (pts : List Point),
    z.triggered pts = true ↔
      z.enabled = true ∧ z.shape.isSet = true ∧ z.minPoints ≤ pts.countP z.shape.contains

/-- SECONDARY SPEC. N32: a zone without shape never triggers, whatever
`minPoints` is. -/
def not_triggered_of_topic : Prop :=
  ∀ (z : Zone) (pts : List Point) (h : z.shape = .topic),
    z.triggered pts = false

/-- SECONDARY SPEC. R8, N27: the robot must stop for its source iff the source
is invalid. -/
def sourcePoints_eq_none_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords)),
    sourcePoints cfg st now scanPts = none ↔ SourceInvalid cfg st now scanPts

/-- SECONDARY SPEC. R5 to R8, N22, N27: the zones are tested against `pts` iff
one of

* the source is disabled and `pts = []` (R6); * the timeout is 0, no scan is
stored and `pts = []` (R8); * a scan is stored and is not too old (R7), and
either the command carries coordinates `c` that fit it and `pts` are the
scan's valid points under `c`, or it carries none that fit, the timeout is 0
and `pts = []` (N27). -/
def sourcePoints_eq_some_iff : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (pts : List Point),
    sourcePoints cfg st now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ s.fits c = true ∧ pts = s.points c) ∨
          (NoScanPoints st scanPts ∧ cfg.sourceTimeout = 0 ∧ pts = [])))

/-- SECONDARY SPEC. R12: `firstStop` returns the index of the first triggered
stop zone. -/
def firstStop_eq_some_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point) (k : Nat),
    firstStop cfg pts = some k ↔ IsFirstStop cfg.zones pts k

/-- SECONDARY SPEC. R12: `firstStop` returns nothing iff no stop zone is
triggered. -/
def firstStop_eq_none_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point),
    firstStop cfg pts = none ↔ NoStop cfg.zones pts

/-- SECONDARY SPEC. R13, N39: `bestSlowdown` selects zone `k` with ratio `r`
iff `k` is the first zone that demands the smallest ratio pattern, and that is
below the pattern of 1.0. -/
def bestSlowdown_eq_some_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point) (k r : Nat),
    bestSlowdown cfg pts = (r, some k) ↔ IsBest cfg.zones pts k r

/-- SECONDARY SPEC. R13, N39: `bestSlowdown` selects nothing iff no zone
demands a ratio below 1. -/
def bestSlowdown_snd_eq_none_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point),
    (bestSlowdown cfg pts).2 = none ↔ NoSlowdown cfg.zones pts

/-- SECONDARY SPEC. R12: the zones demand a stop named after zone `k` iff `k`
is the first triggered stop zone. -/
def zonesAction_eq_stopZone_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point) (k : Nat),
    zonesAction cfg pts = .stopZone k ↔ IsFirstStop cfg.zones pts k

/-- SECONDARY SPEC. R12, R13: the zones demand a slowdown by `r`, named after
zone `k`, iff no stop zone is triggered and `k` is the best zone, a slowdown
zone, with ratio `r`. -/
def zonesAction_eq_slowdown_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point) (k r : Nat),
    zonesAction cfg pts = .slowdown k r ↔
      NoStop cfg.zones pts ∧ IsBestSlowdown cfg.zones pts k r

/-- SECONDARY SPEC. R14: the zones leave the command alone iff no stop zone is
triggered and no zone demands a ratio below 1. -/
def zonesAction_eq_pass_iff : Prop :=
  ∀ (cfg : Config) (pts : List Point),
    zonesAction cfg pts = .pass ↔ NoStop cfg.zones pts ∧ NoSlowdown cfg.zones pts

/-- SECONDARY SPEC. The action depends on the zones and the points only
through, for each zone in order: whether it is a triggered stop zone, the
ratio it demands, and whether it is an approach zone. -/
def zonesAction_eq_of_map : Prop :=
  ∀ (cfg cfg' : Config)
      (pts pts' : List Point)
      (h : cfg.zones.map (fun z => (z.isStop && z.triggered pts, z.demand pts, z.isApproach)) =
      cfg'.zones.map (fun z => (z.isStop && z.triggered pts', z.demand pts', z.isApproach))),
    zonesAction cfg pts = zonesAction cfg' pts'

/-- SECONDARY SPEC. The action depends on the points only through which zones
they trigger. -/
def zonesAction_congr : Prop :=
  ∀ (cfg : Config)
      (pts pts' : List Point)
      (h : ∀ z ∈ cfg.zones, z.triggered pts = z.triggered pts'),
    zonesAction cfg pts = zonesAction cfg pts'

/-- SECONDARY SPEC. Filling in a shape changes neither the action nor the
flag. The threshold is the configured one, except for a topic zone whose entry
is the mark of an unusable message (ND6), where it is 0. -/
def withShape_fields : Prop :=
  ∀ (z : Zone) (sh : Option TopicShape),
    (z.withShape sh).action = z.action ∧
      ((z.withShape sh).minPoints = z.minPoints ∨
        (z.shape = .topic ∧ (∃ t, sh = some t ∧ t.unusable = true) ∧
          (z.withShape sh).minPoints = 0)) ∧
      (z.withShape sh).enabled = z.enabled

/-- SECONDARY SPEC. A fixed zone is not affected by the state. -/
def withShape_of_fixed : Prop :=
  ∀ (z : Zone) (sh : Option TopicShape) (s : Shape) (h : z.shape = .fixed s),
 z.withShape sh = z

/-- SECONDARY SPEC. N32: a topic zone without shape stays without one. -/
def withShape_none : Prop :=
  ∀ (z : Zone),
 z.withShape none = z

/-- SECONDARY SPEC. A topic zone with an entry is the polygon of the entry's
current vertices; its threshold is the configured one, or 0 if the entry is
the mark of an unusable message (ND6). -/
def withShape_of_topic : Prop :=
  ∀ (z : Zone) (sh : TopicShape) (h : z.shape = .topic),
    z.withShape (some sh) =
      { z with shape := .fixed (.polygon sh.current),
               minPoints := if sh.unusable then 0 else z.minPoints }

end ROSlean.CollisionMonitor.Spec
