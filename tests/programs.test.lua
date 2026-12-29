-- Module .config/hypr/programs.lua : commandes lancées par les raccourcis, avec de faux programmes.
-- Lancer depuis la racine du dépôt : lua5.4 tests/programs.test.lua

package.path = ".config/hypr/?.lua;" .. package.path

_G.hl = { on = function() end }
local programs = require("programs")

local OPTIONAL = {
    file_manager = { "hdg-files", "hdg-files -w" },
    network_manager = { "hdg-nm", "hdg-nm ui --toggle" },
    bluetooth_manager = { "hdg-bluetooth", "hdg-bluetooth ui --toggle" },
    storage_manager = { "hdg-disk", "hdg-disk ui --toggle" },
    share_manager = { "hdg-share", "hdg-share ui --toggle" },
    bitwarden = { "bitwarden-desktop", "bitwarden-desktop" },
    mullvad = { "mullvad-vpn", "mullvad-vpn" },
}

-- Exécute la commande avec un PATH réduit à de faux programmes, et retourne ce qu'ils ont affiché.
-- `bin` sert aussi de $HOME, où .config mène au dépôt.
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
    assert(os.execute("ln -s \"$PWD/.config\" " .. bin .. "/.config && ln -s \"$(command -v bash)\" /usr/bin/env " .. bin))
    fake("systemd-run", [[
for arg; do shift; case $arg in --unit=*) echo "$arg" ;; --) break ;; esac; done
echo "lancé : $*"; exit ]] .. (exit_code or 0))
    fake("notify-send", 'echo "notification : $4"')
    if installed then
        fake(installed, "")
    end
    local pipe = assert(io.popen("HOME=" .. bin .. " PATH=" .. bin .. " /bin/sh <<'FIN'\n" .. command .. "\nFIN"))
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
        local unit, launched = run(programs[key], expected[1]):match("^%-%-unit=(%S+)\n(.*)$")
        assert(launched == "lancé : " .. expected[2] .. "\n", key)
        -- Forme lue par les portails pour identifier l'application.
        local app_id = expected[1]:gsub("-", "\\x2d")
        assert(unit:sub(1, #app_id + 14) == "app-Hyprland-" .. app_id .. "-", unit)
        assert(unit:sub(#app_id + 15):match("^%x%x%x%x%x%x%x%x%.scope$"), unit)
    end
end)

test("un programme absent est signalé", function()
    for key, expected in pairs(OPTIONAL) do
        assert(run(programs[key]) == "notification : " .. expected[1] .. " est introuvable\n", key)
    end
end)

test("un programme qui se termine en erreur n'est pas annoncé comme absent", function()
    assert(run(programs.bitwarden, "bitwarden-desktop", 1):find("lancé : bitwarden%-desktop\n$"))
end)

test("--need signale le programme voulu, pas le terminal qui l'ouvre", function()
    local command = "~/.config/hypr/scripts/launch-app.sh --need btop kitty -e btop"
    assert(run(command, "kitty") == "notification : btop est introuvable\n")
end)

print(count .. " tests réussis")
