# Verre noir : design du shell

Du verre très sombre posé sur du noir pur, pensé pour les écrans AMOLED. Référence visuelle : la maquette validée le 4 novembre 2026 et le design system « Verre noir ».

## Où sont les choses

| Fichier | Rôle |
| --- | --- |
| `theme/Theme.qml` | Seul jeu de tokens : couleurs (Verre et Noir mat), polices, rayons, mouvement. Garde les anciens noms (`textPrimary`, `cardBackground`…) en alias. |
| `bar/BarStyle.qml`, `components/PopupStyle.qml`, `notifications/NotificationStyle.qml` | Alias vers `Theme`, gardés pour ne pas toucher aux fichiers qui les lisent. |
| `components/GlassRim.qml` | Contour spéculaire en dégradé (Shape, deux sous-chemins pair-impair, sans shader). |
| `components/GlassCard.qml` | Plaque de verre : teinte, lumière interne, contour. |
| `components/SelectionLens.qml` | Toute sélection : bureau actif, jour courant, résultat du lanceur, survol des listes. |
| `components/GlassSwitch.qml` | Interrupteur : Ne pas déranger, Thème assorti, Noir mat. |
| `wallpaper/WallpaperService.qml` | Fonds d'écran (accent fixé par fond), hyprpaper, choix mémorisés. |
| `bar/modules/WallpaperModule.qml`, `bar/popups/WallpaperPopup.qml` | Sélecteur dans la barre. |

## Règles

1. Le noir reste noir : `ground` vaut `#000000`, la barre est noire et opaque dans les deux thèmes, le verre est teinté de noir à 64 % (`glass`).
2. La lumière vient des bords (`GlassRim`, trait `sheen`), jamais d'un aplat gris.
3. Une sélection est une `SelectionLens`.
4. `accent` ne marque qu'un état. Il suit le fond d'écran quand « Thème assorti » est actif.
5. La barre est discrète : valeurs au repos en `textSecondary`.
6. Capsules partout (`radiusPill`) ; plaques `radiusLarge` 22, toasts `radiusToast` 20, lanceur `radiusXLarge` 26.
7. Polices : `Theme.fontFamily` (Manrope) pour le texte, `Theme.iconFontFamily` pour tout glyphe Nerd Font, `Theme.monoFontFamily` pour les chemins et commandes.

## Flou (Hyprland)

`hyprland.lua` active le flou, l'interdit à toutes les fenêtres (`no-blur-windows`) et le réserve aux calques `qs-*` avec `blur_popups` (popups de la barre) et `ignore_alpha = 0.4` (coins transparents et voile de 36 % non floutés). Les toasts ont le namespace `qs-toast`.

Noir mat rend toutes les surfaces opaques et coupe le flou à chaud :

```
hyprctl eval 'hl.config({ decoration = { blur = { enabled = false } } })'
```

Un `hyprctl reload` remet le flou ; le shell le recoupe au prochain changement de thème ou redémarrage. Le script `bench-blur.sh`, fourni à part avec la maquette, mesure le coût du flou.

## Fonds d'écran

La liste et l'accent de chaque fond sont dans `WallpaperService.wallpapers` : tes images de `picture/`, puis les huit fonds de la maquette, dans le même dossier `picture/` (préfixe `vn-`) (Noir pur n'apparaît qu'une fois). Le changement passe par l'IPC de hyprpaper (`hyprctl hyprpaper wallpaper ', <chemin>, cover'`, puis un appel par écran). Le choix, l'option Thème assorti et Noir mat sont enregistrés dans `~/.local/state/quickshell/by-shell/<id>/appearance.json` et réappliqués au démarrage ; `hyprpaper.conf` garde `wd_4.jpg` comme fond de départ.

## Installation

Manrope n'est pas dans les dépôts officiels et le paquet AUR `ttf-manrope` est cassé (404 sur sa source) :

```
mkdir -p ~/.local/share/fonts/manrope
curl -L -o ~/.local/share/fonts/manrope/Manrope.ttf "https://github.com/google/fonts/raw/main/ofl/manrope/Manrope%5Bwght%5D.ttf"
fc-cache -f
```

`check-dependencies.sh` vérifie Manrope et la Nerd Font.
