#!/usr/bin/env bash
# ShibaDog Windows render regression (never launches the app). Renders 19 fixed poses x the two built-in
# shiba coats (red + black) = 38 PNGs with the same GDI+ quality lines the live renderer uses, then compares
# them to tests/windows-golden/golden.sha256. Must run on a real Windows box: the dev host only cross-compiles
# and has neither Windows nor Wine (decision D-14).
#
#   bash scripts/check-shiba-windows.sh                      render + compare to the golden hashes
#   bash scripts/check-shiba-windows.sh --render-only DIR    just write the 38 PNGs (human check, D-03)
#   bash scripts/check-shiba-windows.sh --update             re-record the golden hashes (only after confirming)
#
# Cross build from Linux: MINGW_CXX=~/.local/bin/mingw64-cxx. On Windows the compiler is normally plain g++.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [[ -n "${MINGW_CXX:-}" ]]; then
    CXX="$MINGW_CXX"
elif command -v x86_64-w64-mingw32-g++ >/dev/null 2>&1; then
    CXX="x86_64-w64-mingw32-g++"
else
    CXX="g++"
fi

# Native Windows executables do not understand MSYS paths such as /tmp/...; convert when cygpath exists.
winpath() { if command -v cygpath >/dev/null 2>&1; then cygpath -w "$1"; else printf '%s' "$1"; fi; }

"$CXX" -std=c++17 -O2 -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0601 \
    "$ROOT/tests/windows-render/main.cpp" \
    -o "$WORK/ShibaDogRender.exe" -lshell32 -lole32 -lgdiplus

GOLDEN="$ROOT/tests/windows-golden/golden.sha256"
MODE="${1:-}"
case "$MODE" in
    --render-only)
        OUT="${2:-}"
        if [[ -z "$OUT" ]]; then echo "usage: $0 --render-only <output-dir>" >&2; exit 2; fi
        mkdir -p "$OUT"
        # A stale frame in the output dir silently joins the 38 (post-mortem: a reused C:\temp\frames
        # held cat PNGs next to the shiba ones). Refuse rather than delete anything of the user's.
        if compgen -G "$OUT/*.png" > /dev/null; then
            echo "refusing: $OUT already holds PNGs. Render into an empty directory — D-02 wants exactly 38 shiba frames." >&2
            exit 2
        fi
        "$WORK/ShibaDogRender.exe" --render "$(winpath "$OUT")"
        echo "wrote ShibaDog frames to $OUT"
        echo "confirm they are shiba before recording hashes (D-03: no baseline is locked yet)"
        exit 0
        ;;
    --update)
        mkdir -p "$WORK/frames"
        "$WORK/ShibaDogRender.exe" --render "$(winpath "$WORK/frames")" > /dev/null
        mkdir -p "$(dirname "$GOLDEN")"
        ( cd "$WORK/frames" && sha256sum shibaRed-*.png shibaBlack-*.png | LC_ALL=C sort -k2 ) > "$GOLDEN"
        # 19 poses x 2 coats is the contract (D-02). A different count means the harness regressed,
        # not that the baseline changed — do not record it.
        COUNT=$(wc -l < "$GOLDEN")
        if [[ "$COUNT" -ne 38 ]]; then
            echo "refusing: rendered $COUNT frames, expected 38 (19 poses x shibaRed/shibaBlack)" >&2
            rm -f "$GOLDEN"
            exit 1
        fi
        echo "recorded $COUNT frames in $GOLDEN"
        exit 0
        ;;
    "")
        ;;
    *)
        echo "usage: $0 [--render-only DIR | --update]" >&2
        exit 2
        ;;
esac

if [[ ! -f "$GOLDEN" ]]; then
    echo "no golden yet: $GOLDEN does not exist (D-03: record it only after a human confirms the frames)" >&2
    echo "       run: $0 --render-only <dir>, review the 38 PNGs, then $0 --update" >&2
    exit 2
fi

mkdir -p "$WORK/frames"
"$WORK/ShibaDogRender.exe" --render "$(winpath "$WORK/frames")" > /dev/null
( cd "$WORK/frames" && sha256sum -c "$GOLDEN" )
echo "PASS: $(wc -l < "$GOLDEN") ShibaDog frames match tests/windows-golden/golden.sha256"
