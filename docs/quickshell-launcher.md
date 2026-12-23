# 🚀 Lanceur d'Applications Quickshell (`hdg-quickshell-launcher`)

Documentation technique du Lanceur d'Applications natif au design Verre noir développé sous **[Quickshell](https://quickshell.outfoxxed.me/) v0.3.2+** pour l'environnement **Hyprland 0.57+ / Wayland**.

---

## 🎯 1. Vision & Fonctionnalités

Le lanceur d'applications réside dans `.config/quickshell/launcher/` et offre une interface moderne, fluide et polyvalente :
- **Design Verre noir :** Fenêtre centrale occupant **33 % de la largeur d'écran** (`Theme.relWidth(0.33)`), plaque translucide `Theme.glass` (ou thème *Noir mat* opaque), accent `Theme.accent` (ou assorti au fond d'écran), police `Inter` et coins `Theme.radiusXLarge` (26 px).
- **Animation Style Apple :** Micro-zoom d'apparition élastique (`0.92 ➔ 1.0`) avec courbe de rebond `Easing.OutBack` façon macOS Spotlight / iOS Springboard (220ms).
- **Mode Commande Terminal Immédiat (`>`) :** Saisie du caractère `>` au début de la recherche déclenchant dynamiquement le mode exécution Shell dans Kitty sous UWSM (`uwsm app -- kitty sh -c "<cmd>; exec ${SHELL:-bash}"`), avec le Top 5 de l'historique `cmd_history.json`.
- **Mode Calculatrice (`=`) :** Parseur arithmétique récursif pur JS (`+`, `-`, `*`, `/`, `%`, `^`, parenthèses, virgule décimale française, `sqrt`, `abs`, `round`, `floor`, `ceil`, `sin`, `cos`, `tan`, `log`, `ln`, `min`, `max`, `pi`, `e`, `tau`) sans appel à `eval()`. <kbd>Entrée</kbd> ou clic copie le résultat dans `wl-copy`.
- **Mode Saut Rapide de Fenêtres (`@`) :** Filtre en direct toutes les fenêtres ouvertes (`Hyprland.toplevels`) par titre, classe d'application ou workspace et donne le focus instantanément via `hl.dsp.focus`.
- **Mode Recherche Presse-papiers (`:`) :** Interroge `cliphist list` à la demande, filtre les entrées texte et images au clavier (<kbd>Entrée</kbd> recopie via `cliphist decode | wl-copy`, bouton `󰅖` ou clic milieu supprime via `cliphist delete`) puis purge le cache mémoire à la fermeture.
- **Grille 5 Colonnes & Centrage Dynamique :** Hauteur de cellule de 140px avec grandes icônes de 52x52px. Lorsque la sélection comporte moins de 5 éléments, la rangée se recentre automatiquement.
- **Révélation des Noms au Survol/Sélection :** Les noms des applications sont masqués par défaut et apparaissent en fondu lors du focus clavier ou survol souris.
- **Tri Intelligent par Fréquence d'Utilisation (MRU) :** Suivi persistant et asynchrone des lancements d'applications dans `$XDG_STATE_HOME/quickshell/launcher_history.json` géré par `LauncherService.qml` (`LauncherLogic.js`).
- **Lazy Loading & Destructibilité :** La fenêtre du lanceur est instanciée à la demande via un `Loader` dans `shell.qml` et détruite après l'animation de fermeture, tandis que le cache d'icônes (`iconCache`), l'index et les historiques persistent dans le singleton `LauncherService.qml`.
- **Cascade de Résolution d'Icônes Infaillible :** Moteur partagé via `components/IconResolver.js` supportant les chemins directs, noms minuscules, suppression de reverse-DNS `org.gnome.*`, dictionnaire d'alias mémoïsé (`iconCache`) et icône Nerd Font thématique contextuelle.

---

## 🏛️ 2. Arborescence du Module `launcher/`

```
.config/quickshell/launcher/
├── LauncherService.qml          # Singleton IPC et raccourci global, persistance asynchrone, index, cache, focus
├── LauncherLogic.js             # Logique pure testable (apps, commandes, calculatrice, fenêtres, cliphist)
├── LauncherWindow.qml           # Fenêtre overlay 33 %, clavier et choix du mode
├── components/
│   ├── LauncherSearchBar.qml    # Champ de recherche
│   ├── LauncherAppGrid.qml      # Grille des applications
│   ├── LauncherCommandCard.qml  # Vue mode '>' commande et top 5
│   ├── LauncherCalcCard.qml     # Vue mode '=' calculatrice
│   ├── LauncherGlyphTile.qml    # Tuile de glyphe commune aux cartes
│   ├── LauncherKeyHint.qml      # Rappel de touche commun aux cartes
│   ├── LauncherWindowList.qml   # Vue mode '@' fenêtres ouvertes
│   └── LauncherClipboardList.qml # Vue mode ':' historique cliphist
└── qmldir                       # Déclaration de module
```

---

## ⌨️ 3. Contrôles & Navigation Clavier

| Touche / Action | Rôle |
|:---|:---|
| <kbd>SUPER</kbd> + <kbd>Espace</kbd> | Ouvrir / Basculer le lanceur d'applications |
| <kbd>></kbd> + `<commande>` | Exécuter une commande terminal dans Kitty |
| <kbd>=</kbd> + `<expression>` | Évaluer une expression mathématique et copier le résultat |
| <kbd>@</kbd> + `<filtre>` | Basculer vers une fenêtre ouverte |
| <kbd>:</kbd> + `<filtre>` | Rechercher et recopier depuis l'historique du presse-papiers |
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>←</kbd> <kbd>→</kbd> | Naviguer dans la grille ou dans la liste du mode actif |
| <kbd>Tab</kbd> / <kbd>Maj</kbd> + <kbd>Tab</kbd> | Élément suivant / précédent |
| <kbd>Entrée</kbd> | Valider l'action du mode actif (lancer, exécuter, copier, focus) |
| <kbd>Échap</kbd> ou **Clic extérieur** | Fermer le lanceur instantanément |

---

Le raccourci passe par le protocole Hyprland (`GlobalShortcut`, `hl.dsp.global("quickshell:launcher")`), sans lancer de processus. Le lanceur s'ouvre sur l'écran actif et y reste jusqu'à sa fermeture. La recherche ignore les accents.

---

## 🔌 4. Interface IPC (scripts)

```bash
quickshell ipc call launcher toggle
quickshell ipc call launcher open
quickshell ipc call launcher close
```
