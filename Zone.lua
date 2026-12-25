local _, ns = ...
local L, ui, read = ns.L, ns.ui, ns.read

-- Who lives here that is better than the pet, and the best pets of the whole game. A small
-- button at the minimap carries the number, only a click opens the list, a click on a beast shows its places on the map.
local W, PAD, ROW, TALL, MAX = 240, 13, 34, 46, 5
local TAB = (W - PAD * 2) / 4
local RARE = { 0.62, 0.80, 1 }
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local button, card, rows = nil, nil, {}
local zone, list, compared, selected = nil, {}, false, nil
local game, role = false, 1 -- the open tab, the role chosen on "BIS"
local lastKey

-- The zone the player is in; caves and houses belong to the zone around them.
local function currentMap()
    local map = C_Map and read(C_Map.GetBestMapForUnit, "player")
    for _ = 1, 3 do
        if not map then return nil end
        for _, spots in pairs(ns.spots) do if spots[map] then return map end end
        local info = read(C_Map.GetMapInfo, map)
        map = type(info) == "table" and info.parentMapID or nil
    end
end
local function mapName(map)
    local info = map and read(C_Map.GetMapInfo, map)
    return type(info) == "table" and info.name or "?"
end

local function disc(parent, size, layer)
    local t, m = parent:CreateTexture(nil, "ARTWORK", nil, layer), parent:CreateMaskTexture()
    t:SetSize(size, size)
    m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return t
end
-- Round picture in a thin ring, used by the button, the rows and the map.
local function medal(parent, size)
    parent.ring = disc(parent, size, 0)
    parent.face = disc(parent, size - 3, 1)
    parent.face:SetPoint("CENTER", parent.ring)
end

local function levels(b) return b[3] == b[4] and tostring(b[3]) or b[3] .. "-" .. b[4] end

-- Way to the nearest place ----------------------------------------------------------
local arrow
local function guide(g)
    local map = g.map or zone
    local spots, pick, best = ns.Spots(g.id, map), nil, nil
    local pos = read(C_Map.GetPlayerMapPosition, map, "player")
    local px, py
    if type(pos) == "table" then px, py = read(pos.GetXY, pos) end
    for _, s in ipairs(spots) do
        local d = px and (s[1] - px) ^ 2 + (s[2] - py) ^ 2 or 0
        if not best or d < best then pick, best = s, d end
    end
    if not pick then return end
    local tomtom = _G.TomTom
    if type(tomtom) == "table" and tomtom.AddWaypoint then
        if arrow and tomtom.RemoveWaypoint then pcall(tomtom.RemoveWaypoint, tomtom, arrow) end
        local ok, uid = pcall(tomtom.AddWaypoint, tomtom, map, pick[1], pick[2], { title = ns.BeastName(g.id, g.beast), from = "PetScore", persistent = false })
        arrow = ok and uid or nil
    elseif C_Map.SetUserWaypoint and UiMapPoint and read(C_Map.CanSetUserWaypointOnMap, map) then
        pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(map, pick[1], pick[2]))
        if C_SuperTrack then pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true) end
    end
end

-- Pins on the world map ---------------------------------------------------------------
-- Own frames on the map canvas, only for the zone's list and only a few.
local pins, hooked = {}, false
local function tip(owner, g)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(ns.BeastName(g.id, g.beast), 1, 0.82, 0.35)
    GameTooltip:AddLine((g.rare and L.RARE .. ", " or "") .. L.LEVEL:format(levels(g.beast)), 0.8, 0.8, 0.8)
    GameTooltip:Show()
    ns.ShowCard(g.beast[2], g.beast[5], g.beast, "WILD")
end
local function untip() ns.HideCard(); GameTooltip:Hide() end

local function drawPins()
    for _, p in ipairs(pins) do p:Hide() end
    if not (WorldMapFrame and WorldMapFrame:IsShown() and ns.db.zone) then return end
    local canvas = read(WorldMapFrame.GetCanvas, WorldMapFrame)
    -- Without a pick the beasts of the zone, else the places of the picked one.
    local shown, map = selected and { selected } or list, selected and selected.map or zone
    if not canvas or not map or #shown == 0 or read(WorldMapFrame.GetMapID, WorldMapFrame) ~= map then return end
    local w, h, scale = read(canvas.GetWidth, canvas), read(canvas.GetHeight, canvas), read(WorldMapFrame.GetCanvasScale, WorldMapFrame) or 1
    if type(w) ~= "number" or type(h) ~= "number" then return end
    local n = 0
    for _, g in ipairs(shown) do
        for i, s in ipairs(ns.Spots(g.id, map)) do
            -- One pin per beast; all places only for the one that was picked.
            if selected or i == 1 then
                n = n + 1
                local p = pins[n]
                if not p then
                    p = CreateFrame("Frame", nil, canvas)
                    p:SetSize(26, 26)
                    medal(p, 26)
                    p.ring:SetPoint("CENTER")
                    p:EnableMouse(true)
                    p:SetScript("OnEnter", function(self) tip(self, self.g) end)
                    p:SetScript("OnLeave", untip)
                    pins[n] = p
                end
                p.g = g
                p:SetFrameLevel((read(canvas.GetFrameLevel, canvas) or 1) + 3000)
                p:SetScale(1 / scale)
                p:ClearAllPoints()
                p:SetPoint("CENTER", canvas, "TOPLEFT", s[1] * w * scale, -s[2] * h * scale)
                p.face:SetTexture(ui.familyIcon[g.beast[2]] or 134400)
                local c = g.rare and RARE or { 0.78, 0.60, 0.27 }
                p.ring:SetColorTexture(c[1], c[2], c[3], 1)
                p:Show()
            end
        end
    end
end
local function hookMap()
    if not hooked and WorldMapFrame then
        hooked = true
        for _, m in ipairs({ "OnMapChanged", "OnCanvasScaleChanged" }) do
            if WorldMapFrame[m] then pcall(hooksecurefunc, WorldMapFrame, m, function() pcall(drawPins) end) end
        end
        WorldMapFrame:HookScript("OnShow", function() pcall(drawPins) end)
        WorldMapFrame:HookScript("OnHide", function() selected = nil end)
    end
end

local function openMap(g)
    if g.score and not g.map then return end -- lives in a dungeon, no place to show
    g.map = g.map or zone
    selected = g
    guide(g)
    -- Opening the game's map is not allowed to addons in combat.
    if not read(InCombatLockdown) then
        if OpenWorldMap then pcall(OpenWorldMap, g.map or zone) elseif ToggleWorldMap and not WorldMapFrame:IsShown() then pcall(ToggleWorldMap) end
    end
    hookMap()
    pcall(drawPins)
end

-- The list --------------------------------------------------------------------------------
local function row(i, g, y, height)
    local r = rows[i]
    r.g = g
    r:SetHeight(height)
    r:SetPoint("TOPLEFT", 4, -y)
    r:Show()
    local c = g.rare and RARE or { 0.78, 0.60, 0.27 }
    r.ring:SetColorTexture(c[1], c[2], c[3], 1)
    r.face:SetTexture(ui.familyIcon[g.beast[2]] or 134400)
end
local function drawZone(y)
    ui.str(PAD, y, W - PAD * 2, zone and mapName(zone) or L.TAB_ZONE, ui.GOLD, "LEFT", ui.font("title", 16))
    ui.str(PAD, y + 20, W - PAD * 2, #list == 0 and L.ZONE_NONE or compared and L.ZONE_BETTER or L.ZONE_BEST, ui.SOFT, "LEFT", ui.font("text", 11))
    if #list == 0 then return y + 38 end
    ui.line(y + 40)
    y = y + 46
    for i, g in ipairs(list) do
        row(i, g, y, ROW)
        ui.str(PAD + 34, y + 4, 128, ns.BeastName(g.id, g.beast), g.rare and RARE or ui.WHITE, "LEFT", ui.font("text", 12))
        ui.str(PAD + 34, y + 19, 128, (g.rare and L.RARE .. ", " or "") .. L.LEVEL_SHORT:format(levels(g.beast)), ui.DIM, "LEFT", ui.font("text", 10))
        ui.str(W - PAD - 50, y + 2, 50, (compared and "+" or "") .. g.value, compared and ui.UP or ns.ScoreColor(g.value), "RIGHT", ui.font("text", 15))
        ui.str(W - PAD - 50, y + 20, 50, L[ns.ROLES[g.role]], ui.SOFT, "RIGHT", ui.font("text", 10))
        y = y + ROW
    end
    return y
end
-- Family first: in the end all its beasts are equal. Below the one to get and its home.
local function drawGame(y)
    local level, pet = ns.PlayerLevel(), ns.pet
    for i, key in ipairs(ns.ROLES) do ui.str(PAD + (i - 1) * TAB, y, TAB, L[key], role == i and ui.GOLD or ui.DIM, "CENTER", ui.font("text", 12)) end
    ui.str(PAD, y + 20, W - PAD * 2, L.GAME_NOTE, ui.SOFT, "CENTER", ui.font("text", 11))
    ui.line(y + 40)
    y = y + 46
    for i, g in ipairs(ns.BestInGame(role, level, MAX)) do
        local b = g.beast
        local mine = pet and pet.family == b[2] and ns.Score(b[2], pet.speed, role, 60) == g.score
        -- Speed counts in PvP only; for some beasts nobody has confirmed it on a tamed one.
        local note = mine and L.IS_YOURS or ns.ROLES[role] == "PVP" and b[9] and L.CHIP_MAYBE
        local info = g.map and read(C_Map.GetMapInfo, g.map)
        row(i, g, y, TALL)
        ui.str(PAD + 34, y + 3, 138, ns.FamilyName(b[2]), ui.WHITE, "LEFT", ui.font("text", 12))
        ui.str(PAD + 34, y + 18, 138, ns.BeastName(g.id, b), g.rare and RARE or ui.SOFT, "LEFT", ui.font("text", 10))
        ui.str(PAD + 34, y + 30, 176, L.LEVEL_SHORT:format(levels(b)) .. ", " .. (type(info) == "table" and info.name or L.PLACE_UNKNOWN),
            b[3] <= level and ui.UP or ui.DIM, "LEFT", ui.font("text", 10))
        ui.str(W - PAD - 40, y + 2, 40, tostring(g.score), ns.ScoreColor(g.score), "RIGHT", ui.font("text", 15))
        if note then ui.str(W - PAD - 60, y + 18, 60, note, mine and ui.UP or ui.DIM, "RIGHT", ui.font("text", 10)) end
        y = y + TALL
    end
    return y
end
local function drawCard()
    if not card:IsShown() then return end
    ui.begin(card)
    ui.fade(3, 3, W - 6, 24, ui.GOLD, 0.14, 0)
    local half = (W - PAD * 2) / 2
    for i, key in ipairs({ "TAB_ZONE", "TAB_GAME" }) do
        local on = (i == 2) == game
        ui.str(PAD + (i - 1) * half, 9, half, L[key], on and ui.GOLD or ui.DIM, "CENTER", ui.font("text", 12))
        if on then ui.fade(PAD + (i - 1) * half + 20, 26, half - 40, 1, ui.GOLD, 0.9, 0.9) end
    end
    for _, t in ipairs(card.roles) do t:SetShown(game) end
    for _, r in ipairs(rows) do r:Hide(); r.g = nil end
    ui.finish((game and drawGame or drawZone)(37) + 7)
end

-- The list opens towards the middle of the screen, so it never leaves it.
local function placeCard()
    local x, y = read(button.GetCenter, button)
    local w, h = read(UIParent.GetWidth, UIParent), read(UIParent.GetHeight, UIParent)
    local left, down = true, true
    if type(x) == "number" and type(y) == "number" and type(w) == "number" and type(h) == "number" then
        left, down = x > w / 2, y > h / 2
    end
    local v = down and "TOP" or "BOTTOM"
    card:ClearAllPoints()
    card:SetPoint(v .. (left and "RIGHT" or "LEFT"), button, v .. (left and "LEFT" or "RIGHT"), left and -6 or 6, 0)
end

local function build()
    button = CreateFrame("Button", "PetScoreZoneButton", UIParent)
    button:SetSize(30, 30)
    button:SetFrameStrata("MEDIUM")
    medal(button, 30)
    button.ring:SetPoint("CENTER")
    button.ring:SetColorTexture(0.78, 0.60, 0.27, 1)
    button.face:SetTexture("Interface\\Icons\\Ability_Hunter_BeastTaming")
    button.count = button:CreateFontString(nil, "OVERLAY")
    button.count:SetFontObject(ui.font("text", 14))
    button.count:SetPoint("BOTTOMRIGHT", 5, -4)
    button.count:SetTextColor(ui.UP[1], ui.UP[2], ui.UP[3])
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:StartMoving()
        self:SetScript("OnUpdate", placeCard) -- the open list follows and changes sides on the way
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self:StopMovingOrSizing()
        local x, y = read(self.GetLeft, self), read(self.GetTop, self)
        if type(x) == "number" and type(y) == "number" then ns.db.zonePos = { x, y } end
        ns.PlaceZone()
    end)
    button:SetScript("OnClick", function()
        card:SetShown(not card:IsShown())
        if card:IsShown() then
            -- Nothing better around: straight to the whole game.
            if #list == 0 then game = true end
            drawCard()
        end
    end)

    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("PetScore", 1, 0.82, 0.35)
        GameTooltip:AddLine(L.ZONE_HINT, 0.8, 0.8, 0.8)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)

    card = ui.build("PetScoreZoneCard", UIParent, "MEDIUM")
    card.ring:Hide(); card.gap:Hide(); card.face:Hide()
    card:SetClampedToScreen(true)
    for i = 1, MAX do
        local r = CreateFrame("Button", nil, card)
        r:SetSize(W - 8, ROW)
        r:SetPoint("TOPLEFT", 4, -56 - (i - 1) * ROW)
        medal(r, 26)
        r.ring:SetPoint("LEFT", PAD - 4, 0)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 0.82, 0.35, 0.07)
        r:SetScript("OnEnter", function(self) if self.g then tip(self, self.g) end end)
        r:SetScript("OnLeave", function() untip() end)
        r:SetScript("OnClick", function(self) if self.g then openMap(self.g) end end)
        rows[i] = r
    end
    local function tab(x, y, w, act)
        local t = CreateFrame("Button", nil, card)
        t:SetSize(w, 20)
        t:SetPoint("TOPLEFT", x, -y)
        local hl = t:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 0.82, 0.35, 0.07)
        t:SetScript("OnClick", function() act(); drawCard() end)
        return t
    end
    local half = (W - PAD * 2) / 2
    card.tabs, card.roles = {}, {}
    for i = 1, 2 do card.tabs[i] = tab(PAD + (i - 1) * half, 5, half, function() game = i == 2 end) end
    for i = 1, #ns.ROLES do card.roles[i] = tab(PAD + (i - 1) * TAB, 33, TAB, function() role = i end) end
    hookMap()
    ns.PlaceZone()
end

function ns.PlaceZone()
    button:ClearAllPoints()
    local p = ns.db.zonePos
    if p then button:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    elseif Minimap then button:SetPoint("TOPRIGHT", Minimap, "BOTTOMLEFT", 8, 8)
    else button:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -220, -180) end
    placeCard()
end
function ns.ResetZone() ns.db.zonePos = nil; if button then ns.PlaceZone() end end

function ns.UpdateZone()
    local map = ns.db.zone and currentMap() or nil
    zone = map
    -- The search looks at every beast, so it runs only when its answer can change.
    local pet, level = ns.pet, ns.PlayerLevel()
    local key = table.concat({ zone or 0, level, pet and pet.family or 0, pet and pet.speed or 0, ns.SeenCount() }, ":")
    if key ~= lastKey then
        lastKey = key
        if zone then list, compared = ns.Better(zone, level, pet, MAX) else list = {} end
    end
    if not ns.db.zone then
        if button then button:Hide(); card:Hide() end
        return
    end
    if not button then build() end
    button.count:SetText(#list > 0 and #list or "")
    button:Show()
    drawCard()
    pcall(drawPins)
end

function ns.ToggleZone()
    ns.db.zone = not ns.db.zone
    ns.UpdateZone()
    return ns.db.zone
end
