return function(programs)
    local MAIN_MOD = "SUPER"
    local WORKSPACE_NAV = {
        prev = "e-1",
        next = "e+1",
        scratchpad_name = "magic",
        scratchpad_target = "special:magic",
    }
    local WINDOW_ACTIONS = {
        toggle = "toggle",
        fullscreen_mode = "fullscreen",
        set = "set",
        unset = "unset",
    }
    local LAYOUT_ACTIONS = {
        toggle_split = "togglesplit",
        swap_split = "swapsplit",
    }
    local MONITOR_DIRECTIONS = {
        left = "l",
        right = "r",
    }
    local DIRECTIONS = {
        left = "left",
        right = "right",
        up = "up",
        down = "down",
    }
    local SCREENSHOT_DIR = "$(xdg-user-dir PICTURES)/Screenshots"

    hl.bind(MAIN_MOD .. " + Q", hl.dsp.exec_cmd("uwsm app -- " .. programs.terminal), { description = "Ouvrir le terminal" })
    hl.bind(MAIN_MOD .. " + C", hl.dsp.window.close(), { description = "Fermer la fenêtre active" })
    hl.bind(MAIN_MOD .. " + E", hl.dsp.exec_cmd("uwsm app -- " .. programs.file_manager), { description = "Ouvrir le gestionnaire de fichiers" })
    hl.bind(MAIN_MOD .. " + N", hl.dsp.exec_cmd("uwsm app -- " .. programs.network_manager), { description = "Ouvrir ou fermer le gestionnaire réseau" })
    hl.bind(MAIN_MOD .. " + SHIFT + B", hl.dsp.exec_cmd("uwsm app -- " .. programs.bluetooth_manager), { description = "Ouvrir ou fermer le gestionnaire Bluetooth" })
    hl.bind(MAIN_MOD .. " + D", hl.dsp.exec_cmd("uwsm app -- " .. programs.storage_manager), { description = "Ouvrir le gestionnaire de stockage" })
    hl.bind(MAIN_MOD .. " + V", hl.dsp.window.float({ action = WINDOW_ACTIONS.toggle }), { description = "Basculer la fenêtre en flottant" })
    hl.bind(MAIN_MOD .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = WINDOW_ACTIONS.fullscreen_mode, action = WINDOW_ACTIONS.toggle }), {
        description = "Basculer le plein écran",
    })
    hl.bind(MAIN_MOD .. " + SPACE", hl.dsp.global("quickshell:launcher"), { description = "Ouvrir le lanceur d'applications" })
    hl.bind(MAIN_MOD .. " + P", hl.dsp.window.pseudo(), { description = "Basculer le pseudo-tiling" })
    hl.bind(MAIN_MOD .. " + J", hl.dsp.layout(LAYOUT_ACTIONS.toggle_split), { description = "Basculer l'orientation du split" })
    hl.bind(MAIN_MOD .. " + SHIFT + J", hl.dsp.layout(LAYOUT_ACTIONS.swap_split), { description = "Permuter les fenêtres du split" })
    hl.bind(MAIN_MOD .. " + B", hl.dsp.exec_cmd(programs.bitwarden), { description = "Ouvrir Bitwarden" })
    hl.bind(MAIN_MOD .. " + R", hl.dsp.exec_cmd(programs.mullvad), { description = "Ouvrir Mullvad" })
    if programs.agent_terminal then
        hl.bind(MAIN_MOD .. " + A", hl.dsp.exec_cmd(programs.agent_terminal), { description = "Ouvrir le terminal de l'agent IA" })
    end

    hl.bind(MAIN_MOD .. " + " .. DIRECTIONS.left, hl.dsp.focus({ direction = DIRECTIONS.left }), { description = "Focus fenêtre gauche" })
    hl.bind(MAIN_MOD .. " + " .. DIRECTIONS.right, hl.dsp.focus({ direction = DIRECTIONS.right }), { description = "Focus fenêtre droite" })
    hl.bind(MAIN_MOD .. " + " .. DIRECTIONS.up, hl.dsp.focus({ direction = DIRECTIONS.up }), { description = "Focus fenêtre haut" })
    hl.bind(MAIN_MOD .. " + " .. DIRECTIONS.down, hl.dsp.focus({ direction = DIRECTIONS.down }), { description = "Focus fenêtre bas" })

    hl.bind(MAIN_MOD .. " + CTRL + " .. DIRECTIONS.left, hl.dsp.focus({ monitor = MONITOR_DIRECTIONS.left }), { description = "Focus écran gauche" })
    hl.bind(MAIN_MOD .. " + CTRL + " .. DIRECTIONS.right, hl.dsp.focus({ monitor = MONITOR_DIRECTIONS.right }), { description = "Focus écran droite" })

    hl.bind(MAIN_MOD .. " + SHIFT + " .. DIRECTIONS.left, hl.dsp.focus({ workspace = WORKSPACE_NAV.prev }), { description = "Workspace précédent" })
    hl.bind(MAIN_MOD .. " + SHIFT + " .. DIRECTIONS.right, hl.dsp.focus({ workspace = WORKSPACE_NAV.next }), { description = "Workspace suivant" })

    -- Double liaison AZERTY (fr) + QWERTY (us) : évite code:10..19 touché par le bug
    -- Hyprland Lua #14819 (NoSymbol déclenché par les touches non mappées).
    local workspace_keys = {
        { keys = { "ampersand", "1" }, workspace = 1 },
        { keys = { "eacute", "2" }, workspace = 2 },
        { keys = { "quotedbl", "3" }, workspace = 3 },
        { keys = { "apostrophe", "4" }, workspace = 4 },
        { keys = { "parenleft", "5" }, workspace = 5 },
        { keys = { "minus", "6" }, workspace = 6 },
        { keys = { "egrave", "7" }, workspace = 7 },
        { keys = { "underscore", "8" }, workspace = 8 },
        { keys = { "ccedilla", "9" }, workspace = 9 },
        { keys = { "agrave", "0" }, workspace = 10 },
    }

    for _, item in ipairs(workspace_keys) do
        for _, key in ipairs(item.keys) do
            hl.bind(MAIN_MOD .. " + " .. key, hl.dsp.focus({ workspace = item.workspace }), {
                description = "Aller au workspace " .. item.workspace,
            })
            hl.bind(MAIN_MOD .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = item.workspace }), {
                description = "Déplacer la fenêtre au workspace " .. item.workspace,
            })
        end
    end

    hl.bind(MAIN_MOD .. " + S", hl.dsp.workspace.toggle_special(WORKSPACE_NAV.scratchpad_name), { description = "Basculer le scratchpad" })
    hl.bind(MAIN_MOD .. " + SHIFT + S", hl.dsp.window.move({ workspace = WORKSPACE_NAV.scratchpad_target }), {
        description = "Déplacer la fenêtre au scratchpad",
    })

    hl.bind(MAIN_MOD .. " + mouse_down", hl.dsp.focus({ workspace = WORKSPACE_NAV.next }), { description = "Workspace suivant via molette" })
    hl.bind(MAIN_MOD .. " + mouse_up", hl.dsp.focus({ workspace = WORKSPACE_NAV.prev }), { description = "Workspace précédent via molette" })

    hl.bind(MAIN_MOD .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Déplacer une fenêtre à la souris" })
    hl.bind(MAIN_MOD .. " + Control_L", hl.dsp.window.drag(), { mouse = true, description = "Déplacer une fenêtre au touchpad" })
    hl.bind(MAIN_MOD .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Redimensionner une fenêtre à la souris" })
    hl.bind(MAIN_MOD .. " + ALT_L", hl.dsp.window.resize(), { mouse = true, description = "Redimensionner une fenêtre au touchpad" })

    hl.bind(MAIN_MOD .. " + ALT + " .. DIRECTIONS.left, hl.dsp.window.resize({ x = -20, y = 0 }), { repeating = true, description = "Redimensionner fenêtre vers la gauche" })
    hl.bind(MAIN_MOD .. " + ALT + " .. DIRECTIONS.right, hl.dsp.window.resize({ x = 20, y = 0 }), { repeating = true, description = "Redimensionner fenêtre vers la droite" })
    hl.bind(MAIN_MOD .. " + ALT + " .. DIRECTIONS.up, hl.dsp.window.resize({ x = 0, y = -20 }), { repeating = true, description = "Redimensionner fenêtre vers le haut" })
    hl.bind(MAIN_MOD .. " + ALT + " .. DIRECTIONS.down, hl.dsp.window.resize({ x = 0, y = 20 }), { repeating = true, description = "Redimensionner fenêtre vers le bas" })

    -- hdg-audio plutôt que wpctl, qui donne le même volume à tous les canaux et efface la balance.
    hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("hdg-audio volume sortie +5"), {
        locked = true,
        repeating = true,
        description = "Augmenter le volume (max 150%)",
    })
    hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("hdg-audio volume sortie -5"), {
        locked = true,
        repeating = true,
        description = "Baisser le volume",
    })
    hl.bind("XF86AudioMute", hl.dsp.exec_cmd("hdg-audio mute sortie"), {
        locked = true,
        description = "Couper/rétablir la sortie audio",
    })
    hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("hdg-audio mute micro"), {
        locked = true,
        description = "Couper/rétablir le micro",
    })
    hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 10%+"), {
        locked = true,
        repeating = true,
        description = "Augmenter la luminosité",
    })
    hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%- -n 1%"), {
        locked = true,
        repeating = true,
        description = "Baisser la luminosité",
    })

    hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media suivant" })
    hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Pause media" })
    hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Lecture/pause media" })
    hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media précédent" })

    hl.bind(MAIN_MOD .. " + SHIFT + l", hl.dsp.exec_cmd("loginctl lock-session"), { description = "Verrouiller la session" })

    hl.bind(MAIN_MOD .. " + i", hl.dsp.exec_cmd('mkdir -p "' .. SCREENSHOT_DIR .. '" && uwsm app -- hyprshot -m output -o "' .. SCREENSHOT_DIR .. '"'), {
        description = "Capture écran de la sortie",
    })
    hl.bind(MAIN_MOD .. " + y", hl.dsp.exec_cmd('mkdir -p "' .. SCREENSHOT_DIR .. '" && uwsm app -- hyprshot -m window -o "' .. SCREENSHOT_DIR .. '"'), {
        description = "Capture écran de la fenêtre",
    })
    hl.bind(MAIN_MOD .. " + u", hl.dsp.exec_cmd('mkdir -p "' .. SCREENSHOT_DIR .. '" && uwsm app -- hyprshot -m region -o "' .. SCREENSHOT_DIR .. '"'), {
        description = "Capture écran d'une région",
    })

    hl.bind(MAIN_MOD .. " + f", hl.dsp.global("quickshell:notifications"), {
        description = "Basculer le centre de contrôle et notifications",
    })

    hl.bind(MAIN_MOD .. " + SHIFT + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), {
        locked = true,
        description = "Basculer le layout clavier",
    })

    hl.bind(MAIN_MOD .. " + SHIFT + C", hl.dsp.global("quickshell:caffeine"), {
        description = "Basculer le mode caféine (anti-sommeil)",
    })

    -- Gestes touchpad natifs Hyprland (bascule instantanée sans effet slide 1:1)
    hl.gesture({
        fingers = 3,
        direction = DIRECTIONS.left,
        action = function()
            hl.dispatch(hl.dsp.focus({ workspace = WORKSPACE_NAV.next }))
        end,
    })
    hl.gesture({
        fingers = 3,
        direction = DIRECTIONS.right,
        action = function()
            hl.dispatch(hl.dsp.focus({ workspace = WORKSPACE_NAV.prev }))
        end,
    })
    hl.gesture({
        fingers = 3,
        direction = DIRECTIONS.up,
        action = function()
            hl.dispatch(hl.dsp.window.fullscreen({ mode = WINDOW_ACTIONS.fullscreen_mode, action = WINDOW_ACTIONS.set }))
        end,
    })
    hl.gesture({
        fingers = 3,
        direction = DIRECTIONS.down,
        action = function()
            hl.dispatch(hl.dsp.window.fullscreen({ mode = WINDOW_ACTIONS.fullscreen_mode, action = WINDOW_ACTIONS.unset }))
        end,
    })
    hl.gesture({
        fingers = 4,
        direction = DIRECTIONS.up,
        action = function()
            hl.dispatch(hl.dsp.exec_cmd("uwsm app -- " .. programs.terminal))
        end,
    })
    hl.gesture({
        fingers = 4,
        direction = DIRECTIONS.down,
        action = function()
            hl.dispatch(hl.dsp.window.close())
        end,
    })
end
