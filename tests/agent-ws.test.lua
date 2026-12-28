-- Module .config/hypr/agent-ws.lua, avec un faux système de fichiers et un faux `hl`.
-- Lancer depuis la racine du dépôt : lua5.4 tests/agent-ws.test.lua

package.path = ".config/hypr/?.lua;" .. package.path

local CONFIG = "/etc/agent-ia-env.conf"
local AGENT_CONFIG = { [CONFIG] = 'AGENT_USER="agent"\nAGENT_UID="1001"\n' }
local TAG_AND_CLASS = { ["agent-windows"] = "agent-ws", ["agent-terminal"] = "^agent-ws$" }

local function status(uid)
    return "Name:\tapp\nPid:\t1\nUid:\t" .. uid .. "\t0\t0\t0\nGid:\t5\t5\t5\t5\n"
end

-- Charge le module dans un environnement neuf et retourne ce qu'il a déclaré.
local function load_module(files, windows)
    files["/proc/self/status"] = status(1000)
    local seen = { rules = {}, handlers = {}, tagged = {} }

    local real_open = io.open
    io.open = function(path) -- luacheck: ignore 122
        local text = files[path]
        return text and { read = function() return text end, close = function() end }
    end
    _G.hl = {
        window_rule = function(rule) seen.rules[rule.name] = rule end,
        on = function(event, handler) seen.handlers[event] = handler end,
        get_windows = function() return windows or {} end,
        dispatch = function(action) table.insert(seen.tagged, action) end,
        dsp = { window = { tag = function(args) return args end } },
    }
    package.loaded["agent-ws"] = nil
    seen.module = require("agent-ws")
    seen.module.mark_windows()
    seen.restore = function() io.open = real_open end -- luacheck: ignore 122
    return seen
end

local count = 0
local function test(name, run)
    run()
    count = count + 1
    print("ok - " .. name)
end

local function with(base, extra)
    local files = {}
    for path, text in pairs(base) do files[path] = text end
    for path, text in pairs(extra) do files[path] = text end
    return files
end

test("sans agent-ws : ni commande, ni règle, ni écouteur", function()
    local seen = load_module({})
    seen.restore()
    assert(seen.module.terminal == nil)
    assert(next(seen.rules) == nil and next(seen.handlers) == nil)
end)

test("configuration sans AGENT_UID exploitable : ni règle, ni écouteur", function()
    for _, text in ipairs({ "", 'AGENT_UID=""\n', '#AGENT_UID="1001"\n', 'OLD_AGENT_UID="1001"\n' }) do
        local seen = load_module({ [CONFIG] = text })
        seen.restore()
        assert(next(seen.rules) == nil and next(seen.handlers) == nil, text)
    end
end)

test("la commande est détectée dans /usr/bin et /usr/local/bin", function()
    for _, path in ipairs({ "/usr/bin/agent-ws", "/usr/local/bin/agent-ws" }) do
        local seen = load_module({ [path] = "" })
        seen.restore()
        assert(seen.module.terminal:find("launch-app.sh agent-ws terminal", 1, true), path)
    end
end)

test("les deux règles donnent la même bordure, fenêtre active ou non", function()
    local seen = load_module(with(AGENT_CONFIG, {}))
    seen.restore()
    for name, value in pairs(TAG_AND_CLASS) do
        local rule = seen.rules[name]
        assert((rule.match.tag or rule.match.class) == value, name)
        assert(rule.border_size == 3 and rule.border_color == "rgb(e2bd8f) rgb(e2bd8f)", name)
    end
end)

test("seules les fenêtres d'un autre compte sont marquées", function()
    local seen = load_module(with(AGENT_CONFIG, {
        ["/proc/10/status"] = status(1000),
        ["/proc/11/status"] = status(1001),
        ["/proc/12/status"] = status(165536),
        ["/proc/13/status"] = status(0),
    }))
    local expected = {
        { pid = 10, tagged = false, why = "compte principal" },
        { pid = 11, tagged = true, why = "compte de l'agent" },
        { pid = 12, tagged = true, why = "autre compte du conteneur" },
        { pid = 13, tagged = false, why = "root de l'hôte" },
        { pid = 14, tagged = true, why = "processus terminé" },
        { pid = 14, xwayland = true, tagged = false, why = "PID déclaré par une application X11" },
    }
    for _, window in ipairs(expected) do
        seen.tagged = {}
        seen.handlers["window.open"](window)
        assert((#seen.tagged == 1) == window.tagged, window.why)
        if window.tagged then
            assert(seen.tagged[1].tag == "+agent-ws" and seen.tagged[1].window == window, window.why)
        end
    end
    seen.restore()
end)

test("une relecture de la configuration marque les fenêtres déjà ouvertes", function()
    local files = with(AGENT_CONFIG, { ["/proc/10/status"] = status(1000), ["/proc/11/status"] = status(1001) })
    local seen = load_module(files, { { pid = 10 }, { pid = 11 } })
    seen.handlers["config.reloaded"]()
    seen.restore()
    assert(#seen.tagged == 1 and seen.tagged[1].window.pid == 11)
end)

print(count .. " tests réussis")
