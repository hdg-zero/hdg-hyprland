local programs = {
    terminal = "kitty",
    file_manager = "nautilus -w",
    menu = "quickshell ipc call launcher toggle || qs ipc call launcher toggle",
    caffeine = "quickshell ipc call caffeine toggle || qs ipc call caffeine toggle || $HOME/.config/hypr/scripts/caffeine.sh toggle",
    bitwarden = "command -v bitwarden-desktop >/dev/null 2>&1 && uwsm app -- bitwarden-desktop || notify-send -a Hyprland 'Dépendance manquante' 'bitwarden-desktop est introuvable'",
    mullvad = "command -v mullvad-vpn >/dev/null 2>&1 && uwsm app -- mullvad-vpn || notify-send -a Hyprland 'Dépendance manquante' 'mullvad-vpn est introuvable'",
}

-- Les démons persistants sont lancés en services systemd utilisateur (`uwsm app -t service --`)
-- plutôt qu'en scopes transitoires pour le suivi et le cycle de vie sous UWSM.
local autostart_commands = {
    { check = "command -v hyprpaper >/dev/null 2>&1", name = "hyprpaper", command = "uwsm app -t service -- hyprpaper" },
    { check = "command -v hypridle >/dev/null 2>&1", name = "hypridle", command = "uwsm app -t service -- hypridle" },
    { check = "command -v quickshell >/dev/null 2>&1", name = "quickshell", command = "uwsm app -t service -- quickshell --no-duplicate" },
    { check = "command -v hyprsunset >/dev/null 2>&1", name = "hyprsunset", command = "uwsm app -t service -- hyprsunset", optional = true },
    { check = "command -v udiskie >/dev/null 2>&1", name = "udiskie", command = "uwsm app -t service -- udiskie", optional = true },
    -- Agent BlueZ permanent : autorise les reconnexions et affiche les demandes d'appairage hors d'Overskride.
    { check = "command -v blueman-applet >/dev/null 2>&1", name = "blueman-applet", command = "uwsm app -t service -- blueman-applet", optional = true },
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
