-- Configuration des écrans
-- Priorité : profiles/local.lua (ignoré par Git) > profiles/default.lua (générique) > repli intégré.

local function load_profile()
    for _, module_name in ipairs({ "profiles.local", "profiles.default" }) do
        local ok, loaded = pcall(require, module_name)
        if ok and type(loaded) == "table" then
            return loaded
        end
    end

    return {
        external_monitors = {},
        external_fallback = {
            mode = "preferred",
            position = "auto",
            scale = "auto",
            bitdepth = 8,
        },
    }
end

local profile = load_profile()

-- Configuration explicite de l'écran du portable (si définie dans le profil)
if type(profile.internal_monitor) == "string" and profile.internal_monitor ~= "" then
    hl.monitor({
        output = profile.internal_monitor,
        mode = profile.internal_mode or "preferred",
        position = profile.internal_position or "auto",
        scale = profile.internal_scale or "auto",
        bitdepth = profile.internal_bitdepth or 8,
    })
end

-- Écrans externes connus (prioritaires sur la règle par défaut)
if type(profile.external_monitors) == "table" then
    for _, monitor in ipairs(profile.external_monitors) do
        hl.monitor(monitor)
    end
end

-- Règle par défaut pour tout écran connecté non listé ci-dessus
if type(profile.external_fallback) == "table" then
    hl.monitor({
        output = "",
        mode = profile.external_fallback.mode or "preferred",
        position = profile.external_fallback.position or "auto",
        scale = profile.external_fallback.scale or "auto",
        bitdepth = profile.external_fallback.bitdepth or 8,
    })
end
