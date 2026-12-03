import Mathlib.Tactic
import SPEC.ROSleanSpec.Definitions.CollisionMonitor

/-!
# Collision monitor: what is published for a command (secondary specs)

The collision monitor sits between the planner and the robot. For every velocity command it
checks the latest laser scan against zones around the robot and publishes the command, a
slowed-down command or a stop, plus a status report when the status changes. A stop is not
repeated forever: once the robot has been held at zero for longer than `stop_pub_timeout`, a zero
velocity is withheld (rule R15). Statements about `ROSleanCore.CollisionMonitor.step`.
-/

namespace ROSleanSpec.CollisionMonitor

open ROSleanCore.CollisionMonitor ROSlean.CollisionMonitor

/--SECONDARY SPEC
A velocity command gets no answer at all exactly when the monitor is not active or the command
contains an infinite or "not a number" value.
-/
def output_eq_silent_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2 = .silent ↔
    st.phase ≠ .active ∨ v.finite = false

/--SECONDARY SPEC
The answer to a command carries the velocity action a exactly when the monitor is active and the
command is made of finite numbers, a is the action the monitor's zone rules demand, and it is not
the case that a gives zero velocity, the previous demanded velocity was also zero, and that zero
period began more than the stop-publishing timeout ago.
-/
def velocity_eq_some_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (a : Action),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = some a ↔
    st.phase = .active ∧ v.finite = true ∧ evaluate cfg st now scanPts zoneVerts claims = a ∧
      ¬ (a.yieldsZero v = true ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)

/--SECONDARY SPEC
No velocity is published for a command exactly when the monitor is not active, the command
contains an infinite or "not a number" value, or the demanded velocity is zero, the previous
demanded velocity was also zero, and that zero period began more than the stop-publishing timeout
ago.
-/
def velocity_eq_none_iff : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ↔
    st.phase ≠ .active ∨ v.finite = false ∨
      ((evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = true ∧
        st.stopStamp + cfg.stopPubTimeout < now)

/--SECONDARY SPEC
When the monitor is active and the command is made of finite numbers, the published velocity is
the action the zone rules demand, except that it is withheld when that action gives zero velocity,
the previous demanded velocity was also zero, and that zero period began more than the stop-
publishing timeout ago.
-/
def velocity_cmd : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
    if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v = true ∧ st.prevZero = true ∧
      st.stopStamp + cfg.stopPubTimeout < now then none
    else some (evaluate cfg st now scanPts zoneVerts claims)

/--SECONDARY SPEC
Whatever command arrives, the monitor either publishes no velocity or publishes exactly the action
its zone rules demand; it never publishes any other velocity.
-/
def velocity_eq_none_or : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords)) (zoneVerts : List (Option (List Coords))) (claims : List Nat),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity = none ∨
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
      some (evaluate cfg st now scanPts zoneVerts claims)

/--SECONDARY SPEC
When the monitor is active and the command is made of finite numbers, a status report is included
exactly when what the demanded action reports differs from the previous report, and the report
included is that one.
-/
def report_cmd : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true),
    (step cfg st (.cmd now v scanPts zoneVerts claims)).2.report =
    if (evaluate cfg st now scanPts zoneVerts claims).report v = st.prevReport then none
    else some ((evaluate cfg st now scanPts zoneVerts claims).report v)

/--SECONDARY SPEC
When the monitor is active and the command is made of finite numbers, the new state and the answer
are given by one exact equation: the zone shapes are refreshed, the monitor remembers whether the
demanded velocity was zero and when the current zero period began, the previous report is
replaced, and the answer holds the demanded action (or nothing, under the stop-publishing timeout
rule) and the report (or nothing, if it is unchanged).
-/
def step_cmd : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat) (hp : st.phase = .active) (hf : v.finite = true),
    step cfg st (.cmd now v scanPts zoneVerts claims) =
    ({ st with
        shapes := shapesAfter cfg st now scanPts zoneVerts
        prevZero := (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v
        stopStamp :=
          if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v && !st.prevZero then now
          else st.stopStamp
        prevReport := (evaluate cfg st now scanPts zoneVerts claims).report v },
      .answer
        (if (evaluate cfg st now scanPts zoneVerts claims).yieldsZero v && st.prevZero &&
            decide (st.stopStamp + cfg.stopPubTimeout < now) then none
          else some (evaluate cfg st now scanPts zoneVerts claims))
        (if (evaluate cfg st now scanPts zoneVerts claims).report v = st.prevReport then none
          else some ((evaluate cfg st now scanPts zoneVerts claims).report v)))

end ROSleanSpec.CollisionMonitor
