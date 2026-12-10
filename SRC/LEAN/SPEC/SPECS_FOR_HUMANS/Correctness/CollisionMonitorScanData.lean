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
# Collision monitor: old, missing or unusable scan data

The collision monitor is a safety filter between whatever steers the robot and
its motors. It keeps the latest laser scan of the surroundings and, for every
driving command, answers in one of three ways: let the command through
unchanged, slow it down by a factor, or order a stop. What it does depends on
*zones*: areas around the robot (circles or polygons) drawn by whoever set the
robot up. A zone is *triggered* when it is switched on, has a shape, and at
least a set number of the scan's obstacle points lie inside it. A *stop zone*
then demands a stop, a *slowdown zone* a slowdown by its factor (a number from
0 up to, but not including, 1), and an *approach zone* limits speed according
to how soon a collision is expected. To use a scan, the monitor needs it to be
recent, and needs the position of each reading relative to the robot; those
positions are worked out by the surrounding program and handed over with every
command.

Link to the running program: `running_program_answers_as_described`.
-/

/-!
## When the scan cannot be trusted

With the scanner check on (the scanner is enabled and has a time limit above
zero), unusable scan data means stop.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: For one command in any situation, with the monitor switched
on and the command made of ordinary numbers: if the scanner check is on and no
scan is stored, or the stored scan is older than the time limit (whatever
positions the command carries), or the command carries no usable positions for
it (whatever scan is stored), then a stop is called for and sent, unless zero
speed has already been called for longer than the stop-repeat time. Two
details, both as in the original: the time limit counts in whole nanoseconds,
so a positive setting below one nanosecond counts as 0 and switches the check
off; and a scan stamped in the future is not too old until its stamp plus the
time limit has passed. -/
def unusable_scan_data_for_one_command : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (hs : SourceInvalid cfg st now scanPts),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
        else some .stopSource) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (he : cfg.sourceEnabled = true)
      (ht : 0 < cfg.sourceTimeout)
      (hs : st.scan = none ∨ ∃ s, st.scan = some s ∧ s.stamp + cfg.sourceTimeout < now),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
        else some .stopSource) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (v : Twist)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (hp : st.phase = .active)
      (hf : v.finite = true)
      (he : cfg.sourceEnabled = true)
      (ht : 0 < cfg.sourceTimeout)
      (hn : NoScanPoints st scanPts),
    evaluate cfg st now scanPts zoneVerts claims = .stopSource ∧
      (step cfg st (.cmd now v scanPts zoneVerts claims)).2.velocity =
        if st.prevZero = true ∧ st.stopStamp + cfg.stopPubTimeout < now then none
        else some .stopSource)

end ROSlean.CollisionMonitor.Spec

/-!
## A caveat: the check can be switched off

This is the behaviour of the original software, kept deliberately. It is not
the cautious choice, so it is stated openly.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- PRIMARY SPEC: If the scanner is disabled or its time limit is set to 0,
the monitor never orders a stop on the grounds of unusable scan data. With a
time limit of 0, an enabled scanner and no usable positions, the zones are
tested against no obstacle points at all, so an obstacle that would otherwise
stop the robot does not. -/
def with_the_check_off_scan_data_never_causes_a_stop : Prop :=
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (h : cfg.sourceEnabled = false ∨ cfg.sourceTimeout = 0),
    evaluate cfg st now scanPts zoneVerts claims ≠ .stopSource) ∧
  (∀ (cfg : Config)
      (st : State)
      (now : Nat)
      (scanPts : Option (List Coords))
      (s : Scan)
      (he : cfg.sourceEnabled = true)
      (h0 : cfg.sourceTimeout = 0)
      (hs : st.scan = some s)
      (hn : NoScanPoints st scanPts),
    sourcePoints cfg st now scanPts = some [])

end ROSlean.CollisionMonitor.Spec
