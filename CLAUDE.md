# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Read before changing code

- `AGENTS.md` — hard product rules: no network, no key logging, no Wine, no push/tags, Windows data locations and the one-time migration contract.
- `docs/PRODUCT_PROGRESS.md` — §一 red lines (what must never regress), §二 backlog.

## Architecture

- **Two ports, one contract.** `linux/` (GTK3 + Cairo, the shipping port) and `windows/` (Win32 + GDI+). Both compile against `shared/` verbatim: `SkinSpec.hpp`, `Rig.hpp`, `CoatPatterns.hpp`, `BeagleAtlas.hpp`, `KeyboardSkinSpec.hpp`. Never fork `shared/` per platform.
- **Each platform is one translation unit.** `main.cpp` `#include`s every `.hpp`; a new `.cpp` file compiles to nothing. New code goes into the matching header or `main.cpp`.
- **`CatRenderer.hpp` exists twice** (`linux/src`, `windows/src`) with the same function names on two drawing APIs. The shiba surface — `closedSmoothPath`, `drawShibaEye`, `drawShibaHeadFeatures`, `shibaTailCurve` — is ported function by function, so a change to the shiba's shape usually has to land in both files. The cat code paths stay compiled on both sides.
- **Skeleton geometry is generated.** `shared/rig.json` is the only source; `python3 scripts/gen-rig.py` rewrites the `<rig:generated>` block of `shared/Rig.hpp`. Never hand-edit that block.
- `shared/SkinSpec.hpp` and `docs/skin-format.md` describe the same format and change together.
- Offscreen renderers exist per platform for pixel checks and previews: `tests/linux-render/render_poses.cpp` (Cairo) and `tests/windows-render/main.cpp` (GDI+).

## Commands

```bash
cd linux && ./build.sh          # -> linux/shibadog (needs gtk+-3.0, cairo, x11, xi)
```

Release builds run in a Debian 10 container so the binary works on UOS 20 / Kylin V10 (full command in `README.md`). The container also pins the Cairo version the PNG goldens were recorded with.

Windows cross-compile from this Linux host (no system mingw packages; shims live in `~/.local/bin`):

```bash
W=/tmp/opencode/w; mkdir -p "$W"
~/.local/bin/mingw64-windres -D_WIN32 windows/resource.rc -o "$W/resource.o"
~/.local/bin/mingw64-cxx -std=c++17 -O2 -mwindows -municode -DUNICODE -D_UNICODE \
  -D_WIN32_WINNT=0x0601 -DWINVER=0x0601 -static windows/src/main.cpp "$W/resource.o" \
  -o "$W/ShibaDog.exe" -luser32 -lgdi32 -lgdiplus -lshell32 -ladvapi32 -lwtsapi32 -lole32
```

Checks — no test framework; each is a standalone program that exits non-zero on failure:

```bash
bash scripts/check-rig.sh          # gen-rig --check, reference.py --check, rig_test vs golden.tsv
bash scripts/check-shiba-linux.sh  # shiba frame PNGs vs tests/shiba-linux/golden.sha256
bash scripts/check-skins-linux.sh  # 4 built-in cat coats byte-identical to e30e0c1 + skin parser
c++ -std=c++17 -O2 -I shared tests/skin-format/parse_test.cpp -o /tmp/parse_test && /tmp/parse_test
```

There is no "run one test" switch: each script is the unit. To look at a single pose, build `tests/linux-render/render_poses.cpp` with `-DKUROCAT_SKINSPEC -I linux/src $(pkg-config --cflags --libs cairo)` and pass it an output directory.

`tests/windows-render/main.cpp` cross-compiles here, but its `--render` and `--migrate-selftest` modes only run on real Windows.

## Traps

- **`-lwinhttp` must never come back.** The link line lacking it is the proof that the updater / workshop / website code stayed deleted.
- **`.shibadog` is what gets written; `.kurocat` must stay readable.** Directory scans, drag-and-drop and the file dialog accept both; delete/rename go through `SkinLibrary::coatPath()` (new suffix first, then legacy).
- **PNG goldens are Cairo-version locked.** `check-shiba-linux.sh` belongs in the Debian 10 image; `--update` only after an intentional appearance change.
- **Coat ids are fixed:** `ShibaRed = 4`, `ShibaBlack = 5`, and only those two are offered in the UI. The cat coats stay compiled because `CatRenderer` still passes `CatCoatTheme::Shorthair` / `OrangeWhite` around; legacy `CoatTheme` values 0–3 are coerced to `ShibaRed` on load.
- **Nothing runs on Wine, and nothing is pushed or tagged** — Windows behaviour is only ever verified by the user on a real machine.

## Runtime environment

- Docker 环境与重内存任务（容器构建、apt 安装、大型编译）一律在指定的虚拟机服务器上运行，禁止在开发本机（Ubuntu，192.168.10.200）本地部署，以降低开发主机内存占用；本机只跑轻量检查。
