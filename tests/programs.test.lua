-- Module .config/hypr/programs.lua : commandes lancées par les raccourcis, avec de faux programmes.
-- Lancer depuis la racine du dépôt : lua5.4 tests/programs.test.lua

package.path = ".config/hypr/?.lua;" .. package.path

_G.hl = { on = function() end }
local programs = require("programs")

local OPTIONAL = {
    file_manager = { "hdg-files", "hdg-files -w" },
    network_manager = { "hdg-nm", "hdg-nm ui --toggle" },
    bluetooth_manager = { "hdg-bluetooth", "hdg-bluetooth ui --toggle" },
    storage_manager = { "hdg-disk-gui", "hdg-disk-gui" },
    bitwarden = { "bitwarden-desktop", "bitwarden-desktop" },
    mullvad = { "mullvad-vpn", "mullvad-vpn" },
}

-- Exécute la commande avec un PATH réduit à de faux programmes, et retourne ce qu'ils ont affiché.
local function run(command, installed, exit_code)
    local bin = os.tmpname()
    os.remove(bin)
    assert(os.execute("mkdir " .. bin))
    local function fake(name, body)
        local file = assert(io.open(bin .. "/" .. name, "w"))
        file:write("#!/bin/sh\n" .. body .. "\n")
        file:close()
        assert(os.execute("chmod +x " .. bin .. "/" .. name))
    end
    fake("uwsm", 'shift 2; echo "lancé : $*"; exit ' .. (exit_code or 0))
    fake("notify-send", 'echo "notification : $4"')
    if installed then
        fake(installed, "")
    end
    local pipe = assert(io.popen("PATH=" .. bin .. " /bin/sh <<'FIN'\n" .. command .. "\nFIN"))
    local output = pipe:read("a")
    pipe:close()
    os.execute("rm -r " .. bin)
    return output
end

local count = 0
local function test(name, body)
    body()
    count = count + 1
    print("ok - " .. name)
end

test("chaque programme installé est lancé avec ses arguments", function()
    for key, expected in pairs(OPTIONAL) do
        assert(run(programs[key], expected[1]) == "lancé : " .. expected[2] .. "\n", key)
    end
end)

test("un programme absent est signalé", function()
    for key, expected in pairs(OPTIONAL) do
        assert(run(programs[key]) == "notification : " .. expected[1] .. " est introuvable\n", key)
    end
end)

test("un programme qui se termine en erreur n'est pas annoncé comme absent", function()
    assert(run(programs.bitwarden, "bitwarden-desktop", 1) == "lancé : bitwarden-desktop\n")
end)

print(count .. " tests réussis")
