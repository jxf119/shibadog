# ShibaDog Agent 开发规范（必读）

ShibaDog 是 KuroCat（MIT）的柴犬版 fork，**当前 `main` 上只有 Linux 端**。纯本地桌宠：不得联网，不得记录或写出按键内容。

改代码、回退提交、发版之前先读 [docs/PRODUCT_PROGRESS.md](docs/PRODUCT_PROGRESS.md) 的 §一「不可违背的产品铁律」（视觉/交互/性能红线）与 §二「待办进度」。

## 规则：Skill 优先调用与 Skill 台账机制

### 1. 基本原则
本项目的 OpenCode 环境中已安装大量 Skill（技能），它们是沉淀好的工作流与领域知识，
通过原生 `skill` 工具按需加载，未加载时不占用上下文。
凡任务能被现有 Skill 覆盖，必须优先调用 Skill，禁止凭空自行发挥或重复实现同类流程。

### 2. 触发时机（满足任一即须执行本规则）
- 新会话开始、或上下文被压缩/重置后；
- 接到新功能开发、Bug 修复、重构、代码审查、测试、部署、文档编写等任务前；
- 用户显式点名某个技能包（如 ECC、superpowers）时。

### 3. 第一步：核对 Skill 台账
- 台账路径：`docs/skills-inventory.md`（若不存在，先按下文模板生成一次）。
- 台账字段：技能名 | 来源（全局/项目/插件包） | 一句话能力 | 典型触发场景 | 前置依赖 | 备注。
- 台账只是索引，**真实可用清单以 `skill` 工具暴露的 available_skills 为准**；
  两者不一致时，以运行时列表为准，并同步修正台账。

### 4. 第二步：按需调用
1. 从任务描述中提取意图关键词，与台账“典型触发场景”做匹配；
2. 命中即调用 `skill({ name })` 加载完整 SKILL.md，再开始动手；
3. 一次只加载与当前子任务直接相关的技能，禁止“全都加载一遍”；
4. 加载后在回复中显式声明：`已调用 Skill：<名称> —— <用于什么>`；
5. 若技能内含脚本或 checklist，必须按其步骤执行，不得只参考其结论。

### 5. 已知技能包（示例，非穷举）
- **superpowers**：工程纪律类工作流，覆盖 brainstorming → 隔离工作区 → writing-plans →
  TDD 实现 → code review → 分支收尾的完整链路，适合中大型功能与重构；
- **ECC（Everything Claude Code）**：大规模技能/子代理/命令集合，含规划、架构、
  代码审查、安全审计、多语言规范等，按 description 自然语言命中自动加载；
- 其余项目级/全局技能以台账为准。

### 6. 硬约束
- 禁止在未查看台账的情况下直接开始编码；
- 禁止声称“已使用某技能”而实际未加载；
- 技能之间规则冲突时，优先级：项目级技能 > 全局技能 > 通用习惯，冲突需在回复中指出并请用户裁决；
- 无匹配技能时，明确说明“无对应 Skill，按通用流程处理”，再正常执行；
- 技能加载失败或权限被拒（deny/ask）时，报告原因，不得静默绕过。

### 7. 台账维护
- 新增、删除、升级 Skill 后，必须同步更新 `docs/skills-inventory.md`；
- 每次会话结束若发现台账与实际不符，顺手修正并在变更说明中提及；
- 台账超过 6 个月未核对的条目，标注“待核实”。

> 与全局 `~/.config/opencode/AGENTS.md`「默认不预读台账/状态文档」的关系：本规则是窄例外，
> **只读 `docs/skills-inventory.md` 这一份**；其余状态记录、台账、归档仍按全局规则不预读。

## 规则：重负载任务不在开发主机上跑

开发主机是 Ubuntu 192.168.10.200，内存留给日常开发。

- 需要运行 Docker 容器（构建镜像、跑 CI 等价环境、Debian 10 发布构建）的任务，一律不在这台机器上起；
- 任何会明显挤占开发主机内存的任务（多实例并行编译、虚拟机、K8s、数据库服务、内存压测）同样不在本地跑。

统一放到指定的虚拟机服务器上执行。本地只做轻量的事：单次 `g++` 编译单编译单元、跑 `scripts/check-*.sh`、读写文件。
**注意**：`scripts/check-shiba-linux.sh` / `scripts/check-skins-linux.sh` 需要 Debian 10 环境（Cairo 1.16 + git 历史），
按本规则应在虚拟机服务器上用容器跑，不要在本机起 Docker。具体服务器地址见下条。

- 指定服务器：`root@192.168.10.217`（主机名 `shibadog-server-arm64`）。
- 登录方式：`ssh root@192.168.10.217`，已配好免密（公钥 `~/.ssh/id_ed25519`）。**凭据不入文档、不入代码、不进 `.planning/`**。
- 现状（2026-11-29 实测）：aarch64 / Ubuntu 24.04 / 8 核 / 15.9 GiB 内存 / 2 TB 磁盘；**未装 Docker**，也没有 amd64 的 binfmt 注册。
  所以「Debian 10 + glibc 2.28 + Cairo 1.16」的 amd64 发布构建，在装好 `docker.io` + `qemu-user-static` binfmt **之前跑不了** —— 先补环境，别直接照抄 CI 命令当本地等价。
- 本机是 aarch64，没有 x86_64 的 mingw-w64 包，**Windows 端交叉编译仍留在开发主机上做**（单编译单元，属上面允许的轻量任务）。
- **该虚机的定位（2026-11-29 定）：只当 arm64 重负载机** —— 重编译、压测、多实例、arm64 原生构建。
  不装 Docker、不跑模拟：**amd64 的 `.deb` 发布构建与 `check-shiba-linux.sh` 字节金样一律交给 CI 的 amd64 runner**，
  发布产物不出自模拟环境。若要本地预演 amd64 Linux 构建，先另配一台 x86_64 机器。

## 仓库结构与构建

- **没有 CMake/Makefile**。唯一构建入口是 `linux/build.sh`：`g++ -std=c++17 -O2 -Wall -Wextra linux/src/main.cpp` + `pkg-config gtk+-3.0 cairo x11 xi`。整个程序是**单编译单元**——`main.cpp` 用 `#include` 引入所有 `.hpp`，新增 `.cpp` 不会被编译，新代码写进对应头文件或 `main.cpp`。
- 本地构建：`cd linux && ./build.sh`（需 `libgtk-3-dev libxi-dev pkg-config`），产物 `linux/shibadog`。`linux/shibadog`、`linux/*.deb`、`linux/*.tar.gz` 已被 gitignore。
- 发布包必须在 Debian 10（glibc 2.28）里编，否则统信 UOS 20 / 银河麒麟 V10 装了跑不起来；容器命令见 README，CI 用 `SHIBADOG_MAX_GLIBC=2.28` 强卡这条。Ubuntu 22.04+ 直接编只适合本地自测。
- Windows / macOS 代码**不在 `main`**，只在远端分支 `origin/kurocat-v1.5.4`（`windows/`、`Sources/`、`Resources/`、根 `build.sh` 都是 KuroCat 原样）。移植回来之前：不要给 CI 加 Windows/macOS job，不要发布带两端安装包的版本。
- 版本号有三处会各自漂：`linux/src/main.cpp` 的 `SHIBADOG_VERSION_STR`、`linux/build_deb.sh` 的默认参数、git tag。发版时必须对齐。

## 关键文件

- `linux/src/CatRenderer.hpp` — 渲染（`drawNativeScruffDragCat`、拖拽用的 `drawDragLimb` lambda、印章 `drawMark`）
- `linux/src/CatPhysics.hpp` / `InputEngine.hpp` / `KeyMap.hpp` — 物理、输入、键位
- `shared/SkinSpec.hpp` + `docs/skin-format.md` — 皮肤 JSON 解析与格式文档（两者要一起改）
- `shared/rig.json` — 骨骼/坐标唯一来源，生成 `shared/Rig.hpp` 的 `<rig:generated>` 块。**改坐标只改 rig.json，再跑 `python3 scripts/gen-rig.py`**，不要手改 Rig.hpp。

## 改后必测（无测试框架，都是独立 C++ 程序）

```bash
bash scripts/check-rig.sh          # gen-rig --check + tests/rig/reference.py --check + rig_test vs golden.tsv
bash scripts/check-shiba-linux.sh  # 柴犬帧 PNG 字节比对 tests/shiba-linux/golden.sha256
bash scripts/check-skins-linux.sh  # 猫的 4 款内置毛色与 e30e0c1 逐字节一致 + 皮肤解析器
c++ -std=c++17 -O2 -I shared tests/skin-format/parse_test.cpp -o /tmp/parse_test && /tmp/parse_test
```

- PNG 哈希依赖 Cairo 版本：`check-shiba-linux.sh` 必须在 Debian 10 镜像（Cairo 1.16）里跑。**只有有意改动柴犬外观时才用 `--update` 重录金样**。
- `check-skins-linux.sh` 用 `git show e30e0c1:…` 读上游历史：需要带历史的完整克隆（不能 `--depth` 浅克隆/源码包），容器里要有 `git`。fork 时自带的 `builtin-black-hunt` 一帧差异是上游就有的，不是本仓引入；确认猫没被改动的办法是对干净 HEAD 和工作区各渲染一次逐帧 `cmp`。
- `tests/linux-render/render_poses.cpp` 是离屏渲染工具（不启动应用）；`-DKUROCAT_SKINSPEC` 切到新渲染器，用来和旧渲染器对比。

## 运行时路径（排查问题时）

- 皮肤：`$XDG_DATA_HOME/shibadog/skins`（默认 `~/.local/share/shibadog/skins`），文件名 `<content-hash>.shibadog`
- 键盘皮肤：`$XDG_CONFIG_HOME/shibadog/keyboards`；自启项：`~/.config/autostart/shibadog.desktop`
- Wayland 下监听键鼠需把用户加入 `input` 组（`sudo usermod -aG input $USER` 后重新登录），X11 不需要。

## 严禁误回退

执行 `git checkout` / `git revert` 或重构渲染器时逐条核对红线，例如：**拎起前臂必须与坐姿前臂完全一致**、**听歌拖拽保留耳机**、**点击处即对齐后颈**、**喷枪印章缓存不可退化**。

## 文档

- 每次修复 / 功能变更 / 发版后更新 `docs/PRODUCT_PROGRESS.md` 的待办状态与版本履历；皮肤字段变动同步 `docs/skin-format.md`。
- `.planning/` 是本机 GSD 规划目录，已 gitignore，不进公开仓库，不要提交。
