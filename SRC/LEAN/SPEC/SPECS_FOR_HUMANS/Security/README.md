# Security

No specs.

A security spec would say who can reach the software and what it may send or
receive: for example, that nothing outside the robot's own computer can connect
to it. Nothing of that kind is proved here. The verified Lean code makes no
network connection and reads or writes no file: it is a pure function from
events to decisions. All communication is done by the C++ node around it and by
ROS, which are outside the proofs.
