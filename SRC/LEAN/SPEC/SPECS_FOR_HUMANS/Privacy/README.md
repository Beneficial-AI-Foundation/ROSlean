# Privacy

No specs.

A privacy spec would say what information the software stores or passes on.
Nothing of that kind is proved here. The verified Lean code keeps only what it
needs for the next decision (the latest laser scan, the zone shapes, a few time
stamps) in memory and writes nothing to disk. What the C++ node around it and
ROS log or publish is outside the proofs.
