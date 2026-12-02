#!/bin/sh
# The simulation behind the approach action in the browser against the same
# header on the host: random shapes, points, commands and times; the claim
# that roslean_core.wasm returns (tools/approach_entry.cpp) and the claim
# that roslean_collision_monitor/approach.hpp returns when compiled here with
# the flags of the ROS package, compared as bit patterns.
#
#   WORK=<scratch dir> claims.sh [count, default 20000]
#
# Needs node 20 or later and a C++ compiler (CXX, default c++). The two use
# different `cos` and `sin` (Emscripten's C library and the host's), so a
# difference is possible without either being wrong; the script reports how
# many claims differ and fails if any does.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
ROOT=$(cd "$HERE/../../../.." && pwd)
: "${WORK:?set WORK to a scratch directory outside the repository}"
COUNT=${1:-20000}
mkdir -p "$WORK/claims"
W=$(cd "$WORK/claims" && pwd)

node "$HERE/claims_wasm.mjs" "$W/cases.txt" "$W/wasm.txt" "$COUNT"
${CXX:-c++} -std=c++17 -O3 -DNDEBUG -ffp-contract=off \
  -I"$ROOT/ros/roslean_collision_monitor/include" "$HERE/claims_native.cpp" -o "$W/claims_native"
"$W/claims_native" < "$W/cases.txt" > "$W/native.txt"

total=$(wc -l < "$W/native.txt" | tr -d ' ')
none=$(grep -c '^3ff0000000000000$' "$W/native.txt" || true)
zero=$(grep -c '^0$' "$W/native.txt" || true)
if cmp -s "$W/wasm.txt" "$W/native.txt"; then
  echo "$total claims, identical ($none no collision, $zero zero, $((total - none - zero)) between)"
else
  differ=$(paste "$W/wasm.txt" "$W/native.txt" | awk '$1 != $2' | wc -l | tr -d ' ')
  echo "$total claims, $differ DIFFER (first lines: wasm, native)"
  paste "$W/wasm.txt" "$W/native.txt" | awk '$1 != $2' | head -10
  exit 1
fi
