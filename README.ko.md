<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">프로필이나 온도를 선택하면 Vent가 팬 속도를 조절합니다.</h3>
<p align="center">macOS용 무료 오픈 소스 팬 제어 앱입니다.<br><strong>나만의 프로필도 무료로 저장하세요. 가입도 구독도 필요 없습니다.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/macOS%EC%9A%A9%20%EB%8B%A4%EC%9A%B4%EB%A1%9C%EB%93%9C-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="macOS용 다운로드"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">팬이 있는 Mac</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · 목표 온도, 밝은 외관">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · 목표 온도, 어두운 외관">
</p>
<p align="center">
  <em>스크린샷은 실제 Vent 화면에 예시 측정값을 표시한 것입니다.</em><br>
  <a href="#install">시작하기</a> &nbsp; · &nbsp; <a href="docs/images/README.md">모든 스크린샷 보기</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md"><strong>한국어</strong></a>
</p>

## 🌡️ 내 온도, 내 선택.

목표 온도는 **Gaming**이 55 °C, **Quiet**가 70 °C입니다. 중간 온도를 원한다면 **Auto Temp**에서 **60 °C**로 설정한 다음 **+**를 눌러 프로필 이름을 지정하세요. Vent가 부하에 따라 팬 속도를 조절합니다.

| 원하는 것 | 선택할 항목 |
|---|---|
| macOS가 냉각을 관리하게 하기 | **Auto** |
| Vent가 특정 온도를 향해 팬을 조절하게 하기 | **Auto Temp** |
| 정확한 RPM을 직접 설정하기 | **Manual RPM**, 함께 설정하거나 팬별로 설정 |
| 저장된 설정 간에 빠르게 전환하기 | **Quiet**, **Normal**, **Gaming**, **Lap** 또는 나만의 프로필 |

온도 목표는 보장이 아니라 목표입니다. 결과는 Mac, 작업 부하, 주변 환경에 따라 달라집니다. Vent는 사용 가능한 센서 값을 사용하며, 표시 온도는 케이스나 피부 온도의 측정값이 아닙니다.

## 👁️ 팬이 시끄러울 수 있는 때 확인하기

**팬 소리를 듣지 못해도 팬이 세게 돌고 있음을 알 수 있습니다.** 팬 속도가 높으면 Vent가 패널에 시각적 경고를 표시합니다. 이는 청각 장애인 및 난청 사용자, 그리고 헤드폰을 착용한 모든 사람에게 특히 유용합니다.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent가 주황색 텍스트 경고를 표시합니다: 팬 속도 85% — 소음이 클 수 있습니다">
  </picture>
</p>

이 경고는 RPM으로 가능한 소음을 추정합니다. 현재 가장 높은 팬 속도가 보고된 최고 속도의 70%에 도달하면 나타납니다. **마이크를 사용하거나 데시벨을 측정하지 않습니다.**

Settings에서 **Notify when fans are loud**를 활성화하고 macOS 알림을 허용할 수도 있습니다. Vent 앱이 실행 중인 동안에는 패널이 닫혀 있어도 값이 새로 고쳐집니다.

## ✨ 메뉴 막대에서 제어

팬 회전 속도, 선택한 센서의 온도, 목표값, 사용 중인 프로필을 원하는 조합으로 표시할 수 있습니다.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="메뉴 막대 설정">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="프로필 편집기">
  </picture>
</p>

- 기본 제공 프로필을 포함해 모든 프로필을 편집하거나 삭제할 수 있습니다. 편집하려면 프로필을 마우스 오른쪽 버튼으로 클릭하세요.
- 드래그하여 표시된 눈금에 맞추거나 화살표 키로 1 °C 또는 50 RPM씩 정밀하게 조절하세요.

<details>
<summary>팬별 제어</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="팬별 제어">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 시작하기

**macOS 13+ 및 제어 가능한 팬이 있는 Mac이 필요합니다.** 이 프로젝트는 Intel과 Apple Silicon을 지원하지만, 센서 가용성과 팬 제어는 모델별로 다릅니다. Apple Silicon이 탑재된 MacBook Air에는 팬이 없습니다.

**Apple 메뉴 → 이 Mac에 관하여** · [내 Mac에서 Vent가 어떻게 작동하는지 알려 주세요](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### 다운로드

1. [최신 릴리스](https://github.com/Fallet666/vent/releases/latest)에서 DMG를 다운로드합니다.
2. **Vent**를 **응용 프로그램** 폴더로 드래그합니다.

### 처음 실행할 때

현재 패키징은 Developer ID 공증이 아닌 임시 서명을 사용하므로, macOS가 다운로드한 앱을 차단할 수 있습니다. macOS 보안 설정에서 허용할지 결정하기 전에 소스와 릴리스를 검토하세요.

1. **응용 프로그램** 폴더에서 **Vent**를 열고 화면 상단 메뉴 막대에서 Vent 아이콘을 클릭합니다. Dock에는 아이콘이 표시되지 않습니다.
2. 마지막 설정 화면에서 **헬퍼 설치** 버튼을 클릭합니다. 헬퍼가 팬을 제어할 수 있도록 macOS에서 관리자 암호를 요청합니다.
3. **Auto Temp**를 선택한 다음 목표 온도를 고르거나, 프로필을 선택합니다.

## ↩️ macOS 제어로 돌아가기

> [!IMPORTANT]
> **패널을 닫아도 선택한 팬 모드는 유지됩니다. Vent를 종료하면 팬은 macOS의 Auto 제어로 돌아갑니다.**

잠자기 전에 Vent가 macOS에 제어권을 넘기도록 요청합니다. 깨어난 후에도 Vent는 자동 모드를 유지합니다.

앱은 종료하기 전에 `ventd` 헬퍼가 Auto를 확인했다는 응답을 기다립니다. 확인할 수 없으면 Vent는 열린 상태로 남아 오류를 표시합니다. Settings에는 팬을 Auto로 되돌리고 헬퍼를 제거하는 **Uninstall Helper**도 있습니다. 더 이상 필요하지 않다면 앱은 별도로 삭제하세요.

## 🔒 개인정보 보호

계정이나 분석 기능이 없습니다. 팬 제어는 앱과 `ventd` 사이의 Unix socket을 통해 로컬에서 이루어집니다.

**자동 업데이트 확인은 기본으로 활성화되어 있으며**, 릴리스 정보를 위해 GitHub에 연결합니다. 업데이트 다운로드도 네트워크를 사용합니다. 자동 확인을 원하지 않으면 Settings에서 **Automatically check for updates**를 끄세요.

## 💚 Vent를 더 많은 Mac에 알리기

Vent가 유용했다면 저장소에 별표를 주고, 필요한 사람과 공유하거나 호환성 보고서를 보내 주세요. 버그 보고, 번역, 풀 리퀘스트도 도움이 됩니다.

하드웨어 문제를 보고할 때는 Mac 모델, macOS 버전, 예상한 결과와 다음 명령의 출력을 포함하세요.

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ 빌드 및 기여

빌드 지침, CLI 예제, 아키텍처: [개발자 가이드](docs/DEVELOPMENT.md).

## 라이선스

[MIT](LICENSE). 사용하고, 살펴보고, 더 좋게 만들어 주세요.
