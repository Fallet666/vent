<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">プロファイルか温度を選ぶだけ。ファンの調整は Vent におまかせ。</h3>
<p align="center">macOS 向けの無料オープンソースファン制御アプリ。<br><strong>自分のプロファイルも無料で保存できます。登録もサブスクリプションも不要です。</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/macOS%E7%89%88%E3%82%92%E3%83%80%E3%82%A6%E3%83%B3%E3%83%AD%E3%83%BC%E3%83%89-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="macOS版をダウンロード"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">ファン搭載の Mac</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · 目標温度、ライト外観">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · 目標温度、ダーク外観">
</p>
<p align="center">
  <em>スクリーンショットには、実際のVentの画面とサンプルの測定値を使用しています。</em><br>
  <a href="#install">はじめる</a> &nbsp; · &nbsp; <a href="docs/images/README.md">すべてのスクリーンショットを見る</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md"><strong>日本語</strong></a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ 自分の温度、自分の選択。

目標温度は **Gaming** が 55 °C、**Quiet** が 70 °C です。中間の温度がよければ、**Auto Temp** で **60 °C** に設定し、**+** をクリックしてプロファイルに名前を付けます。負荷に合わせて Vent がファンの回転数を調整します。

| やりたいこと | 選ぶもの |
|---|---|
| macOS に冷却を管理させる | **Auto** |
| Vent に温度へ向けてファンを調整させる | **Auto Temp** |
| 正確な RPM を自分で設定する | **Manual RPM**、全ファン一括またはファンごと |
| 保存済み設定をすばやく切り替える | **Quiet**、**Normal**、**Gaming**、**Lap**、または独自のプロファイル |

温度目標は保証ではなく目標です。結果は Mac、作業負荷、周囲の環境に依存します。Vent は利用可能なセンサー値を使います。表示温度は筐体や皮膚の温度の測定値ではありません。

## 👁️ ファンがうるさいかもしれないときに気づく

**ファンの音が聞こえなくても、高速で回っていることは分かります。**ファン速度が高いとき、Vent はパネルに視覚的な警告を表示します。これは、ろう者・難聴者の方や、ヘッドホンを着けている方にとくに役立ちます。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent がオレンジ色のテキスト警告「ファンは最大回転数の85%で動作中 — 音が大きい可能性があります」を表示している">
  </picture>
</p>

警告は RPM から騒音の可能性を推定します。現在の最も高いファン速度が、報告された最高速度の 70% に達すると表示されます。**マイクは使用せず、デシベルも測定しません。**

Settings で **Notify when fans are loud** を有効にし、macOS 通知を許可することもできます。Vent アプリが実行中なら、パネルを閉じていても値は更新されます。

## ✨ メニューバーから操作

回転数、選択したセンサーの温度、目標値、使用中のプロファイルを自由に組み合わせて表示できます。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="メニューバーの設定">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="プロファイルエディタ">
  </picture>
</p>

- 標準のものを含め、すべてのプロファイルを編集・削除できます。編集するにはプロファイルを右クリックしてください。
- ドラッグすると目盛りに合わせられます。矢印キーを使えば、1 °Cまたは50 RPM単位で細かく調整できます。

<details>
<summary>ファンごとの制御</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="ファンごとの制御">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 はじめる

**macOS 13+ と、制御可能なファンを搭載した Mac が必要です。**このプロジェクトは Intel と Apple Silicon をサポートしていますが、センサーの利用可否とファン制御はモデルによって異なります。Apple シリコン搭載の MacBook Air にはファンがありません。

**Apple メニュー → この Mac について** · [お使いの Mac での動作を報告する](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### ダウンロード

1. [最新リリース](https://github.com/Fallet666/vent/releases/latest)から DMG をダウンロードします。
2. **Vent** を「アプリケーション」フォルダにドラッグします。

### 初回起動

現在のパッケージは Developer ID による公証ではなくアドホック署名を使用しているため、macOS がダウンロードしたアプリをブロックする場合があります。macOS のセキュリティ設定で許可するか決める前に、ソースとリリースを確認してください。

1. 「アプリケーション」から **Vent** を開き、画面上部のメニューバーにある Vent のアイコンをクリックします。Dock にアイコンは表示されません。
2. 設定の最後の画面で「**ヘルパーをインストール**」をクリックします。ヘルパーがファンを制御できるように、macOS が管理者パスワードを求めます。
3. **Auto Temp** を選び、目標温度を選択します。あるいはプロファイルを選びます。

## ↩️ macOS の制御に戻す

> [!IMPORTANT]
> **パネルを閉じても選択したファンモードは維持されます。Vent を終了すると、ファンは macOS の Auto 制御に戻ります。**

スリープ前に、VentはmacOSに制御を戻すよう求めます。復帰後、Ventは自動モードのままになります。

アプリは終了前に `ventd` ヘルパーから Auto の確認応答を待ちます。確認できない場合、Vent は開いたままとなりエラーを表示します。Settings には **Uninstall Helper** もあり、ファンを Auto に戻してヘルパーを削除します。アプリが不要になった場合は、別途削除してください。

## 🔒 プライバシー

アカウントも分析機能もありません。ファン制御は、アプリと `ventd` 間の Unix socket を通じてローカルで行われます。

**自動更新チェックはデフォルトで有効**であり、リリース情報を取得するために GitHub へ接続します。更新のダウンロードにもネットワークを使用します。自動チェックを望まない場合は、Settings で **Automatically check for updates** をオフにしてください。

## 💚 Vent をより多くの Mac に届ける

Vent が役に立ったら、リポジトリにスターを付け、必要としている人に共有するか、互換性レポートを送ってください。バグ報告、翻訳、プルリクエストも役立ちます。

ハードウェアの問題を報告する際は、Mac のモデル、macOS バージョン、期待した結果、および次の出力を含めてください。

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ ビルドと貢献

ビルド手順、CLI の例、アーキテクチャ：[開発者ガイド](docs/DEVELOPMENT.md)。

## ライセンス

[MIT](LICENSE)。使い、調べ、より良くしてください。
