local _, ns = ...
local L = ns.L

-- Options > AddOns > PetScore. The same switches as the slash commands, applied at once.
local PERCENT = 100

local function applyScale() if ns.ScaleTargetCard then ns.ScaleTargetCard(ns.db.scale / PERCENT) end end

local function switches()
    return {
        { "target", L.TARGET_CARD, L.OPT_TARGET, ns.UpdateTarget },
        { "tooltip", L.TOOLTIP, L.OPT_TOOLTIP, ns.HideCard },
        { "icons", L.ICONS, L.OPT_ICONS, ns.RefreshIcons },
        { "star", L.OPT_STAR_NAME, L.OPT_STAR, ns.RefreshIcons, false },
        { "zone", L.ZONE_CARD, L.OPT_ZONE, ns.UpdateZone },
        { "peek", L.OPT_PEEK_NAME, L.OPT_PEEK, nil },
        { "xp", L.XP_BAR, L.OPT_XP, ns.UpdateXP },
    }
end

function ns.BuildOptions()
    if ns.optionsID or not (Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnSetting) then return end
    local category, layout = Settings.RegisterVerticalLayoutCategory("PetScore")
    for _, o in ipairs(switches()) do
        local setting = Settings.RegisterAddOnSetting(category, "PetScore_" .. o[1], o[1], ns.db, Settings.VarType.Boolean, o[2], o[5] ~= false)
        if o[4] then setting:SetValueChangedCallback(function() pcall(o[4]) end) end
        Settings.CreateCheckbox(category, setting, o[3])
    end
    -- Each extra stands alone: if the game changes one, the switches still work.
    pcall(function()
        local setting = Settings.RegisterAddOnSetting(category, "PetScore_scale", "scale", ns.db, Settings.VarType.Number, L.OPT_SCALE_NAME, 80)
        setting:SetValueChangedCallback(function() pcall(applyScale) end)
        local options = Settings.CreateSliderOptions(60, 130, 5)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(v) return math.floor(v + 0.5) .. "%" end)
        Settings.CreateSlider(category, setting, options, L.OPT_SCALE)
    end)
    pcall(function()
        layout:AddInitializer(CreateSettingsButtonInitializer(L.OPT_LIST_NAME, L.OPT_OPEN, function() ns.ToggleWindow() end, L.OPT_LIST, true))
        layout:AddInitializer(CreateSettingsButtonInitializer(L.OPT_RESET_NAME, L.OPT_RESET_DO, function() ns.ResetTargetCard(); ns.ResetZone() end, L.OPT_RESET, true))
    end)
    Settings.RegisterAddOnCategory(category)
    ns.optionsID = category:GetID()
end

function ns.OpenOptions()
    if ns.optionsID and not ns.read(InCombatLockdown) then pcall(Settings.OpenToCategory, ns.optionsID) end
end
