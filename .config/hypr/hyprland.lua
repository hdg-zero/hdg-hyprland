---@diagnostic disable: undefined-global
-- Point d'entrée principal de la configuration Hyprland 0.56 sous UWSM

local programs = require("programs")
require("binds")(programs)
require("monitors")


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
            range = 4,
            render_power = 3,
            color = "rgba(1a1a1aee)",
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
    master = {
        new_status = "master",
    },
    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo = true,
        vrr = 1,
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
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 } } })
hl.curve("linear", { type = "bezier", points = { { 0, 0 }, { 1, 1 } } })
hl.curve("almostLinear", { type = "bezier", points = { { 0.5, 0.5 }, { 0.75, 1.0 } } })
hl.curve("quick", { type = "bezier", points = { { 0.15, 0 }, { 0.1, 1 } } })

hl.animation({ leaf = "global", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "border", enabled = true, speed = 5.39, bezier = "easeOutQuint" })
hl.animation({ leaf = "windows", enabled = true, speed = 4.79, bezier = "easeOutQuint" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 4.1, bezier = "easeOutQuint", style = "popin 87%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.49, bezier = "linear", style = "popin 87%" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.73, bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.46, bezier = "almostLinear" })
hl.animation({ leaf = "fade", enabled = true, speed = 3.03, bezier = "quick" })
hl.animation({ leaf = "layers", enabled = true, speed = 3.81, bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 4, bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.5, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.79, bezier = "almostLinear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.39, bezier = "almostLinear" })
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

-- Surfaces Quickshell (barre qs-bar, lanceur qs-launcher, panneau qs-panel, toasts qs-toast).
-- ignore_alpha 0.4 : le verre (64 % d'opacité) est flouté, mais pas les coins
-- transparents ni le voile de 36 % derrière le panneau et le lanceur.
-- blur_popups : les popups de la barre sont des popups Wayland, pas des calques.
hl.layer_rule({
    name = "quickshell-blur",
    match = { namespace = "qs-.*" },
    blur = true,
    blur_popups = true,
    ignore_alpha = 0.4,
})
