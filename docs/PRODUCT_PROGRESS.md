# ShibaDog 产品更新进度、Bug 追踪与开发铁律文档

> **所有 AI Agent 与开发者在修改代码、回退提交或发版前，必须先完整阅读本文档！**  
> 每次完成功能改动、Bug 修复或版本发布后，必须同步更新本文档对应条目。

最后更新：2026-12-05（Windows 双发行 Phase A：Win7 SP1 x64 专用版，依赖层证据已出、真机未验）
ShibaDog：2026-11-28 起为独立仓库（基于 KuroCat `v1.5.4`），当前版本 `v1.0.0`（未发布），见第〇节。

---

## 〇、ShibaDog 说明（独立仓库，2026-11-28）

本仓库是独立仓库（不再是 GitHub fork）：`main` 的第一个提交是 KuroCat `v1.5.4` 之后 `102a086` 的原样导入，之后是 ShibaDog 自己的提交；上游完整历史和尚未移植的 Windows / macOS 代码保存在参考分支 `kurocat-v1.5.4`。产品名 ShibaDog，当前版本 `v1.0.0`（未发布）。

**本次落地（仅 Linux 端）**

- 新增 `renderStyle: "shiba"`：柴犬脸（白色口鼻与脸颊、豆豆眉、深色小圆眼、黑鼻头；捕猎大眼、闭眼、眯眼、睡觉各状态）与卷尾（随 `tailPhase` 摇摆，尾巴打字与趴卧时并回原曲线）。实现在 `linux/src/CatRenderer.hpp` 的 `drawShibaHeadFeatures` / `drawShibaEye` / `shibaTailCurve`。
- 新增内置皮肤 `CatCoatTheme::ShibaRed`（赤柴，默认）与 `ShibaBlack`（黑柴）；四款猫皮肤仍编译在内，但不再出现在选择列表里。
- 皮肤文件扩展名改为 `.shibadog`（内容同 `.kurocat`，旧文件仍可导入）；导入目录 `~/.local/share/shibadog/skins`，配置目录 `~/.config/shibadog`。
- 移除应用内更新器（上游会请求 kurocat-download 的 `version.json` 并下载替换程序），「获取更新」改为打开 GitHub Releases；移除皮肤工坊入口与官方主页链接。
- 回归测试：`scripts/check-shiba-linux.sh`（76 帧金样哈希）。上游的 80 个猫渲染文件与干净 HEAD 逐字节一致（2026-11-28 实测，Ubuntu 26.04 宿主机 + Debian 10 容器）。
- 独立仓库（2026-11-28）：历史重建为「一次导入提交 + ShibaDog 提交」；`main` 移出 KuroCat 官网 / 工坊 / 演示图 / MCP 与未移植的 Windows / macOS 代码；`linux/`、`shared/` 清理前后逐字节一致。
- CI 三端待命（2026-11-30）：`build.yml` 在打 `v*` 标签时构建 Linux amd64 / arm64 发布包；`windows.yml` 与 `macos.yml` 各只挂 `workflow_dispatch` 手动触发、只出 38 张渲染帧且不发版（从未运行）；macOS job 在 `macos-14` 上用 runner 自带 Xcode CLT 跑 `macos/build.sh` 与 `check-shiba-macos.sh`，跨机器金样比对暂非阻断（首次真跑通过后再升级门禁）。
- Windows 双发行 Phase A（2026-12-05）：原版 `ShibaDog.exe`（Windows 10 / 11 x64）的构建参数不变，只单独补了 `-mwindows`（GUI 子系统，修双击闪黑框；站长同意，单独一个提交便于回退）。新增 **Win7 SP1 x64 专用版** `ShibaDog-Win7-x64.exe`：`windows/src/main.cpp` 加编译开关 `SHIBADOG_TARGET_WIN7`（Win8+ 的 `ChangeWindowMessageFilterEx` 改为按名字解析，回落到 Win7 的 `ChangeWindowMessageFilter`；设置窗口版本号显示 `v1.0.0-win7`，`APP_VERSION` 保持纯数字）；`windows\build.bat win7`（MSVC `/MT` 静态 CRT）；CI job `build-windows-win7`（`v*` 标签与手动触发，产物 `ShibaDog-Win7-x64`）。job 内 dumpbin 断言不过即失败、不上传。**这只是依赖层证明，Win7 真机未验**；官网双下载入口是 Phase B，未做。

**待办**

| 优先级 | 事项 | 说明 |
|---|---|---|
| **P0** | 柴犬造型移植到 Windows / macOS | 两端均已移植：Windows（`windows/`，GDI+）与 macOS（`macos/`，CoreGraphics，Phase 4 完成）。**发版前真机验收未完成**（Windows 金样哈希未录、WIN-05 八条 UAT 未逐条回填；macOS 金样未录、MAC-05 八条 UAT 未逐条回填）——v1.0.0 发布说明已披露该端无回归门禁，见 `RELEASE_NOTES.md` |
| **P0** | Windows / macOS 端改名与停用更新器 | 两端均已完成（程序名、数据目录、更新器 / 工坊 / 官网入口均已删除；macOS 一次性迁移照 Windows 实现，哨兵最后写）。版本号 5 处同步规则（铁律 4）仍然适用 |
| **P1** | ⚠ 已知缺口 | **Windows 柴犬渲染没有金样基线**：`tests/windows-golden/golden.sha256` 未建立（38 帧哈希只能来自真 Windows 出图），`scripts/check-shiba-windows.sh` 无参模式在 `no golden yet` 处退出。改 `windows/src/CatRenderer.hpp` 目前没有任何自动门禁能拦住。 | Windows | 03-03 Task 1 用户决定跳过（2026-11-29，原话「纠结这个问题，直接通过」）。发版前须裁决：补录金样，或在 release notes 里说明该端无回归门禁 |
| **P1** | ⚠ 已知缺口 | **WIN-05 八条真机 UAT 没有逐项结论**：只有用户一句「windows系统测试通过」。打字跟手 / 鼠标穿透 / 托盘菜单 / 开机自启 / 迁移自检 / 无联网 / 赤柴黑柴切换 / 旧 `.kurocat` 导入 八项未逐条回填。 | Windows | 同上，Phase 5 发版前需用户逐条确认，否则「已验收」这句在文档里站不住 |
| **P1** | 伸懒腰、舔爪 两个行为 | 上游没有；需在物理层加状态并在三端渲染 |
| **P1** | 柴犬造型下 `updateTailHover` 仍按猫尾巴曲线判定悬停 | 悬停位置与可见的卷尾不一致 |
| **P1** | 柴犬脸没有 💢 生气符号和眩晕螺旋眼 | 猫脸有，柴犬脸暂无 |
| **P1** | Win7 专用版真机验证 | `ShibaDog-Win7-x64.exe` 目前只有依赖层证据（CI dumpbin + 本机 `objdump -p`：只导入 8 个 Win7 自带 DLL、无 UCRT、无 Win8+ 入口点、GUI 子系统）。MSVC 静态 CRT 在干净 Win7 SP1 x64 上能否启动、DPI 与托盘表现如何，均未经真机证实，须站长验收；通过前不进 GitHub Release 资产 |
| **P1** | 官网双下载入口（Phase B） | 未开始：下载目录按平台分子目录并新增 Win7 专用版条目（标注「Win7 专用（测试）」），发布校验脚本补链接；Win7 包是否进 GitHub Release 资产待站长裁决 |
| **P2** | `versionToNumber` 把 `1.0.0-win7` 读成 `1.0.7` | 该函数只取数字位、忽略非数字，带后缀的版本号会被误判。Win7 专用版因此只改显示标签（`APP_VERSION_LABEL`）、`APP_VERSION` 不动。缺陷本身本次只记录不修 |
| **P2** | ✅ 已完成（2026-11-28）：仓库内 KuroCat 网站与工坊文件 | `homepage/`、`mcp/`、`assets/`、`docs/screenshots/` 等已删除；四款猫皮肤模板和示例皮肤移到 `tests/skin-format/fixtures/` 作测试夹具；删掉的文件都可在参考分支 `kurocat-v1.5.4` 找回 |
| **P2** | 应用内更新 | 现在跳转 GitHub Releases；国内直链与自动更新待官网落地页上线后再做 |

### 规则 A 研究记录（2026-11-28）

- **候选**：KuroCat（MIT，三端原生，`.kurocat` JSON 皮肤格式）、从零写共享 C++ 核心、只给 KuroCat 提皮肤 PR。
- **取舍**：KuroCat 的猫骨架 + 皮肤格式调不出狗（旁证：它给比格犬单开了 `renderStyle` 与独立图集）；但输入、窗口、托盘、打包都已成熟。选 fork，柴犬走「标准骨架 + 渲染分支」，比独立图集少一套资源且能用离屏渲染做金样测试。
- **借鉴了什么**：输入捕获层、透明穿透窗口、`.kurocat` 数据模型（改名为 `.shibadog`）、`release.json` 的发布数据结构（文件随 `scripts/homepage/` 移出 `main`，见参考分支 `kurocat-v1.5.4`；用于官网落地页）。
- **本地化调整**：柴犬脸与卷尾是新增代码；移除指向 KuroCat 服务器的更新检查。

---

## 一、不可违背的产品铁律（修改 / 回退前必查红线）

> 以下条目均为用户明确确认过的核心体验规范。**任何后续重构或 `revert` 操作都绝不允许破坏或顺手回退以下任何一条！**

1. **【红线 · 视觉】被拎起时的前臂必须和坐着时的前臂保持完全一致的外观与配色**
   - 拖拽拎起状态下的前臂（`drawDragLimb` 非背侧前臂）必须严格复刻坐姿（`drawIdleFrontLeg`）的绘制顺序与材质逻辑：
     1. 肩部从透明平滑渐隐（`0.04 → 0.32`）过渡到 `palette.legs`（或胸毛底色规则一致）；
     2. 完整映射叠加皮肤自定义 `leftArm` / `rightArm` 区域与花纹（如三色柯基 `mori-corgi-sanse` 的黑段/白爪袖）；
     3. 再绘制 `palette.paws` 爪套与爪缝线条。
   - **三端（macOS / Windows / Linux）及网页工坊必须保持一致**，绝不允许出现“坐着白转黑转白、拎起来变成黑转棕”之类的割裂。
   - **回退拖拽姿态时，绝不允许把前臂配色统一修复一起回退丢掉！**

2. **【红线 · 交互】拖拽拎起姿态与交互规范**
   - **默认姿态**：保持经典**正面拎起长猫**样式（`v1.5.2` / `v1.5.4` 形态，携带键盘与鼠标/数位板），不要擅自改成 3/4 侧身拱背或出现双下巴、后颈峰遮挡耳朵。
   - **点击即揪后颈**：按下拖拽时，窗口应随 `scruffDrag` 平滑将小猫后颈（`scruffPinchCanvasPoint`）对齐到鼠标光标位置；惯性速度取纯鼠标位移，轻点/双击不可乱跳。
   - **听歌保留耳机**：听歌触发 2.5D 耳机与飘动音符时，拖拽期间必须继续绘制 `drawMusicHeadphones`（锚定至 `headCenter` 随摆动自然贴合），不可消失。

3. **【红线 · 性能】喷枪（Airbrush）等笔刷渲染性能不可回退**
   - 喷枪笔画会沿路径密集盖章（`stepDist = max(1.4, radius * 0.34)`），严禁每帧逐点实时计算径向渐变或每帧缓存全未命中：
     - macOS：必须使用按颜色缓存的 64×64 预烘焙 `CGImage` 印章；
     - Linux：必须使用按颜色缓存的 64×64 `cairo_surface_t*` 印章；
     - Windows：使用缓存的 64×64 PARGB 印章 + `InterpolationModeBilinear`（禁止软光栅 `HighQualityBilinear`）。

4. **【红线 · 跨端一致性】四端坐标源与发版顺序**
   - `shared/rig.json` 是头部与身体坐标换算参数的唯一来源；改参数必须先改 `shared/rig.json` → 跑 `python3 scripts/gen-rig.py` → 跑 `bash scripts/check-rig.sh`。
   - 任何核心修复与交互改动必须同步覆盖 **macOS (`Sources/`)、Windows (`windows/src/`)、Linux (`linux/src/`)** 三端；修改版本号必须同步更新 5 处：`Resources/Info.plist`、`windows/resource.rc`、`windows/app.manifest`、`windows/src/main.cpp`、`linux/src/main.cpp`。（ShibaDog：前 4 处的文件和 `Sources/`、`windows/src/` 目前不在 `main` 上，随两端代码保存在参考分支 `kurocat-v1.5.4`；移植回来后本条完整恢复生效）
   - 若皮肤格式或上限升级（如 `formatVersion 2`、`minAppVersion`），必须**先发布桌宠新版本，再上线皮肤工坊**。

5. **【红线 · 提交前校验】**
   - macOS 本地/CI 提交前必须通过：`bash scripts/check-rig.sh`、`bash scripts/check-skins.sh`、`bash scripts/check-eye-closure.sh`、`tests/skin-format/parse_test.cpp`、`./build.sh`。（ShibaDog：`check-skins.sh`、`check-eye-closure.sh`、`./build.sh` 和工坊校验随 macOS / 官网代码移出 `main`；当前必测清单见 `AGENTS.md` 规则 4）
   - 皮肤工坊提交前必须通过：`node scripts/validate-community.mjs`。

---

## 二、明确待修 Bug 与待办进度（Backlog）

| 优先级 | 状态 | 问题描述与明确要求 | 涉及端 | 备注 |
|---|---|---|---|---|
| **P0** | 🔴 **待立即修复** | **被拎起的手臂与坐下的手臂状态/颜色不一致（回归）**：用户多次明确要求“被拎起来的手臂和坐着的手臂应该是同一个状态同一个样子”。`v1.5.4` 回退拖拽姿态时误将 `drawDragLimb` 的坐姿前臂统一逻辑（透明肩部渐隐 `0.04→0.32` + `legs` + `leftArm`/`rightArm` 斑纹 + `paws` 爪套）一并回退，导致三色柯基等自定义皮肤拎起后前臂与坐姿不一致。 | macOS / Windows / Linux | 需在保留当前经典正面拎起姿态、点击对齐后颈、拖拽保留耳机、喷枪缓存的前提下，单独恢复三端前臂与坐姿统一并截图验证（黑猫 + 三色柯基坐姿 vs 拎起对比）。（ShibaDog：当前仓库只有 Linux 端，Windows / macOS 部分随两端代码在参考分支 `kurocat-v1.5.4`，移植回来后恢复） |
| **P1** | 🟡 跟进中 | **社区旧版头壳（`skull`）皮肤原文件迁移**：社区皮肤 `Dora`、`手绘侏儒兔` 仍使用 `skull` 部位（工坊打开会弹一键迁移提示，原文件暂未改，待与作者沟通）。 | KuroCat-Workshop | 见 `KuroCat-皮肤工坊修复交接.md`；上游工坊事项，不适用于 ShibaDog |
| **P1** | 🟡 长期规划 | **网页专属造型同步到桌宠端**：社区皮肤「大喵」「奶咪」使用的造型目前仅网页工坊支持，导入桌宠会退化为普通小猫（工坊已加 ⚠ 提示）。 | 三端渲染器 | 后续版本按需补齐；上游工坊事项，不适用于 ShibaDog |
| **P2** | 🟢 已建机制 | **官网桌宠与工坊 `renderer.js` / `spec.js` 保持单源同步**：通过 `scripts/sync-web-renderer.sh` 与 `scripts/sync-web-spec.sh` 由 `check-rig.sh` 自动卡点。 | 官网 / 工坊 | 不适用于 ShibaDog：官网与工坊文件已移出 `main`，`check-rig.sh` 不再做这项校验 |

---

## 三、历史版本更新与 Bug 修复全量记录

### `v1.0.0`（2026-11-29 · 首个可交付版本，未发布）

用户真机（Windows）试跑反馈后的跨端收口。版本号从 KuroCat 遗留的 `1.5.4` 改为 `1.0.0`，`linux` 端从 `0.1.0` 一并对齐——三端同号。Windows / Linux 本轮已落地，macOS 源码不在 `main` 上，同步清单见本节末。

- **右键菜单文案「摸猫」→「撸狗」**：Windows 的统计行 `摸猫 N 次` 改为 `撸狗 N 次`；Linux 同一行原本叫 `摸柴犬 N 次`，一并统一为 `撸狗 N 次`。
- **瞳色列表收口为三项**：`琥珀金瞳` / `冰晶浅蓝` / `柔和琥珀`。猫时代的三色（霓虹黄绿 `NeonChartreuse`、暹罗蓝 `SiameseBlue`、金榛 `ReferenceHazel`）以及 Windows 独有的 `OliveGold`（橄榄金）都不再出现在下拉里。三端必须给出**同一份三项列表**，这是本条的唯一标准。
  - 枚举值全部保留：`CatRenderer` 的换毛处理器仍在按名字引用它们。
  - 下拉改为**按表索引**而不是把选中项直接转成 `EyeColorTheme`：删掉前两项后如果仍按枚举强转，「冰晶浅蓝」会选成「暹罗蓝」。
  - 旧配置里存着猫时代的值或 `OliveGold` 时，读取即归一到 `WarmAmber`，否则会出现「下拉显示琥珀金瞳、画面却是别的颜色」。
- **互动复选框文案**：`摸猫互动与咕噜特效` → `撸狗互动与摇尾特效`（EN `Petting & Purr Sparkles` → `Petting & Tail Wag`）；状态行 `摸猫 N 次` → `撸狗 N 次`。
- **版本号三端同号 `1.0.0`**：`windows/src/main.cpp`、`windows/resource.rc`（`FILEVERSION` / `PRODUCTVERSION` / `FileVersion` / `ProductVersion` 四处）、`windows/app.manifest`、`linux/src/main.cpp`。
- **版权声明保留**：`LegalCopyright` 仍为 `Copyright (c) 2026 chanke17 (MIT License)`，经用户确认不改。
- **单实例接管的版本比较有个坑**：`--takeover` 之外的接管条件是 `runningVersion < myVersion`（`versionToNumber`，`1.5.4 → 154`、`1.0.0 → 100`）。机器上如果还挂着旧 `1.5.4`，启动 `1.0.0` 会判定自己更旧，只唤出旧实例然后退出，看起来像「新版没启动」。已在交付包 README 写明：先从托盘退出旧版，或运行 `ShibaDog.exe --takeover`。

- **Windows 端移植（Phase 3）**：`windows/` 已能交叉编出 `ShibaDog.exe`（GDI+ 柴犬脸与卷尾、程序名与 `%APPDATA%\ShibaDog` 一次性迁移），离屏工装 `tests/windows-render/main.cpp` 出 19 姿态 × 赤柴 / 黑柴共 38 帧。金样哈希 `tests/windows-golden/golden.sha256` 与 WIN-05 八条真机 UAT 尚未完成——哈希只能来自真 Windows 上一次人工确认过的出图（D-03），本机没有 Windows 也不用 Wine（D-14）。Windows 的 CI job 写在 `.github/workflows/windows.yml`，只挂手动触发、本阶段从未运行（D-13）。未发版、未推送、版本号维持 `1.0.0`。
- **macOS 端移植（Phase 4）**：`macos/` 从参考分支取回 11 个文件并改名 ShibaDog（程序名、`com.jxf119.shibadog` bundle id、`ShibaDog.*` defaults 键、LaunchAgent 改名），CoreGraphics 柴犬脸与卷尾（`SkinRenderStyle.shiba`、`drawShibaHeadFeatures`、`shibaTailCurve`，几何逐字照 Linux），两套内置皮肤，赤柴 / 黑柴毛色菜单与三项瞳色收口（D-24），`.shibadog` 双后缀，一次性迁移（copy-only、哨兵最后写，D-27）。离屏工装 `tests/macos-render/main.swift` 与 `scripts/check-shiba-macos.sh` 就位；金样 `tests/macos-golden/golden.sha256` 按 D-26 由用户在 Mac 上一次出图入库（**尚未录制**）；MAC-05 八条真机 UAT 待发版前逐条回填。CI job 写在 `.github/workflows/macos.yml`，只挂手动触发、从未运行（D-29/D-30）。未发版、未推送。

  **macOS 安装说明（首次真机使用前必读）**
  - 构建：`bash macos/build.sh`（需 Xcode Command Line Tools；产物 `ShibaDog.app`，universal，ad-hoc 签名）
  - 首次打开：`xattr -d com.apple.quarantine macos/ShibaDog.app` 或右键 → 打开（隔离的 ad-hoc app 会被 Gatekeeper 拦；公证是 Phase 5 的事）
  - **输入监控**：System Settings → Privacy & Security → Input Monitoring 加入 ShibaDog；**每次重新签名（重建）后必须重新授权一次**——ad-hoc cdhash 每次都变，TCC 授权绑定签名
  - bundle id 是 `com.jxf119.shibadog`：旧 KuroCat 的授权不迁移（预期行为，不是 bug）
  - 自启：托盘勾选后写 `~/Library/LaunchAgents/com.jxf119.shibadog.plist`；迁移会把旧 KuroCat 的自启项改名搬过来（旧 plist 删除——A1 语义，真机 UAT 时确认）

**macOS 同步清单（Phase 4 已于 2026-11-30 逐条完成）**

~~macOS 的 Swift 源码不在 `main` 上，本轮无法同步修改；取回后须逐条对照~~ —— 五条全部完成：

1. ~~`Sources/` 里的右键菜单项「摸猫」改为「撸狗」~~ ✓（`macos/Sources/AppDelegate.swift` 菜单文案）
2. ~~瞳色下拉删到只剩 `琥珀金瞳 / 冰晶浅蓝 / 柔和琥珀` 三项~~ ✓（显式三列表，旧值读取即归一到 `WarmAmber`）
3. ~~互动复选框文案改为「撸狗互动与摇尾特效」~~ ✓（设置窗口复选框与计数行）
4. ~~版本号 `Resources/Info.plist` 改为 `1.0.0`~~ ✓（`CFBundleShortVersionString` 1.0.0 / `CFBundleVersion` 100）
5. ~~保留 `Copyright (c) 2026 chanke17 (MIT License)`~~ ✓（`LICENSE` 与版权行保留不动）

**Phase 5 版本核对（REL-01，2026-11-30）**

五处版本号逐处 grep 核对，全部已是 `1.0.0`，无一需要改动：

| 位置 | 文件:行 | 现值 |
|---|---|---|
| Linux 版本串 | `linux/src/main.cpp:38`（`SHIBADOG_VERSION_STR`） | `1.0.0` |
| Windows 版本串 | `windows/src/main.cpp:53`（`APP_VERSION`） | `1.0.0` |
| Windows 资源版本 | `windows/resource.rc:4-5,22,27`（`FILEVERSION` / `PRODUCTVERSION` / `FileVersion` / `ProductVersion`） | `1,0,0,0` / `1.0.0.0` |
| Windows manifest 版本 | `windows/app.manifest:3`（`assemblyIdentity version`） | `1.0.0.0` |
| macOS bundle 版本 | `macos/Resources/Info.plist:65`（`CFBundleShortVersionString`） | `1.0.0` |

构建脚本两处同步收口：`linux/build_deb.sh` 默认版本参数由 `1.1.0` 改为 `1.0.0`；
`.github/workflows/build.yml` 的 `DEB_VER` 非标签兜底由占位 `1.2.0` 改为 `1.0.0`
（标签 `v1.0.0` 时表达式本就推出 `1.0.0`，兜底只影响非标签构建）。

**Phase 5 收口（REL-05 / REL-06，2026-11-30）**

- **三端发布链路就绪**：`build.yml` 打 `v*` 标签时先跑 Linux 三项回归（rig / 柴犬金样 / 皮肤解析，
  在 Debian 10 构建容器内）再出三端包——Linux amd64 + arm64 的 `.deb` / `.tar.gz`、Windows x64 的
  `ShibaDog.exe`、macOS universal 的 `ShibaDog.app.zip`；发布说明正文走仓库根 `RELEASE_NOTES.md`
  （`body_path`）。回归在 push main / PR / tag 都会跑，回归红则不发版。
- **文档三端口径同步**：README 平台表三端均为「已支持 1.0.0」，补 Windows / macOS 源码构建小节；
  AGENTS.md 测试清单补两端无自动门禁的说明；本文件 §〇 / §三 更新。§一 红线段落字节未动。
- 依 D-13：本计划未 push、未打标签，CI 首次真实运行在 05-02 用户授权之后。

### `v0.1.0`（2026-11-28 · ShibaDog 首个开发版本，未发布）

- fork 自 KuroCat v1.5.4；柴犬造型与赤柴 / 黑柴皮肤（Linux 端）；改名 ShibaDog；移除应用内更新器与皮肤工坊入口。详见第〇节。
- 仓库独立（2026-11-28）：`jxf119/shibadog` 改为独立仓库，历史重建（导入提交 + ShibaDog 提交），移出 KuroCat 官网 / 工坊 / 演示图 / 未移植的 Windows / macOS 代码，CI 只构建 Linux；应用源码（`linux/`、`shared/`）未变。
- 毛色收口（2026-11-29，D-24）：三端右键菜单与设置下拉只提供「赤柴 / 黑柴」，四款猫的菜单项移除；渲染分支、枚举与 `builtin:0-3` 槽位保留（`CatRenderer` 内部仍用其枚举值）。旧 `CoatTheme` 0–3 在读取时归一到赤柴，否则用户会看到猫却没有菜单项可切回。macOS 在 Phase 4 取回代码时同步。

### `v1.5.4`（2026-11-27 · 当前线上最新）
- **交互优化**：拖拽时**点击处即平滑对齐小猫后颈**（三端同步新增 `scruffPinchCanvasPoint`，按住拖拽时窗口平滑将后颈滑到光标处，惯性取纯鼠标位移，轻点/双击不跳动）。
- **性能优化**：修复**带喷枪（Airbrush）皮肤严重卡顿**问题（macOS 预烘焙 64×64 `CGImage` 印章、Linux 预烘焙 64×64 `cairo_surface_t*` 印章、Windows 降级软光栅 `HighQualityBilinear` 为 `Bilinear`）。
- **拖拽回退与保留**：将拖拽动画回退至经典正面拎起样式，完整保留**听歌拖拽保留 2.5D 耳机与飘动音符**以及 `v1.5.3` 全部皮肤工坊/Rig 升级。
- **已知回归（P0 待修）**：本次回退误带回了旧版 `drawDragLimb` 前臂配色逻辑，需在下一版立刻恢复前臂与坐姿统一。

### `v1.5.3`（2026-11-27）
- **皮肤格式与四端坐标统一**：
  - 引入唯一坐标源 `shared/rig.json`、`scripts/gen-rig.py`、`shared/Rig.hpp` 与 582 点跨端回归测试 `scripts/check-rig.sh`（C++ / Swift / 官网 JS / 工坊 JS 逐点一致）。
  - 支持 `formatVersion: 2`、`minAppVersion` 版本提示，皮肤花纹数量上限由 `256` 提升至 **`1024`**。
- **皮肤工坊（`workshop.kurocat.cc`）重大修复**：
  - 修复头壳（`skull`）花纹转头时与眼睛滑脱问题：钢笔工具改为「头 / 脸」，打开旧皮肤弹出一键迁移提示条。
  - 新增「转头检查」三视图（向左转 / 正脸 / 向右转）、顶部版本兼容标签（`桌宠 x.y.z+ 可用`）、拆件画板体型与眼睛参考位校准。
- **听歌拖拽修复**：修复听歌时拖拽导致 2.5D 耳机与音符消失的问题（三端同步）。
- **设置界面与历史 P0/P1 整合**：
  - Windows & Linux 设置窗口统一为与 macOS 一致的极简纯白 3 标签页 UI。
  - 修复 Windows 蓝牙/浏览器音频检测回归、主副键交换拖拽、托盘隐藏、更新弹窗崩溃（#49）、高 DPI 重命名皮肤弹窗裁切（#35）、垂尾末端沿曲线绘制（#37）及 macOS 键盘跑马灯多模式（#45）。

### `v1.5.2`（2026-11-27）
- 跨平台性能大修、内存与安装包瘦身、macOS 极简纯白设置 UI。
- 修复 Windows `CatSettings` 字段名与 `WM_HOOK_KEY_EVENT` 消息 ID 冲突。

### `v1.5.1`（2026-11-26）
- 同步 Windows / Linux / macOS / MCP 四端版本号字符串，修复自动更新弹窗死循环问题。

### `v1.5.0`（2026-11-26）
- 新增 Douni 风格（比格犬/特殊造型 `BeagleAtlas`）、`.kurokb` 自定义键盘皮肤系统、2D 拖拽物理、旋转编辑框、原生设置 UI，修复暹罗猫生气表情渲染。

### `v1.4.9`（2026-11-26）
- 新增**听歌自动戴 2.5D 耳机与节拍律动**（三端同步）。
- 修复 Win11 蓝牙音频检测、更新弹窗、macOS 坐姿喷枪渲染、倒三角打哈欠嘴型、银河麒麟 Win+D 显示桌面与 150% DPI 窗口适配。
- 官网 Three.js / GSAP 自托管移除外部 CDN 依赖；MCP 升级至 1.4.9。

### `v1.4.8`（2026-11-26）
- 三端同步支持 `soft` / `airbrush` / `smudge` 柔边笔刷花纹渲染与打哈欠嘴型优化；修复 `tailInFront` 与 Linux X11 `None` 宏编译问题。

### `v1.4.7`（2026-11-26）
- 合并性能/移植/镜像三分支：对齐坐姿前臂根部与打字肩膀、大幅降低 macOS 空闲/跑马灯/睡眠 CPU 占用（#15）、修复水平翻转文字与鼠标映射、支持自定义皮肤目录、PR #34/#28 动画与手写笔握持中点对齐、瞳色覆盖，修复 #9/#11/#30。

### `v1.4.6`（2026-11-25）
- 修复皮肤图层顺序 / `points` / `partGradients`、颈部挂件 `lieS` 钳制与后腿体型参数；上线新版 `kurocat.cc` 官网并合并整点报时 Toast（#31）。

### `v1.4.5`（2026-11-25）
- 修复皮肤眼睛/嘴巴/`headBody`/花纹/`dazed` 渲染 Bug；强化皮肤删除与重命名入口；新增可开关水平键盘、滚轮/双指缩放、跨版本持久化按键/撸猫统计；全平台支持 `hindLeg` 部位与未知未来部位向前兼容跳过。

### `v1.4.4`（2026-11-25）
- 推出正面拎起长猫拖拽动画、拖拽动画开关，修复数位板/生气/OBS 绿幕捕获问题；发布零依赖 KuroCat MCP Server 并绑定 `kurocat.cc` 与 `workshop.kurocat.cc` 域名。

### `v1.4.3`（2026-11-25）
- 优化拎起动画避开耳朵、橘白背毛与浅色毛发睡眠眼皮可见度；修复 macOS 睡眠帧率（#20）与双色猫白前腿/卷尾接缝（#22）。

### `v1.4.2`（2026-11-25）
- Windows 移除 `.bat` 更新脚本改为原生自更新、补齐 `VERSIONINFO`/`asInvoker` manifest，将皮肤工坊提升至一级菜单；补充 SignPath 代码签名与隐私政策文档。

### `v1.4.0` – `v1.4.1`（2026-11-25）
- 正式上线本地 `.kurocat` 自定义皮肤系统、换装间、饰品挂件、2.5D 数位板与压感笔自动识别、团球睡与三段晕倒动画、经典黑猫白描边（三端）、Windows 置顶看门狗与 WPS/UIPI 权限提示。

### `v1.3.0` – `v1.3.7`（2026-11-23 – 2026-11-24）
- 4 款内置毛色、重绘暹罗猫、按键徽章与键帽字符显示、悬停甩尾彩蛋、OBS 透明/绿幕直播捕获模式、应用内自更新与国内镜像检查；修复卡键/卡爪（#11）、Windows Alt 菜单闪烁（#9）。

### `v1.2.0` – `v1.2.1`（2026-11-23）
- 全平台开机自启动、修复 Windows 穿透解锁与 GDI+ 暹罗猫肩膀渐变环绕伪影。
