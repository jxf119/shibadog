#!/usr/bin/env bash
# Part-space mapping parity for the Linux renderer: every port must map skin points exactly like
# tests/rig/reference.py (from shared/rig.json).
#  1. generated rig block is current (scripts/gen-rig.py --check) and golden.tsv matches rig.json
#  2. C++ (shared/Rig.hpp, used by the Linux renderer; the Windows port reuses it when it returns)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

python3 "$ROOT/scripts/gen-rig.py" --check
python3 "$ROOT/tests/rig/reference.py" --check

CXX="${CXX:-c++}"
"$CXX" -std=c++17 -O2 "$ROOT/tests/rig/rig_test.cpp" -o "$WORK/rig_test"
"$WORK/rig_test" "$ROOT/tests/rig/golden.tsv"
