<div align="center">
  <img src="Resources/Screenshots/app-icon-rounded.png" width="128" alt="Qiao 图标：一只竖着耳朵的白兔" />
  <h1>Qiao（敲）</h1>
  <p><strong>把鼠标按键发出的快捷键，换成豆包语音输入认得的按键。</strong></p>
  <p>macOS 菜单栏小工具，让鼠标按键也能开关豆包的语音输入。</p>
  <p>
    <img src="https://img.shields.io/badge/macOS-14%2B-black?style=flat-square&logo=apple" alt="macOS 14+" />
    <a href="https://x.com/zerah_eth"><img src="https://img.shields.io/badge/follow-%40zerah__eth-111111?style=flat-square&logo=x&logoColor=white" alt="在 X 关注 @zerah_eth" /></a>
  </p>
</div>

<p align="center">
  <img src="Resources/Screenshots/settings.png" width="760" alt="设置窗口：左边是兔子和当前映射 ⌘O → 左⌃J，右边录制触发快捷键和输出快捷键，调整重复次数、按下时长和间隔" />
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
- 可以隐藏菜单栏图标，再次打开 Qiao 就回到设置窗口。
- 登录时自动启动；浅色、深色外观都适配。

## 安装

需要 macOS 14 或更高版本。在 [Releases](https://github.com/qzz0518/Qiao/releases) 下载 DMG，把 Qiao 拖进「应用程序」。安装包是经 Apple 公证的 Universal 2 版本。

## 使用

1. 在 Logitech Options+ 里，把鼠标按键设为键盘快捷键 `⌘O`。
2. 豆包语音输入的免按模式快捷键默认就是 `左⌃ + J`，保持即可。
3. 第一次打开 Qiao 时，它会打开「系统设置 → 辅助功能」，旁边放一张卡片：把卡片上的 Qiao 拖进列表，打开开关。
4. 默认设置就是 `⌘O → 左⌃J`，不用再改。想换的话，在「快捷键」页点一下录制框，按下新的组合键；按 `⎋` 取消。

## 设置说明

**触发快捷键**：Logitech Options+ 要发送的组合键，默认 `⌘O`。要包含一个普通按键，除 F1–F20 外还要带上 `⌘`、`⌥` 或 `⌃`。`⌘O` 和某个 App 冲突时，换成更冷门的组合，比如 `⌃⌥⌘O`。

**输出快捷键**：Qiao 替你按下的按键，要和豆包「免按模式」里设的完全一样，包括左右。录制时按的是哪一边的修饰键，就记哪一边。

**时长和间隔**：默认按下 `50 ms`、间隔 `10 ms`。目标 App 没反应时，两项都调到 `100 ms` 试试。
