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
# Collision monitor: old, missing or unusable scan data (further specs)

Specs that are proved but are not among the specs for humans. They stood in
`SPEC/SPECS_FOR_HUMANS/Correctness/CollisionMonitorScanData.lean`, which introduces the words used here;
`SPEC/FURTHER_SPECS/README.md` records where each one stood.
-/

/-!
## Which points the zones are tested against

`answer_rule` says what the monitor answers given the obstacle points. This
says which points those are.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: The obstacle points that the zones are tested against for a
command are exactly the following. If the scanner is enabled, a scan is stored, it is
not too old, and the command carries one position for each of its readings,
the points are the scan's valid readings, in scan order, each at the position
handed over for it, converted to whole millimetres
(rounding_errors_are_small_and_cautious says what is proved about that
conversion). In three further cases there is a list and it is empty: the
scanner is disabled; the scanner is enabled, the time limit is 0 and no scan is
stored; or the scanner is enabled, the time limit is 0, a scan is stored, and
the command does not carry one position for each of its readings. In
every other case there is no list of points (unusable_scan_data_for_one_command
says the answer is then a stop). A scan is too old when the time limit is
above 0 and the scan's stamp plus the time limit is before now.
what_a_valid_reading_is says which readings are valid. -/
def points_tested_are_the_scans_valid_readings : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (scanPts : Option (List Coords)) (pts : List Point),
    sourcePoints cfg st now scanPts = some pts ↔
      (cfg.sourceEnabled = false ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ st.scan = none ∧ cfg.sourceTimeout = 0 ∧ pts = []) ∨
      (cfg.sourceEnabled = true ∧ ∃ s, st.scan = some s ∧
        ¬ (0 < cfg.sourceTimeout ∧ s.stamp + cfg.sourceTimeout < now) ∧
        ((∃ c, scanPts = some c ∧ c.length = s.beams.length ∧
            pts = ((s.beams.zip c).filter (fun bc => s.validBeam bc.1)).map
              (fun bc => scanPointMm bc.2)) ∨
          ((∀ c, scanPts = some c → c.length ≠ s.beams.length) ∧
            cfg.sourceTimeout = 0 ∧ pts = [])))

end ROSlean.CollisionMonitor.Spec

/-!
## What a new scan changes
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: A scan that arrives while the monitor is set up or switched
on replaces the stored scan, and nothing else the monitor remembers changes:
not the stage, the zone shapes, the stop-repeat record, the time the last
stop began or the status reported last. In any other stage a scan changes
nothing at all. Nothing is sent for a scan. The scan stored is the one
received last, whatever its time stamp says. This is about the description;
running_program_answers_as_described ties the running program to it. -/
def scan_changes_only_the_stored_scan : Prop :=
  ∀ (cfg : Config) (st : State) (now : Nat) (s : Scan),
    step cfg st (.scan now s) =
      (if st.phase = .inactive ∨ st.phase = .active then { st with scan := some s } else st,
        .silent)

end ROSlean.CollisionMonitor.Spec

/-!
## A caveat: the check can be switched off

This is the behaviour of the original software, kept deliberately. It is not
the cautious choice, so it is stated openly.
-/

namespace ROSlean.CollisionMonitor.Spec
open ROSleanCore.CollisionMonitor

/-- FURTHER SPEC: If the scanner is disabled or its time limit is 0, the
monitor never orders a stop on the grounds of unusable scan data for a command
that arrives with a clock reading. A zone can still order a stop. Proved: (1)
with the scanner disabled or a time limit of 0, the decision the zones and
the scan call for is never the 'unusable scan data' stop; (2) with a time
limit of 0, an enabled scanner and no usable positions (no scan stored, no
positions handed over with the command, or positions that do not fit the
stored scan), the zones are tested against no obstacle points at all, and the
decision is the zones' decision for no points, so an obstacle that would
otherwise trigger a zone does not. The zones' decision for no points can
itself be a stop, for instance from a stop zone whose required number of
points is 0 or whose shape is marked unusable (unusable_shape_means_stop).
With a disabled scanner the zones are tested against no points whatever the
scan: points_tested_are_the_scans_valid_readings, which also says which
points are tested in every other case. The decision the zones and the scan
call for: answer_for_one_command (8). The zones as they are for the command:
zones_tested_are_the_configured_zones. The time limit is counted in whole
nanoseconds, so a positive setting that converts to 0
(accepted_time_limit_is_used_as_given) counts as 0. A command without a clock
reading is answered with the 'unusable scan data' stop whatever the settings,
if it is handled: no_clock_means_stop. With refused settings the running
program answers every command with a stop: refused_settings_mean_stop. The
zones' decision for a list of
points: what_the_zones_decide. Read from the code, not proved: 'no usable
positions' is
NoScanPoints in SPEC/DEFS/CollisionMonitor/Basic.lean, whose 'fit' is the
program's Scan.fits (one position per reading). -/
def with_the_check_off_unusable_scan_data_never_causes_a_stop : Prop :=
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
      (zoneVerts : List (Option (List Coords)))
      (claims : List Nat)
      (he : cfg.sourceEnabled = true)
      (h0 : cfg.sourceTimeout = 0)
      (hn : NoScanPoints st scanPts),
    sourcePoints cfg st now scanPts = some [] ∧
      evaluate cfg st now scanPts zoneVerts claims =
        zonesAction (liveConfig cfg st zoneVerts claims) [])

end ROSlean.CollisionMonitor.Spec
