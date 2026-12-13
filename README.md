<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">Pick a profile or set a temperature. Vent handles the fans.</h3>
<p align="center">Free, open-source fan control for macOS.<br><strong>Custom profiles included. No account or subscription.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/Download%20for%20macOS-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="Download for macOS"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">Macs with fans</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · Target temperature, light appearance">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · Target temperature, dark appearance">
</p>
<p align="center">
  <em>Captured in Vent with sample readings.</em><br>
  <a href="#install">Get started</a> &nbsp; · &nbsp; <a href="docs/images/README.md">Explore all screenshots</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md"><strong>English</strong></a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ Choose how your Mac cools down

Choose **Gaming** for a 55 °C target or **Quiet** for 70 °C. Want something in between? Select **Auto Temp**, set **60 °C**, then click **+** and name your profile. Vent adjusts fan speeds as your workload changes.

| What you want | What to choose |
|---|---|
| Let macOS manage cooling | **Auto** |
| Have Vent adjust the fans toward a temperature | **Auto Temp** |
| Set exact RPM yourself | **Manual RPM**, together or per fan |
| Switch quickly between saved setups | **Quiet**, **Normal**, **Gaming**, **Lap**, or your own profile |

Your Mac may run warmer than the target under load. Vent shows internal sensor readings. The surface of your Mac can feel cooler or warmer.

## 👁️ See when the fans may be loud

**An orange message shows how fast the fans are spinning.** Deaf and hard-of-hearing users and anyone wearing headphones can see at a glance when their Mac might sound loud.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent shows an orange text warning: Fans at 85% — may be loud">
  </picture>
</p>

Vent shows the warning when the fastest fan reaches 70% of the highest maximum RPM reported by your Mac. **Vent never uses the microphone.** The alert estimates noise from fan speed.

Enable **Notify when fans are loud** in Settings and allow macOS notifications. Vent checks fan speeds while the app is running, including when its panel is closed. It sends one notification per loud episode, with a small margin to avoid repeated alerts near the threshold.

## ✨ Customize the menu bar and profiles

Show fan speed, the temperature of a specific sensor, your targets or your active profile. Mix and match what you want to see.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="Menu bar settings">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="Profile editor">
  </picture>
</p>

- Right-click a profile to edit or delete it. Even the built-in profiles are yours to change.
- Drag to snap to a tick. For finer control, use the arrow keys to adjust by 1 °C or 50 RPM.

<details>
<summary>Individual fan controls</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="Individual fan controls">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 Get started

**Requires macOS 13+ and a Mac with controllable fans.** The project includes Intel and Apple Silicon support, but sensor availability and fan control vary by model. MacBook Air models with Apple silicon have no fans.

**Apple menu → About This Mac** · [Report how Vent works on your Mac](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### Download

1. Download the DMG from [the latest release](https://github.com/Fallet666/vent/releases/latest).
2. Drag **Vent** to **Applications**.

### First launch

Vent is ad-hoc signed and has not been notarized by Apple. macOS may block the download from opening. Review the source and release before deciding whether to allow it in your macOS security settings.

1. Open **Vent** from **Applications**. Click its icon in the menu bar at the top of the screen. Vent has no Dock icon.
2. On the last setup screen, click **Install Helper**. macOS asks for an administrator password so the helper can control the fans.
3. Choose **Auto Temp**, then your target temperature — or pick a profile.

## ↩️ Returning to macOS control

> [!IMPORTANT]
> **Quitting Vent returns fans to Auto.** Closing the panel keeps your selected settings running.

Before sleep, Vent asks macOS to take back control. Vent stays in **Auto** after wake.

Vent waits for the helper to confirm automatic control before exiting. If it cannot confirm the change, it stays open and shows an error. You can also select **Auto** at any time. Settings offers **Uninstall Helper**, which returns fans to Auto and removes the helper. Delete the app separately if you no longer need it.

To receive preview updates, choose **Beta** under **Settings → Updates → Update channel**. The default is **Stable**. Switching back changes future update checks and does not downgrade the installed app.

## 🔒 Privacy

No account or analytics. Fan control happens locally through a Unix socket between the app and `ventd`.

**Automatic update checks are enabled by default** and contact GitHub for release information. Downloading an update also uses the network. Turn off **Automatically check for updates** in Settings if you don't want automatic checks.

## 💚 Help Vent reach more Macs

If Vent is useful to you, give the repository a star, share it with someone who needs it, or send a compatibility report. Bug reports, translations, and pull requests help too.

When reporting a hardware issue, include your Mac model, macOS version, what you expected, and the output of:

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ Build and contribute

See the [developer guide](docs/DEVELOPMENT.md) for build instructions, CLI examples and architecture.

## License

[MIT](LICENSE). Use it, inspect it, and make it better.
