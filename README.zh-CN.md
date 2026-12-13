<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">选个配置或设定温度，剩下的交给 Vent。</h3>
<p align="center">免费开源的 macOS 风扇控制工具。<br><strong>可免费保存自己的配置，无需注册，无需订阅。</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/%E4%B8%8B%E8%BD%BD%20macOS%20%E7%89%88-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="下载 macOS 版"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">配有风扇的 Mac</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · 目标温度，浅色外观">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · 目标温度，深色外观">
</p>
<p align="center">
  <em>截图展示了真实的 Vent 界面，读数为示例数据。</em><br>
  <a href="#install">开始使用</a> &nbsp; · &nbsp; <a href="docs/images/README.md">查看所有截图</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md"><strong>简体中文</strong></a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ 你的温度，你来选择。

**Gaming** 的目标温度是 55 °C，**Quiet** 是 70 °C。想取个中间值？选择 **Auto Temp**，设为 **60 °C**，再点击 **+** 给配置命名。Vent 会根据负载自动调节风扇转速。

| 你的需求 | 选择项 |
|---|---|
| 让 macOS 管理散热 | **Auto** |
| 让 Vent 将风扇调节到接近某个温度 | **Auto Temp** |
| 自行设定精确 RPM | **Manual RPM**，可统一设置或分别设置每个风扇 |
| 在已保存的设置间快速切换 | **Quiet**、**Normal**、**Gaming**、**Lap**，或自己的配置文件 |

温度目标是一个目标而非保证：结果取决于你的 Mac、工作负载和周围环境。Vent 使用可用的传感器读数；显示的温度并不是机身或皮肤温度的测量值。

## 👁️ 了解风扇何时可能很响

**无需听到风扇声，也能知道它们正在高速运转。**风扇转速较高时，Vent 会在面板中显示可见警告。这对失聪和听力障碍用户，以及佩戴耳机的任何人尤其有用。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent 显示橙色文字警告：风扇处于 85% — 可能很响">
  </picture>
</p>

该警告根据 RPM 估计可能的噪声：当前最高风扇转速达到报告的最高转速的 70% 时就会显示。**它不使用麦克风，也不测量分贝。**

你还可以在 Settings 中启用 **Notify when fans are loud**，并允许 macOS 发送通知。Vent 应用正在运行时，即使面板关闭，读数也会刷新。

## ✨ 从菜单栏控制

自由组合显示转速、所选传感器的温度、目标值或当前配置。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="菜单栏设置">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="配置编辑器">
  </picture>
</p>

- 可以编辑或删除任何配置，包括内置配置。右键点击配置即可编辑。
- 拖动时可对齐标注的刻度，也可使用方向键以 1 °C 或 50 RPM 为步长精确调节。

<details>
<summary>分别控制风扇</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="分别控制风扇">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 开始使用

**需要 macOS 13+ 和一台带有可控制风扇的 Mac。**项目支持 Intel 和 Apple Silicon，但传感器可用性和风扇控制因机型而异。搭载 Apple 芯片的 MacBook Air 没有风扇。

**苹果菜单 → 关于本机** · [反馈 Vent 在你的 Mac 上的运行情况](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### 下载

1. 从[最新版本](https://github.com/Fallet666/vent/releases/latest)下载 DMG。
2. 将 **Vent** 拖到“应用程序”文件夹。

### 首次启动

当前打包使用的是临时签名，而非 Developer ID 公证，因此 macOS 可能会阻止下载的应用。请在决定是否允许其通过 macOS 安全设置运行之前，审查源代码和发行版本。

1. 从“应用程序”打开 **Vent**，然后点击屏幕顶部菜单栏中的 Vent 图标。Vent 不会在程序坞中显示图标。
2. 在设置的最后一页，点击“**安装辅助工具**”。macOS 会要求输入管理员密码，以便辅助工具控制风扇。
3. 选择 **Auto Temp**，再选择目标温度；或者选择一个配置文件。

## ↩️ 恢复由 macOS 控制

> [!IMPORTANT]
> **关闭面板会保留所选风扇模式；退出 Vent 会让风扇恢复由 macOS 的 Auto 控制。**

进入睡眠前，Vent 会请求 macOS 接管控制。唤醒后，Vent 保持自动模式。

退出前，应用会等待 `ventd` 辅助程序确认 Auto；如果无法确认，Vent 会保持打开并显示错误。Settings 还提供 **Uninstall Helper**，它会让风扇恢复为 Auto 并移除辅助程序。如果不再需要应用，请另行删除它。

## 🔒 隐私

没有账户，也没有分析功能。风扇控制通过应用和 `ventd` 之间的 Unix socket 在本地完成。

**默认启用自动更新检查**，并会联系 GitHub 获取发行版本信息。下载更新也会使用网络。如果不希望自动检查，请在 Settings 中关闭 **Automatically check for updates**。

## 💚 帮助 Vent 覆盖更多 Mac

如果 Vent 对你有帮助，请为仓库点星、分享给需要它的人，或发送一份兼容性报告。错误报告、翻译和拉取请求同样有帮助。

报告硬件问题时，请附上你的 Mac 机型、macOS 版本、预期结果以及以下命令的输出：

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ 构建与贡献

构建说明、CLI 示例和架构：[开发者指南](docs/DEVELOPMENT.md)。

## 许可证

[MIT](LICENSE)。使用它、审阅它，让它变得更好。
