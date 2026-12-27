# Lanceur

Le lanceur s'ouvre avec <kbd>SUPER</kbd> + <kbd>Espace</kbd> sur l'écran actif. Son code est dans `.config/quickshell/launcher/`.

## Modes

Le premier caractère choisit le mode :

| Préfixe | Mode | <kbd>Entrée</kbd> |
|:---:|:---|:---|
| | Applications, les plus lancées d'abord | Lance l'application |
| `>` | Commande, avec les cinq plus fréquentes | L'exécute dans Kitty, qui reste ouvert ensuite |
| `=` | Calculatrice | Copie le résultat |
| `@` | Fenêtres ouvertes, par titre, classe ou bureau | Va à la fenêtre |
| `:` | Historique du presse-papiers | Recopie l'entrée |

- La recherche ignore les accents et la casse.
- La calculatrice accepte `+ - * / % ^`, les parenthèses, la virgule décimale, `sqrt`, `abs`, `round`, `floor`, `ceil`, `sin`, `cos`, `tan`, `log`, `ln`, `min`, `max`, `pi`, `e` et `tau`. L'expression est analysée par le shell, sans `eval`.
- Dans l'historique du presse-papiers, le bouton de l'entrée ou un clic milieu la supprime.

## Clavier

| Touche | Action |
|:---|:---|
| <kbd>↑</kbd> <kbd>↓</kbd> <kbd>←</kbd> <kbd>→</kbd> | Se déplacer dans la grille ou la liste |
| <kbd>Tab</kbd>, <kbd>Maj</kbd> + <kbd>Tab</kbd> | Élément suivant, précédent |
| <kbd>Entrée</kbd> | Valider |
| <kbd>Échap</kbd> ou clic à l'extérieur | Fermer |

## Fichiers

```text
launcher/
├── LauncherService.qml   État, historiques, index des applications, cache d'icônes et IPC
├── LauncherLogic.js      Recherche, tri, calculatrice, fenêtres et presse-papiers (testé)
├── LauncherWindow.qml    Fenêtre, clavier et choix du mode
└── components/           Champ de recherche, grille et une vue par mode
```

- La fenêtre occupe un tiers de la largeur de l'écran, au moins 480 px. Elle est créée à l'ouverture et détruite 300 ms après la fermeture, le temps de l'animation.
- L'index, les historiques et le cache d'icônes restent dans `LauncherService` : la réouverture ne les recalcule pas.
- La liste du presse-papiers est lue à la demande et oubliée à la fermeture.

## IPC

```bash
quickshell ipc call launcher toggle   # ou open, close
```
