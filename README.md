# ShibaDog 🐕

一只会陪你打字的柴犬：免费、开源、原生的桌面柴犬桌宠，三端齐发（Linux / Windows / macOS）。
ShibaDog 是 [KuroCat](https://github.com/chanke17/KuroCat)（MIT）的柴犬版，沿用它的输入捕获、窗口和动画骨架，换成柴犬的脸、卷尾和两款皮肤。

## 它会做什么

- 全键无冲跟手敲键盘（NKRO），游戏里也能用。
- 2.5D 转头看鼠标；快速晃鼠标进入「捕猎」大眼睛。
- 摇尾巴、摸头眯眼、闲置打瞌睡冒 Z、打哈欠。
- 同时按 3 个键用后脚踩键，按 4 个键用尾巴按键（彩蛋，可在设置里关掉）。
- 首发皮肤：赤柴、黑柴。
- 100% 本地：按键和鼠标信号只在内存里驱动动画与计数，不上传、不记录按键内容、不写日志。

## 平台状态

| 平台 | 状态 |
|---|---|
| Linux / 统信 UOS / 银河麒麟 | 已支持 1.0.0 |
| Windows 10 / 11 x64 | 已支持 1.0.0 |
| Windows 7 SP1 x64 | 专用版 `ShibaDog-Win7-x64.exe`（测试，不再更新） |
| macOS universal（Apple Silicon + Intel） | 已支持 1.0.0 |

三端代码都在 `main` 上（`linux/`、`windows/`、`macos/`），上游完整历史与 KuroCat 原版保留在参考分支 [`kurocat-v1.5.4`](https://github.com/jxf119/shibadog/tree/kurocat-v1.5.4)。Windows 与 macOS 两端的真机验收与金样基线情况见 [`RELEASE_NOTES.md`](RELEASE_NOTES.md)。

## 下载

发布后安装包放在 [GitHub Releases v1.0.0](https://github.com/jxf119/shibadog/releases/tag/v1.0.0)：Linux amd64 / arm64 的 `.deb` 与 `.tar.gz`、Windows x64 的 `ShibaDog.exe`、macOS universal 的 `ShibaDog.app.zip`。

Windows 有两个包：`ShibaDog.exe` 要求 Windows 10 / 11 x64；Windows 7 SP1 x64 请用专用版 `ShibaDog-Win7-x64.exe`（CI 产物 `ShibaDog-Win7-x64`，不需要 KB2999226 / UCRT）。专用版只支持 SP1 x64、不出 32 位，不再随主版更新；未签名，可能被杀毒软件误报。

## 从源码构建（Linux）

发布包在 Debian 10 容器里编译（glibc 2.28），这样产物也能在统信 UOS 20、银河麒麟 V10 上运行：

```bash
docker run --rm -v "$PWD":/w -w /w debian:buster bash -euo pipefail -c '
  sed -i -e "s|deb.debian.org|archive.debian.org|g" -e "s|security.debian.org|archive.debian.org|g" \
         -e "/buster-updates/d" /etc/apt/sources.list
  apt-get -o Acquire::Check-Valid-Until=false update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    g++ pkg-config libgtk-3-dev libcairo2-dev libx11-dev libxi-dev dpkg-dev binutils
  cd linux && ./build.sh && ./build_deb.sh 1.0.0'
```

Ubuntu 22.04 及更新系统上装好 `libgtk-3-dev libxi-dev` 后直接 `cd linux && ./build.sh` 也能编，但产物需要更新的 glibc，不能拿去给 UOS 或麒麟用。

运行：`./shibadog`。Wayland 会话需要把当前用户加入 `input` 组才能监听键盘鼠标：`sudo usermod -aG input $USER`，然后重新登录。X11 会话不需要。

## 从源码构建（Windows）

在 Windows 上装了 MinGW-w64 后直接编译（产物单个 `ShibaDog.exe`，静态链接、无运行库依赖；`-mwindows` 让它是 GUI 程序，双击不闪黑框）：

```bash
windres windows/resource.rc -o resource.o
g++ -std=c++17 -O2 -mwindows -municode -DUNICODE -D_UNICODE -D_WIN32_WINNT=0x0601 -DWINVER=0x0601 \
  -static windows/src/main.cpp resource.o -o ShibaDog.exe \
  -luser32 -lgdi32 -lgdiplus -lshell32 -ladvapi32 -lwtsapi32 -lole32
```

Win7 SP1 x64 专用版：在「x64 Native Tools Command Prompt for VS」里运行 `windows\build.bat win7`（MSVC `/MT` 静态 CRT，产物 `ShibaDog-Win7-x64.exe`，设置窗口版本号显示 `v1.0.0-win7`）。

完整命令与交叉编译口径见 [`AGENTS.md`](AGENTS.md)。

## 从源码构建（macOS）

需 Xcode Command Line Tools，直接跑打包脚本（产物 `macos/ShibaDog.app`，universal，ad-hoc 签名）：

```bash
bash macos/build.sh
```

首次打开需 `xattr -d com.apple.quarantine macos/ShibaDog.app` 或右键 → 打开；输入监控授权在重建后需重新授予，详见 [`RELEASE_NOTES.md`](RELEASE_NOTES.md)。

## 皮肤

`.shibadog` 和 KuroCat 的 `.kurocat` 是同一种 JSON，旧的 `.kurocat` 皮肤仍然可以导入。
`"renderStyle": "shiba"` 启用柴犬的脸和卷尾，例如 [`skins/shiba-red.shibadog`](skins/shiba-red.shibadog)、[`skins/shiba-black.shibadog`](skins/shiba-black.shibadog)。格式说明见 [`docs/skin-format.md`](docs/skin-format.md)。

## 参与开发

改动前先读 [`AGENTS.md`](AGENTS.md)（改前必读、改后必测）和 [`docs/PRODUCT_PROGRESS.md`](docs/PRODUCT_PROGRESS.md)。

## 致谢与许可

ShibaDog fork 自 [KuroCat](https://github.com/chanke17/KuroCat)，原作者 chanke17，原项目采用 MIT 许可。
ShibaDog 同样以 [MIT License](LICENSE) 发布，由南充裕普网络有限公司维护。
