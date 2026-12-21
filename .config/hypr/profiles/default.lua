-- Profil d'écrans générique (multi-PC).
-- Pour configurer un écran interne ou des moniteurs externes précis,
-- copiez profiles/local.lua.example vers profiles/local.lua (ignoré par Git).
local profile = {
    external_monitors = {},
    external_fallback = {
        mode = "preferred",
        position = "auto",
        scale = "auto",
        bitdepth = 8,
    },
}

return profile
