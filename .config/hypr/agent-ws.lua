-- Intégration facultative d'agent-ws (https://github.com/hdg-zero/agent-ws) : sans lui, ce module ne
-- déclare rien.

local launch = require("launch")

local CONFIG = "/etc/agent-ia-env.conf"
local COMMANDS = { "/usr/bin/agent-ws", "/usr/local/bin/agent-ws" }
local TAG = "agent-ws"

local function read_file(path)
    local file = io.open(path)
    if not file then
        return nil
    end
    local text = file:read("a")
    file:close()
    return text
end

local function is_installed()
    for _, path in ipairs(COMMANDS) do
        local file = io.open(path)
        if file then
            file:close()
            return true
        end
    end
    return false
end

-- UID réel du processus, nil s'il est terminé ou masqué.
local function owner_uid(pid)
    local status = read_file("/proc/" .. pid .. "/status")
    return status and tonumber(status:match("\nUid:%s+(%d+)"))
end

local M = {}

-- Le paquet peut être installé sans que le compte de l'agent existe : le terminal se fermerait alors
-- sans rien afficher.
M.terminal = is_installed()
        and ("if [ -r " .. CONFIG .. " ]; then " .. launch("agent-ws terminal") .. "; "
            .. "else notify-send -a Hyprland 'agent-ws' 'Lancer « agent-ws setup » dans un terminal pour créer le compte de l’agent'; fi")
    or nil

-- Entoure les fenêtres de l'agent, qui pourraient imiter une demande de mot de passe. Hyprland 0.57 n'a
-- pas de règle sur le contexte de sécurité : le propriétaire du processus est la seule information que
-- l'application ne choisit pas.
function M.mark_windows()
    local config = read_file(CONFIG)
    if not (config and ("\n" .. config):match('\nAGENT_UID="?%d+"?')) then
        return
    end

    -- Deux couleurs, fenêtre active puis inactive : avec une seule, la bordure inactive reste grise.
    local border_color = "rgb(e2bd8f) rgb(e2bd8f)"
    hl.window_rule({ name = "agent-windows", match = { tag = TAG }, border_size = 3, border_color = border_color })
    -- Ce terminal appartient à l'utilisateur principal, seule sa classe le distingue.
    hl.window_rule({ name = "agent-terminal", match = { class = "^agent-ws$" }, border_size = 3, border_color = border_color })

    local own_uid = owner_uid("self")

    -- Tout compte autre que le sien et root, plutôt que AGENT_UID seul : root dans le conteneur a un UID
    -- subordonné sur l'hôte. Un propriétaire introuvable compte aussi, car il suffit de transmettre sa
    -- connexion à un autre processus puis de se terminer. Exception pour X11, où le PID est déclaré par
    -- l'application et où l'agent n'a pas accès.
    local function is_foreign(window)
        local uid = owner_uid(window.pid)
        if not uid then
            return not window.xwayland
        end
        return uid ~= own_uid and uid ~= 0
    end

    local function mark(window)
        if is_foreign(window) then
            hl.dispatch(hl.dsp.window.tag({ tag = "+" .. TAG, window = window }))
        end
    end

    hl.on("window.open", mark)
    -- Fenêtres déjà ouvertes quand la configuration est relue, par exemple juste après agent-ws setup.
    hl.on("config.reloaded", function()
        for _, window in ipairs(hl.get_windows()) do
            mark(window)
        end
    end)
end

return M
