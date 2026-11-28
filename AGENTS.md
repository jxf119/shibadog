# ShibaDog Agent 开发规范（必读）

ShibaDog fork 自 KuroCat（MIT）。本规范沿用上游的纪律，并补充 fork 后的差异。

任何 AI Agent 或开发者在修改本仓库代码、回退提交或发布新版本之前，**必须先完整阅读**：

- [docs/PRODUCT_PROGRESS.md](docs/PRODUCT_PROGRESS.md)

## 强制执行清单

1. **改前必读**：开始任何任务前，先阅读 `docs/PRODUCT_PROGRESS.md` 第一节「不可违背的产品铁律」与第二节「明确待修 Bug 与待办进度」，确认本次改动不会破坏已确认的视觉/交互/性能红线。
2. **严禁误回退**：执行 `git checkout` / `git revert` 或重构渲染器（尤其是 `drawNativeScruffDragCat`、`drawDragLimb`、`drawMark`）时，必须逐条核对红线清单（例如：**拎起前臂必须与坐姿前臂完全一致**、**听歌拖拽保留耳机**、**点击处即对齐后颈**、**喷枪印章缓存不可退化**）。
3. **三端同步**：当前只有 Linux 端（`linux/src/`），本条在 Windows / macOS 代码移植回来后恢复生效；届时 macOS（`Sources/`）、Windows（`windows/src/`）、Linux 三端的行为、配置项与修复必须同步。涉及坐标参数必须修改 `shared/rig.json` 并运行 `python3 scripts/gen-rig.py`（现在只生成 `shared/Rig.hpp`）。
   - **ShibaDog 现状**：柴犬造型（`renderStyle: "shiba"`）、赤柴 / 黑柴内置皮肤、产品改名目前只在 Linux 端落地；`windows/`、`Sources/`、`Resources/` 和根目录 `build.sh` 是 KuroCat 原样代码，暂不在 `main` 上，保存在参考分支 `kurocat-v1.5.4`。这两端移植完成前，**不得发布带 Windows / macOS 安装包的正式版本**。
4. **改后必测**：
   - `bash scripts/check-rig.sh`
   - `bash scripts/check-shiba-linux.sh`（在 Debian 10 构建镜像里跑，见脚本头部；有意改动了柴犬外观才用 `--update` 重录金样）
   - `bash scripts/check-skins-linux.sh`（同样在 Debian 10 镜像里跑。注意：fork 时上游自己就有一帧与 v1.3.5 基线不一致（`builtin-black-hunt`），不是本仓引入的；要确认猫的渲染没被改动，用干净的 HEAD 和工作区各渲染一次再逐个 `cmp`。脚本用 `git show e30e0c1:…` 读上游历史，需要带参考分支的完整克隆（不能用 `--depth` 浅克隆，也不能用源码压缩包），镜像里要有 `git`；在这一帧差异解决之前，它的结果不作为提交前的通过 / 失败闸门。）
   - `c++ -std=c++17 -O2 -I shared tests/skin-format/parse_test.cpp -o /tmp/parse_test && /tmp/parse_test`（在仓库根目录执行；四款猫皮肤模板和示例皮肤是 `tests/skin-format/fixtures/` 下的测试夹具。）
5. **改后必更新文档**：每次完成 Bug 修复、功能变更或发版后，必须同步更新 `docs/PRODUCT_PROGRESS.md` 中的待办状态与版本履历。
6. **隐私与网络**：ShibaDog 不带应用内更新器，除用户主动点「获取更新 / 项目主页」打开浏览器外不得有任何联网行为；不得记录或写出按键内容。
