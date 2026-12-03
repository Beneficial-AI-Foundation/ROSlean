import Mathlib.Tactic
import ROSleanCore.FFI
import SPEC.ROSleanSpec.Definitions.Mux

/-!
# twist_mux: the C interface the node calls

The ROS node does not call the model directly; it calls exported C functions
(`ROSleanCore.FFI`). These specs tie those functions to the model.
-/

namespace ROSleanSpec.Mux

open ROSleanCore.Mux ROSleanCore.FFI ROSlean.Mux

/--PRIMARY SPEC
The decision the ROS node reads through the C interface is exactly the proved model's decision:
whatever sources and locks the node registered and whatever messages it delivered, the answer for
a new command is the one the model gives for that configuration and those messages.
-/
def muxForward_after : Prop :=
  ∀ (b : Builder) (es : List Event) (i : UInt32) (t : UInt64),
    muxForward (muxOnInput (es.foldl Mux.apply (muxNew b)) i t) =
    (step (Config.ofRaw b.inputs b.locks)
      (run (Config.ofRaw b.inputs b.locks) (State.init (Config.ofRaw b.inputs b.locks)) es).1
      (.input i.toNat t.toNat)).2

/--PRIMARY SPEC
The configuration built through the C interface holds exactly the sources and locks the node
registered, in the order it registered them, each with its priority capped at 255; nothing is
dropped or reordered.
-/
def ofRaw_inputs : Prop :=
  ∀ (ins locks : List Handle),
    (Config.ofRaw ins locks).inputs = ins.map Handle.clamp ∧
    (Config.ofRaw ins locks).locks = locks.map Handle.clamp

/--PRIMARY SPEC
Registering a source through the C interface adds it, with its priority and timeout converted, at
the end of the list of sources, and leaves the locks unchanged.
-/
def builderAddInput_inputs : Prop :=
  ∀ (b : Builder) (p t : Int64),
    (builderAddInput b p t).inputs = b.inputs ++ [handleOfRaw p t] ∧
    (builderAddInput b p t).locks = b.locks

/--PRIMARY SPEC
Every priority in a configuration built through the C interface is at most 255.
-/
def ofRaw_priority_le : Prop :=
  ∀ (ins locks : List Handle),
    (∀ hi ∈ (Config.ofRaw ins locks).inputs, hi.priority ≤ maxPriority) ∧
    (∀ hj ∈ (Config.ofRaw ins locks).locks, hj.priority ≤ maxPriority)

/--PRIMARY SPEC
A priority of zero or less given through the C interface becomes 0.
-/
def handleOfRaw_priority_of_nonpos : Prop :=
  ∀ (p t : Int64) (h : p.toInt ≤ 0),
    (handleOfRaw p t).priority = 0

/--PRIMARY SPEC
A timeout of zero or less given through the C interface becomes 0, which the model treats as
"never times out".
-/
def handleOfRaw_timeout_of_nonpos : Prop :=
  ∀ (p t : Int64) (h : t.toInt ≤ 0),
    (handleOfRaw p t).timeout = 0

end ROSleanSpec.Mux
