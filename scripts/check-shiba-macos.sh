#!/usr/bin/env bash
# ShibaDog macOS render regression for the two built-in shiba coats: 19 poses x 2 coats must render
# byte-identically to tests/macos-golden/golden.sha256 (recorded once per machine, D-26: no human gate).
# CoreGraphics output is not guaranteed byte-identical across architectures / macOS versions, so record
# and verify on the same machine. Requires swiftc (macOS); CI runs the verify half (04-03 macos.yml).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

shasum256() {
    if command -v sha256sum > /dev/null 2>&1; then sha256sum "$@"; else shasum -a 256 "$@"; fi
}

compile() {
    python3 - "$ROOT" "$WORK" <<'PY'
from pathlib import Path
import sys
root, out = map(Path, sys.argv[1:])
(out / 'CatPhysics.swift').write_text((root / 'macos/Sources/CatPhysics.swift').read_text().replace('private(set) ', ''))
(out / 'CatRenderer.swift').write_text((root / 'macos/Sources/CatRenderer.swift').read_text().replace('CatSettings.shared', 'RenderSettings.shared'))
PY
    swiftc -O -target arm64-apple-macos11.0 \
        "$ROOT/macos/Sources/KeyMap.swift" "$ROOT/macos/Sources/InputEngine.swift" "$ROOT/macos/Sources/CoatPatterns.swift" "$ROOT/macos/Sources/BeagleAtlas.swift" \
        "$WORK/CatPhysics.swift" "$WORK/CatRenderer.swift" "$ROOT/tests/macos-render/main.swift" -o "$WORK/shiba_render" \
        -framework AppKit -framework CoreGraphics -framework QuartzCore -framework IOKit -framework CoreAudio -framework ApplicationServices
}

render_frames() { # $1 = output dir
    mkdir -p "$1"
    "$WORK/shiba_render" "$1" > /dev/null
}

GOLDEN="$ROOT/tests/macos-golden/golden.sha256"
MODE="${1:-verify}"

case "$MODE" in
    --render-only)
        if [ -n "${2:-}" ] && [ -d "${2}" ] && [ -n "$(ls -A "${2}" 2>/dev/null)" ]; then
            echo "FAIL: --render-only DIR refuses a non-empty directory" >&2; exit 2
        fi
        compile
        render_frames "$WORK/frames"
        echo "PASS: 38 frames rendered into $WORK/frames"
        exit 0
        ;;
    --update)
        compile
        render_frames "$WORK/frames"
        (cd "$WORK/frames" && shasum256 ./*.png) | sed 's| \./|  |' > "$WORK/actual.sha256"
        lines=$(wc -l < "$WORK/actual.sha256")
        red=$(grep -cE '^[0-9a-f]{64}  shibaRed-' "$WORK/actual.sha256" || true)
        black=$(grep -cE '^[0-9a-f]{64}  shibaBlack-' "$WORK/actual.sha256" || true)
        if [ "$lines" -ne 38 ] || [ "$red" -ne 19 ] || [ "$black" -ne 19 ]; then
            echo "FAIL: golden gate — want 38 lines (shibaRed 19 + shibaBlack 19), got $lines ($red + $black)" >&2
            echo "       fix the harness/skin before recording; do not force-write a broken baseline" >&2
            exit 1
        fi
        mkdir -p "$ROOT/tests/macos-golden"
        cp "$WORK/actual.sha256" "$GOLDEN"
        cp "$WORK/frames"/*.png "$ROOT/tests/macos-golden/"
        echo "PASS: recorded $lines frames in $GOLDEN (38 PNGs kept in tests/macos-golden/)"
        exit 0
        ;;
    verify|"")
        if [ ! -f "$GOLDEN" ]; then
            echo "FAIL: $GOLDEN missing — record once on this Mac with: $0 --update" >&2
            exit 2
        fi
        compile
        render_frames "$WORK/frames"
        (cd "$WORK/frames" && shasum256 ./*.png) | sed 's| \./|  |' > "$WORK/actual.sha256"
        if ! diff -u "$GOLDEN" "$WORK/actual.sha256" > "$WORK/diff.txt"; then
            head -40 "$WORK/diff.txt" >&2
            echo "FAIL: macOS ShibaDog renders differ from $GOLDEN" >&2
            echo "       If the change is intended, re-record with: $0 --update" >&2
            exit 1
        fi
        echo "PASS: $(wc -l < "$WORK/actual.sha256") macOS ShibaDog frames are byte-identical to $GOLDEN"
        exit 0
        ;;
    *)
        echo "usage: $0 [--render-only DIR | --update]" >&2
        exit 2
        ;;
esac
