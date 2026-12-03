# Privacy

## What is proved here

Nothing. No spec is about privacy.

## Open obligations (wanted, not proved)

- **The nodes store no information, online or in files.** Not stated, not proved. The Lean core
  has no file or network access (it is pure functions called by the C++ shims), but the shims and
  ROS 2 itself (logging, DDS discovery) are outside the proofs.
- The nodes publish velocity commands and status messages on ROS topics by design; that is their
  purpose, not a leak.
