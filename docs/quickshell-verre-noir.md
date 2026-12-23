# Verre noir : design du shell

Du verre très sombre posé sur du noir pur, pensé pour les écrans AMOLED. Référence visuelle : la maquette validée le 4 novembre 2026 et le design system « Verre noir ».

## Où sont les choses

| Fichier | Rôle |
| --- | --- |
| `theme/Theme.qml` | Source de vérité unique : couleurs (Verre et Noir mat), polices, rayons, mouvement, budgets barre/popups. Un seul nom par valeur, sans alias. |
| `components/Formatters.js` | Fonctions pures de formatage (uptime, durée batterie, temps média, puissance en watts, calendrier). |
| `components/GlassRim.qml` | Contour spéculaire en dégradé (Shape, deux sous-chemins pair-impair, sans shader). |
| `components/SelectionLens.qml` | Toute sélection : bureau actif, jour courant, résultat du lanceur, survol des listes. |
| `components/GlassSlider.qml` | Curseur commun : volume, luminosité, progression du lecteur. |
| `components/GlassSwitch.qml` | Interrupteur : Ne pas déranger, Thème assorti, Noir mat. |
| `wallpaper/WallpaperService.qml` | Fonds d'écran (accent fixé par fond), appel à `wallpaper.sh`, choix mémorisés. |
| `notifications/components/WallpaperPicker.qml` | Sélecteur de fonds d'écran et de thème dans le centre de contrôle. |

## Règles

1. Le noir reste noir : `ground` vaut `#000000`, la barre est noire et opaque dans les deux thèmes, le verre est teinté de noir à 64 % (`glass`).
2. La lumière vient des bords (`GlassRim`, trait `sheen`), jamais d'un aplat gris.
3. Une sélection est une `SelectionLens`.
4. `accent` ne marque qu'un état. Il suit le fond d'écran quand « Thème assorti » est actif.
5. La barre est discrète : valeurs au repos en `textSecondary`.
6. Capsules partout (`radiusPill`) ; plaques `radiusLarge` 22, toasts `radiusToast` 20, lanceur `radiusXLarge` 26.
7. Polices : `Theme.fontFamily` (`Inter`) pour le texte, `Theme.iconFontFamily` pour tout glyphe Nerd Font, `Theme.monoFontFamily` pour les chemins et commandes.

## Flou (Hyprland)

`hyprland.lua` active le flou, l'interdit à toutes les fenêtres (`no-blur-windows`) et scinde les règles des calques Quickshell :
- `quickshell-bar-popups` (`^qs-bar$`) : `blur = false` (la barre est opaque `#000000`), `blur_popups = true` (popups de la barre floutées), `ignore_alpha = 0.4` et `no_anim = true`.
- `quickshell-glass-layers` (`^qs-(launcher|panel|toast|osd)$`) : `blur = true`, `ignore_alpha = 0.4` (coins transparents et voile de 36 % non floutés) et `no_anim = true`.

Noir mat rend toutes les surfaces opaques et coupe le flou à chaud :

```
hyprctl eval 'hl.config({ decoration = { blur = { enabled = false } } })'
```

Un `hyprctl reload` remet le flou côté Hyprland ; `WallpaperService.qml` écoute l'événement `configreloaded` via `Hyprland.rawEvent` et recoupe aussitôt le flou si le thème Noir mat est actif.

## Fonds d'écran

La liste et l'accent de chaque fond sont dans `WallpaperService.wallpapers` : 7 rendus géométriques 4K de `picture/` (`vn-ardoise.jpg`, `vn-isometrie.jpg`, `vn-ondes.jpg`, `vn-prisme.jpg`, `vn-orbite.jpg`, `vn-eclipse.jpg`, `vn-aube.jpg`) et `noir-pur.png` (grille 2×4 dans le centre de contrôle). L'affichage passe par `swaybg`, lancé par `.config/hypr/scripts/wallpaper.sh` : le nouveau fond est affiché avant l'arrêt de l'ancien, et le processus vit hors du shell. `swaybg` remplace `hyprpaper`, qui gardait environ 100 Mo en mémoire. Le choix, l'option Thème assorti et Noir mat sont enregistrés dans `~/.local/state/quickshell/by-shell/<id>/appearance.json` et réappliqués au démarrage ; `vn-ardoise.jpg` est le fond par défaut.

## Terminal & Prompt (Kitty / Starship)

[kitty.conf](../.config/kitty/kitty.conf) et [starship.toml](../.config/starship.toml) reprennent les tokens **Verre noir** (`#000000` AMOLED, texte `#eef1f4`, accent `#9fb6c6`, erreurs `#e8928c`, glyphes Nerd Font).

## Installation

La police `Inter` est disponible dans les dépôts officiels Arch Linux (`inter-font`) avec `ttf-jetbrains-mono-nerd` :

```bash
sudo pacman -S inter-font ttf-jetbrains-mono-nerd
```

`check-dependencies.sh` vérifie `Inter` et `JetBrainsMono Nerd Font`.
