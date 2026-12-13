<p align="center">
  <img src="docs/images/vent.png" width="104" height="104" alt="">
</p>
<h1 align="center">Vent</h1>
<h3 align="center">Choisissez un profil ou une température. Vent règle les ventilateurs.</h3>
<p align="center">Contrôle des ventilateurs gratuit et open source pour macOS.<br><strong>Profils personnalisés inclus. Sans compte ni abonnement.</strong></p>

<p align="center">
  <a href="https://github.com/Fallet666/vent/releases/latest"><img src="https://img.shields.io/badge/T%C3%A9l%C3%A9charger%20pour%20macOS-0969DA?style=for-the-badge&amp;logo=apple&amp;logoColor=white" alt="Télécharger pour macOS"></a>
</p>
<p align="center">
  macOS 13+ &nbsp; · &nbsp; Apple Silicon &amp; Intel &nbsp; · &nbsp; <a href="#install">Mac avec ventilateurs</a> &nbsp; · &nbsp; <a href="LICENSE">MIT</a>
</p>

<p align="center">
  <img src="docs/images/temperature-light.png" width="320" alt="Gaming · 55 °C · Température cible, apparence claire">
  &nbsp;&nbsp;
  <img src="docs/images/quiet-dark.png" width="320" alt="Quiet · 70 °C · Température cible, apparence sombre">
</p>
<p align="center">
  <em>Les captures montrent l’interface réelle de Vent avec des valeurs d’exemple.</em><br>
  <a href="#install">Commencer</a> &nbsp; · &nbsp; <a href="docs/images/README.md">Voir toutes les captures</a> &nbsp; · &nbsp; <a href="https://github.com/Fallet666/vent/releases/tag/v1.3.10">v1.3.10</a>
</p>

<p align="center">
  <a href="README.md">English</a> &nbsp; · &nbsp;
  <a href="README.ru.md">Русский</a> &nbsp; · &nbsp;
  <a href="README.de.md">Deutsch</a> &nbsp; · &nbsp;
  <a href="README.es.md">Español</a> &nbsp; · &nbsp;
  <a href="README.fr.md"><strong>Français</strong></a> &nbsp; · &nbsp;
  <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp; · &nbsp;
  <a href="README.zh-CN.md">简体中文</a> &nbsp; · &nbsp;
  <a href="README.ja.md">日本語</a> &nbsp; · &nbsp;
  <a href="README.ko.md">한국어</a>
</p>

## 🌡️ Votre température. Votre choix.

**Gaming** vise 55 °C et **Quiet** 70 °C. Pour une valeur intermédiaire, choisissez **Auto Temp**, réglez la cible sur **60 °C**, puis cliquez sur **+** et nommez votre profil. Vent adapte la vitesse des ventilateurs à la charge du Mac.

| Ce que vous voulez | À choisir |
|---|---|
| Laisser macOS gérer le refroidissement | **Auto** |
| Laisser Vent ajuster les ventilateurs vers une température | **Auto Temp** |
| Définir vous-même des RPM exacts | **Manual RPM**, ensemble ou ventilateur par ventilateur |
| Passer rapidement d’une configuration enregistrée à une autre | **Quiet**, **Normal**, **Gaming**, **Lap** ou votre propre profil |

Une température cible est un objectif, pas une garantie : le résultat dépend de votre Mac, de la charge de travail et de l’environnement. Vent utilise les relevés des capteurs disponibles ; la température affichée ne mesure ni le boîtier ni votre peau.

## 👁️ Voyez quand les ventilateurs peuvent être bruyants

**Vous n’avez pas besoin d’entendre les ventilateurs pour savoir qu’ils tournent fort.** Vent affiche un avertissement visible dans son panneau lorsque les vitesses des ventilateurs sont élevées. C’est particulièrement utile aux personnes sourdes ou malentendantes, ainsi qu’à toute personne portant un casque.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/noise-dark.png">
    <img src="docs/images/noise-light.png" width="320" alt="Vent affiche un avertissement textuel orange : ventilateurs à 85 % — peuvent être bruyants">
  </picture>
</p>

L’avertissement estime le bruit possible à partir des RPM : il apparaît lorsque la vitesse actuelle du ventilateur le plus rapide atteint 70 % de la vitesse maximale la plus élevée signalée. **Il n’utilise pas de microphone et ne mesure pas les décibels.**

Vous pouvez aussi activer **Notify when fans are loud** dans Settings et autoriser les notifications macOS. Tant que Vent est en cours d’exécution, les notifications fonctionnent aussi lorsque le panneau est fermé ; l’option doit être activée et les notifications macOS autorisées.

## ✨ Contrôlez depuis la barre des menus

Affichez la vitesse, la température d’un capteur choisi, vos valeurs cibles ou votre profil actif, dans la combinaison de votre choix.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/menu-dark.png">
    <img src="docs/images/menu-light.png" width="320" alt="Réglages de la barre des menus">
  </picture>
  &nbsp;&nbsp;
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/editor-dark.png">
    <img src="docs/images/editor-light.png" width="320" alt="Éditeur de profil">
  </picture>
</p>

- Modifiez ou supprimez n’importe quel profil, y compris les profils intégrés. Faites un clic droit sur un profil pour le modifier.
- Faites glisser le curseur vers les graduations indiquées ou utilisez les flèches pour régler précisément par pas de 1 °C ou 50 tr/min.

<details>
<summary>Commandes de ventilateur séparées</summary>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-dark.png">
    <img src="docs/images/manual-light.png" width="320" alt="Commandes de ventilateur séparées">
  </picture>
</p>
</details>

<a id="install"></a>

## 🚀 Commencer

**Nécessite macOS 13+ et un Mac avec des ventilateurs contrôlables.** Le projet prend en charge Intel et Apple Silicon, mais la disponibilité des capteurs et le contrôle des ventilateurs varient selon les modèles. Les MacBook Air à puce Apple sont dépourvus de ventilateur.

**Menu Pomme → À propos de ce Mac** · [Indiquez comment Vent fonctionne sur votre Mac](https://github.com/Fallet666/vent/issues/new?template=compatibility_report.yml)

### Homebrew

```sh
brew install --cask fallet666/tap/vent
```

### Télécharger

1. Téléchargez le DMG depuis [la dernière version](https://github.com/Fallet666/vent/releases/latest).
2. Faites glisser **Vent** dans **Applications**.

### Premier lancement

Le packaging actuel utilise une signature ad hoc plutôt qu’une notarisation Developer ID ; macOS peut donc bloquer l’app téléchargée. Examinez le code source et la version avant de décider de l’autoriser dans les réglages de sécurité macOS.

1. Ouvrez **Vent** depuis **Applications**. Cliquez sur son icône dans la barre des menus en haut de l’écran. Vent n’apparaît pas dans le Dock.
2. Sur le dernier écran de configuration, cliquez sur **Installer le Helper**. macOS demande un mot de passe administrateur pour que le programme auxiliaire puisse contrôler les ventilateurs.
3. Choisissez **Auto Temp**, puis votre température cible — ou choisissez un profil.

## ↩️ Revenir au contrôle de macOS

> [!IMPORTANT]
> **Fermer le panneau conserve les réglages choisis ; quitter l’app rétablit Auto.**

Avant la mise en veille, Vent demande à macOS de reprendre le contrôle. Au réveil, Vent reste en mode Auto.

Avant de quitter, Vent attend la confirmation du helper qu’Auto est actif. S’il ne peut pas confirmer Auto, l’app reste ouverte et affiche une erreur. Settings propose aussi **Uninstall Helper**, qui remet les ventilateurs sur Auto et supprime le helper. Supprimez l’app séparément si vous n’en avez plus besoin.

## 🔒 Confidentialité

Pas de compte ni d’analytique. Le contrôle des ventilateurs s’effectue localement via un socket Unix entre l’app et `ventd`.

**Les vérifications automatiques de mise à jour sont activées par défaut** et contactent GitHub pour obtenir les informations de version. Le téléchargement d’une mise à jour utilise également le réseau. Désactivez **Automatically check for updates** dans Settings si vous ne voulez pas de vérifications automatiques.

## 💚 Aidez Vent à atteindre plus de Macs

Si Vent vous est utile, ajoutez une étoile au dépôt, partagez-le avec quelqu’un qui en a besoin ou envoyez un rapport de compatibilité. Les signalements de bugs, les traductions et les pull requests sont également utiles.

Lorsque vous signalez un problème matériel, indiquez le modèle de votre Mac, la version de macOS, ce que vous attendiez et la sortie de :

```sh
ventctl list
ventctl temps
ventctl daemon status
```

## 🛠️ Compiler et contribuer

Instructions de build, exemples CLI et architecture : [guide du développeur](docs/DEVELOPMENT.md).

## Licence

[MIT](LICENSE). Utilisez-la, examinez-la et améliorez-la.
