# 💎 Barre d'État Quickshell (`hdg-quickshell-bar`)

Documentation technique de la barre d'état supérieure et des fenêtres flottantes interactives (**Popups**) développées sous **[Quickshell](https://quickshell.outfoxxed.me/) v0.3.2+** pour l'environnement **Hyprland 0.57+ / Wayland**.

---

## 🎯 1. Vision & Architecture

La barre d'état Quickshell est déployée dynamiquement sur tous les moniteurs connectés via `Quickshell.screens`.

- **Rafraîchissements :** Horloge cadencée à la minute (`SystemClock.Minutes`), volume réactif avec PipeWire (`PwObjectTracker`) et chargement à la demande des popups (`running: root.isOpen`). Les métriques CPU, RAM et réseau partagent une seule minuterie (3 s, 1,5 s avec la popup réseau ouverte), suspendue pendant l'inactivité.
- **Design Verre noir :** Tokens centralisés dans [`Theme.qml`](../.config/quickshell/theme/Theme.qml) (fond noir `#000000` AMOLED, accent `#9fb6c6` ou assorti au fond d'écran, typographie `Inter` + `JetBrainsMono Nerd Font`). La hauteur reste `max(24, round(hauteurLogique × 0.024))`, avec la même zone exclusive.
- **Découpage modulaire :** [`BarContent.qml`](../.config/quickshell/bar/BarContent.qml) structure 3 sous-sections indépendantes sous `.config/quickshell/bar/sections/` :
  - **`LeftSection.qml`** : Lanceur, Workspaces, métriques matérielles (CPU, RAM, Réseau) et lecteur multimédia MPRIS.
  - **`CenterSection.qml`** : Titre épuré de l'application active (`ActiveWindow`).
  - **`RightSection.qml`** : Barre des tâches (`TaskbarModule`), System Tray regroupé, presse-papier, Caféine, curseurs et jauges (Luminosité, Volume, Batterie, Notifications, Horloge, Power).

---

## 🏛️ 2. Arborescence du Module `bar/`

```
.config/quickshell/bar/
├── BarWindow.qml            # Fenêtre PanelWindow WlrLayershell (Top, Zone exclusive)
├── BarContent.qml           # Disposition globale, titre borné à l’espace libre
├── BacklightService.qml     # Singleton partagé de luminosité (/sys/class/backlight/*)
├── SystemMetricsService.qml # Singleton partagé CPU/RAM/réseau (/proc/*), minuterie unique
├── components/
│   ├── BarPillButton.qml     # Style local, noms accessibles ; actions conservées
│   └── qmldir
├── qmldir                   # Déclaration de module
├── sections/                # Sous-sections modulaires de la barre
│   ├── LeftSection.qml      # Section Gauche (Système & Navigation)
│   ├── CenterSection.qml    # Section Centre (Fenêtre active)
│   ├── RightSection.qml     # Section Droite (Tâches & Contrôle matériel)
│   └── qmldir               # Déclaration de module
├── modules/                 # Composants visibles dans la barre
│   ├── LauncherButton.qml   # Bouton lanceur (LauncherService.toggle)
│   ├── Workspaces.qml       # Sélecteur de workspaces Hyprland
│   ├── CpuModule.qml        # Jauge et charge CPU (3.8% écran)
│   ├── MemoryModule.qml     # Jauge et utilisation RAM (3.8% écran)
│   ├── NetworkModule.qml    # Statut connexion et débits (6.8% écran)
│   ├── MprisModule.qml      # Lecteur musical MPRIS (12% écran)
│   ├── ActiveWindow.qml     # Titre de la fenêtre active
│   ├── TaskbarModule.qml    # Icônes natives, débordement horizontal et focus visible
│   ├── SystemTrayModule.qml # Tray SNI regroupé en une pastille (ouvre TrayPopup)
│   ├── ClipboardModule.qml  # Historique du presse-papier cliphist (ouvre ClipboardPopup)
│   ├── CaffeineModule.qml   # Module Caféine (anti-sommeil, inhibition Wayland)
│   ├── BacklightModule.qml  # Jauge de rétroéclairage
│   ├── VolumeModule.qml     # Jauge de volume PipeWire réactive
│   ├── BatteryModule.qml    # Jauge de batterie UPower
│   ├── NotificationButton.qml # Cloche de notifications & badge DND
│   ├── ClockModule.qml      # Horloge système cadencée à la minute
│   ├── PowerButton.qml      # Menu d'extinction rapide
│   └── qmldir               # Déclaration de module
└── popups/                  # Fenêtres flottantes interactives (survol / clic)
    ├── AppPopup.qml         # Aperçu d'application, badges d'état et action Fermer
    ├── BatteryPopup.qml     # Niveau, autonomie/watts UPower et gouverneur CPU actif
    ├── ClipboardPopup.qml   # 40 dernières entrées cliphist : recopier, supprimer, effacer (2 clics)
    ├── ClockPopup.qml       # Calendrier navigable par mois, secondes et uptime formaté
    ├── MprisPopup.qml       # Sélecteur de lecteur, pochette HD, barre de progression et contrôles
    ├── NetworkPopup.qml     # Adresse locale, débits ↑/↓ et boutons hdg-nm/VPN
    ├── PowerPopup.qml       # Menu compact : verrouiller, veille, déconnexion/redémarrer/éteindre (2 clics)
    ├── TrayPopup.qml        # Applications du tray et menus natifs SNI (QsMenuAnchor)
    ├── VolumePopup.qml      # Curseur 0–150 % et basculement direct des sorties PipeWire
    └── qmldir               # Déclaration de module
```

---

## 🎨 3. Design Tokens & Ratios (`Theme.qml`)

La barre, les popups, le panneau, l'OSD et les toasts utilisent directement les tokens **Verre noir** définis dans `Theme.qml` (sans fichiers d'alias intermédiaires).

| Token | Valeur | Rôle |
|:---|:---|:---|
| `ground` | `#000000` | Fond noir pur (pixels éteints AMOLED) |
| `bar` | `#000000` | Fond opaque de la barre d'état |
| `glass` | `rgba(10, 12, 16, 0.64)` (ou `#000000` en Noir mat) | Plaques de verre translucides des popups, panneau et lanceur |
| `rim` | `rgba(255, 255, 255, 0.10)` (ou `#1b2126`) | Bordure discrète des surfaces |
| `accent` | `#9fb6c6` (ou assorti au fond d'écran) | Couleur d'accent principale |
| `textPrimary` | `#eef1f4` | Texte principal |
| `danger` | `#e8928c` | Énergie et actions destructives |
| `barHeightRatio` | `0.024` | Ratio de hauteur relative de la barre (26 px en 1080p, 35 px en 1440p, minimum 24 px) |
| `notificationPanelWidth` | `480` | Largeur fixe standardisée du Centre de Contrôle (haut-centré) |
| `notificationToastWidth` | `380` | Largeur fixe standardisée des toasts de notifications OSD |
| `moduleWidthPercentMetrics` | `0.038` | Largeur relative des modules CPU / RAM (3.8% écran) |
| `moduleWidthPercentNetwork` | `0.068` | Largeur relative du module Réseau Wi-Fi/Filaire (6.8% écran, +3% pour débits) |
| `moduleWidthPercentMpris` | `0.12` | Largeur relative du lecteur multimédia (12% écran) |
---

## 🕹️ 4. Détail des Sections & Popups

### 📌 Section Gauche (`LeftSection.qml`)
- **󰣇 Lanceur (`LauncherButton`) :** Déclenche `LauncherService.toggle()` (ou <kbd>SUPER</kbd> + <kbd>Espace</kbd>).
- **Workspaces (`Workspaces`) :** Affichage réactif des bureaux Hyprland avec bascule au clic gauche et défilement à la molette.
- **󰻠 CPU (`CpuModule`) :** Charge en direct (3.8% écran), btop au clic droit.
- **󰍛 Mémoire (`MemoryModule`) :** Consommation RAM (3.8% écran), btop au clic droit.
- **󰤨 Réseau (`NetworkModule` + `NetworkPopup`) :** Signal Wi-Fi/Filaire (6.8% écran), popup avec SSID, signal et débits de l’interface affichée ; IP locale directement visible et commandes Connexions (hdg-nm) et VPN par icônes. Clic droit sur le module : ouvre ou ferme hdg-nm.
- **󰝚 Lecteur MPRIS (`MprisModule` + `MprisPopup`) :** Titre défilant (12% écran), contrôles au clic (Lecture/Pause, Piste suivante/précédente), popup avec sélecteur multi-lecteur, pochette de 64 px, barre de progression interactive et commandes natives.

### 📌 Section Centre (`CenterSection.qml`)
- **Fenêtre Active (`ActiveWindow`) :** Titre épuré de l'application au premier plan.

### 📌 Section Droite (`RightSection.qml`)
- **Barre des Tâches (`TaskbarModule` + `AppPopup`) :** Icônes des fenêtres ouvertes avec rendu thread-safe `IconImage`. Popup au survol avec statut plein écran/flottant, workspace assigné et bouton Fermer.
- **System Tray (`SystemTrayModule` + `TrayPopup`) :** Applications SNI regroupées derrière une seule pastille ; menu contextuel natif au clic droit via `QsMenuAnchor`, activation + fermeture au clic gauche.
- **Presse-papier (`ClipboardModule` + `ClipboardPopup`) :** Clic pour parcourir l'historique cliphist ; confirmation en 2 clics pour *Tout effacer*, et raccourci `:` dans le lanceur pour la recherche clavier.
- **󰅶 Mode Caféine (`CaffeineModule`) :** Bascule directe au clic du maintien de l'écran allumé (inhibition Wayland native `idle-inhibit-unstable-v1`).
- **󰃠 Luminosité (`BacklightModule` + `BacklightService`) :** Réglage à la molette (pas de 3%) et lecture sysfs mutualisée via `FileView` (zéro fork par écran).
- **󰕾 Volume Audio (`VolumeModule` + `VolumePopup`) :** Bascule entre sorties PipeWire et curseur au clic gauche, muet au clic milieu, `pavucontrol` au clic droit, réglage à la molette (pas de 5%).
- **󰁹 Batterie (`BatteryModule` + `BatteryPopup`) :** Pourcentage et état UPower, popup avec autonomie, consommation en watts et gouverneur CPU (`scaling_governor`, compatible `auto-cpufreq`).
- **󰂚 Centre de Contrôle (`NotificationButton`) :** Ouvre le Centre de Contrôle Quickshell (`NotificationService.togglePanel()`), badge du nombre de notifications non lues.
- **󰥔 Horloge (`ClockModule` + `ClockPopup`) :** Heure `HH:mm` cadencée à la minute, popup avec calendrier navigable par mois (`‹`/`›` et retour à aujourd'hui) et uptime formaté.
- **⏻ Menu Énergie (`PowerButton` + `PowerPopup`) :** Clic gauche ou droit pour les cinq actions, avec confirmation en 2 clics sur *Déconnexion*, *Redémarrer* et *Éteindre*.

La molette et le touchpad passent par `WheelSteps.js` : un cran de molette vaut un pas, et le défilement fin du touchpad est cumulé jusqu'à un cran complet. Le volume, la batterie et le presse-papiers viennent des singletons de `.config/quickshell/services/`, communs à la barre, au centre de contrôle, à l'OSD et au lanceur.

---

## ⚡ 5. Modèle d'Interaction, Lazy Loading & Destroy-on-Close

Dans [`LazyPopup.qml`](../.config/quickshell/components/LazyPopup.qml) et [`ModulePopup.qml`](../.config/quickshell/components/ModulePopup.qml) :
- **Instanciation Paresseuse & Destroy-on-Close :** Les neuf popups de la barre ne sont pas maintenues en mémoire vive (sauf `TrayPopup`, déclarée `keepAlive` : conservée après sa première ouverture). Le composant `LazyPopup` n'instancie la surface `PopupWindow` et ses vues QML qu'à l'entrée du curseur (`hoverRequested`) ou au clic (`clickRequested`), et détruit immédiatement l'instance dès la fin de l'animation de fermeture (`onFullyClosed`).
- **Délai d'ouverture anti-spam (`140 ms`) :** Évite les instanciations et ouvertures accidentelles lors d'un simple balayage rapide du curseur.
- **Délai de fermeture fluide (`320 ms`) :** Permet la transition naturelle du curseur entre le bouton de la barre et la popup flottante sans rupture d'ancrage.
- **Animations cubiques fluides :** Fondu d'opacité `0.0 ➔ 1.0` en 150ms (`Easing.OutCubic`) et micro-zoom d'apparition `0.98 ➔ 1.0`.
- **Ouverture maintenue au clic :** Le clic épingle une popup ouverte au survol. Un second clic, Échap ou un clic hors de la barre et de la popup la ferme. Une seule popup reste ouverte à la fois.
- **Design Verre noir :** Tokens centralisés dans `Theme.qml`. Les actions utilisent des icônes avec des noms accessibles, sans infobulles au survol.
- **Dimensions bornées :** Largeurs logiques de 220 à 300 px, réduites selon la largeur disponible ; hauteur limitée à l’écran avec défilement. Placement corrigé aux bords. Aucun flou supplémentaire n’est ajouté.
- **Données à la demande :** La lecture du débit revient à 3 s dès la fermeture de la popup réseau. L’IP est lue à l’ouverture puis toutes les 15 secondes pendant l’affichage, l’uptime une fois par minute.


## Dimensions des popups

| Popup | Dimensions logiques |
| --- | ---: |
| Réseau (`NetworkPopup`) | 300 × 150 px (horizontal, 2:1) |
| Volume (`VolumePopup`) | 320 px, hauteur selon le contenu |
| Batterie (`BatteryPopup`) | 260 px, hauteur selon le contenu |
| Presse-papiers (`ClipboardPopup`) | 340 px, hauteur selon le contenu |
| Tray (`TrayPopup`) | 230 px, hauteur selon le contenu |
| Énergie (`PowerPopup`) | 220 px, hauteur selon le contenu |
| Application (`AppPopup`) | 280 px, hauteur selon le contenu |
| Musique (`MprisPopup`) | 310 px, hauteur selon le contenu |
| Horloge (`ClockPopup`) | 300 px, hauteur selon le contenu |

Le [design validé A](floating-popups-design.md) et sa [maquette interactive](floating-popups-proposal.html) documentent les choix visuels. La barre conserve ses dimensions et sa palette propres.

Avec des marges internes de 12 px et des espacements resserrés, les cartes de métriques héritent du cadre `MetricPopup.qml`, dont les dimensions viennent de `Theme.popupMetricWidth` (`300`) et `Theme.popupMetricHeight` (`150`). Les tokens globaux sont tous centralisés dans `Theme.qml` (les anciens alias `BarStyle`, `PopupStyle` et `NotificationStyle` ont été supprimés).

Les lectures périodiques CPU, RAM, réseau et uptime sont asynchrones : les timers demandent une lecture, puis `FileView.onLoaded` traite les données. Aucun `blockAllReads` n’est utilisé pour ces métriques. La pochette MPRIS se charge en arrière-plan avec une taille demandée de 64 × 64. Pour mesurer les ralentissements en session réelle, voir le [guide de diagnostic](diagnostic-lags.md).

Les modules CPU, RAM et luminosité affichent leurs indicateurs sans popup (avec clics droits `btop` et molette de luminosité 3 %), tandis que `VolumeModule` et `BatteryModule` disposent chacun d'une popup dédiée (`VolumePopup` et `BatteryPopup`). Les lecteurs `FileView` de métriques doivent garder `preload: true` pour que `reload()` lance effectivement la lecture asynchrone.
