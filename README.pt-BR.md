<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">Escolha um perfil ou uma temperatura. O Vent ajusta as ventoinhas.</h3>
<p align="center">Controle de ventoinhas grátis e de código aberto para macOS.<br><strong>Perfis personalizados incluídos. Sem cadastro nem assinatura.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/Baixar%20para%20macOS-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="Baixar para macOS"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">Macs com ventoinhas</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · Temperatura alvo, aparência clara">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · Temperatura alvo, aparência escura">
</p>
<p align="center">
  <em>As capturas mostram a interface real do Vent com valores de exemplo.</em><br>
  <a href="#install">Comece agora</a> &nbsp; · &nbsp; <a href="docs/images/README.md">Ver todas as capturas</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md">Français</a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md"><strong>Português (Brasil)</strong></a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ Sua temperatura. Sua escolha.

A meta do perfil **Gaming** é 55 °C e a do **Quiet** é 70 °C. Quer um meio-termo? Escolha **Auto Temp**, defina **60 °C**, clique em **+** e dê um nome ao perfil. O Vent ajusta a rotação conforme a carga do Mac.

| O que você quer | O que escolher |
|---|---|
| Deixar o macOS gerenciar a refrigeração | **Auto** |
| Fazer o Vent ajustar os ventiladores em direção a uma temperatura | **Auto Temp** |
| Definir você mesmo o RPM exato | **Manual RPM**, em conjunto ou por ventilador |
| Alternar rapidamente entre configurações salvas | **Quiet**, **Normal**, **Gaming**, **Lap** ou seu próprio perfil |

Uma temperatura alvo é uma meta, não uma garantia: o resultado depende do seu Mac, da carga de trabalho e do ambiente ao redor. O Vent usa as leituras de sensores disponíveis; a temperatura exibida não é uma medição do gabinete nem da sua pele.

## 👁️ Veja quando os ventiladores podem estar barulhentos

**Você não precisa ouvir os ventiladores para saber que estão trabalhando forte.** O Vent mostra um aviso visível no painel quando as velocidades dos ventiladores estão altas. Isso é especialmente útil para pessoas surdas ou com deficiência auditiva e para quem usa fones de ouvido.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="O Vent mostra um aviso em texto laranja: ventiladores a 85% — podem estar barulhentos">
  </picture>
</p>

O aviso estima o possível ruído a partir do RPM: ele aparece quando a maior velocidade atual de um ventilador atinge 70% da maior velocidade máxima informada. **Ele não usa microfone nem mede decibéis.**

Você também pode ativar **Notify when fans are loud** em Settings e permitir notificações do macOS. Enquanto o aplicativo Vent estiver em execução, as leituras serão atualizadas mesmo com o painel fechado.

## ✨ Controle pela barra de menus

Exiba RPM, a temperatura de um sensor selecionado, suas metas ou o perfil ativo em qualquer combinação.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="Ajustes da barra de menus">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="Editor de perfis">
  </picture>
</p>

- Edite ou exclua qualquer perfil, inclusive os integrados. Clique com o botão direito em um perfil para editá-lo.
- Arraste até as marcações indicadas ou use as setas para ajustes precisos de 1 °C ou 50 RPM.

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

## 🚀 Comece agora

**Requer macOS 13+ e um Mac com ventiladores controláveis.** O projeto inclui suporte a Intel e Apple Silicon, mas a disponibilidade dos sensores e o controle dos ventiladores variam conforme o modelo. Os modelos de MacBook Air com chip da Apple não têm ventoinhas.

**Menu Apple → Sobre Este Mac** · [Conte como o Vent funciona no seu Mac](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### Baixar

1. Baixe o DMG da [versão mais recente](https://github.com/Fallet666/vent/releases/latest).
2. Arraste o **Vent** para **Aplicativos**.

### Primeira execução

O empacotamento atual usa assinatura ad-hoc, e não notarização com Developer ID, portanto o macOS pode bloquear o aplicativo baixado. Analise o código-fonte e a versão antes de decidir se permitirá sua execução nas configurações de segurança do macOS.

1. Abra o **Vent** em **Aplicativos**. Clique no ícone do Vent na barra de menus, na parte superior da tela. O Vent não aparece no Dock.
2. Na última tela de configuração, clique em **Instalar Helper**. O macOS pedirá a senha de administrador para que o auxiliar possa controlar as ventoinhas.
3. Escolha **Auto Temp**, depois sua temperatura alvo — ou escolha um perfil.

## ↩️ Voltar ao controle do macOS

> [!IMPORTANT]
> **Fechar o painel preserva o modo de ventilador escolhido; sair do Vent devolve os ventiladores ao controle Auto do macOS.**

Antes do repouso, o Vent solicita que o macOS retome o controle. Ao despertar, o Vent permanece no modo Auto.

Antes de sair, o aplicativo espera que o auxiliar `ventd` confirme Auto; se não puder confirmar, o Vent permanece aberto e mostra um erro. Settings também oferece **Uninstall Helper**, que retorna os ventiladores a Auto e remove o auxiliar. Exclua o aplicativo separadamente se não precisar mais dele.

## 🔒 Privacidade

Sem conta e sem análises. O controle dos ventiladores acontece localmente por meio de um Unix socket entre o aplicativo e `ventd`.

**As verificações automáticas de atualização estão ativadas por padrão** e entram em contato com o GitHub para obter informações de versão. Baixar uma atualização também usa a rede. Desative **Automatically check for updates** em Settings se não quiser verificações automáticas.

## 💚 Ajude o Vent a chegar a mais Macs

Se o Vent for útil para você, dê uma estrela ao repositório, compartilhe-o com alguém que precise dele ou envie um relatório de compatibilidade. Relatos de bugs, traduções e pull requests também ajudam.

Ao relatar um problema de hardware, inclua o modelo do seu Mac, a versão do macOS, o que você esperava e a saída de:

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ Compilar e contribuir

Instruções de compilação, exemplos de CLI e arquitetura: [guia do desenvolvedor](docs/DEVELOPMENT.md).

## Licença

[MIT](LICENSE). Use, examine e melhore.
