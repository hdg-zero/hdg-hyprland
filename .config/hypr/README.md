# Configuration Hyprland (0.57+)

Ce dossier `~/.config/hypr` contient la configuration principale de la session Hyprland en Lua.

---

## État & Architecture

- **Date de mise à jour** : Décembre 2026
- **Version cible** : Hyprland `>= 0.57.0` (Lua provider natif)
- **Session** : `hyprland-uwsm`

### Structure des Fichiers

| Fichier / Dossier | Rôle |
| --- | --- |
| `hyprland.lua` | Configuration principale Lua : options (`vrr = 2`, `disable_splash_rendering = true`), courbes, animations, règles de confidentialité/confort (`no_screen_share`, `picture-in-picture`, `idle_inhibit`), utilitaires flottants et calques Quickshell scindés (`qs-bar` vs `qs-(launcher\|panel\|toast\|osd)`). |
| `monitors.lua` | Configuration déclarative des écrans : charge `profiles/local.lua` en priorité, puis `profiles/default.lua` (générique multi-PC). |
| `profiles/default.lua` | Profil d'écrans générique sûr pour n'importe quel PC (`preferred`, `auto`, 8 bits). |
| `profiles/local.lua.example` | Modèle de profil matériel local à copier vers `profiles/local.lua` (ignoré par Git). |
| `programs.lua` | Applications par défaut et autostart UWSM en services utilisateur (`uwsm app -t service --`). `hypridle`, `hyprpaper` et `hyprpolkitagent` utilisent leur propre unité systemd (`systemctl --user enable hypridle.service hyprpaper.service`). |
| `binds.lua` | Raccourcis clavier/souris (`hl.bind`, `hl.dsp.*`), double liaison bureaux `fr`/`us`, plein écran/split/multi-écrans, raccourcis du shell par le protocole Hyprland (`hl.dsp.global("quickshell:…")`, sans processus) et gestes touchpad natifs (`hl.gesture`). |
| `agent-ws.lua` | Intégration facultative d'[agent-ws](https://github.com/hdg-zero/agent-ws) : commande de <kbd>SUPER</kbd> + <kbd>A</kbd> si `agent-ws` est installé, bordure des fenêtres de l'agent si `/etc/agent-ia-env.conf` est lisible. Sans agent-ws, ne déclare rien. |
| `hypridle.conf` | Gestionnaire d'inactivité avec `inhibit_sleep = 3` (`lock notify`) pour garantir le verrouillage avant suspension ; purge l'historique `cliphist` au verrouillage. |
| `hyprlock.conf` | Écran de verrouillage (`path = screenshot`, horloge native `$TIME`, indicateur `$LAYOUT`). |
| `hyprpaper.conf` | Fond d'écran par défaut (`vn-ardoise.jpg`, `splash = false`, syntaxe bloc `wallpaper { ... }`). |
| `scripts/idle-dim.sh` | Atténuation de l'écran à 10 % pendant l'inactivité (`dim`) et rétablissement (`restore`), sans effet si aucune atténuation n'est en cours. |
| `scripts/caffeine.sh` | Repli du mode Caféine hors de Quickshell (`systemd-inhibit`). |
| `scripts/check-dependencies.sh` | Validation des dépendances obligatoires et optionnelles (retourne un code d'erreur non-nul en cas de manque). |
| `../uwsm/env*` | Variables d'environnement de session Wayland (`XCURSOR_SIZE`, `HYPRCURSOR_SIZE`, `QT_QPA_PLATFORM`, `ELECTRON_OZONE_PLATFORM_HINT`). |

---

## Fonctionnement de la Gestion des Écrans (`monitors.lua`)

1. **Profil matériel (`profiles/local.lua` > `profiles/default.lua`)** : `default.lua` reste générique pour tout PC. Pour configurer un écran interne ou des moniteurs externes précis, copiez `profiles/local.lua.example` vers `profiles/local.lua` (ignoré par Git) et adaptez selon `hyprctl monitors all`.
2. **Application déclarative** : `monitors.lua` charge `profiles.local` puis `profiles.default` via `pcall` (avec valeurs de repli intégrées si absents) et déclare chaque sortie dans l'ordre avec `hl.monitor(...)`.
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

## Documentation Amont (Hyprland 0.57)

- Versions de Hyprland : https://github.com/hyprwm/Hyprland/releases
- Dispatchers et Binds : https://wiki.hypr.land/Configuring/Basics/Binds/
- API Moniteurs : https://wiki.hypr.land/Configuring/Basics/Monitors/
- Hypridle & Inhibit Sleep : https://wiki.hypr.land/Hypr-Ecosystem/hypridle/
