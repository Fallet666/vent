<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">Profil oder Temperatur wählen. Vent regelt die Lüfter.</h3>
<p align="center">Kostenlose Open-Source-Lüftersteuerung für macOS.<br><strong>Eigene Profile inklusive. Ohne Konto oder Abo.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/F%C3%BCr%20macOS%20laden-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="Für macOS laden"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">Macs mit Lüftern</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · Zieltemperatur, helles Erscheinungsbild">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · Zieltemperatur, dunkles Erscheinungsbild">
</p>
<p align="center">
  <em>Die Screenshots zeigen die echte Vent-Oberfläche mit Beispielwerten.</em><br>
  <a href="#install">Loslegen</a> &nbsp; · &nbsp; <a href="docs/images/README.md">Alle Screenshots ansehen</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md"><strong>Deutsch</strong></a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ Deine Temperatur. Deine Wahl.

**Gaming** hat eine Zieltemperatur von 55 °C, **Quiet** von 70 °C. Für einen Wert dazwischen wähle **Auto Temp**, stelle **60 °C** ein und klicke auf **+**, um dein Profil zu benennen. Vent passt die Drehzahl an die Last an.

| Was du möchtest | Was du wählst |
|---|---|
| macOS soll die Kühlung verwalten | **Auto** |
| Vent soll die Lüfter auf eine Temperatur ausrichten | **Auto Temp** |
| Genaue RPM selbst festlegen | **Manual RPM**, gemeinsam oder pro Lüfter |
| Schnell zwischen gespeicherten Einstellungen wechseln | **Quiet**, **Normal**, **Gaming**, **Lap** oder ein eigenes Profil |

Eine Zieltemperatur ist ein Ziel, keine Garantie: Das Ergebnis hängt von deinem Mac, der Auslastung und der Umgebung ab. Vent verwendet verfügbare Sensorwerte; die angezeigte Temperatur misst nicht das Gehäuse oder deine Haut.

## 👁️ Erkenne, wenn die Lüfter laut sein könnten

**Du musst die Lüfter nicht hören, um zu wissen, dass sie stark laufen.** Vent zeigt in seinem Panel eine sichtbare Warnung an, wenn die Lüfterdrehzahlen hoch sind. Das ist besonders hilfreich für gehörlose und schwerhörige Menschen sowie für alle, die Kopfhörer tragen.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent zeigt eine orange Textwarnung: Lüfter bei 85 % — möglicherweise laut">
  </picture>
</p>

Die Warnung schätzt mögliche Geräusche anhand der RPM: Sie erscheint, wenn die höchste aktuelle Lüfterdrehzahl 70 % der höchsten gemeldeten Maximaldrehzahl erreicht. **Sie verwendet kein Mikrofon und misst keine Dezibel.**

Du kannst auch **Notify when fans are loud** in den Settings aktivieren und macOS-Mitteilungen erlauben. Solange Vent läuft, funktionieren die Benachrichtigungen auch bei geschlossenem Panel; die Option muss aktiviert sein und macOS-Mitteilungen müssen erlaubt sein.

## ✨ Steuerung in der Menüleiste

Zeige Drehzahl, Temperatur eines ausgewählten Sensors, Zielwerte oder aktives Profil in beliebiger Kombination an.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="Menüleisten-Einstellungen">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="Profileditor">
  </picture>
</p>

- Bearbeite oder lösche jedes Profil, auch die integrierten. Klicke mit der rechten Maustaste auf ein Profil, um es zu bearbeiten.
- Ziehe den Regler zu den beschrifteten Markierungen oder nutze die Pfeiltasten für genaue Schritte von 1 °C oder 50 U/min.

<details>
<summary>Separate Lüftersteuerung</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="Separate Lüftersteuerung">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 Loslegen

**Erfordert macOS 13+ und einen Mac mit steuerbaren Lüftern.** Das Projekt unterstützt Intel und Apple Silicon, aber Sensorverfügbarkeit und Lüftersteuerung unterscheiden sich je nach Modell. MacBook Air-Modelle mit Apple-Chip haben keine Lüfter.

**Apple-Menü → Über diesen Mac** · [Berichte, wie Vent auf deinem Mac läuft](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### Herunterladen

1. Lade das DMG aus [der neuesten Version](https://github.com/Fallet666/vent/releases/latest) herunter.
2. Ziehe **Vent** in den Ordner **Programme**.

### Erster Start

Die aktuelle Paketierung nutzt eine Ad-hoc-Signatur statt einer Developer-ID-Notarisierung; daher kann macOS die heruntergeladene App blockieren. Prüfe den Quellcode und die Version, bevor du entscheidest, ob du sie in den macOS-Sicherheitseinstellungen erlauben möchtest.

1. Öffne **Vent** im Ordner **Programme**. Klicke oben in der Menüleiste auf das Vent-Symbol. Im Dock erscheint kein Symbol.
2. Klicke im letzten Schritt auf **Helper installieren**. macOS fragt nach einem Administratorpasswort, damit der Helper die Lüfter steuern kann.
3. Wähle **Auto Temp** und dann deine Zieltemperatur – oder ein Profil.

## ↩️ Zurück zur macOS-Steuerung

> [!IMPORTANT]
> **Das Schließen des Panels behält die gewählten Einstellungen bei; beim Beenden der App kehrt Vent zu Auto zurück.**

Vor dem Ruhezustand übergibt Vent die Steuerung an macOS zurück. Nach dem Aufwachen bleibt Vent im Auto-Modus.

Vor dem Beenden wartet Vent auf die Bestätigung des Helpers, dass Auto aktiv ist. Kann Vent Auto nicht bestätigen, bleibt die App geöffnet und zeigt einen Fehler. In den Settings gibt es auch **Uninstall Helper**; dadurch werden die Lüfter auf Auto zurückgesetzt und der Helper entfernt. Lösche die App separat, wenn du sie nicht mehr brauchst.

## 🔒 Datenschutz

Kein Konto und keine Analytik. Die Lüftersteuerung erfolgt lokal über einen Unix-Socket zwischen der App und `ventd`.

**Automatische Update-Prüfungen sind standardmäßig aktiviert** und rufen GitHub für Versionsinformationen auf. Auch das Herunterladen eines Updates verwendet das Netzwerk. Deaktiviere **Automatically check for updates** in den Settings, wenn du keine automatischen Prüfungen möchtest.

## 💚 Hilf Vent, mehr Macs zu erreichen

Wenn Vent für dich nützlich ist, gib dem Repository einen Stern, teile es mit jemandem, der es braucht, oder sende einen Kompatibilitätsbericht. Auch Fehlerberichte, Übersetzungen und Pull Requests helfen.

Wenn du ein Hardwareproblem meldest, füge dein Mac-Modell, die macOS-Version, das erwartete Ergebnis und die Ausgabe von Folgendem bei:

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ Bauen und beitragen

Build-Anweisungen, CLI-Beispiele und Architektur: [Entwicklerleitfaden](docs/DEVELOPMENT.md).

## Lizenz

[MIT](LICENSE). Nutze sie, prüfe sie und verbessere sie.
