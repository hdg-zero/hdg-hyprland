local programs = {
    terminal = "kitty",
    file_manager = "hdg-files -w",
    network_manager = "hdg-nm ui --toggle",
    bluetooth_manager = "hdg-bluetooth ui --toggle",
    storage_manager = "hdg-disk-gui",
    bitwarden = "command -v bitwarden-desktop >/dev/null 2>&1 && uwsm app -- bitwarden-desktop || notify-send -a Hyprland 'Dépendance manquante' 'bitwarden-desktop est introuvable'",
    mullvad = "command -v mullvad-vpn >/dev/null 2>&1 && uwsm app -- mullvad-vpn || notify-send -a Hyprland 'Dépendance manquante' 'mullvad-vpn est introuvable'",
}

-- Les démons persistants sont lancés en services systemd utilisateur (`uwsm app -t service --`)
-- plutôt qu'en scopes transitoires pour le suivi et le cycle de vie sous UWSM.
-- hypridle, hyprpaper, hyprpolkitagent et l'agent d'appairage hdg-bluetooth-agent ont leur propre
-- unité, activée à l'installation (install/steps/03-services.sh).
local autostart_commands = {
    { check = "command -v quickshell >/dev/null 2>&1", name = "quickshell", command = "uwsm app -t service -- quickshell --no-duplicate" },
    { check = "command -v hyprsunset >/dev/null 2>&1", name = "hyprsunset", command = "uwsm app -t service -- hyprsunset", optional = true },
    -- Monte les clés USB dès leur branchement : hdg-files et hdg-disk ne montent qu'à la demande.
    { check = "command -v udiskie >/dev/null 2>&1", name = "udiskie", command = "uwsm app -t service -- udiskie", optional = true },
    {
        check = "command -v wl-paste >/dev/null 2>&1 && command -v cliphist >/dev/null 2>&1",
        name = "wl-paste / cliphist",
        -- L'historique repart vide à chaque session : il peut contenir des mots de passe.
        command = "cliphist wipe; uwsm app -t service -u wl-paste-text.service -- wl-paste --type text --watch cliphist store & uwsm app -t service -u wl-paste-image.service -- wl-paste --type image --watch cliphist store",
    },
}

hl.on("hyprland.start", function()
    for _, entry in ipairs(autostart_commands) do
        local command
        if entry.optional then
            command = entry.check .. " && " .. entry.command
        else
            -- Journalisation immédiate + notification différée pour laisser le temps à Quickshell d'enregistrer D-Bus.
            command = "if "
                .. entry.check
                .. "; then "
                .. entry.command
                .. "; else command -v logger >/dev/null 2>&1 && logger -t hyprland-autostart 'Dépendance manquante : "
                .. entry.name
                .. "'; (sleep 2; notify-send -a Hyprland 'Dépendance manquante' '"
                .. entry.name
                .. " est introuvable') >/dev/null 2>&1 & fi"
        end

        hl.exec_cmd(command)
    end
end)

return programs
