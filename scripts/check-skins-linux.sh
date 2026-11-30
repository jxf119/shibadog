#!/usr/bin/env bash
# Linux skin regression (never launches the app):
#  1. the SkinSpec renderer draws the 4 built-in coats byte-identically to the import commit
#     9c2b64a (KuroCat v1.5.4, the ShibaDog base): 19 poses each, plus the petting hit maps;
#  2. the strict .kurocat parser checks pass (tests/skin-format/parse_test.cpp).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE_COMMIT="${KUROCAT_BASELINE:-9c2b64a}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$WORK/base/linux/src" "$WORK/base/shared" "$WORK/before" "$WORK/after"
# Debian 10 ships git 2.20, which predates safe.directory (2.35.1) — chown instead so the
# container's git stops complaining about dubious ownership.
chown -R "$(id -u):$(id -g)" "$ROOT" 2>/dev/null || true
for f in CatRenderer.hpp CatPhysics.hpp KeyMap.hpp InputEngine.hpp; do
    git -C "$ROOT" show "$BASE_COMMIT:linux/src/$f" > "$WORK/base/linux/src/$f"
done
mkdir -p "$WORK/base/shared"
for f in $(git -C "$ROOT" ls-tree --name-only "$BASE_COMMIT:shared" | sed 's|^shared/||'); do
    git -C "$ROOT" show "$BASE_COMMIT:shared/$f" > "$WORK/base/shared/$f"
done

# Both builds use the SkinSpec API; the before build pins the baseline harness too (its
# built-in list stops at 4 coats — the current harness's shiba block would read out of range).
# Same optimisation level as linux/build.sh so floating-point contraction matches the shipped binary.
git -C "$ROOT" show "$BASE_COMMIT:tests/linux-render/render_poses.cpp" > "$WORK/base/render_poses.cpp"
read -r -a GTK <<< "$(pkg-config --cflags --libs gtk+-3.0 cairo)"
g++ -std=c++17 -O2 -DKUROCAT_SKINSPEC -I "$WORK/base/linux/src" "$WORK/base/render_poses.cpp" "${GTK[@]}" -o "$WORK/render_before"
g++ -std=c++17 -O2 -DKUROCAT_SKINSPEC -I "$ROOT/linux/src" "$ROOT/tests/linux-render/render_poses.cpp" "${GTK[@]}" -o "$WORK/render_after"
"$WORK/render_before" "$WORK/before" > /dev/null
"$WORK/render_after" "$WORK/after" > /dev/null

n=0
for f in "$WORK/before"/*; do
    name="$(basename "$f")"
    if ! cmp -s "$f" "$WORK/after/$name"; then
        echo "FAIL: $name differs from $BASE_COMMIT"
        exit 1
    fi
    n=$((n + 1))
done
echo "PASS: $n built-in frames + petting hit maps are byte-identical to $BASE_COMMIT"

g++ -std=c++17 "$ROOT/tests/skin-format/parse_test.cpp" -o "$WORK/parse_test"
(cd "$ROOT" && "$WORK/parse_test")
