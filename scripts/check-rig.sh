#!/usr/bin/env bash
# Part-space mapping parity: every port must map skin points exactly like
# tests/rig/reference.py (from shared/rig.json).
#  1. generated rig blocks are current (scripts/gen-rig.py --check) and golden.tsv matches rig.json
#  2. C++ (shared/Rig.hpp, used by the Linux renderer; the Windows port reuses it)
#  3. Swift (macos/Sources/CatRenderer.swift), only where swiftc exists (macOS / CI)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

python3 "$ROOT/scripts/gen-rig.py" --check
python3 "$ROOT/tests/rig/reference.py" --check

CXX="${CXX:-c++}"
"$CXX" -std=c++17 -O2 "$ROOT/tests/rig/rig_test.cpp" -o "$WORK/rig_test"
"$WORK/rig_test" "$ROOT/tests/rig/golden.tsv"

if command -v swiftc > /dev/null; then
    python3 - "$ROOT" "$WORK" <<'PY'
from pathlib import Path
import sys
root, out = map(Path, sys.argv[1:])
(out / 'CatPhysics.swift').write_text((root / 'macos/Sources/CatPhysics.swift').read_text().replace('private(set) ', ''))
src = (root / 'macos/Sources/CatRenderer.swift').read_text()
src = src.replace('enum CatRenderer {', 'enum CurrentRenderer {').replace('CatSettings.shared', 'RenderSettings.shared')
for fn in ('headPoint', 'bodyPoint'):
    src = src.replace(f'private static func {fn}(', f'static func {fn}(')
(out / 'CurrentRenderer.swift').write_text(src)
PY
    swiftc -module-cache-path "$WORK/cache" \
        "$ROOT/macos/Sources/KeyMap.swift" "$ROOT/macos/Sources/InputEngine.swift" "$ROOT/macos/Sources/CoatPatterns.swift" "$ROOT/macos/Sources/BeagleAtlas.swift" \
        "$WORK/CatPhysics.swift" "$WORK/CurrentRenderer.swift" "$ROOT/tests/rig/main.swift" -o "$WORK/rig_swift" \
        -framework AppKit -framework CoreGraphics -framework QuartzCore -framework IOKit -framework ApplicationServices
    "$WORK/rig_swift" "$ROOT/tests/rig/golden.tsv"
else
    echo "skip: swiftc not found (macOS renderer is checked in CI)"
fi
