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
# Collision monitor: switching on and off, and zones that change shape

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. Like other parts of the robot, the
monitor is taken through stages: set up, switched on (active), switched off
again, reset, shut down. Some zones get their shape from messages that arrive
while the robot runs.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## Switched off means silent

The monitor only ever speaks while it is switched on.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: The monitor sends nothing at all unless it is switched on.
Proved, for any run of events: (1) from start-up, nothing is sent before the
first switch-on request, (2) nothing between a switch-off request and the
next switch-on request, and (3) nothing ever again after a shut-down request;
(4) from any situation in which it is not switched on, it stays so and sends
nothing until a switch-on request comes; (5) after shut-down no event changes
anything any more; (6) the headline itself: whenever anything is sent or
acknowledged in a run, it is for a driving command of ordinary numbers that
arrived while the monitor was switched on. What the stage requests do:
what_the_stage_requests_do. The start-up situation in (1):
settings_are_recorded_as_given (11). 'Ordinary numbers':
ordinary_number_means_neither_infinite_nor_not_a_number. What such a command
gets: answer_for_one_command. Read from the code, not proved: a run of events is
the program's run, which handles the events one after the other, each from
the situation the one before left. -/
def silent_unless_switched_on : Prop :=
  (∀ (cfg : Config)
      (es : List Event)
      (n : Nat)
      (e : Event)
      (he : es[n]? = some e)
      (hno : ∀ m, m < n → es[m]? ≠ some .activate),
    (run cfg (State.init cfg) es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (m n : Nat)
      (e : Event)
      (hmn : m < n)
      (hm : es[m]? = some .deactivate)
      (he : es[n]? = some e)
      (hno : ∀ j, m < j → j < n → es[j]? ≠ some .activate),
    (run cfg st es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (m n : Nat)
      (e : Event)
      (hmn : m < n)
      (hm : es[m]? = some .shutdown)
      (he : es[n]? = some e),
    (run cfg st es).2[n]? = some .silent) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (hp : st.phase ≠ .active)
      (h : ∀ e ∈ es, e ≠ .activate),
    (run cfg st es).1.phase ≠ .active ∧ ∀ o ∈ (run cfg st es).2, o = .silent) ∧
  (∀ (cfg : Config) (st : State) (e : Event) (h : st.phase = .finalized),
    step cfg st e = (st, .silent)) ∧
  (∀ (cfg : Config)
      (st : State)
      (es : List Event)
      (n : Nat)
      (o : Output)
      (h : (run cfg st es).2[n]? = some o)
      (ho : o ≠ .silent),
    ∃ now v scanPts zoneVerts claims, es[n]? = some (.cmd now v scanPts zoneVerts claims) ∧
      (run cfg st (es.take n)).1.phase = .active ∧ v.finite = true)

/-- PRIMARY SPEC: What the five stage requests do, and which stage the
monitor is in after any events. Proved: (1) in any situation, 'set up' takes
the monitor from not set up to set up, 'switch on' from set up to switched
on, 'switch off' from switched on back to set up, forgetting that zeros were
being repeated and setting the remembered status back to 'normal'; 'clean up'
from set up back to not set up, discarding the stored scan and every received
shape; 'shut down' ends it from any stage; a request that does not fit the
current stage changes nothing, and nothing is sent for any of them; (2) the
stage after a run of events is the one worked out from the stage before it
and the events alone (phaseAfter in SPEC/DEFS/CollisionMonitor/Trace.lean,
which other specs use to say 'after these events the monitor is set up'):
with no events it is the stage before, and otherwise it is worked out from
the stage the first event leaves and the remaining events. Which stage an
event leaves: (1) for the stage requests; scan_changes_only_the_stored_scan,
shape_message_changes_only_its_own_zone (1), answer_for_one_command (4) and
the two specs for a command that is not handled
(command_while_switched_off_is_dropped, non_numeric_command_is_dropped) say
that no other event changes it. Read from the code, not proved: a run of
events is the program's run. -/
def what_the_stage_requests_do : Prop :=
  (∀ (cfg : Config) (st : State),
    step cfg st .configure =
        (if st.phase = .unconfigured then { st with phase := .inactive } else st, .silent) ∧
      step cfg st .activate =
        (if st.phase = .inactive then { st with phase := .active } else st, .silent) ∧
      step cfg st .deactivate =
        (if st.phase = .active then
            { st with phase := .inactive, prevZero := false, prevReport := .normal }
          else st, .silent) ∧
      step cfg st .cleanup =
        (if st.phase = .inactive then
            { st with phase := .unconfigured, scan := none,
                      shapes := st.shapes.map (fun _ => none) }
          else st, .silent) ∧
      step cfg st .shutdown = ({ st with phase := .finalized }, .silent)) ∧
  (∀ (cfg : Config) (st : State) (es : List Event),
    (run cfg st es).1.phase = phaseAfter st.phase es ∧
      phaseAfter st.phase [] = st.phase ∧
      ∀ e es', phaseAfter st.phase (e :: es') = phaseAfter (step cfg st e).1.phase es')

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: Right after the monitor is switched on, the next command
made of ordinary numbers always gets an answer, including a stop, however many
scans and shape messages arrive before it: a stop is never held back just
because stops had been repeated for a long time before the monitor was
switched off. Its status report is sent too, unless the status is 'normal'.
Proved: from start-up, take any events after which the monitor is set up but
not switched on, then a switch-on request, then any number of scans and shape
messages. Then (1) the monitor is switched on; (2) a command of ordinary
numbers that comes next gets the speed decision that the zones and the scan
call for at that moment, sent; (3) its status is sent unless it is 'normal'.
'Set up but not switched on' is worked out from the stage requests among the
events (phaseAfter, in SPEC/DEFS/CollisionMonitor/Trace.lean; that it is the
monitor's stage after those events: what_the_stage_requests_do (2)); the
start-up situation is the one in
settings_are_recorded_as_given (11). The scans and shape messages are the
events ScanOrShape allows (SPEC/DEFS/CollisionMonitor/Basic.lean). 'Ordinary
numbers': ordinary_number_means_neither_infinite_nor_not_a_number. The
decision the zones and the scan call for: answer_for_one_command (8); the
status of a decision: answer_for_one_command (7). This is for a command that
arrives with a clock reading; one without is answered with a stop if it is
handled (no_clock_means_stop). -/
def first_command_after_switching_on_is_answered : Prop :=
  ∀ (cfg : Config)
      (es mid : List Event)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hin : phaseAfter .unconfigured es = .inactive)
      (hmid : ∀ e ∈ mid, ScanOrShape e)
      (hf : v.finite = true),
    (run cfg (State.init cfg) (es ++ .activate :: mid)).1.phase = .active ∧
      (step cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1
          (.cmd now v scanPts zoneVerts claims)).2.velocity =
        some (evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
          zoneVerts claims) ∧
      (step cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1
          (.cmd now v scanPts zoneVerts claims)).2.report =
        if (evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
            zoneVerts claims).report v = .normal then none
        else some ((evaluate cfg (run cfg (State.init cfg) (es ++ .activate :: mid)).1 now scanPts
          zoneVerts claims).report v)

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

/-- PRIMARY SPEC: In any situation in which the monitor is not switched on, a
driving command changes nothing the monitor remembers, and nothing is sent for
it. -/
def command_while_switched_off_is_dropped : Prop :=
  ∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (h : st.phase ≠ .active),
    step cfg st (.cmd now v scanPts zoneVerts claims) = (st, .silent)

end ROSlean.CollisionMonitor.Spec

/-!
## Zones whose shape arrives while running

A zone can take its shape from messages, for example to follow the robot's
changing outline.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A shape message changes something only if it is accepted,
and then only the stored shape of its own zone. Proved: (1) an accepted
message replaces the stored shape of its zone, any other message changes
nothing, and nothing is sent for either; (2) a message is accepted exactly
when the monitor is set up or switched on, the zone takes its shape from
messages, corner positions in the robot's frame were handed over with it, and
it has at least three corners; what is stored is then the corners rounded to
whole millimetres, with the note whether the message came in a frame other
than the robot's, or, if a rounded corner is more than 999997 mm from the
robot along an axis, the mark 'unusable' with no corners; (3) an accepted
message that carries the shape the zone already has changes nothing; (4)
replacing the shape of one zone leaves every other zone's stored shape as it
was, and puts the new shape in the zone's own slot if the list of stored
shapes has one for it; (5) if the shapes of all zones but one are the same,
the zones' decision can differ only if that one zone is triggered differently
or demands a different factor; (6) in every run from start-up the list of
stored shapes has one slot per configured zone, so there (1) does replace the
shape of the zone. In a situation that no run produces, with fewer slots than
zones, an accepted message for a zone without a slot changes nothing. (5)
speaks of the zones with their stored shapes filled in (Config.withShapes,
read from the code); for a command the estimates are filled in as well
(zones_tested_are_the_configured_zones), which (5) does not cover. Triggered
and demands: zone_is_triggered_exactly_when, what_a_zone_demands. Start-up:
settings_are_recorded_as_given (11). A driving command changes stored shapes only by refreshing
them: answer_for_one_command (4) and (5),
refreshed_shape_has_the_positions_handed_over. How far rounding moves a
corner, and which corners end up within the limit:
rounding_errors_are_small_and_cautious (5) to (7). What the mark 'unusable'
does: unusable_shape_means_stop. The zones' decision in (5):
what_the_zones_decide. That no corner positions are
handed over when the message cannot be placed in the robot's frame is a
decision of the surrounding program, not covered here. -/
def shape_message_changes_only_its_own_zone : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool),
    step cfg st (.shape k verts foreign) =
      match acceptShape cfg st k verts foreign with
      | some sh => ({ st with shapes := st.shapes.set k (some sh) }, .silent)
      | none => (st, .silent)) ∧
  (∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape),
    acceptShape cfg st k verts foreign = some sh ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        (((∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997) ∧
            sh = ⟨foreign, vs.map vertexPointMm, false⟩) ∨
          ((∃ v ∈ vs, 999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs) ∧
            sh = ⟨false, [], true⟩))) ∧
  (∀ (cfg : Config)
      (st : State)
      (k : Nat)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape)
      (h : acceptShape cfg st k verts foreign = some sh)
      (hs : st.shapes[k]? = some (some sh)),
 (step cfg st (.shape k verts foreign)).1 = st) ∧
  (∀ (st : State) (k : Nat) (sh : TopicShape),
    (k < st.shapes.length → (st.shapes.set k (some sh))[k]? = some (some sh)) ∧
      ∀ j, j ≠ k → (st.shapes.set k (some sh))[j]? = st.shapes[j]?) ∧
  (∀ (cfg : Config)
      (shapes shapes' : List (Option TopicShape))
      (k : Nat)
      (pts : List Point)
      (hother : ∀ j, j ≠ k → shapes.getD j none = shapes'.getD j none)
      (hk : ∀ z z', (cfg.withShapes shapes).zones[k]? = some z →
      (cfg.withShapes shapes').zones[k]? = some z' →
      z.triggered pts = z'.triggered pts ∧ z.demand pts = z'.demand pts),
    zonesAction (cfg.withShapes shapes) pts = zonesAction (cfg.withShapes shapes') pts) ∧
  (∀ (cfg : Config) (es : List Event),
    (run cfg (State.init cfg) es).1.shapes.length = cfg.zones.length)

/-- PRIMARY SPEC: What the refresh of a stored shape for a command gives.
(1) If the shape was received in a frame other than the robot's, and the
command hands over as many positions as the shape has corners, each, after
rounding to whole millimetres, at most 999997 mm from the robot's origin
along both axes, then the corners become
exactly those positions, rounded to whole millimetres, and nothing else about
the stored shape changes. (rounding_errors_are_small_and_cautious proves that
this rounding moves a corner by at most half a millimetre along each axis, and
polygon_edge_is_covered_by_a_safety_margin that the edges of the rounded shape
are still covered.) (2) In every other case the stored shape stays
exactly as it was: the shape was received in the robot's own frame, or the
command hands over no positions for it, or not as many as it has corners, or
one of them is beyond that limit. -/
def refreshed_shape_has_the_positions_handed_over : Prop :=
  (∀ (sh : TopicShape) (vs : List Coords)
      (hf : sh.foreign = true)
      (hlen : vs.length = sh.current.length)
      (hr : ∀ v ∈ vs, (vertexPointMm v).x.natAbs ≤ 999997 ∧ (vertexPointMm v).y.natAbs ≤ 999997),
    sh.refresh (some vs) = { sh with current := vs.map vertexPointMm }) ∧
  (∀ (sh : TopicShape) (verts : Option (List Coords))
      (h : sh.foreign = false ∨ verts = none ∨
        ∃ vs, verts = some vs ∧
          (vs.length ≠ sh.current.length ∨
            ∃ v ∈ vs,
              (999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs))),
    sh.refresh verts = sh)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: If an accepted shape message for an enabled stop zone has
a corner that is unusable (after rounding to whole millimetres it is more
than 999997 mm from the robot along an axis, which is also what a corner that
is not an ordinary number gives: rounding_errors_are_small_and_cautious (5)),
the zone is marked unusable, and from then on every speed decision the
monitor sends is a stop (for a zone or for unusable scan data),
until a later shape message for that zone is accepted or the monitor is
cleaned up. Proved: (1) this, over a run from start-up: after any events, a
message for the zone installs the mark; then follow any events among which
no message for that zone is accepted and no clean-up request takes effect
(one takes effect only while the monitor is set up but not switched on);
whatever speed decision is sent for the next event is a stop. So a message
that is ignored (fewer than three corners, or no positions handed over) does
not lift the mark, and neither does switching the monitor off and on; (2) a
message installs the mark exactly when the monitor is set up or switched on,
the zone takes its shape from messages, positions were handed over, there
are at least three corners and one of them is beyond the limit; (3) marking
a zone unusable never makes it less cautious than any shape it could have
had: whatever would have triggered it still does. When a message is accepted
at all: shape_message_changes_only_its_own_zone (2). What a clean-up request
does: what_the_stage_requests_do (1). This spec is about stop zones. An
enabled slowdown or approach zone that is marked unusable counts as triggered
by any points too (zones_tested_are_the_configured_zones (3),
zone_is_triggered_exactly_when). What it then demands and what the answer is:
what_a_zone_demands, answer_rule. That is not restated here.
Commands without a clock reading among the events are answered with a stop
anyway (no_clock_means_stop). Start-up: settings_are_recorded_as_given (11).
Read from the code, not proved: a run of events is the program's run; (3)
speaks of a zone with a given shape filled in (Zone.withShape). -/
def unusable_shape_means_stop : Prop :=
  (∀ (cfg : Config)
      (pre mid : List Event)
      (e : Event)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (ha : z0.action = .stop)
      (hen : z0.enabled = true)
      (verts : Option (List Coords))
      (foreign : Bool)
      (sh : TopicShape)
      (hacc : acceptShape cfg (run cfg (State.init cfg) pre).1 k verts foreign = some sh)
      (hu : sh.unusable = true)
      (hmid : ∀ (j : Nat) (e' : Event), mid[j]? = some e' →
        (∀ verts' foreign', e' = .shape k verts' foreign' →
          acceptShape cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1
            k verts' foreign' = none) ∧
        (e' = .cleanup →
          (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid.take j)).1.phase ≠
            .inactive))
      (a : Action)
      (h : (step cfg (run cfg (State.init cfg) (pre ++ .shape k verts foreign :: mid)).1 e).2.velocity
      = some a),
 (a = .stopSource ∨ ∃ k', a = .stopZone k')) ∧
  (∀ (cfg : Config) (st : State) (k : Nat) (verts : Option (List Coords)) (foreign : Bool),
    (∃ sh, acceptShape cfg st k verts foreign = some sh ∧ sh.unusable = true) ↔
      (st.phase = .inactive ∨ st.phase = .active) ∧
      (∃ z, cfg.zones[k]? = some z ∧ z.shape = .topic) ∧
      ∃ vs, verts = some vs ∧ 3 ≤ vs.length ∧
        ∃ v ∈ vs,
              (999997 < (vertexPointMm v).x.natAbs ∨ 999997 < (vertexPointMm v).y.natAbs)) ∧
  (∀ (z0 : Zone)
      (o : Option TopicShape)
      (t : TopicShape)
      (pts : List Point)
      (h : z0.shape = .topic)
      (hu : t.unusable = true)
      (ht : (z0.withShape o).triggered pts = true),
    (z0.withShape (some t)).triggered pts = true)

end ROSlean.CollisionMonitor.Spec

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: A caveat, kept from the original software: a zone that takes
its shape from messages does nothing until the first such message is accepted
(after start-up or a reset); messages that are not accepted do not count. So
a stop zone that has not yet received a shape does not stop the robot.
Proved: from start-up, take any events after which the monitor is not set up
(for example none at all, or a run whose last stage request that took effect
is a clean-up), then any events among which no shape message for the zone is
accepted. Then (1) for the next event the zone is named in no stop, no
slowdown, no approach limit and no status report; (2) no shape is stored for
the zone at that point. The same holds in any situation in which no shape is
stored for the zone: approach_zone_without_shape_never_acts (2).
When a message is accepted: shape_message_changes_only_its_own_zone (2).
'Not set up' is worked out from the stage requests among the events
(phaseAfter, in SPEC/DEFS/CollisionMonitor/Trace.lean; that it is the
monitor's stage after those events: what_the_stage_requests_do (2)).
Start-up: settings_are_recorded_as_given (11). -/
def zone_without_shape_never_acts : Prop :=
  (∀ (cfg : Config)
      (pre mid : List Event)
      (e : Event)
      (k : Nat)
      (z0 : Zone)
      (h0 : cfg.zones[k]? = some z0)
      (ht : z0.shape = .topic)
      (hpre : phaseAfter .unconfigured pre = .unconfigured)
      (hmid : ∀ (j : Nat) verts foreign, mid[j]? = some (.shape k verts foreign) →
        acceptShape cfg (run cfg (State.init cfg) (pre ++ mid.take j)).1 k verts foreign = none),
    let o := (step cfg (run cfg (State.init cfg) (pre ++ mid)).1 e).2
    o.velocity ≠ some (.stopZone k) ∧ (∀ r, o.velocity ≠ some (.slowdown k r)) ∧
      (∀ r, o.velocity ≠ some (.approach k r)) ∧
      o.report ≠ some (.stop k) ∧ o.report ≠ some (.slowdown k) ∧
      o.report ≠ some (.approach k)) ∧
  (∀ (cfg : Config)
      (pre mid : List Event)
      (k : Nat)
      (hpre : phaseAfter .unconfigured pre = .unconfigured)
      (hmid : ∀ (j : Nat) verts foreign, mid[j]? = some (.shape k verts foreign) →
        acceptShape cfg (run cfg (State.init cfg) (pre ++ mid.take j)).1 k verts foreign = none),
    (run cfg (State.init cfg) (pre ++ mid)).1.shapes.getD k none = none)

end ROSlean.CollisionMonitor.Spec
