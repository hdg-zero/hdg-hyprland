# Design « Verre noir »

Du verre très sombre posé sur du noir pur, pour les écrans AMOLED. Ce document donne les règles à suivre pour toucher à l'apparence du shell. Les chemins partent de `.config/quickshell/`.

## Règles

1. Le noir reste noir : `ground` vaut `#000000`, et la barre est opaque dans les deux thèmes. Le verre (`glass`) est une teinte presque noire, opaque à 64 %.
2. La lumière vient des bords (`GlassRim`, trait `sheen`), jamais d'un aplat gris.
3. Toute sélection est une `SelectionLens`.
4. `accent` ne marque qu'un état. Il suit le fond d'écran quand « Thème assorti » est actif.
5. La barre est discrète : ses valeurs au repos sont en `textSecondary`.
6. Les boutons sont des capsules (`radiusPill`). Les plaques ont un rayon de 22 px (`radiusLarge`), les toasts 20 px (`radiusToast`), le lanceur 26 px (`radiusXLarge`).
7. Trois polices : `fontFamily` (Inter) pour le texte, `iconFontFamily` (JetBrainsMono Nerd Font) pour les glyphes, `monoFontFamily` pour les chemins et les commandes.
8. Un texte qui ne vient pas du shell est affiché avec `textFormat: Text.PlainText`. Un test le vérifie.

## Fichiers

| Fichier | Rôle |
|:---|:---|
| `theme/Theme.qml` | Seule source des couleurs, polices, rayons, durées et proportions |
| `components/GlassRim.qml` | Contour lumineux en dégradé |
| `components/SelectionLens.qml` | Sélection : bureau actif, jour courant, résultat du lanceur, survol des listes |
| `components/GlassSlider.qml` | Curseur : volume, luminosité, lecteur |
| `components/GlassSwitch.qml` | Interrupteur : Ne pas déranger, Thème assorti, Noir mat |
| `components/Formatters.js` | Mise en forme des durées, puissances et dates |
| `wallpaper/WallpaperService.qml` | Fonds d'écran, accents et choix enregistrés |

Kitty (`.config/kitty/kitty.conf`) et Starship (`.config/starship.toml`) reprennent les mêmes couleurs, écrites en dur : les changer aussi en cas de modification de la palette.

## Flou

Hyprland dessine le flou, réglé dans `hyprland.lua`. Il est interdit aux fenêtres et activé pour les calques du shell :

- `quickshell-bar-popups` (`qs-bar`) : la barre est opaque, seules ses popups sont floutées.
- `quickshell-glass-layers` (`qs-launcher`, `qs-panel`, `qs-toast`, `qs-osd`) : le verre est flouté, pas les coins transparents ni le voile à 36 % (`ignore_alpha = 0.4`).

**Noir mat** rend les surfaces opaques et coupe le flou. Comme `hyprctl reload` le rétablit, `WallpaperService.qml` le coupe de nouveau après chaque rechargement.

## Fonds d'écran

`WallpaperService.wallpapers` contient sept images 4K et Noir pur, avec l'accent de chacune. Pour en ajouter une :

1. Placer l'image dans `.config/hypr/picture/` (JPEG ou PNG, hyprpaper n'affiche pas le SVG).
2. Ajouter une entrée avec son nom, son fichier et son accent dans `WallpaperService.qml`.

Le choix est enregistré dans `appearance.json` et réappliqué au démarrage. `hyprpaper.conf` ne fixe que le fond de départ, `vn-ardoise.jpg`.
