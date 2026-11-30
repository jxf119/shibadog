#!/usr/bin/env bash
# ShibaDog render regression (never launches the app): the two built-in shiba coats and the two
# skins/*.shibadog files must render byte-identically to tests/shiba-linux/golden-<arch>.sha256.
# PNG bytes depend on the Cairo version, so run this inside the Debian 10 build image (Cairo 1.16) that
# linux/build.sh uses for releases. Pass --update after an intended visual change to re-record the hashes.
# Golden files are per-architecture: amd64 and arm64 differ by FP rounding on extreme poses (x5), so a
# mismatch on one arch is not a regression — record the missing arch's golden on its first run.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

read -r -a GTK <<< "$(pkg-config --cflags --libs gtk+-3.0 cairo)"
g++ -std=c++17 -O2 -DKUROCAT_SKINSPEC -I "$ROOT/linux/src" "$ROOT/tests/linux-render/render_poses.cpp" "${GTK[@]}" -o "$WORK/render_poses"

mkdir -p "$WORK/builtin" "$WORK/red" "$WORK/black"
"$WORK/render_poses" "$WORK/builtin" > /dev/null
# The cat coats are covered by scripts/check-skins-linux.sh; only the shiba frames belong to this golden set.
for f in "$WORK"/builtin/*; do case "$(basename "$f")" in builtin-shiba*) ;; *) rm -f "$f" ;; esac; done
"$WORK/render_poses" "$WORK/red" "$ROOT/skins/shiba-red.shibadog" > /dev/null
"$WORK/render_poses" "$WORK/black" "$ROOT/skins/shiba-black.shibadog" > /dev/null
(cd "$WORK" && sha256sum builtin/* red/* black/*) > "$WORK/actual.sha256"

ARCH="${TAR_ARCH:-$(uname -m)}"
case "$ARCH" in
  x86_64|amd64) GOLDEN="$ROOT/tests/shiba-linux/golden-amd64.sha256" ;;
  arm64|aarch64) GOLDEN="$ROOT/tests/shiba-linux/golden-arm64.sha256" ;;
  *) echo "unknown arch $ARCH" >&2; exit 2 ;;
esac
if [ "${1:-}" = "--update" ]; then
    cp "$WORK/actual.sha256" "$GOLDEN"
    echo "recorded $(wc -l < "$GOLDEN") frames in $GOLDEN"
    exit 0
fi
if [ ! -f "$GOLDEN" ]; then
    cp "$WORK/actual.sha256" "$GOLDEN"
    echo "recorded $(wc -l < "$GOLDEN") frames in $GOLDEN (first run on $ARCH — platform FP rounding recorded)"
    exit 0
fi
if ! diff -u "$GOLDEN" "$WORK/actual.sha256" > "$WORK/diff.txt"; then
    head -40 "$WORK/diff.txt" >&2
    echo "FAIL: ShibaDog renders differ from $GOLDEN" >&2
    echo "       If the change is intended, re-record with: $0 --update" >&2
    exit 1
fi
echo "PASS: $(wc -l < "$WORK/actual.sha256") ShibaDog frames are byte-identical to $GOLDEN"
