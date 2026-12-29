---@diagnostic disable: undefined-global
-- Point d'entrée principal de la configuration Hyprland 0.57 sous UWSM

local programs = require("programs")
require("binds")(programs)
require("monitors")
require("agent-ws").mark_windows()

hl.config({
    general = {
        gaps_in = 0,
        gaps_out = 0,
        border_size = 0,
        resize_on_border = false,
        allow_tearing = false,
        layout = "dwindle",
    },
    decoration = {
        rounding = 10,
        active_opacity = 1.0,
        inactive_opacity = 1.0,
        shadow = {
            enabled = false,
        },
        -- Verre noir : le flou ne sert qu'aux surfaces Quickshell (règles de calque plus bas),
        -- toutes les fenêtres en sont exclues (règle « no-blur-windows »).
        -- Le thème Noir mat du shell le coupe à chaud via hyprctl eval.
        blur = {
            enabled = true,
            -- Flou fort : size 12 × 4 passes efface les détails du fond sous le verre.
            size = 12,
            passes = 4,
            noise = 0.012,
            contrast = 0.85,
            brightness = 0.8,
            vibrancy = 0.18,
            new_optimizations = true,
            xray = false,
            popups = false,
        },
    },
    animations = {
        enabled = true,
    },
    dwindle = {
        preserve_split = true,
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        -- Masque aussi la phrase aléatoire affichée sur le fond d'écran (logo ≠ splash).
        disable_splash_rendering = true,
        -- VRR uniquement en plein écran pour éviter le flicker OLED sur le bureau.
        vrr = 2,
    },
    -- Hyprland 0.57 bascule l'écran en HDR quand une appli plein écran le demande
    -- (Chromium/Helium, mpv) : le modeset provoque un flash blanc sur l'OLED interne.
    -- HDR automatique coupé ; à revérifier à chaque mise à jour de Hyprland.
    -- https://github.com/hyprwm/Hyprland/discussions/16756
    render = {
        cm_auto_hdr = 0,
    },
    input = {
        kb_layout = "fr,us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        sensitivity = 0,
        touchpad = {
            natural_scroll = true,
            scroll_factor = 0.7,
        },
    },
    xwayland = {
        force_zero_scaling = true,
    },
})

hl.curve("easeOutQuint", { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = false })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
-- Quickshell anime déjà ses propres surfaces en QtQuick : on évite la double animation de calques.
hl.animation({ leaf = "layers", enabled = false })
hl.animation({ leaf = "workspaces", enabled = false })
hl.animation({ leaf = "workspacesIn", enabled = false })
hl.animation({ leaf = "workspacesOut", enabled = false })

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

-- Flou réservé au shell : aucune fenêtre n'est floutée, même translucide (kitty compris).
hl.window_rule({
    name = "no-blur-windows",
    match = { class = ".*" },
    no_blur = true,
})

hl.window_rule({
    name = "float-system-utilities",
    match = {
        class = "^(hdg-audio|hdg-nm|hdg-bluetooth|hdg-share|io\\.github\\.hdg_zero\\.Files\\.Portal|xdg-desktop-portal-gtk)$",
    },
    float = true,
    center = true,
})

hl.window_rule({
    name = "no-screenshare-passwords",
    match = { class = "^(Bitwarden|bitwarden-desktop|org\\.keepassxc\\.KeePassXC)$" },
    no_screen_share = true,
})

hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^(Picture-in-Picture|Incrustation vidéo)$" },
    float = true,
    pin = true,
})

-- Navigateurs et mpv bloquent déjà la veille pendant la lecture : la règle ne vise que les
-- lecteurs et les jeux, pour qu'un terminal en plein écran n'empêche pas le verrouillage.
hl.window_rule({
    name = "idle-inhibit-fullscreen",
    match = { class = "^(vlc|org\\.videolan\\.VLC|gamescope|steam_app_.*)$" },
    idle_inhibit = "fullscreen",
})

-- Surfaces Quickshell :
-- - qs-bar est opaque (#000000) : pas de flou derrière la barre, uniquement blur_popups pour ses popups.
-- - qs-(launcher|panel|toast|osd) : flou Verre noir avec ignore_alpha 0.4 pour préserver coins et voile 36 %.
hl.layer_rule({
    name = "quickshell-bar-popups",
    match = { namespace = "^qs-bar$" },
    blur = false,
    blur_popups = true,
    ignore_alpha = 0.4,
    no_anim = true,
})

hl.layer_rule({
    name = "quickshell-glass-layers",
    match = { namespace = "^qs-(launcher|panel|toast|osd)$" },
    blur = true,
    ignore_alpha = 0.4,
    no_anim = true,
})
