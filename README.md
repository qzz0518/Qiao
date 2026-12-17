<div align="center">
  <img src="Resources/Screenshots/app-icon-rounded.png" width="128" alt="Qiao 图标：一只竖着耳朵的白兔" />
  <h1>Qiao（敲）</h1>
  <p><strong>把鼠标按键发出的快捷键，换成豆包语音输入认得的按键。</strong></p>
  <p>macOS 菜单栏小工具，原名 Doubao Hotkey Bridge。</p>
  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-black?style=flat-square&logo=apple" alt="macOS 14+" />
    <a href="https://x.com/zerah_eth"><img src="https://img.shields.io/badge/follow-%40zerah__eth-111111?style=flat-square&logo=x&logoColor=white" alt="在 X 关注 @zerah_eth" /></a>
  </p>
</div>

<p align="center">
  <img src="Resources/Screenshots/settings.png" width="760" alt="设置窗口：左边是兔子和当前映射 ⌘O → ⌃⌃，右边录制触发快捷键和输出快捷键，调整重复次数、按下时长和间隔" />
</p>

名字取「敲」和「桥」：替你敲下按键，在两个快捷键之间搭一座桥。

## 为什么需要它

- 豆包语音输入的「免按模式」用 `左⌃ + J` 这样的组合键：按一次开始说话，再按一次结束。它分左右修饰键，只认左边的 Control。
- 程序模拟出来的按键常常不带「左边还是右边」的信息，豆包就不认；在键盘上按可以，换成鼠标按键就不行。
- Qiao 监听一个普通的全局快捷键（默认 `⌘O`，给鼠标按键设上），收到后按真实键盘的样子按下 `左⌃ + J`，连左右都带上。

## 功能

- 常驻菜单栏，不占程序坞。触发时兔子眨一下眼；没权限或快捷键被占用时图标变灰。
- 点一下、按下组合键就能录快捷键。输出会记下修饰键是左边还是右边的，也可以是单独一个修饰键。
- 输出次数、按下时长、间隔都能调，改完立即生效。
- 可以隐藏菜单栏图标；登录时自动启动。
- 浅色、深色外观都适配。

## 安装

需要 macOS 14 或更高版本。

在 [Releases](https://github.com/qzz0518/Qiao/releases) 下载 DMG，把 Qiao 拖进「应用程序」。安装包是经 Apple 公证的 Universal 2 版本。

第一次打开时，Qiao 会把自己加进登录项，之后登录自动启动；不需要的话在「通用 → 登录时启动」关掉。

也可以从源码安装：

```sh
./scripts/install.sh
```

它会编译、装到 `/Applications`（没有写权限时装到 `~/Applications`），然后打开 Qiao。钥匙串里有 Developer ID 证书时会用它签名，重装后辅助功能权限不会失效。

### 从 Doubao Hotkey Bridge 升级

Qiao 第一次启动时会沿用旧版的快捷键设置。旧版要手动移除：运行 `./scripts/install.sh` 会自动停掉并删除旧的 LaunchAgent 和 `DoubaoHotkeyBridge.app`；用 DMG 安装的话，先运行一次 `./scripts/uninstall.sh`，或者自己删掉 `~/Library/LaunchAgents/com.local.doubao-hotkey-bridge.plist` 和旧 App。新 App 要重新授予辅助功能权限。

## 使用

1. 在 Logitech Options+ 里，把鼠标按键设为键盘快捷键 `⌘O`。
2. 豆包语音输入的免按模式快捷键默认就是 `左⌃ + J`，保持即可。
3. 第一次打开 Qiao 时，它会打开「系统设置 → 辅助功能」，旁边放一张卡片：把卡片上的 Qiao 拖进列表，打开开关。
4. 默认设置就是 `⌘O → 左⌃J`，不用再改。想换的话，在「快捷键」页点一下录制框，按下新的组合键；按 `⎋` 取消。

## 设置说明

### 触发快捷键

Logitech Options+ 要发送的那个组合键，默认 `⌘O`。

- 要包含一个普通按键。除 F1–F20 外，还要带上 `⌘`、`⌥` 或 `⌃`，免得占掉正常打字。
- `⌘O` 在某些 App 里冲突时，可以换成更冷门的组合，比如 `⌥⌘O`、`⌃⌥⌘O`。
- 不建议用 `⌘V`、`⌘L` 这类常用快捷键。
- 快捷键被别的 App 占用时，「快捷键」页顶部会提示。

### 输出快捷键

Qiao 替你按下的按键，要和豆包「免按模式」里设的完全一样，包括左右：录制时按的是哪一边的修饰键，就记哪一边，界面上显示成 `左⌃`、`右⌘`。

免按模式按一次开始、再按一次结束，所以重复次数是 `1`。旧版豆包要双击单独的 `Control`，那时把输出录成单独的 `左⌃`，次数设成 `2`。

### 时长和间隔

默认按下 `50 ms`、间隔 `10 ms`。目标 App 没反应时，两项都调到 `100 ms` 试试。

## 隐藏菜单栏图标

在「通用」里打开「隐藏状态栏图标」，Qiao 会继续在后台工作。想改回来时，在访达或聚焦搜索里再次打开 Qiao，设置窗口会弹出来。

## 权限

Qiao 需要辅助功能权限来发送键盘事件。没有授权时，打开 Qiao、或者按下触发键，都会自动打开「系统设置 → 隐私与安全性 → 辅助功能」，并在设置窗口上放一张引导卡片：把卡片上的 Qiao 拖进列表，打开开关，卡片打勾后自己消失。之后也可以在「权限」页点「引导授权」再来一次。

更新或重装后失效时，把开关关掉再打开，然后在「通用」里点「重启监听」，或者在菜单栏点兔子 → 重启监听。

## 开发

```sh
./scripts/build.sh      # 编译 release
./scripts/make-app.sh   # 编译并打包 Qiao.app（本机架构，临时签名）
./scripts/run.sh        # 直接运行可执行文件（没有 App 包，权限会算在终端头上）
./scripts/release.sh    # 发版：Universal 2、Developer ID 签名、公证、带背景的 DMG
```

`release.sh` 要求工作区干净，公证凭据用钥匙串里 `notarytool store-credentials` 存的配置（默认名 `Charker-Notary`，可用 `NOTARY_PROFILE` 改）。产物在 `/Volumes/WD4T/DevCache/qiao/dist`，外置盘不在时放 `dist/`。

`--preview <shortcut|general|permission|about> [--appearance light|dark]` 只打开对应页面，不注册快捷键也不发送按键，用来截图。

换图标：替换 `Resources/AppIcon-artwork.png`，然后执行

```sh
swift scripts/make-icon.swift Resources/AppIcon-artwork.png \
  Resources/AppIcon.png Resources/AppIcon.icns Resources/Screenshots/app-icon-rounded.png
```

DMG 背景由 `swift scripts/make-dmg-background.swift Resources/DMG/background.png` 画出：浅蓝天空，兔子从 App 两跳跳进「应用程序」。

## 项目结构

```text
Sources/Qiao/
  Engine.swift                 快捷键模型、配置、监听与按键发送
  AppModel.swift               设置窗口和菜单栏共用的状态
  LoginItem.swift              登录时启动
  AppDelegate.swift            启动参数、重新打开时的行为
  StatusItemController.swift   菜单栏兔子和菜单
  Design/                      颜色、组件、菜单栏图标
  Settings/                    设置窗口、各个页面、快捷键录制
Resources/                     Info.plist、图标、DMG 背景、截图
scripts/                       编译、打包、发版、安装、卸载
```

## 日志

```text
~/Library/Logs/Qiao/qiao.log
```

「通用 → 运行日志」可以直接在访达里打开。

## 卸载

把 Qiao 拖进废纸篓即可，登录项会随 App 一起失效。或者运行：

```sh
./scripts/uninstall.sh
```

它会退出 Qiao，删除 `/Applications/Qiao.app` 和 `~/Applications/Qiao.app`，残留的旧版 Doubao Hotkey Bridge 也一并移除。设置和日志保留。
