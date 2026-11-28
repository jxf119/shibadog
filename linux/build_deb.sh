#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
VERSION="${1:-1.1.0}"
ARCH="$(dpkg --print-architecture)"
PKG_DIR="$(mktemp -d)"
trap 'rm -rf "$PKG_DIR"' EXIT

if [ ! -x "$ROOT/shibadog" ]; then
    "$ROOT/build.sh"
fi

mkdir -p \
    "$PKG_DIR/DEBIAN" \
    "$PKG_DIR/usr/bin" \
    "$PKG_DIR/usr/share/applications" \
    "$PKG_DIR/usr/share/icons/hicolor/scalable/apps"

cp "$ROOT/shibadog" "$PKG_DIR/usr/bin/shibadog"
chmod 755 "$PKG_DIR/usr/bin/shibadog"
cp "$ROOT/shibadog.desktop" "$PKG_DIR/usr/share/applications/shibadog.desktop"
cp "$ROOT/shibadog.svg" "$PKG_DIR/usr/share/icons/hicolor/scalable/apps/shibadog.svg"

INSTALLED_KB="$(du -sk "$PKG_DIR/usr" | cut -f1)"

# Kylin's / UOS's package installers are stricter than dpkg: use a real e-mail in Maintainer,
# accept the Ubuntu 24.04+/Debian 13 "t64" GTK package name, and state the glibc floor so an
# incompatible system gets a clear dependency message instead of a silently broken install.
cat > "$PKG_DIR/DEBIAN/control" <<EOF
Package: shibadog
Version: ${VERSION}
Section: utils
Priority: optional
Architecture: ${ARCH}
Installed-Size: ${INSTALLED_KB}
Depends: libc6 (>= 2.28), libgtk-3-0 (>= 3.22) | libgtk-3-0t64, libcairo2, libx11-6, libxi6
Maintainer: ShibaDog <ncyupu@qq.com>
Homepage: https://github.com/jxf119/shibadog
Description: ShibaDog native desktop keyboard & mouse shiba pet (赤柴/黑柴)
 Lightweight transparent desktop pet supporting full-state keyboard and
 mouse capture for typing and gaming (XInput2 + evdev), 2.5D head tracking,
 hunting dilated eyes, tail wag, petting interactions, and Red/Black Shiba coats.
 Compatible with Ubuntu, Debian, Deepin, UnionTech UOS, and Kylin OS.
EOF

# mktemp -d creates a 0700 directory; dpkg-deb rejects that under a strict umask.
chmod -R u=rwX,go=rX "$PKG_DIR"
chmod 755 "$PKG_DIR/usr/bin/shibadog"

OUT_DEB="$ROOT/ShibaDog-Linux-${ARCH}.deb"
dpkg-deb --build --root-owner-group "$PKG_DIR" "$OUT_DEB"
echo "==> Packaged Debian/UOS installer: $OUT_DEB ($(du -h "$OUT_DEB" | cut -f1))"
