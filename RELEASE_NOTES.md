# ShibaDog v1.0.0 发布说明

ShibaDog 是一只陪你打字的柴犬桌宠：全键无冲跟手敲键盘、2.5D 转头看鼠标、捕猎大眼睛、
摇尾巴、摸头眯眼与撸狗互动，首发皮肤赤柴 / 黑柴。100% 本地运行：按键和鼠标信号只在内存
里驱动动画与计数，不上传、不记录按键内容、不写日志。

## 支持的平台（v1.0.0）

| 平台 | 状态 |
|---|---|
| Linux（统信 UOS / 银河麒麟 / Ubuntu / DeepIn） | 已支持 1.0.0 |
| Windows 10 / 11 x64 | 已支持 1.0.0 |
| Windows 7 SP1 x64 | 专用版 `ShibaDog-Win7-x64.exe`（测试，不再更新） |
| macOS universal（Apple Silicon + Intel） | 已支持 1.0.0 |

## Wayland 会话说明

柴犬桌宠的窗口定位、置顶与鼠标穿透形状依赖 X11；在 Wayland 会话下程序经 **XWayland**
运行（`linux/src/main.cpp:2729`，`gdk_set_allowed_backends("x11,*")`），窗口行为以 X11
语义为准。

键盘与鼠标经内核 evdev 层（`/dev/input/event*`）监听，与窗口系统无关：Wayland 会话下需
把当前用户加入 `input` 组并重新登录（`sudo usermod -aG input $USER`）；X11 会话不需要。

## 回归门禁范围（诚实披露）

- **Linux 端有自动回归门禁**：rig 坐标 / 柴犬渲染金样 / 皮肤渲染三项回归在 CI 的
  Debian 10 构建容器里运行，标签发布会先跑回归再出包，回归红则不发版。
- **Windows 与 macOS 两端没有金样基线**：`tests/windows-golden/golden.sha256` 与
  `tests/macos-golden/golden.sha256` 均未建立（只能由真 Windows / 真 macOS 上一次人工
  确认过的出图录制），因此 `scripts/check-shiba-windows.sh` / `scripts/check-shiba-macos.sh`
  在这两端没有可跑的自动门禁。WIN-05 与 MAC-05 的八条真机 UAT 也未逐条回填。这两端的
  运行行为以真机为准，本发布**不宣称**这两端已通过回归验收。

## 安装要点

**macOS**

- ad-hoc 签名的 app 首次打开会被 Gatekeeper 拦截：先执行
  `xattr -d com.apple.quarantine macos/ShibaDog.app`，或在 Finder 里右键 → 打开。
- 输入监控授权：System Settings → Privacy & Security → Input Monitoring 加入
  ShibaDog。**每次重新签名（重建）后必须重新授权一次**——ad-hoc cdhash 每次都变，
  TCC 授权绑定签名。
- bundle id 是 `com.jxf119.shibadog`：旧 KuroCat 的授权不迁移（预期行为，不是 bug）。

**Windows**

- 单文件 `ShibaDog.exe`，无运行库依赖（静态链接），要求 Windows 10 / 11 x64。
- **Windows 7 SP1 x64 请用专用版 `ShibaDog-Win7-x64.exe`**（单文件，静态 CRT，不需要
  KB2999226 / UCRT；设置窗口版本号显示 `v1.0.0-win7`）——原版 `ShibaDog.exe` 在 Win7 上
  起不来。专用版目前只放在 GitHub Actions 产物 `ShibaDog-Win7-x64`（登录后可下载），未附到
  Release。专用版只支持 SP1 x64、不出 32 位，不再随主版更新；未签名，可能被杀毒软件误报。
- 机器上还装着旧版 1.5.4 时：启动 1.0.0 会判定自己更旧而只唤出旧实例。先从托盘退出
  旧版，或运行 `ShibaDog.exe --takeover` 强制接管。

## 来源与许可

ShibaDog fork 自 [KuroCat](https://github.com/chanke17/KuroCat)（MIT，原作者 chanke17），
沿用其输入捕获、窗口与动画骨架，换成柴犬的脸、卷尾和两款皮肤。版权声明保留：
`Copyright (c) 2026 chanke17 (MIT License)`。ShibaDog 同样以 MIT License 发布。
