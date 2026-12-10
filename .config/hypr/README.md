# Configuration Hyprland (0.56+)

Ce dossier `~/.config/hypr` contient la configuration principale de la session Hyprland en Lua.

---

## État & Architecture

- **Date de mise à jour** : Décembre 2026
- **Version cible** : Hyprland `>= 0.56.0` (testé `0.57+`, Lua provider natif)
- **Session** : `hyprland-uwsm`

### Structure des Fichiers

| Fichier / Dossier | Rôle |
| --- | --- |
| `hyprland.lua` | Configuration principale Lua : options, courbes, animations, règles de fenêtres et de calques. |
| `monitors.lua` | Configuration déclarative des écrans alimentée par `profiles/default.lua` (écran interne, écrans externes connus, repli automatique). |
| `profiles/default.lua` | Profil matériel par défaut (`eDP-1`, résolution, rafraîchissement 90 Hz, échelle 1.33, 10 bits, écrans externes et repli 8 bits). |
| `programs.lua` | Applications par défaut et autostart UWSM. |
| `binds.lua` | Raccourcis clavier/souris (`hl.bind`, `hl.dsp.*`) et gestes touchpad natifs (`hl.gesture`). |
| `hypridle.conf` | Gestionnaire d'inactivité avec `inhibit_sleep = 3` (`lock notify`) pour garantir le verrouillage avant suspension. |
| `hyprlock.conf` | Écran de verrouillage. |
| `hyprpaper.conf` | Fond d'écran (syntaxe bloc `wallpaper { ... }`). |
| `scripts/check-dependencies.sh` | Validation des dépendances obligatoires et optionnelles (retourne un code d'erreur non-nul en cas de manque). |

---

## Fonctionnement de la Gestion des Écrans (`monitors.lua`)

1. **Profil matériel (`profiles/default.lua`)** : définit l'écran interne (`internal_monitor`, `internal_mode`, `internal_scale`, `internal_bitdepth`), une liste d'écrans externes connus (`external_monitors`) et une règle de secours (`external_fallback`).
2. **Application déclarative** : `monitors.lua` charge `profiles.default` via `pcall` (avec valeurs de repli si absent) et déclare chaque sortie dans l'ordre avec `hl.monitor(...)`.
3. **Priorité et stabilité** : les écrans externes connus sont déclarés avant la règle wildcard `output = ""`, et les sorties externes utilisent par défaut `bitdepth = 8` pour la fiabilité du lien MST sur dock USB-C.

---

## Diagnostic & Validation

```bash
# Vérifier les dépendances
.config/hypr/scripts/check-dependencies.sh

# Recharger Hyprland et vérifier les erreurs / options dépréciées (0.57+)
hyprctl reload
hyprctl configerrors
hyprctl deprecated-config

# Inspecter les moniteurs reconnus
hyprctl monitors all
```

---

## Documentation Amont (Hyprland 0.56)

- Release Hyprland 0.56 : https://github.com/hyprwm/Hyprland/releases/tag/v0.56.0
- Dispatchers et Binds : https://wiki.hypr.land/Configuring/Basics/Binds/
- API Moniteurs : https://wiki.hypr.land/Configuring/Basics/Monitors/
- Hypridle & Inhibit Sleep : https://wiki.hypr.land/Hypr-Ecosystem/hypridle/
