#!/usr/bin/env bash
# Checks that every file that states the project's version states the same one.
#
#   scripts/check_version.sh           # the files agree with each other
#   scripts/check_version.sh v0.2.0    # and with this release tag
#
# A tag is vX.Y.Z, with an optional suffix for a pre-release (v0.2.0-rc1). The
# files hold X.Y.Z without the suffix: package.xml allows nothing else.
set -euo pipefail
cd "$(dirname "$0")/.."

expected=""
if [ $# -ge 1 ]; then
  if [[ ! "$1" =~ ^v([0-9]+\.[0-9]+\.[0-9]+)(-[0-9A-Za-z.]+)?$ ]]; then
    echo "error: '$1' is not a release tag (vX.Y.Z or vX.Y.Z-suffix)" >&2
    exit 1
  fi
  expected="${BASH_REMATCH[1]}"
fi

status=0
check() { # file, version found in it
  if [ -z "$2" ]; then
    echo "error: no version found in $1" >&2
    status=1
    return
  fi
  : "${expected:=$2}"
  if [ "$2" = "$expected" ]; then
    echo "ok     $2  $1"
  else
    echo "error: $1 has version $2, expected $expected" >&2
    status=1
  fi
}

# The first top-level `version = "..."` of a TOML file.
toml_version() { sed -n 's/^version *= *"\(.*\)".*/\1/p' "$1" | head -n 1; }
xml_version() { sed -n 's:.*<version>\(.*\)</version>.*:\1:p' "$1" | head -n 1; }

for f in SRC/LEAN/lakefile.toml SRC/LEAN/CODE/lakefile.toml pixi.toml veriapps-build.toml; do
  check "$f" "$(toml_version "$f")"
done
while IFS= read -r f; do
  check "$f" "$(xml_version "$f")"
done < <(git ls-files '*package.xml')

exit "$status"
