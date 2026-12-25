local _, ns = ...
local L = ns.L
local read = ns.read

-- The rating card above the beast's name. Made to look like a part of the game:
-- its tooltip frame, its title font, item quality colors. One line of answer,
-- four numbers, the abilities. Everything else waits behind Shift.
local W, PAD = 240, 13
local GOLD, WHITE, SOFT, DIM = { 1, 0.82, 0.35 }, { 0.96, 0.94, 0.90 }, { 0.72, 0.69, 0.64 }, { 0.48, 0.46, 0.43 }
local UP, DOWN, OTHER = { 0.45, 0.88, 0.45 }, { 0.86, 0.42, 0.36 }, { 0.95, 0.78, 0.40 }
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
local FAMILY_ICON = { [1] = 132203, [2] = 132185, [3] = 132196, [4] = 132183, [5] = 132184, [6] = 132187, [7] = 132200,
    [8] = 132186, [9] = 132189, [11] = 132193, [12] = 132198, [20] = 132195, [21] = 132199, [24] = 132182, [25] = 132190,
    [26] = 132192, [27] = 132202, [319] = 458223 }
local STATUS = { PET = { "CHIP_NEW", UP }, NEW = { "CHIP_OTHER", OTHER }, KNOWN = { "CHIP_KNOWN", DIM }, LOWER = { "CHIP_LOWER", DIM },
    LEARNING = { "CHIP_LEARNING", { 0.45, 0.68, 1 } } }

-- Item quality colors: every player already reads them.
function ns.ScoreColor(s)
    if s >= 95 then return { 1.00, 0.50, 0.00 } elseif s >= 80 then return { 0.72, 0.36, 0.98 }
    elseif s >= 65 then return { 0.25, 0.58, 1.00 } elseif s >= 50 then return { 0.35, 0.85, 0.30 } end
    return { 0.62, 0.62, 0.62 }
end

-- What matters most about a beast: best for the level, a clear gain, a loss, or nothing.
-- own: level of this very beast, which can be above the lowest level of its kind.
function ns.Verdict(family, speed, beast, own)
    local level = ns.PlayerLevel()
    local s = ns.Scores(family, speed, level)
    if not s then return nil end
    local mine = ns.pet and ns.Scores(ns.pet.family, ns.pet.speed, level)
    local v = { scores = s, mine = mine, bis = {}, top = 1 }
    local canTame = beast and beast[3] and (own or beast[3]) <= level
    for i in ipairs(ns.ROLES) do
        if s[i] > s[v.top] then v.top = i end
        if canTame and s[i] >= ns.BestTameable(i, level) then v.bis[#v.bis + 1] = i end
        local gain = mine and s[i] - mine[i] or 0
        if gain >= 5 and gain > (v.gain or 0) then v.gain, v.gainRole = gain, i end
        if gain <= -5 and gain < (v.loss or 0) then v.loss, v.lossRole = gain, i end
    end
    if v.bis[1] then v.top = v.bis[1] end
    return v
end

-- Two cards share the drawing code: one on the game tooltip, one that stays with the target.
local card, hover, target
local fonts = {}
local function font(kind, size)
    local key = kind .. size
    if not fonts[key] then
        local f = CreateFont("PetScoreFont" .. key)
        local file = kind == "title" and QuestTitleFont and read(QuestTitleFont.GetFont, QuestTitleFont)
        f:SetFont(type(file) == "string" and file or STANDARD_TEXT_FONT, size, "")
        f:SetShadowColor(0, 0, 0, 0.9)
        f:SetShadowOffset(1, -1)
        fonts[key] = f
    end
    return fonts[key]
end

local function round(size)
    local t, m = card:CreateTexture(nil, "ARTWORK"), card:CreateMaskTexture()
    t:SetSize(size, size)
    m:SetTexture(MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetAllPoints(t)
    t:AddMaskTexture(m)
    return t
end

local function build(name, parent, strata)
    local ok, f = pcall(CreateFrame, "Frame", name, parent, "TooltipBackdropTemplate")
    card = ok and f or CreateFrame("Frame", name, parent)
    if not ok then
        local back = card:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        back:SetColorTexture(0.04, 0.04, 0.06, 0.95)
    end
    card:SetFrameStrata(strata)
    card:SetWidth(W)
    card:SetClampedToScreen(true)
    card.pool = { tex = {}, str = {} }
    -- Portrait in a thin gold ring.
    card.ring = round(38)
    card.ring:SetPoint("TOPLEFT", PAD - 2, -10)
    card.ring:SetColorTexture(0.78, 0.60, 0.27, 1)
    card.gap = round(35)
    card.gap:SetPoint("CENTER", card.ring)
    card.gap:SetColorTexture(0.05, 0.04, 0.03, 1)
    card.gap:SetDrawLayer("ARTWORK", 1)
    card.face = round(33)
    card.face:SetPoint("CENTER", card.ring)
    card.face:SetDrawLayer("ARTWORK", 2)
    card:Hide()
    return card
end

-- Regions come from two pools, so every refresh starts from a clean card.
local usedTex, usedStr
local function tex(x, y, w, h, layer)
    usedTex = usedTex + 1
    local t = card.pool.tex[usedTex]
    if not t then t = card:CreateTexture(nil, "ARTWORK"); card.pool.tex[usedTex] = t end
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
    t:SetSize(w, h)
    t:SetDrawLayer("ARTWORK", layer or 0)
    t:SetBlendMode("BLEND")
    t:SetTexCoord(0, 1, 0, 1)
    t:SetVertexColor(1, 1, 1, 1)
    t:Show()
    return t
end
local function fade(x, y, w, h, c, from, to)
    local t = tex(x, y, w, h)
    t:SetColorTexture(1, 1, 1, 1)
    t:SetGradient("HORIZONTAL", CreateColor(c[1], c[2], c[3], from), CreateColor(c[1], c[2], c[3], to))
end
-- A hairline that melts away at both ends.
local function line(y)
    fade(PAD, y, W / 2 - PAD, 1, GOLD, 0, 0.45)
    fade(W / 2, y, W / 2 - PAD, 1, GOLD, 0.45, 0)
end
local function str(x, y, w, text, c, align, f, wrap)
    usedStr = usedStr + 1
    local s = card.pool.str[usedStr]
    if not s then s = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); card.pool.str[usedStr] = s end
    s:SetFontObject(f)
    s:ClearAllPoints()
    s:SetPoint("TOPLEFT", card, "TOPLEFT", x, -y)
    s:SetWidth(w)
    s:SetJustifyH(align or "LEFT")
    s:SetWordWrap(wrap and true or false)
    s:SetText(text)
    s:SetTextColor(c[1], c[2], c[3])
    s:Show()
    return s
end

local function textWidth(s)
    return read(s.GetUnboundedStringWidth, s) or read(s.GetStringWidth, s) or 0
end

local function ability(y, id, name, c, glow, note, detailed)
    local icon = tex(PAD, y, 20, 20, 1)
    icon:SetTexture(C_Spell and read(C_Spell.GetSpellTexture, id) or 134400)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if glow then
        local g = tex(PAD - 8, y - 8, 36, 36, 2)
        g:SetTexture(GLOW)
        g:SetBlendMode("ADD")
        g:SetVertexColor(glow[1], glow[2], glow[3], 0.75)
    else
        icon:SetVertexColor(0.62, 0.62, 0.62, 1)
    end
    local room = W - PAD * 2 - 29
    local title = str(PAD + 29, y + 4, room, name, c, "LEFT", font("text", 12))
    if note then
        local mark = str(PAD + 29, y + 5, room, note, c == WHITE and glow or DIM, "RIGHT", font("text", 10))
        -- A long name keeps its line, the note moves below it.
        if textWidth(title) + textWidth(mark) + 8 > room then
            mark:ClearAllPoints()
            mark:SetPoint("TOPLEFT", card, "TOPLEFT", PAD + 29, -(y + 19))
            mark:SetJustifyH("LEFT")
            y = y + 12
        end
    end
    y = y + 26
    if detailed then
        local text = C_Spell and read(C_Spell.GetSpellDescription, id)
        if type(text) == "string" and text ~= "" then
            local s = str(PAD + 29, y - 3, W - PAD * 2 - 29, text, SOFT, "LEFT", font("text", 11), true)
            y = y + (read(s.GetStringHeight, s) or 12) + 4
        elseif C_Spell then read(C_Spell.RequestLoadSpellData, id) end
    end
    return y
end

-- The zone card uses the same brushes.
ns.ui = {
    build = build, font = font, tex = tex, str = str, fade = fade, line = line, familyIcon = FAMILY_ICON,
    GOLD = GOLD, WHITE = WHITE, SOFT = SOFT, DIM = DIM, UP = UP,
    begin = function(which) card = which; usedTex, usedStr = 0, 0 end,
    finish = function(height)
        for i = usedTex + 1, #card.pool.tex do card.pool.tex[i]:Hide() end
        for i = usedStr + 1, #card.pool.str do card.pool.str[i]:Hide() end
        card:SetHeight(height)
    end,
}

-- Which beast teaches a rank and where; red if that is the other faction's land.
local function source(y, npc)
    local b = ns.beasts[npc]
    local s = str(PAD + 29, y - 5, W - PAD * 2 - 29, L.SOURCE:format(ns.BeastName(npc, b), b[3], ns.BeastZone(b)),
        select(2, ns.BeastMap(b)) >= 60 and DOWN or SOFT, "LEFT", font("text", 10), true)
    return y + (read(s.GetStringHeight, s) or 12) + 2
end

local function draw(which, detailed)
    card = which
    local d = card.data
    usedTex, usedStr = 0, 0
    local level, v = ns.PlayerLevel(), ns.Verdict(d.family, d.speed, d.beast, d.level)
    if not v then return false end
    local from = d.level or d.beast and d.beast[3]
    local tooHigh = d.kind ~= "PET" and d.kind ~= "OWN" and from and from > level

    -- The own pet is rated by what it knows now; the small number is what it can reach.
    local now, reach = nil, nil
    if d.kind == "OWN" and ns.pet then
        now = ns.pet.known and ns.pet or nil
        reach = v.scores
        if now then v.scores = ns.Scores(d.family, d.speed, level, now) end
    end

    -- The answer, in words.
    local title, sub, tc = L.SAY_NO, nil, SOFT
    if d.kind == "OWN" then title, tc, v.mine, v.gain, v.loss = L.YOUR_PET, WHITE, nil, nil, nil
    elseif v.bis[1] then title, tc = L["BEST_" .. ns.ROLES[v.bis[1]]], GOLD
    elseif v.gain then title, tc = L["MORE_" .. ns.ROLES[v.gainRole]], v.loss and WHITE or UP
    elseif not v.mine then title, tc = L["GOOD_" .. ns.ROLES[v.top]], WHITE end
    -- Not a better pet, but still worth a tame for what it teaches.
    if title == L.SAY_NO then
        for _, id in ipairs(d.beast and d.beast[8] or {}) do
            if ns.TeachStatus(id) == "PET" then title, tc = L.TEACHES, UP end
        end
    end
    if tooHigh then sub = L.LATER:format(from)
    elseif v.loss and (v.gain or v.bis[1]) then sub = L["LESS_" .. ns.ROLES[v.lossRole]]
    elseif d.kind == "PET" then sub = ns.FamilyName(d.family) .. ", " .. L.OTHERS_PET
    else sub = ns.FamilyName(d.family) end
    fade(3, 3, W - 6, 52, tc, 0.16, 0)
    card.face:SetTexture(FAMILY_ICON[d.family] or 134400)
    str(PAD + 45, 14, W - PAD * 2 - 43, title, tc, "LEFT", font("title", 16))
    str(PAD + 45, 34, W - PAD * 2 - 43, sub, (tooHigh or v.loss and (v.gain or v.bis[1])) and DOWN or SOFT, "LEFT", font("text", 11))
    line(56)

    -- Four numbers. The change to the active pet only where it matters.
    local col, changed = (W - PAD * 2) / 4, false
    for i, role in ipairs(ns.ROLES) do
        local x, s = PAD + col * (i - 1), v.scores[i]
        str(x, 65, col, tostring(s), ns.ScoreColor(s), "CENTER", font("text", 19))
        str(x, 87, col, L[role], SOFT, "CENTER", font("text", 10))
        if reach and reach[i] > s then
            changed = true
            str(x, 100, col, L.UP_TO:format(reach[i]), OTHER, "CENTER", font("text", 11))
        end
        local diff = v.mine and s - v.mine[i] or 0
        if math.abs(diff) >= 3 then
            changed = true
            str(x, 100, col, (diff > 0 and "+" or "") .. diff, diff > 0 and UP or DOWN, "CENTER", font("text", 11))
        end
    end
    local y = changed and 118 or 105

    -- Abilities: bright and glowing if new, dimmed if not.
    line(y)
    y = y + 9
    local own = ns.families[d.family][4]
    for _, id in ipairs(d.beast and d.beast[8] or {}) do
        local st = STATUS[ns.TeachStatus(id)]
        local new = st[2] ~= DIM
        y = ability(y, id, ns.SpellLabel(id), new and WHITE or DIM, new and st[2], (new or detailed) and L[st[1]], detailed)
        if ns.ranks[id][1] == own then own = nil end
    end
    -- A fresh tame: what the hunter is still picking up from the own pet.
    if d.kind == "OWN" and ns.pet then
        for id in pairs(ns.pet.learning) do
            y = ability(y, id, ns.SpellLabel(id), WHITE, STATUS.LEARNING[2], nil, detailed)
            str(PAD + 29, y - 5, W - PAD * 2 - 29, L.LEARN_HOW, STATUS.LEARNING[2], "LEFT", font("text", 10))
            y = y + 14
            if ns.ranks[id][1] == own then own = nil end
        end
    end
    local missing = d.kind == "OWN" and ns.Missing() or {}
    for _, m in ipairs(missing) do
        y = ability(y, m.spell, ns.SpellLabel(m.spell), WHITE, m.teach and UP or OTHER, m.teach and L.TEACH_IT, detailed)
        if m.from then
            y = source(y, m.from)
        end
        if ns.ranks[m.spell][1] == own then own = nil end
    end
    if d.kind == "OWN" and ns.pet and ns.pet.known and #missing == 0 then
        str(PAD, y, W - PAD * 2, L.ALL_LEARNED, UP, "LEFT", font("text", 11)); y = y + 18
    end
    local spell = own and ns.FamilySpell(d.family, level)
    if spell then
        -- The family can have it, this beast does not: say so, and how to get it.
        local need, note, tint, glow, npc = ns.AbilityLevel(d.family), nil, SOFT, nil, nil
        if level < need then note = L.FROM_LEVEL:format(need)
        elseif d.kind == "PET" then note = L.CHIP_MAYBE
        elseif d.kind ~= "OWN" then
            note = d.beast and #d.beast[8] > 0 and L.CHIP_LACKS or L.CHIP_MAYBE
            local known, best
            for id, r in pairs(ns.ranks) do
                if r[1] == ns.families[d.family][4] and r[3] <= level then
                    if ns.char.known[id] then known = true
                    elseif not best or r[2] > ns.ranks[best][2] then
                        local from = ns.Teacher(id, level)
                        if from then best, npc = id, from end
                    end
                end
            end
            if known then note, npc = L.CHIP_YOURS, nil elseif best then spell = best end
        end
        y = ability(y, spell, npc and ns.SpellLabel(spell) or ns.SpellName(spell), tint, glow, note, detailed)
        if npc then y = source(y, npc) end
    end
    if detailed then
        local f, t = ns.families[d.family], {}
        local function add(name, n) if n ~= 0 then t[#t + 1] = name .. " " .. (n > 0 and "+" or "") .. n .. "%" end end
        add(L.DAMAGE, f[1]); add(L.ARMOR, f[2]); add(L.HEALTH, f[3])
        -- Where the points come from: the parts add up to the score.
        for i, role in ipairs(ns.ROLES) do
            local text = {}
            for n, p in ipairs(ns.ScoreParts(d.family, d.speed, i, level, now)) do
                if p >= 0.5 then text[#text + 1] = L["PART_" .. n] .. " " .. math.floor(p + 0.5) end
            end
            str(PAD, y, 40, L[role], WHITE, "LEFT", font("text", 10))
            local s = str(PAD + 40, y, W - PAD * 2 - 40, table.concat(text, ", "), SOFT, "LEFT", font("text", 10), true)
            y = y + (read(s.GetStringHeight, s) or 12) + 3
        end
        y = y + 4
        str(PAD, y, W - PAD * 2, table.concat(t, "   "), SOFT, "LEFT", font("text", 11))
        str(PAD, y + 15, W - PAD * 2, L.SPEED .. " " .. (d.speed and L.SEC:format(d.speed) or "?"), SOFT, "LEFT", font("text", 11))
        y = y + 32
    end
    for i = usedTex + 1, #card.pool.tex do card.pool.tex[i]:Hide() end
    for i = usedStr + 1, #card.pool.str do card.pool.str[i]:Hide() end
    card:SetHeight(y + 6)
    return true
end

function ns.HideCard()
    if hover then hover.data = nil; hover:Hide() end
end

function ns.ShowCard(family, speed, beast, kind, level)
    hover = hover or build("PetScoreCard", GameTooltip, "TOOLTIP")
    hover.data = { family = family, speed = speed, beast = beast, kind = kind, level = level }
    if not draw(hover, read(IsShiftKeyDown)) then return ns.HideCard() end
    -- Above the tooltip, next to the name. Below only if there is no room above.
    local top, screen = read(GameTooltip.GetTop, GameTooltip), read(UIParent.GetHeight, UIParent)
    hover:ClearAllPoints()
    if type(top) == "number" and type(screen) == "number" and top + hover:GetHeight() + 4 > screen then
        hover:SetPoint("TOPRIGHT", GameTooltip, "BOTTOMRIGHT", 0, -14)
    else
        hover:SetPoint("BOTTOMRIGHT", GameTooltip, "TOPRIGHT", 0, 1)
    end
    hover:Show()
end

-- The target card -----------------------------------------------------------------
-- Next to the target frame until it is dragged somewhere else with Alt held.
local function place()
    target:ClearAllPoints()
    local p = ns.db.targetPos
    if p then target:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", p[1], p[2])
    elseif TargetFrame then target:SetPoint("TOPLEFT", TargetFrame, "TOPRIGHT", 6, -4)
    else target:SetPoint("CENTER", UIParent, "CENTER", 260, 160) end
end

local function buildTarget()
    target = build("PetScoreTargetCard", UIParent, "MEDIUM")
    target:SetScale(ns.db.scale / 100)
    target:SetClampedToScreen(true)
    target:SetMovable(true)
    -- Clicks pass through to the world unless Alt is held.
    target:EnableMouse(false)
    target:RegisterForDrag("LeftButton")
    target:SetScript("OnDragStart", target.StartMoving)
    target:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local x, y = read(self.GetLeft, self), read(self.GetTop, self)
        if type(x) == "number" and type(y) == "number" then ns.db.targetPos = { x, y } end
        place()
    end)
    place()
end

-- Keeps the place on the screen: offsets are counted in the card's own scale.
function ns.ScaleTargetCard(scale)
    if not target then return end
    local old, p = target:GetScale(), ns.db.targetPos
    if p and old and old > 0 then ns.db.targetPos = { p[1] * old / scale, p[2] * old / scale } end
    target:SetScale(scale)
    place()
end

function ns.TargetCardShown() return target ~= nil and target:IsShown() end

function ns.ResetTargetCard()
    ns.db.targetPos = nil
    if target then place() end
end

function ns.UpdateTarget()
    local family, speed, _, beast, kind, level
    if ns.db.target and not read(UnitIsDead, "target") then family, speed, _, beast, kind, level = ns.Describe("target") end
    if not family then
        if target then target.data = nil; target:Hide() end
        return
    end
    if not target then buildTarget() end
    target.data = { family = family, speed = speed, beast = beast, kind = kind, level = level }
    target:SetShown(draw(target, read(IsShiftKeyDown)))
end

-- Holding Shift opens the details without moving the mouse, Alt lets the card be moved.
function ns.RefreshCard()
    for _, c in pairs({ hover = hover, target = target }) do
        if c.data and c:IsShown() then draw(c, read(IsShiftKeyDown)) end
    end
    if target then target:EnableMouse(read(IsAltKeyDown) and true or false) end
end
