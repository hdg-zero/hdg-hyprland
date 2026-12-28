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
        get_active_window = function() return seen.active_window end,
        timer = function(callback, options) seen.tick, seen.timer = callback, options; return {} end,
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
    assert(next(seen.rules) == nil and next(seen.handlers) == nil and seen.timer == nil)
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

-- Terminal du compte principal (pid 20) avec un shell (21), sudo (22) puis un processus du compte `uid`.
local function terminal_running(uid)
    return with(AGENT_CONFIG, {
        ["/proc/20/status"] = status(1000),
        ["/proc/20/task/20/children"] = "19 21 ",
        ["/proc/19/status"] = status(1000),
        ["/proc/21/status"] = status(1000),
        ["/proc/21/task/21/children"] = "22 ",
        ["/proc/22/status"] = status(0),
        ["/proc/22/task/22/children"] = "23 ",
        ["/proc/23/status"] = status(uid),
    })
end

-- Marques ajoutées ou retirées pendant l'appel, par exemple "+agent-ws".
local function tags_during(seen, action, ...)
    seen.tagged = {}
    action(...)
    local tags = {}
    for _, item in ipairs(seen.tagged) do table.insert(tags, item.tag) end
    return table.concat(tags, " ")
end

test("un terminal est marqué pendant une session de l'agent, puis démarqué", function()
    local files = terminal_running(1001)
    local children = files["/proc/21/task/21/children"]
    files["/proc/21/task/21/children"] = ""
    local seen = load_module(files)
    local window = { pid = 20, address = "0x1" }
    assert(seen.timer == nil, "aucune minuterie pendant la lecture de la configuration")
    seen.handlers["window.open"](window)
    assert(seen.timer.type == "repeat" and seen.timer.timeout == 1000)
    assert(tags_during(seen, seen.tick) == "", "aucune fenêtre active")

    seen.active_window = window
    assert(tags_during(seen, seen.tick) == "", "avant la session")
    files["/proc/21/task/21/children"] = children
    assert(tags_during(seen, seen.tick) == "+agent-ws", "session ouverte")
    assert(tags_during(seen, seen.tick) == "", "déjà marquée")

    seen.active_window = nil
    files["/proc/21/task/21/children"] = ""
    assert(tags_during(seen, seen.tick) == "-agent-ws", "session fermée, fenêtre inactive")
    assert(tags_during(seen, seen.tick) == "", "déjà démarquée")
    seen.restore()
end)

test("une session trouvée au changement de fenêtre est marquée sans attendre", function()
    local seen = load_module(terminal_running(1001))
    seen.handlers["window.active"](nil)
    assert(tags_during(seen, seen.handlers["window.active"], { pid = 20, address = "0x1" }) == "+agent-ws")
    seen.restore()
end)

test("sudo vers un autre compte que celui de l'agent ne marque pas le terminal", function()
    local seen = load_module(terminal_running(1002))
    assert(tags_during(seen, seen.handlers["window.active"], { pid = 20, address = "0x1" }) == "")
    seen.restore()
end)

test("une fenêtre de l'agent n'est jamais démarquée", function()
    local files = with(AGENT_CONFIG, { ["/proc/11/status"] = status(1001) })
    local seen = load_module(files)
    local window = { pid = 11, address = "0x2" }
    seen.active_window = window
    assert(tags_during(seen, seen.handlers["window.open"], window) == "+agent-ws")
    files["/proc/11/status"] = nil
    assert(tags_during(seen, seen.tick) == "", "processus terminé")
    files["/proc/11/status"] = status(1000)
    assert(tags_during(seen, seen.tick) == "", "PID réattribué au compte principal")
    seen.restore()
end)

test("une fenêtre fermée n'est plus suivie", function()
    local files = terminal_running(1001)
    local seen = load_module(files)
    local window = { pid = 20, address = "0x1" }
    seen.handlers["window.open"](window)
    seen.handlers["window.close"](window)
    files["/proc/21/task/21/children"] = ""
    assert(tags_during(seen, seen.tick) == "")
    seen.restore()
end)

print(count .. " tests réussis")
