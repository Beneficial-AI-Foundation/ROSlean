import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: what is published for a command

The collision monitor sits between the planner and the robot. For every velocity command it
checks the latest laser scan against zones around the robot and publishes the command, a
slowed-down command or a stop, plus a status report when the status changes. A stop is not
repeated forever: once the robot has been held at zero for longer than `stop_pub_timeout`, a zero
velocity is withheld (rule R15). Statements about `ROSleanCore.CollisionMonitor.step`.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--PRIMARY SPEC
The collision monitor answers an event (publishes anything at all) exactly when the event is a
velocity command, the monitor is active, and every number in the command is finite (not infinite
and not "not a number"). Every other event, and every event while the monitor is not active, gets
no answer.
-/
def processed_iff : Prop :=
  ∀ (cfg : Config) (st : State) (e : Event),
    (step cfg st e).2 ≠ .silent ↔
    ∃ now v scanPts zoneVerts claims, e = .cmd now v scanPts zoneVerts claims ∧ st.phase =
        .active ∧
      v.finite = true

/--PRIMARY SPEC
The answer to a command includes the status report r exactly when the monitor is active and the
command is made of finite numbers, r is what the demanded action reports, and r differs from the
previous report. Whether the velocity itself is published plays no part.
-/
def report_eq_some_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (r : Report),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report = some r ↔
    st.phase = .active ∧ v.finite = true ∧
      (evaluate cfg st now scanPts zoneVerts claims).report v = r ∧ r ≠ st.prevReport

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers, the monitor afterwards
remembers what the demanded action reports as the previous report, whether or not a report was
sent.
-/
def step_cmd_prevReport : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevReport =
    (evaluate cfg st now scanPts zoneVerts claims).report v

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers, the monitor always answers,
with a velocity part and a report part (each of which may be empty).
-/
def output_cmd : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 =
    .answer (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report

/--PRIMARY SPEC
A velocity command never changes the stored laser scan or whether the monitor is active.
-/
def step_cmd_scan : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.scan = st.scan ∧
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.phase = st.phase

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers, the monitor afterwards
remembers whether the demanded velocity was zero, whether or not it was published.
-/
def step_cmd_prevZero : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.prevZero =
    (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers, the start of the current
zero-velocity period is set to the current time if the demanded velocity is zero and the previous
one was not, and is otherwise left unchanged.
-/
def step_cmd_stopStamp : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.stopStamp =
    if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = false
        then now
    else st.stopStamp

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers, the stored zone shapes
afterwards are the ones refreshed from the zone outlines the command carries, or unchanged if the
sensor data is not usable.
-/
def step_cmd_shapes : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).1.shapes =
    shapesAfter cfg st now scanPts zoneVerts

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers and the demanded velocity is
not zero, the demanded action is always published.
-/
def velocity_of_not_yieldsZero : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true) (hz : (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v =
          false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
    some (evaluate cfg st now scanPts zoneVerts claims)

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers and the previous demanded
velocity was not zero, the demanded action is always published.
-/
def velocity_of_not_prevZero : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true) (hpz : st.prevZero = false),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
    some (evaluate cfg st now scanPts zoneVerts claims)

/--PRIMARY SPEC
When the monitor is active and the command is made of finite numbers and the current zero-velocity
period began no more than the stop-publishing timeout ago, the demanded action is always
published.
-/
def velocity_of_within_stopPubTimeout : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true) (ht : now ≤ st.stopStamp + cfg.stopPubTimeout),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
    some (evaluate cfg st now scanPts zoneVerts claims)

end ROSleanSpec.CollisionMonitor
