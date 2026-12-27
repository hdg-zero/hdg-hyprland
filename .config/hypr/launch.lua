-- Commande qui lance une application dans sa propre unité systemd, ou signale son absence.
return function(command)
    return "~/.config/hypr/scripts/launch-app.sh " .. command
end
