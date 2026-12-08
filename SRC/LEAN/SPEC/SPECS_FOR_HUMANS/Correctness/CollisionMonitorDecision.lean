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
# Collision monitor: let through, slow down or stop

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected.
-/

/-!
## The rule

The complete rule for the answer to one driving command.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor's answer to a driving command follows one exact
rule. It lets the command through unchanged exactly when the monitor is
switched on, the command consists of ordinary numbers, the scan data is
usable, and no zone demands a stop or a slowdown. It slows the command by a
zone's factor exactly when, in the same situation, no stop zone is triggered
and that zone is the triggered slowdown zone with the strongest slowdown (the
earliest in the list if several tie). It limits the command by an approach
zone's factor exactly when, in the same situation, no stop zone is triggered
and that approach zone demands the smallest factor of all zones (the earliest
in the list if several tie). It orders a stop on behalf of a zone
exactly when that zone is the first triggered stop zone in the list. It orders
a stop for unusable scan data exactly when the scanner check is on and there
is no scan, the scan is too old, or the positions of its readings are missing.
The one exception: an answer that amounts to zero speed is held back (nothing
is sent) once zero speed has been called for continuously for longer than the
configured stop-repeat time. -/
def answer_rule : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        NoSlowdown (liveConfig cfg st zoneVerts claims).zones pts) ∧
      ¬ (v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.slowdown k r) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
      ¬ ((v.planarZero = true ∨ F64.isZero r = true) ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.approach k r) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        NoStop (liveConfig cfg st zoneVerts claims).zones pts ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
      ¬ ((v.planarZero = true ∨ F64.isZero r = true) ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k : Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some (.stopZone k) ↔
      st.phase = .active ∧ v.finite = true ∧
      (∃ pts, sourcePoints cfg st now scanPts = some pts ∧
        IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k) ∧
      ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .stopSource ↔
      st.phase = .active ∧ v.finite = true ∧ SourceInvalid cfg st now scanPts ∧
      ¬ (st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now))

end ROSlean.CollisionMonitor.Spec

/-!
## Stopping and letting through

The two things an operator most needs to know.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Suppose that, after any history since start-up, the monitor
is switched on, the scanner is enabled, the latest scan is not too old, and
the command comes with a usable position for each reading. If enough of the
scan's obstacle points lie inside a switched-on stop zone of fixed shape, the
answer to a command made of ordinary numbers is a stop, naming the first
triggered stop zone. The only exception is the one in the rule: a stop that
has already been called for longer than the stop-repeat time is no longer
repeated. -/
def obstacle_in_stop_zone_means_stop : Prop :=
  ∀ (cfg : Config)
      (es : List Event)
      (now : Nat)
      (v : Twist)
      (c : List Coords)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s : Scan)
      (j : Nat)
      (z : Zone)
      (sh : Shape)
      (hact : phaseAfter .unconfigured es = .active)
      (hf : v.finite = true)
      (he : cfg.sourceEnabled = true)
      (hlast : lastScan es .unconfigured none = some s)
      (hfresh : ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now))
      (hu : s.fits c = true)
      (hz : cfg.zones[j]? = some z)
      (hfix : z.shape = .fixed sh)
      (hs : z.action = .stop)
      (ht : z.triggered (s.points c) = true),
    ∃ k, IsFirstStop (liveConfig cfg (run cfg (State.init cfg) es).1 zoneVerts claims).zones
        (s.points c) k ∧
      (step cfg (run cfg (State.init cfg) es).1 (.cmd now v (some c) zoneVerts claims)).2.velocity =
        if (run cfg (State.init cfg) es).1.prevZero = true ∧
          (run cfg (State.init cfg) es).1.stopStamp + cfg.stopPubTimeout < now
        then none else some (.stopZone k)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: When a stop zone is triggered, the command is never let
through and never merely slowed, wherever the stop zone stands in the list of
zones. -/
def stop_beats_slowdown : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hs : z.action = .stop)
      (ht : z.triggered pts = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity ≠ some .pass ∧
      ∀ k r, (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity ≠ some (.slowdown k r)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Suppose that, after any history since start-up, the monitor
is switched on, the scanner is enabled, the latest scan is not too old, and
the command comes with a usable position for each reading. If no zone is
triggered by the scan's obstacle points and every approach zone is told 'no
collision expected', a command made of ordinary numbers that is not already
zero is passed on exactly as it was given. -/
def clear_surroundings_mean_unchanged_command : Prop :=
  ∀ (cfg : Config)
      (es : List Event)
      (now : Nat)
      (v : Twist)
      (c : List Coords)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s : Scan)
      (hact : phaseAfter .unconfigured es = .active)
      (hf : v.finite = true)
      (hnz : v.planarZero = false)
      (he : cfg.sourceEnabled = true)
      (hlast : lastScan es .unconfigured none = some s)
      (hfresh : ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now))
      (hu : s.fits c = true)
      (hno : ∀ z ∈ (liveConfig cfg (run cfg (State.init cfg) es).1 zoneVerts claims).zones,
      z.triggered (s.points c) = false)
      (hcl : ∀ z ∈ (liveConfig cfg (run cfg (State.init cfg) es).1 zoneVerts claims).zones,
      ∀ c', z.action = .approach c' → c' = F64.one),
    (step cfg (run cfg (State.init cfg) es).1 (.cmd now v (some c) zoneVerts claims)).2.velocity =
      some .pass

end ROSlean.CollisionMonitor.Spec

/-!
## Never faster, never weaker

The monitor can only take speed away.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Whatever the monitor sends, at any moment of any run, is the
unchanged command, a stop, or the command scaled by a factor that is at least
0 and strictly below 1. A slowdown factor is always the one configured for the
zone it names, and an approach factor always belongs to an approach zone,
whatever outside estimate was supplied. -/
def monitor_never_speeds_the_robot_up : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (o : Output)
      (a : Action)
      (h : o ∈ (run cfg st es).2)
      (ha : o.velocity = some a),
    a = .pass ∨ (∃ k, a = .stopZone k) ∨ a = .stopSource ∨
      (∃ k r, a = .slowdown k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.action = .slowdown r) ∨
      ∃ k r, a = .approach k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.isApproach = true) ∧
  (∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k r : Nat)
      (h : (step cfg st e).2.velocity = some (.slowdown k r)),
    r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074) ∧
  (∀ (cfg : Config)
      (st : State)
      (e : Event)
      (k r : Nat)
      (h : (step cfg st e).2.velocity = some (.approach k r)),
    r < 0x8000000000000000 ∧ magVal 52 r < 2 ^ 1074)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: When the monitor decides on a slowdown, its factor is no
larger than the factor demanded by any zone. In particular, if after any
history a slowdown zone of fixed shape is triggered by a fresh scan, the
decision is a stop, or a slowdown or approach limit at least as strong as that
zone's factor. -/
def slowdown_is_strong_enough_for_every_zone : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (k r : Nat)
      (pts : List Point)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (h : evaluate cfg st now scanPts zoneVerts claims = .slowdown k r)
      (z : Zone)
      (rz : Nat)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hd : z.demand pts = some rz),
 r ≤ rz) ∧
  (∀ (cfg : Config)
      (es : List Event)
      (now : Nat)
      (c : List Coords)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s : Scan)
      (j : Nat)
      (z : Zone)
      (sh : Shape)
      (rz : Nat)
      (he : cfg.sourceEnabled = true)
      (hlast : lastScan es .unconfigured none = some s)
      (hfresh : ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now))
      (hu : s.fits c = true)
      (hz : cfg.zones[j]? = some z)
      (hfix : z.shape = .fixed sh)
      (ha : z.action = .slowdown rz)
      (ht : z.triggered (s.points c) = true)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg (run cfg (State.init cfg) es).1 now (some c) zoneVerts claims = .stopZone k)
        ∨
      (∃ k r, evaluate cfg (run cfg (State.init cfg) es).1 now (some c) zoneVerts claims =
          .slowdown k r ∧
        r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg (run cfg (State.init cfg) es).1 zoneVerts claims).zones
          (s.points c) k r) ∨
      ∃ k r, evaluate cfg (run cfg (State.init cfg) es).1 now (some c) zoneVerts claims = .approach
          k r ∧
        r ≤ rz ∧
        IsBestApproach (liveConfig cfg (run cfg (State.init cfg) es).1 zoneVerts claims).zones
          (s.points c) k r)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Seeing more never makes the monitor more permissive. If a
set of obstacle points leads to a slowdown, any larger set leads to a stop or
to a slowdown at least as strong, never to letting the command through. If a
scan leads to a stop, a scan with the same readings and additional ones (taken
at the same time, with the same range limits) leads to a stop too. -/
def more_obstacles_never_relax_the_answer : Prop :=
  (∀ (cfg : Config)
      {pts pts' : List Point}
      (h : pts.Sublist pts')
      (k r : Nat)
      (hk : zonesAction cfg pts = .slowdown k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (stamp rangeMin rangeMax : Nat)
      {bs bs' : List Beam}
      {c c' : List Coords}
      (hc : c.length = bs.length)
      (hc' : c'.length = bs'.length)
      (h : (bs.zip c).Sublist (bs'.zip c'))
      (hs : (evaluate cfg { st with scan := some ⟨stamp, rangeMin, rangeMax, bs⟩ } now (some c)
      zoneVerts claims).isStop = true),
    (evaluate cfg { st with scan := some ⟨stamp, rangeMin, rangeMax, bs'⟩ } now (some c')
      zoneVerts claims).isStop = true)

end ROSlean.CollisionMonitor.Spec

/-!
## Details of the answer

Smaller facts that make the rule unambiguous.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The zone named in a stop is determined uniquely, and so are
the zone and the factor named in a slowdown: two different readings of the
rule cannot disagree. -/
def zone_named_in_the_answer_is_unique : Prop :=
  (∀ {zones : List Zone}
      {pts : List Point}
      {k k' : Nat}
      (h : IsFirstStop zones pts k)
      (h' : IsFirstStop zones pts k'),
 k = k') ∧
  (∀ {zones : List Zone}
      {pts : List Point}
      {k k' r r' : Nat}
      (h : IsBestSlowdown zones pts k r)
      (h' : IsBestSlowdown zones pts k' r'),
    k = k' ∧ r = r')

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The stored scan affects the answer only through its time,
its number of readings and the obstacle points it yields: two scans that agree
on these three are answered alike. -/
def answer_depends_only_on_obstacle_points : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (s s' : Scan)
      (hstamp : s.stamp = s'.stamp)
      (hlen : s.beams.length = s'.beams.length)
      (hpts : ∀ c, s.points c = s'.points c),
    (step cfg { st with scan := some s } (.cmd now v scanPts zoneVerts claims)).2 =
      (step cfg { st with scan := some s' } (.cmd now v scanPts zoneVerts claims)).2

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: With no obstacle points at all, a zone is triggered exactly
when it is switched on, has a shape, and its required number of points is
zero. -/
def zone_that_needs_no_points : Prop :=
  ∀ (z : Zone),
    z.triggered [] = true ↔ z.enabled = true ∧ z.shape.isSet = true ∧ z.minPoints = 0

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For every command it handles, the monitor's answer has two
parts, a speed decision and a status report, and it remembers the status it
reported, whether or not anything was sent. -/
def answer_has_a_speed_part_and_a_status_part : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 =
      .answer (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity
        (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevReport =
      (evaluate cfg st now scanPts zoneVerts claims).report v)

end ROSlean.CollisionMonitor.Spec

/-!
## One command at a time, in any situation

The specs above speak of whole runs since start-up. The ones in this section
speak of a single command and hold in *any* situation, whatever is remembered
at that moment, including situations that no run from start-up could produce.
The whole-run specs are proved from these; they are listed here because they
are the simplest statements of what happens to one command.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: the monitor sends a speed
decision exactly when it is switched on, the command consists of ordinary
numbers, the decision is the one the zones and the scan call for, and it is
not a zero-speed decision that has already been repeated for longer than the
stop-repeat time. It sends no speed decision exactly when it is switched off,
or the command is not made of ordinary numbers, or that zero-speed exception
applies. It sends a status report exactly when it is switched on, the command
consists of ordinary numbers, and the status differs from the one it reported
last. -/
def answer_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (a : Action),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some a ↔
      st.phase = .active ∧ v.finite = true ∧ evaluate cfg st now scanPts zoneVerts claims = a ∧
        ¬ (a.yieldsZero v = true ∧ st.prevZero = true ∧
          st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ↔
      st.phase ≠ .active ∨ v.finite = false ∨
        ((evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = true ∧
          st.stopStamp + cfg.stopPubTimeout < now)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (r : Report),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report = some r ↔
      st.phase = .active ∧ v.finite = true ∧
        (evaluate cfg st now scanPts zoneVerts claims).report v = r ∧ r ≠ st.prevReport)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: if the monitor is switched
on, the command consists of ordinary numbers, the scan data is usable and a
stop zone is triggered, then a stop is called for, naming the first triggered
stop zone. Any stop that is called for, whether by a zone or for unusable scan
data, is sent, unless zero speed has already been called for longer than the
stop-repeat time; then, and only then, it is held back. -/
def stop_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hs : z.action = .stop)
      (ht : z.triggered pts = true),
    ∃ k, IsFirstStop (liveConfig cfg st zoneVerts claims).zones pts k ∧
      evaluate cfg st now scanPts zoneVerts claims = .stopZone k ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
        else some (.stopZone k)) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (h : (evaluate cfg st now scanPts zoneVerts claims).isStop = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
      else some (evaluate cfg st now scanPts zoneVerts claims))

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For any single event in any situation: whatever speed
decision the monitor sends is the unchanged command, a stop, a slowdown by the
factor configured for the zone it names, or an approach limit belonging to an
approach zone, and every such factor is strictly below 1. -/
def never_speeds_up_for_one_event : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (e : Event)
      (a : Action)
      (h : (step cfg st e).2.velocity = some a),
    a = .pass ∨ (∃ k, a = .stopZone k) ∨ a = .stopSource ∨
      (∃ k r, a = .slowdown k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.action = .slowdown r) ∨
      ∃ k r, a = .approach k r ∧ r < F64.one ∧
        ∃ z, cfg.zones[k]? = some z ∧ z.isApproach = true

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation with usable scan data: if a
zone demands a slowdown factor below 1 (in particular, if a slowdown zone with
such a factor is triggered), the decision is a stop, or a slowdown or approach
limit with a factor no larger than that; the factor chosen is then the
smallest demanded by any zone, named after the first zone that demands it. -/
def slowdown_is_strong_enough_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (rz : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (ha : z.action = .slowdown rz)
      (ht : z.triggered pts = true)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (z : Zone)
      (rz : Nat)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hz : z ∈ (liveConfig cfg st zoneVerts claims).zones)
      (hd : z.demand pts = some rz)
      (hlt : rz < F64.one),
    (∃ k, evaluate cfg st now scanPts zoneVerts claims = .stopZone k) ∨
      (∃ k r, evaluate cfg st now scanPts zoneVerts claims = .slowdown k r ∧ r ≤ rz ∧
        IsBestSlowdown (liveConfig cfg st zoneVerts claims).zones pts k r) ∨
      ∃ k r, evaluate cfg st now scanPts zoneVerts claims = .approach k r ∧ r ≤ rz ∧
        IsBestApproach (liveConfig cfg st zoneVerts claims).zones pts k r)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation: if the monitor is switched
on, the command consists of ordinary numbers, the scan data is usable, no zone
is triggered and every approach zone is told 'no collision expected', then the
decision is to let the command through. A command that is not zero is then
always sent unchanged; a command that is itself zero is sent too, unless zero
speed has already been called for longer than the stop-repeat time. -/
def clear_surroundings_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
        F64.one),
    evaluate cfg st now scanPts zoneVerts claims = .pass ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if v.planarZero = true ∧ st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now
        then none else some .pass) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (pts : List Point)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hnz : v.planarZero = false)
      (hpts : sourcePoints cfg st now scanPts = some pts)
      (hno : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, z.triggered pts = false)
      (hcl : ∀ z ∈ (liveConfig cfg st zoneVerts claims).zones, ∀ c, z.action = .approach c → c =
        F64.one),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some .pass)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Adding obstacle points never makes the zones more
permissive. If a set of points leads to a stop naming some zone, every larger
set leads to a stop naming that zone or an earlier one. If a set of points
leads to a limiting factor, every larger set leads to a stop or to a factor no
larger. -/
def more_obstacle_points_never_lift_a_stop : Prop :=
  (∀ (cfg : Config)
      {pts pts' : List Point}
      (h : pts.Sublist pts')
      (k : Nat)
      (hk : zonesAction cfg pts = .stopZone k),
    ∃ k', k' ≤ k ∧ zonesAction cfg pts' = .stopZone k') ∧
  (∀ (cfg : Config)
      {pts pts' : List Point}
      (h : pts.Sublist pts')
      (k r : Nat)
      (hb : IsBest cfg.zones pts k r),
    (∃ k', zonesAction cfg pts' = .stopZone k') ∨
      (∃ k' r', zonesAction cfg pts' = .slowdown k' r' ∧ r' ≤ r) ∨
      ∃ k' r', zonesAction cfg pts' = .approach k' r' ∧ r' ≤ r)

end ROSlean.CollisionMonitor.Spec
