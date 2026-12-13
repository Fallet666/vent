<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">Elige un perfil o una temperatura. Vent ajusta los ventiladores.</h3>
<p align="center">Control de ventiladores gratuito y de código abierto para macOS.<br><strong>Perfiles personalizados incluidos. Sin cuenta ni suscripción.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/Descargar%20para%20macOS-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="Descargar para macOS"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">Mac con ventiladores</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · Temperatura objetivo, aspecto claro">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · Temperatura objetivo, aspecto oscuro">
</p>
<p align="center">
  <em>Las capturas muestran la interfaz real de Vent con valores de ejemplo.</em><br>
  <a href="#install">Primeros pasos</a> &nbsp; · &nbsp; <a href="docs/images/README.md">Ver todas las capturas</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md"><strong>Español</strong></a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ Tu temperatura. Tu elección.

**Gaming** apunta a 55 °C y **Quiet** a 70 °C. ¿Prefieres un punto intermedio? Elige **Auto Temp**, fija **60 °C**, pulsa **+** y ponle nombre al perfil. Vent ajusta las revoluciones según la carga del Mac.

| Lo que quieres | Qué elegir |
|---|---|
| Dejar que macOS gestione la refrigeración | **Auto** |
| Hacer que Vent ajuste los ventiladores hacia una temperatura | **Auto Temp** |
| Establecer tú mismo las RPM exactas | **Manual RPM**, juntas o por ventilador |
| Cambiar rápidamente entre configuraciones guardadas | **Quiet**, **Normal**, **Gaming**, **Lap** o tu propio perfil |

Una temperatura objetivo es una meta, no una garantía: el resultado depende de tu Mac, la carga de trabajo y el entorno. Vent usa las lecturas disponibles de los sensores; la temperatura mostrada no mide la carcasa ni tu piel.

## 👁️ Mira cuándo los ventiladores pueden hacer ruido

**No tienes que oír los ventiladores para saber que están funcionando a gran velocidad.** Vent muestra un aviso visible en su panel cuando las velocidades de los ventiladores son altas. Esto resulta especialmente útil para personas sordas o con dificultades auditivas, y para cualquiera que lleve auriculares.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent muestra un aviso de texto naranja: ventiladores al 85 % — pueden hacer ruido">
  </picture>
</p>

El aviso estima el posible ruido a partir de las RPM: aparece cuando la velocidad actual más alta de un ventilador alcanza el 70 % de la velocidad máxima más alta comunicada. **No utiliza un micrófono ni mide decibelios.**

También puedes activar **Notify when fans are loud** en Settings y permitir las notificaciones de macOS. Mientras Vent esté en ejecución, las notificaciones también funcionan con el panel cerrado; la opción debe estar activada y las notificaciones de macOS permitidas.

## ✨ Control desde la barra de menús

Muestra las RPM, la temperatura de un sensor elegido, tus valores objetivo o el perfil activo en cualquier combinación.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="Ajustes de la barra de menús">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="Editor de perfiles">
  </picture>
</p>

- Edita o elimina cualquier perfil, incluidos los integrados. Haz clic derecho en un perfil para editarlo.
- Arrastra hasta las marcas etiquetadas o usa las flechas para ajustar con precisión en pasos de 1 °C o 50 RPM.

<details>
<summary>Controles de ventilador separados</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="Controles de ventilador separados">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 Primeros pasos

**Requiere macOS 13+ y un Mac con ventiladores controlables.** El proyecto incluye soporte para Intel y Apple Silicon, pero la disponibilidad de sensores y el control de ventiladores varían según el modelo. Los MacBook Air con chip de Apple no tienen ventiladores.

**Menú Apple → Acerca de este Mac** · [Cuéntanos cómo funciona Vent en tu Mac](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### Descargar

1. Descarga el DMG de [la última versión](https://github.com/Fallet666/vent/releases/latest).
2. Arrastra **Vent** a **Aplicaciones**.

### Primer inicio

El empaquetado actual usa firma ad hoc en lugar de notarización de Developer ID, por lo que macOS podría bloquear la app descargada. Revisa el código fuente y la versión antes de decidir si permites su uso en la configuración de seguridad de macOS.

1. Abre **Vent** desde **Aplicaciones**. Haz clic en su icono en la barra de menús, en la parte superior de la pantalla. Vent no aparece en el Dock.
2. En la última pantalla de configuración, haz clic en **Instalar Helper**. macOS te pedirá una contraseña de administrador para que el asistente pueda controlar los ventiladores.
3. Elige **Auto Temp** y, después, la temperatura objetivo, o selecciona un perfil.

## ↩️ Volver al control de macOS

> [!IMPORTANT]
> **Cerrar el panel conserva la configuración elegida; salir de la app restablece Auto.**

Antes de la suspensión, Vent pide a macOS que retome el control. Al reactivarse, Vent permanece en modo Auto.

Antes de salir, Vent espera la confirmación del helper de que Auto está activo. Si no puede confirmar Auto, la app permanece abierta y muestra un error. Settings también ofrece **Uninstall Helper**, que devuelve los ventiladores a Auto y elimina el helper. Elimina la app por separado si ya no la necesitas.

## 🔒 Privacidad

Sin cuenta ni analítica. El control de los ventiladores se realiza localmente mediante un socket Unix entre la app y `ventd`.

**Las comprobaciones automáticas de actualizaciones están activadas de forma predeterminada** y contactan con GitHub para obtener información de versiones. Descargar una actualización también usa la red. Desactiva **Automatically check for updates** en Settings si no quieres comprobaciones automáticas.

## 💚 Ayuda a Vent a llegar a más Macs

Si Vent te resulta útil, da una estrella al repositorio, compártelo con alguien que lo necesite o envía un informe de compatibilidad. Los informes de errores, las traducciones y los pull requests también ayudan.

Al informar de un problema de hardware, incluye el modelo de tu Mac, la versión de macOS, lo que esperabas y la salida de:

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ Compilar y contribuir

Instrucciones de compilación, ejemplos de CLI y arquitectura: [guía para desarrolladores](docs/DEVELOPMENT.md).

## Licencia

[MIT](LICENSE). Úsala, revísala y mejórala.
