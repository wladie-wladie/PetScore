local _, ns = ...
local L = ns.L
local read = ns.read

-- Experience of the active pet: one more slim cell under the game's own pet frame.
-- Own frame only, nothing of the game's frame is changed. It moves and hides with it.
local HEIGHT, BRONZE, XP = 6, { 0.60, 0.48, 0.32 }, { 0.66, 0.34, 0.90 }
local bar

local function number(n)
    local s = read(BreakUpLargeNumbers, n)
    return type(s) == "string" and s or tostring(n)
end

-- level, current, needed, and true if the pet has caught up with the hunter
local function state()
    if not read(UnitExists, "pet") then return nil end
    local level, hunter = read(UnitLevel, "pet"), read(UnitLevel, "player")
    local cur, need = read(GetPetExperience)
    if type(level) ~= "number" then level = nil end
    if type(cur) ~= "number" or type(need) ~= "number" then cur, need = nil, nil end
    return level or 0, cur, need, (level and hunter and level >= hunter) or need == 0
end

local function frame(parent, off, c)
    for i = 1, 4 do
        local t = parent:CreateTexture(nil, "OVERLAY")
        t:SetColorTexture(c[1], c[2], c[3], 1)
        local top, left = i == 1, i == 3
        if i <= 2 then
            t:SetHeight(1)
            t:SetPoint(top and "TOPLEFT" or "BOTTOMLEFT", -off, top and off or -off)
            t:SetPoint(top and "TOPRIGHT" or "BOTTOMRIGHT", off, top and off or -off)
        else
            t:SetWidth(1)
            t:SetPoint(left and "TOPLEFT" or "TOPRIGHT", left and -off or off, off)
            t:SetPoint(left and "BOTTOMLEFT" or "BOTTOMRIGHT", left and -off or off, -off)
        end
    end
end

local function tooltip(self)
    local level, cur, need, caught = state()
    if not level then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
    GameTooltip:AddLine(L.XP_TITLE:format(level), 1, 0.82, 0.35)
    if caught then GameTooltip:AddLine(L.XP_CAUGHT, 0.9, 0.9, 0.9)
    elseif cur and need > 0 then
        GameTooltip:AddLine(("%s / %s  (%d%%)"):format(number(cur), number(need), math.floor(cur / need * 100)), 1, 1, 1)
        GameTooltip:AddLine(L.XP_LEFT:format(number(need - cur), level + 1), 0.72, 0.69, 0.64)
    end
    GameTooltip:Show()
end

local function build()
    bar = CreateFrame("StatusBar", "PetScoreXPBar", PetFrame)
    bar:SetHeight(HEIGHT)
    local power = PetFrameManaBar
    if power then
        -- The power bar's frame is a little wider than its visible fill.
        bar:SetPoint("TOPLEFT", power, "BOTTOMLEFT", 3, -4)
        bar:SetPoint("TOPRIGHT", power, "BOTTOMRIGHT", -4, -4)
    else
        bar:SetWidth(70)
        bar:SetPoint("TOPLEFT", PetFrame, "BOTTOMLEFT", 46, 8)
    end
    bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0, 1)
    local back = bar:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints()
    back:SetColorTexture(0.06, 0.04, 0.03, 0.85)
    frame(bar, 1, { 0.05, 0.03, 0.02 })
    frame(bar, 2, BRONZE)
    bar:EnableMouse(true)
    bar:SetScript("OnEnter", tooltip)
    bar:SetScript("OnLeave", function() GameTooltip:Hide() end)
    bar:Hide()
end

function ns.UpdateXP()
    if not bar then
        -- The game's frame can be missing if another addon replaces it.
        if not (PetFrame and GetPetExperience) or read(InCombatLockdown) then return end
        build()
    end
    local level, cur, need, caught = state()
    if not level or not ns.db.xp then bar:Hide() return end
    if caught then
        bar:SetStatusBarColor(XP[1] * 0.45, XP[2] * 0.45, XP[3] * 0.45)
        bar:SetValue(1)
    elseif cur and need > 0 then
        bar:SetStatusBarColor(XP[1], XP[2], XP[3])
        bar:SetValue(math.min(1, cur / need))
    elseif not bar:IsShown() then
        return -- hidden values: keep the last state, never show a wrong one
    end
    bar:Show()
end
