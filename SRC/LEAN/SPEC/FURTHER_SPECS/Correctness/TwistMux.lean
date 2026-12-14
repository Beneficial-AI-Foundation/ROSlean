import SPEC.DEFS.Mux.Trace
import SPEC.DEFS.Mux.FFI

set_option linter.unusedVariables false

/-!
# Twist mux: which driving command reaches the motors (further specs)

Specs that are proved but are not among the specs for humans. They stood in
`SPEC/SPECS_FOR_HUMANS/Correctness/TwistMux.lean`, which introduces the words used here;
`SPEC/FURTHER_SPECS/README.md` records where each one stood.
-/

/-!
## The program that actually runs on the robot
-/

namespace ROSlean.Mux.Spec
open ROSleanCore.Mux ROSleanCore.FFI

/-- FURTHER SPEC: Describes what the configuration
`configOf (sourcesOf s) (locksOf s)` is, where `s` is the list of set-up
calls, made in any order (definitions in SPEC/DEFS/Mux/FFI.lean). By
`running_program_follows_the_rule` we know this is the configuration the
running program decides by. This spec proves four things about that
configuration. (1) With no set-up call it has no source and no lock. (2) Each
call that adds a source puts exactly one source at the end of the list of
sources and changes no other source and no lock; each call that adds a lock
does the same for the list of locks. So every added source and lock is there
once, in the order of the calls, and nothing else is; the order decides ties
between sources of equal priority. (3) The priority of the added source or
lock is the number handed over in the call, except that a negative one becomes
0 and one above 255 becomes 255. (4) Its time limit is the whole number of
nanoseconds handed over in the call, except that a negative one becomes 0,
which means 'no time limit'. Three things are not proved, because the C++ node
does them before it makes the set-up calls: it reads the sources and locks
from the parameters; it converts each time limit from seconds to nanoseconds;
and it chooses the order of the calls, which is the alphabetical (ASCII) order
of the names, as in the original, not the order in the parameter file. -/
def settings_are_kept_as_given_within_limits : Prop :=
  -- (1) nothing without a set-up call
  (configOf (sourcesOf []) (locksOf []) = { inputs := [], locks := [] }) ∧
  -- (2)–(4) one more source
  (∀ (s : List SetupCall) (p t : Int64),
    ∃ h : Handle,
      (configOf (sourcesOf (s ++ [.addInput p t])) (locksOf (s ++ [.addInput p t]))).inputs =
        (configOf (sourcesOf s) (locksOf s)).inputs ++ [h] ∧
      (configOf (sourcesOf (s ++ [.addInput p t])) (locksOf (s ++ [.addInput p t]))).locks =
        (configOf (sourcesOf s) (locksOf s)).locks ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt)) ∧
  -- (2)–(4) one more lock
  (∀ (s : List SetupCall) (p t : Int64),
    ∃ h : Handle,
      (configOf (sourcesOf (s ++ [.addLock p t])) (locksOf (s ++ [.addLock p t]))).locks =
        (configOf (sourcesOf s) (locksOf s)).locks ++ [h] ∧
      (configOf (sourcesOf (s ++ [.addLock p t])) (locksOf (s ++ [.addLock p t]))).inputs =
        (configOf (sourcesOf s) (locksOf s)).inputs ∧
      (p.toInt < 0 → h.priority = 0) ∧
      (0 ≤ p.toInt → p.toInt ≤ 255 → (h.priority : Int) = p.toInt) ∧
      (255 < p.toInt → h.priority = 255) ∧
      (t.toInt < 0 → h.timeout = 0) ∧
      (0 ≤ t.toInt → (h.timeout : Int) = t.toInt))

end ROSlean.Mux.Spec
