# Barre d'état

Une barre par écran, dans `.config/quickshell/bar/`. Sa hauteur suit l'écran : `max(24, hauteur logique × 0,024)`, soit 24 px en 720p, 26 px en 1080p et 35 px en 1440p.

## Fichiers

```text
bar/
├── BarWindow.qml            Fenêtre de la barre et zone réservée
├── BarContent.qml           Disposition ; le titre central se limite à l'espace libre
├── SystemMetricsService.qml CPU, RAM et réseau, une seule minuterie
├── SystemMetrics.js         Lecture de /proc/stat, /proc/meminfo et /proc/net/dev
├── BacklightService.qml     Luminosité, lue dans /sys/class/backlight
├── sections/                LeftSection, CenterSection, RightSection : modules et ordre
├── components/              BarPillButton, base des modules
├── modules/                 Un fichier par module
└── popups/                  Un fichier par popup
```

## Modules

| Module | Affiche | Clic gauche | Clic droit | Clic milieu | Molette |
|:---|:---|:---|:---|:---|:---|
| `LauncherButton` | Icône Arch | Lanceur | | | |
| `Workspaces` | Bureaux occupés et actif | Aller au bureau | | | Bureau précédent ou suivant |
| `CpuModule` | Charge du processeur | | btop | | |
| `MemoryModule` | Mémoire utilisée | | btop | | |
| `NetworkModule` | Signal et débit | Popup | hdg-nm | | |
| `MprisModule` | Titre en cours | Lecture ou pause | Popup | Piste suivante | Changer de piste |
| `ActiveWindow` | Titre de la fenêtre active | | | | |
| `TaskbarModule` | Fenêtres ouvertes | Aller à la fenêtre | | Fermer | Faire défiler |
| `SystemTrayModule` | Applications en arrière-plan | Popup | Popup | | |
| `AgentModule` | Icône | Popup | Popup | | |
| `ClipboardModule` | Icône | Popup | Popup | | |
| `CaffeineModule` | État du mode Caféine | Basculer | | | |
| `BacklightModule` | Luminosité | | | | Pas de 3 % |
| `VolumeModule` | Volume | Popup | hdg-audio | Muet | Pas de 5 % |
| `BatteryModule` | Charge | Popup | | | |
| `NotificationButton` | Nombre de notifications | Centre de contrôle | Ne pas déranger | | |
| `ClockModule` | Heure | Popup | | | |
| `PowerButton` | Icône | Popup | Popup | | |

Le lecteur, la batterie, le tray et les fenêtres ouvertes disparaissent quand ils n'ont rien à afficher, et l'agent IA quand agent-ws n'est pas configuré. Un cran de molette vaut un pas ; le défilement fin du touchpad est cumulé jusqu'à un cran entier (`WheelSteps.js`).

CPU, RAM, réseau et musique prennent un pourcentage de la largeur de l'écran (3,8 %, 3,8 %, 6,8 % et 12 %). Sur un petit écran, les trois premiers gardent une largeur minimale et la musique cède la différence.

## Popups

| Popup | Largeur | Contenu |
|:---|---:|:---|
| `AgentPopup` | 220 px | État du conteneur, ouvrir un terminal, fermer la session (deux clics) |
| `AppPopup` | 280 px | Application, titre, bureau et fermeture |
| `BatteryPopup` | 260 px | Niveau, autonomie, puissance et gouverneur du processeur |
| `ClipboardPopup` | 340 px | 40 dernières entrées : recopier, supprimer, tout effacer (deux clics) |
| `ClockPopup` | 300 px | Calendrier navigable et durée depuis l'allumage |
| `MprisPopup` | 310 px | Lecteur, pochette, progression et commandes |
| `NetworkPopup` | 300 px | Réseau, signal, débits et adresse locale ; accès à hdg-nm et au VPN |
| `PowerPopup` | 220 px | Verrouiller, veille, déconnexion, redémarrer, éteindre (les trois dernières en deux clics) |
| `TrayPopup` | 230 px | Applications du tray et leurs menus |
| `VolumePopup` | 320 px | Curseur jusqu'à 150 % et choix de la sortie |

La hauteur suit le contenu, sauf pour le réseau (150 px, `MetricPopup.qml`). Largeur et hauteur sont limitées à l'écran, avec défilement si nécessaire.

### Ouverture et fermeture

`LazyPopup.qml` décide quand la popup existe, `ModulePopup.qml` la dessine.

- **Au survol**, après 140 ms, sauf pour la musique, le volume et le presse-papiers, qui attendent un clic. Elle se ferme 320 ms après que le curseur a quitté le module et la popup.
- **Au clic**, elle reste ouverte jusqu'à un second clic, Échap ou un clic ailleurs.
- Une seule popup est ouverte à la fois.
- La fermeture détruit la popup et sa surface Wayland. Celles du tray et des fenêtres ouvertes sont conservées (`keepAlive`), car elles sont souvent survolées.

## Ajouter un module

1. Créer `modules/MonModule.qml` à partir de `BarPillButton`, avec une `description` : c'est son nom accessible.
2. Le déclarer dans `modules/qmldir`.
3. Le placer dans une des `sections/`. Dans `RightSection.qml`, l'ajouter aussi à `fixedWidth`, qui calcule la place laissée aux fenêtres ouvertes.
