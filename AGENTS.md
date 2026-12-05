# ShibaDog Agent 开发规范（必读）

ShibaDog 是 KuroCat（MIT）的柴犬版 fork，纯本地桌宠：**不得联网**（无更新器、工坊、官网入口），**不得记录或写出按键内容**。

改代码、回退提交、发版之前先读 [docs/PRODUCT_PROGRESS.md](docs/PRODUCT_PROGRESS.md) 的 §一「不可违背的产品铁律」（视觉/交互/性能红线）与 §二「待办进度」。

## 平台现状（2026-11-30 实测）

| 端口 | 位置 | 状态 |
|---|---|---|
| Linux | `linux/` | 发布端，`build.yml` 在 `v*` 标签构建 amd64 / arm64 `.deb` + `.tar.gz` |
| Windows | `windows/`（**已在 `main`**） | 已改名 ShibaDog、毛色枚举对齐、删除联网面、一次性迁移；金样哈希与八条真机 UAT 待发版前回填 |
| macOS | `macos/`（**已在 `main`**） | Phase 4 移植完成：改名、删除联网面、CoreGraphics 柴犬脸与卷尾、`.shibadog` 双后缀、一次性迁移；金样哈希与八条真机 UAT 待发版前回填 |

- `windows/` 从 `origin/kurocat-v1.5.4` 取回 11 个文件 + 自建 `AudioMeterCompat.hpp`；**不取** `Sources/`、`Resources/`、根 `build.sh`、`homepage/`、`mcp/`、`smithery.yaml`、`lhm.plugin.json`。
- `macos/` 从 `origin/kurocat-v1.5.4` 取回 9 个 Swift + `Resources/Info.plist` + `Resources/AppIcon.icns` + `build.sh`；同样**不取** `homepage/`、`mcp/`、`smithery.yaml`、`lhm.plugin.json`、参考分支的 CI。
- CI 三端待命：`build.yml`（tag 发布 Linux）+ `windows.yml` / `macos.yml`（各只挂 `workflow_dispatch`、只出 38 帧渲染、从未运行）；两端真机验收通过前不要发布对应安装包。
- `README.md` 的平台表和「Windows 代码不在本仓库」已落后于 `main`，改 README 时顺手修正。

## 构建

**没有 CMake/Makefile。** 两端都是**单编译单元**：`main.cpp` 用 `#include` 引入所有 `.hpp`，新增 `.cpp` 不会被编译 —— 新代码写进对应头文件或 `main.cpp`。

```bash
cd linux && ./build.sh        # g++ + pkg-config gtk+-3.0 cairo x11 xi；产物 linux/shibadog（已 gitignore）
cd windows && build.bat       # 仅 Windows 真机：MSVC 优先，否则 MinGW
cd windows && build.bat win7  # Win7 SP1 x64 专用版（仅 Windows 真机）：MSVC /MT 静态 CRT 优先，产物 ShibaDog-Win7-x64.exe
```

**Windows 端在本机的唯一编译方式**（本机是 Linux；系统里没有 `x86_64-w64-mingw32-g++`，只有无 root 解包的 12 个 deb 封成两个 shim）：

```bash
W=/tmp/opencode/w; mkdir -p "$W"
~/.local/bin/mingw64-windres -D_WIN32 windows/resource.rc -o "$W/resource.o"
~/.local/bin/mingw64-cxx -std=c++17 -O2 -mwindows -municode -DUNICODE -D_UNICODE \
  -D_WIN32_WINNT=0x0601 -DWINVER=0x0601 -static windows/src/main.cpp "$W/resource.o" \
  -o "$W/ShibaDog.exe" -luser32 -lgdi32 -lgdiplus -lshell32 -ladvapi32 -lwtsapi32 -lole32
```

- 工具链解包在 `~/.local/opt/mingw-w64-13`（Ubuntu deb 树，`sudo` 不可用）。
- `windres` 必须带 `-D_WIN32`（`resource.rc` 里有 `#ifdef`）；`resource.rc` 里的 `1 24 "app.manifest"` 是 DPI 感知清单的载体，删了就丢清单。
- 编译行**不能加回 `-lwinhttp`**：加得回来只说明有人把更新器/联网代码带回来了。
- 本机无 Windows、不用 Wine（用户决策 D-14）：exe 只能编译 + `strings` 检查，**运行行为一律由用户在真机验收**，不要声称已在 Windows 上验证过。
- **Win7 专用版**靠 `windows/src/main.cpp` 的编译开关 `SHIBADOG_TARGET_WIN7`，只在 Win7 构建里定义。Win8+ 的 API 在该开关下必须按名字 `GetProcAddress` 解析（见 `allowMessageFilterCompat`），不能变成硬导入；动了 `windows/src/` 就手动触发 CI 的 `build-windows-win7`，看 job 内 dumpbin 断言是否仍过。Win10+ 原版不带这个开关，编译结果不得因 Win7 改动而变化。**dumpbin / objdump 只是依赖层证明，Win7 真机行为仍由用户验收。**

**多端共用代码**：`shared/`（`SkinSpec.hpp`、`Rig.hpp`、`CoatPatterns.hpp`、`BeagleAtlas.hpp`、`KeyboardSkinSpec.hpp`）是两个端口共同的事实源，**不要按端口分叉**；Windows 端直接吃当前 `main` 的 `shared/`。

## 改后必测（无测试框架，都是独立 C++ 程序）

```bash
bash scripts/check-rig.sh          # gen-rig --check + tests/rig/reference.py --check + rig_test vs golden.tsv
bash scripts/check-shiba-linux.sh  # 柴犬帧 PNG 字节比对 tests/shiba-linux/golden.sha256
bash scripts/check-skins-linux.sh  # 猫的 4 款内置毛色与 e30e0c1 逐字节一致 + 皮肤解析器
c++ -std=c++17 -O2 -I shared tests/skin-format/parse_test.cpp -o /tmp/parse_test && /tmp/parse_test
```

- PNG 哈希依赖 Cairo 版本：`check-shiba-linux.sh` 必须在 Debian 10 镜像（Cairo 1.16）里跑。**只有有意改动柴犬外观时才用 `--update` 重录金样**。
- `check-skins-linux.sh` 用 `git show e30e0c1:…` 读上游历史：需要带历史的完整克隆（不能 `--depth` 浅克隆/源码包），容器里要有 `git`。`builtin-black-hunt` 一帧差异是上游就有的，不是本仓引入；确认猫没被改动的办法是对干净 HEAD 和工作区各渲染一次逐帧 `cmp`。
- `tests/linux-render/render_poses.cpp` 是离屏渲染工具（不启动应用）；`-DKUROCAT_SKINSPEC` 切到新渲染器，用来和旧渲染器对比。
- `tests/windows-render/main.cpp` 是 **Windows 专用**自检：本机能交叉编出来，但只能在真机跑（`ShibaDogSelfTest.exe --migrate-selftest`）。别在本机假装跑过。

**Windows / macOS 端没有可跑的自动门禁**：`scripts/check-shiba-windows.sh` 与 `scripts/check-shiba-macos.sh` 的金样比对（`tests/windows-golden/golden.sha256` / `tests/macos-golden/golden.sha256`）和两端离屏工装（`tests/windows-render/main.cpp`、`tests/macos-render/main.swift`）都已就位，但金样哈希只能由真 Windows / 真 macOS 上一次人工确认过的出图录入，两端目前均未录制。改 `windows/src/CatRenderer.hpp` 或 `macos/Sources/CatRenderer.swift` 时**必须手动出图核对**（两端工装分别出 19 姿态 × 赤柴 / 黑柴共 38 帧，与 Linux 金样同口径），不能拿 Linux 的门禁当这两端的替代品。发布口径见 `RELEASE_NOTES.md`。

## 数据位置与兼容（两端口径必须一致）

| 项 | 值 |
|---|---|
| 设置键 | `HKCU\Software\ShibaDog`（旧 `Software\KuroCat` 故意保留不删） |
| 皮肤 / 键盘皮肤 | `%APPDATA%\ShibaDog\skins` / `%APPDATA%\ShibaDog\keyboards` |
| 自启值名 | `Run` 下 `ShibaDog`（旧 `KuroCat` 值迁移后删除） |
| 单实例互斥 | `Local\ShibaDogDesktopPetSingleInstance` |
| 迁移哨兵 | `<皮肤目录>\.kurocat-migrated`（三步走完才写；源目录不存在时不写） |

- 写入用 `.shibadog`，但 `.kurocat` 必须继续可读（目录扫描、拖拽、文件对话框）：删/改名前先 `SkinLibrary::coatPath()`（先新后缀再旧后缀），硬编码 `.shibadog` 会让旧皮肤删不掉、留下残文件。
- 旧数据迁移只 `CopyFileW(..., TRUE)`：不删源、不覆盖、失败可重跑；**不得**在迁移函数里出现 `MoveFileExW`（那是 `importFile()` 的原子写，别混）。
- 设置导入以「目标键是否已有值」二次设闸，否则旧键会把用户后来的改动反复盖回去。

## 关键文件

- `linux/src/CatRenderer.hpp` — 渲染（`drawNativeScruffDragCat`、拖拽用的 `drawDragLimb` lambda、印章 `drawMark`）
- `linux/src/CatPhysics.hpp` / `InputEngine.hpp` / `KeyMap.hpp` — 物理、输入、键位
- `shared/SkinSpec.hpp` + `docs/skin-format.md` — 皮肤 JSON 解析与格式文档（两者要一起改）
- `shared/rig.json` — 骨骼/坐标唯一来源，生成 `shared/Rig.hpp` 的 `<rig:generated>` 块。**改坐标只改 rig.json，再跑 `python3 scripts/gen-rig.py`**，不要手改 Rig.hpp。
- `windows/src/main.cpp` — 约 4300 行的单编译单元主程序；`CatPhysics.hpp` 存两端口径的设置与枚举（`ShibaRed = 4` / `ShibaBlack = 5`，clamp 上限 `5`）。

## 严禁误回退

执行 `git checkout` / `git revert` 或重构渲染器时逐条核对红线，例如：**拎起前臂必须与坐姿前臂完全一致**、**听歌拖拽保留耳机**、**点击处即对齐后颈**、**喷枪印章缓存不可退化**。
Windows 端另有一条：`CatRenderer.hpp` 的 `isDazed()`（含 `builtin:4`）与 `isTabby()`（恒等于 `builtin:5`）在柴犬皮肤上必须按 `renderStyle == SkinRenderStyle::Shiba` 排除，否则黑柴的卷尾会被 `tabby::drawTail(); return;` 吞掉。

## 重负载任务不在开发主机上跑

开发主机是 Ubuntu 192.168.10.200，内存留给日常开发。Docker 容器、虚拟机、K8s、数据库、多实例并行编译、压测都不在本机起。

- 指定服务器：`root@192.168.10.217`（`shibadog-server-arm64`），免密已配。**凭据不入文档、不入代码、不进 `.planning/`**。
- 该机 aarch64 / Ubuntu 24.04 / 8 核 / 16 GiB，**未装 Docker**：只当 arm64 重负载机（重编译、压测、arm64 原生构建）。amd64 的 `.deb` 发布构建与 Cairo 字节金样一律交给 CI 的 amd64 runner。
- 本机无 x86_64 的 mingw-w64 系统包，**Windows 交叉编译留在开发主机**（单编译单元，属允许的轻量任务）。

## 版本号 / 发布

版本号有**四处各自漂**：`linux/src/main.cpp` 的 `SHIBADOG_VERSION_STR`、`linux/build_deb.sh` 的默认参数、`.github/workflows/build.yml` 的 `DEB_VER` 兜底、`windows/src/main.cpp` 的 `APP_VERSION`。发版前对齐前两处 + git tag；**三端统一是 Phase 5 的事**，不是顺手改的理由。

## 规则：Skill 优先调用与 Skill 台账

本项目 OpenCode 环境装有大量 Skill（沉淀好的工作流），按需加载、未加载不占上下文。凡任务能被现有 Skill 覆盖，必须先加载再动手。

1. 新会话 / 上下文压缩后 / 接到开发·修复·重构·审查·测试·部署·文档任务前，先核对 `docs/skills-inventory.md`（台账只是索引，**真实清单以 `skill` 工具为准**）。
2. 命中即 `skill({ name })` 加载 SKILL.md，并在回复中写明 `已调用 Skill：<名称> —— <用途>`；技能内的脚本/checklist 必须照做。
3. 一次只加载与当前子任务直接相关的技能；冲突时项目级 > 全局 > 通用习惯，并向用户指出。
4. 无匹配技能时明确说明「无对应 Skill，按通用流程处理」再执行。
5. 新增/删除/升级 Skill 后同步更新台账；超过 6 个月未核对的条目标「待核实」。

## 文档与仓库纪律

- 每次修复 / 功能变更 / 发版后更新 `docs/PRODUCT_PROGRESS.md` 的待办状态与版本履历；皮肤字段变动同步 `docs/skin-format.md`。
- `.planning/` 是本机 GSD 规划目录，已 gitignore，**不进公开仓库、不提交**。GSD 工具：`node ~/.config/opencode/gsd-core/bin/gsd-tools.cjs`（`state` / `verify plan-structure` / `progress`）。
- 不预读工作目录里的状态记录 / 台账 / 归档；只读与当前任务相关的那几份。文档里的版本号、IP、端口等易变事实引用前用一条命令复核。
