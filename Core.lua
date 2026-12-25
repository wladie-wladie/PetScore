local _, ns = ...
local L = ns.L
ns.VERSION = "0.9.6"

local isSecret = issecretvalue or function() return false end

-- Forever hides many unit values in combat and instances. Anything hidden, missing
-- or refused comes back as nil, and the addon then stays silent.
local function read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok then return nil end
    if isSecret(a) then a = nil end
    if isSecret(b) then b = nil end
    return a, b
end
ns.read = read

local function print_(text) DEFAULT_CHAT_FRAME:AddMessage("|cffffb84dPetScore|r: " .. text) end

function ns.PlayerLevel() return read(UnitLevel, "player") or 60 end
local function isHunter()
    local _, class = read(UnitClass, "player")
    return class == "HUNTER"
end

local function npcID(unit)
    local id = read(UnitCreatureID, unit)
    if type(id) == "number" then return id end
    local guid = read(UnitGUID, unit)
    return type(guid) == "string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")) or nil
end
ns.npcID = npcID

local function tamingBlocked(id)
    local b = ns.blocked[id]
    if type(b) ~= "table" then return b == true end
    local map = C_Map and read(C_Map.GetBestMapForUnit, "player")
    return map ~= nil and b[map] == true
end

-- A pet of a hunter: the family says most, the speed only if it is one of the innate
-- values (buffs change it). What it has learned is not visible to other players.
local function identifyPet(unit)
    local _, family = read(UnitCreatureFamily, unit)
    if type(family) ~= "number" or not ns.families[family] then return nil end
    if read(UnitIsUnit, unit, "pet") then
        return family, ns.pet and ns.pet.speed, nil, nil, "OWN"
    end
    local live, speed = read(UnitAttackSpeed, unit), nil
    if type(live) == "number" then
        for _, innate in pairs(ns.speedSpells) do if math.abs(innate - live) < 0.02 then speed = innate end end
        if math.abs(live - 2) < 0.02 then speed = 2 end
    end
    return family, speed, nil, nil, "PET"
end

-- family ID, attack speed, npc ID, beast entry, kind ("WILD", "PET", "OWN")
function ns.Identify(unit)
    if not read(UnitExists, unit) or read(UnitIsPlayer, unit) then return nil end
    if read(UnitPlayerControlled, unit) then return identifyPet(unit) end
    local id = npcID(unit)
    local beast = id and ns.beasts[id]
    local name, family = read(UnitCreatureFamily, unit)
    if type(family) == "number" and ns.families[family] then
        if type(name) == "string" and ns.db then ns.db.families[family] = name end
    else
        family = beast and beast[2]
    end
    if not family then return nil end
    local speed = beast and beast[5]
    if not speed or beast[9] then
        local live = read(UnitAttackSpeed, unit)
        if type(live) == "number" and live >= 0.9 and live <= 3 then speed = live end
    end
    return family, speed, id, beast, "WILD"
end

-- The active pet ---------------------------------------------------------------
local function petSpells()
    local t = {}
    local SB, bank = C_SpellBook, Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Pet
    local n = SB and read(SB.HasPetSpells)
    if type(n) ~= "number" or not bank then return t end
    for i = 1, math.min(n, 100) do
        local info = read(SB.GetSpellBookItemInfo, i, bank)
        local id = type(info) == "table" and info.spellID
        if id and not isSecret(id) then t[id] = true end
    end
    return t
end
ns.petSpells = petSpells

function ns.UpdatePet()
    ns.pet = nil
    if not read(UnitExists, "pet") then return end
    local _, family = read(UnitCreatureFamily, "pet")
    if not (family and ns.families[family]) then return end
    local level = read(UnitLevel, "pet")
    local pet = { family = family, speed = 2, ranks = {}, has = {}, learning = {}, level = type(level) == "number" and level or ns.PlayerLevel() }
    for id in pairs(petSpells()) do
        pet.known = true
        if ns.speedSpells[id] then pet.speed = ns.speedSpells[id] end
        local r = ns.ranks[id]
        if r then pet.has[id] = true; pet.ranks[r[1]] = math.max(pet.ranks[r[1]] or 0, r[2]) end
    end
    ns.pet = pet
end

-- Which ranks the hunter can already teach ---------------------------------------
-- The hunter learns a spell of their own for every rank; the pet's spell proves nothing,
-- because a freshly tamed beast knows its rank before the hunter does.
function ns.UpdateKnown()
    local known = {}
    for id, r in pairs(ns.ranks) do
        local yes = ns.char.known[id]
        local has = ns.pet and ns.pet.has[id]
        if not yes and r[4] > 0 then
            yes = read(IsPlayerSpell, r[4]) or (C_SpellBook and read(C_SpellBook.IsSpellKnown, r[4]))
        end
        if yes then
            ns.char.known[id] = true
            known[r[1]] = math.max(known[r[1]] or 0, r[2])
        elseif has then ns.pet.learning[id] = true
        end
    end
    ns.known = known
end

-- "PET": new and usable by the active pet, "NEW": new for other families,
-- "LEARNING": the active pet has it, the hunter picks it up after some fights,
-- "KNOWN": learned, "LOWER": a higher rank is learned.
function ns.TeachStatus(spellID)
    local r = ns.ranks[spellID]
    if ns.char.known[spellID] then return "KNOWN" end
    if (ns.known[r[1]] or 0) > r[2] then return "LOWER" end
    if ns.pet and ns.pet.has[spellID] then return "LEARNING" end
    local users = ns.users[r[1]]
    if ns.pet and (not users or users[ns.pet.family]) then return "PET" end
    return "NEW"
end

function ns.SpellName(spellID)
    local name = C_Spell and read(C_Spell.GetSpellName, spellID)
    return type(name) == "string" and name ~= "" and name or ns.ranks[spellID][1]
end
function ns.SpellLabel(spellID) return L.RANK:format(ns.SpellName(spellID), ns.ranks[spellID][2]) end

-- The family ability in the highest rank a pet of this level can have, else rank 1.
function ns.FamilySpell(family, level)
    local key, pick = ns.families[family][4], nil
    for id, r in pairs(ns.ranks) do
        if r[1] == key and (r[2] == 1 or r[3] <= level) and (not pick or r[2] > ns.ranks[pick][2]) then pick = id end
    end
    return pick
end

-- What the active pet lacks for its full score, and how to get it.
-- { spell = id, teach = true } if the hunter can teach it, or { spell = id, from = npc ID }.
function ns.Missing()
    local pet, out, hunter = ns.pet, {}, ns.PlayerLevel()
    if not (pet and pet.known) then return out end
    for _, key in ipairs({ ns.families[pet.family][4], "bite", "claw" }) do
        if not ns.users[key] or ns.users[key][pet.family] then
            local pick, teach, from
            for id, r in pairs(ns.ranks) do
                if r[1] == key and r[3] <= pet.level and r[2] > (pet.ranks[key] or 0) and (not pick or r[2] > ns.ranks[pick][2]) then
                    if ns.char.known[id] then pick, teach, from = id, true, nil
                    else
                        local npc = ns.Teacher(id, hunter)
                        if npc then pick, teach, from = id, nil, npc end
                    end
                end
            end
            if pick then out[#out + 1] = { spell = pick, teach = teach, from = from } end
        end
    end
    return out
end

-- Home zones of the factions. A beast there is a poor advice for the other side.
local HOME = { [1411] = "Horde", [1412] = "Horde", [1413] = "Horde", [1420] = "Horde", [1421] = "Horde",
    [1426] = "Alliance", [1429] = "Alliance", [1432] = "Alliance", [1433] = "Alliance", [1436] = "Alliance", [1438] = "Alliance", [1439] = "Alliance" }

-- Best map of a beast for this player and what it costs to go there: here, open to you, hostile, unknown.
-- blocked: maps where this beast cannot be tamed.
function ns.BeastMap(beast, blocked)
    local side, here = read(UnitFactionGroup, "player"), C_Map and read(C_Map.GetBestMapForUnit, "player")
    local pick, cost = nil, 200
    for _, map in ipairs(beast[7]) do
        local n = map == here and -3 or (HOME[map] and side and HOME[map] ~= side and 60 or 0)
        if n < cost and not (type(blocked) == "table" and blocked[map]) then pick, cost = map, n end
    end
    return pick, cost
end

-- The beast to tame for a rank: tameable now, not elite if possible, reachable, closest in level.
function ns.Teacher(spell, level)
    local pick, cost
    for id, b in pairs(ns.beasts) do
        if b[3] and b[3] <= level and ns.blocked[id] ~= true then
            for _, s in ipairs(b[8]) do
                if s == spell then
                    local n = level - b[3] + (b[6] > 0 and 100 or 0) + select(2, ns.BeastMap(b))
                    if not cost or n < cost or (n == cost and id < pick) then pick, cost = id, n end
                end
            end
        end
    end
    return pick
end

-- Tooltip ------------------------------------------------------------------------
-- Like Identify, but learns unknown beasts and leaves out what cannot be tamed:
-- then only the third value, the creature ID, comes back.
function ns.Describe(unit)
    local family, speed, id, beast, kind = ns.Identify(unit)
    if not family then return nil end
    if kind == "WILD" then
        if tamingBlocked(id) then return nil, nil, id end
        if not beast then
            ns.ObserveWild(unit, id, family)
            beast = ns.beasts[id]
        end
    end
    -- Level -1 stands for a hidden one ("??").
    local level = read(UnitLevel, unit)
    return family, speed, id, beast, kind, type(level) == "number" and level > 0 and level or nil
end

local function onUnitTooltip(tip)
    if tip ~= GameTooltip then return end
    ns.HideCard()
    if not (ns.db and ns.db.tooltip) or not isHunter() then return end
    local _, unit = read(tip.GetUnit, tip)
    if type(unit) ~= "string" then
        unit = read(UnitExists, "mouseover") and "mouseover" or nil
    end
    if not unit then return end
    -- The target already has its own card on the screen.
    if ns.TargetCardShown() and read(UnitIsUnit, unit, "target") then return end
    local family, speed, id, beast, kind, level = ns.Describe(unit)
    if family then ns.ShowCard(family, speed, beast, kind, level)
    elseif id then tip:AddLine("|cffffb84dPetScore|r  " .. L.NOT_TAMEABLE, 0.6, 0.6, 0.6) end
end

local function guarded(fn)
    return function(...)
        local ok, err = pcall(fn, ...)
        if not ok then ns.lastError = isSecret(err) and "secret error" or tostring(err) end
    end
end

-- Nameplate icons -----------------------------------------------------------------
local icons = {}
local plateUnits = {} -- every nameplate on the screen, kept from its own events
local function hideIcon(unit)
    if icons[unit] then icons[unit]:Hide(); icons[unit] = nil end
end
local function showIcon(unit)
    hideIcon(unit)
    if not isHunter() then return end
    local family, _, id, beast, kind = ns.Identify(unit)
    if kind ~= "WILD" then return end
    if family and not beast then ns.ObserveWild(unit, id, family) end
    if not ns.db.icons then return end
    if not (family and beast) or tamingBlocked(id) then return end
    local own = read(UnitLevel, unit)
    if type(own) ~= "number" or own < 1 then own = beast[3] end
    if own and own > ns.PlayerLevel() then return end
    local pick, status
    for _, spell in ipairs(beast[8]) do
        local st = ns.TeachStatus(spell)
        if st == "PET" or (st == "NEW" and not pick) then pick, status = spell, st end
        if st == "PET" then break end
    end
    local v = ns.Verdict(family, beast[5], beast)
    local isBest = ns.db.star and v and v.bis[1]
    if not (pick or isBest) then return end
    local plate = C_NamePlate and read(C_NamePlate.GetNamePlateForUnit, unit)
    if not plate then return end
    local f = plate.PetScoreIcon
    if not f then
        f = CreateFrame("Frame", nil, plate)
        f:SetHeight(22)
        f.star = f:CreateTexture(nil, "ARTWORK")
        f.star:SetSize(10, 10)
        f.star:SetAlpha(0.55)
        f.star:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcon_1")
        f.icon = f:CreateTexture(nil, "ARTWORK")
        f.icon:SetSize(20, 20)
        f.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.glow = f:CreateTexture(nil, "OVERLAY")
        f.glow:SetSize(36, 36)
        f.glow:SetPoint("CENTER", f.icon)
        f.glow:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        f.glow:SetBlendMode("ADD")
        plate.PetScoreIcon = f
    end
    -- Above the name if the plate has one that can be used, else above the plate.
    f:ClearAllPoints()
    local name = plate.UnitFrame and plate.UnitFrame.name
    if not (name and pcall(f.SetPoint, f, "BOTTOM", name, "TOP", 0, 3)) then
        f:ClearAllPoints()
        f:SetPoint("BOTTOM", plate, "TOP", 0, 2)
    end
    -- The icon of an ability not learned yet; a star for the best beast only if wanted.
    local x = 0
    f.star:SetShown(isBest and true or false)
    if isBest then f.star:ClearAllPoints(); f.star:SetPoint("LEFT", 0, 0); x = 13 end
    f.icon:SetShown(pick ~= nil); f.glow:SetShown(pick ~= nil)
    if pick then
        f.icon:SetTexture(C_Spell and read(C_Spell.GetSpellTexture, pick) or 132162)
        f.icon:ClearAllPoints(); f.icon:SetPoint("LEFT", x, 0)
        if status == "PET" then f.glow:SetVertexColor(0.45, 0.88, 0.45) else f.glow:SetVertexColor(0.95, 0.78, 0.40) end
        x = x + 20
    end
    f:SetWidth(x)
    f:Show()
    icons[unit] = f
end
local function refreshIcons()
    for unit in pairs(icons) do hideIcon(unit) end
    for unit in pairs(plateUnits) do showIcon(unit) end
end

ns.RefreshIcons = refreshIcons

-- Report --------------------------------------------------------------------------
function ns.Report()
    local out = {}
    local function add(k, v) out[#out + 1] = k .. ": " .. tostring(v) end
    local function raw(fn, ...)
        if type(fn) ~= "function" then return "no API" end
        local r = { pcall(fn, ...) }
        if not r[1] then return "error" end
        for i = 2, math.max(2, #r) do r[i] = isSecret(r[i]) and "SECRET" or tostring(r[i]) end
        return table.concat(r, " | ", 2)
    end
    local version, build, _, toc = GetBuildInfo()
    add("PetScore", ns.VERSION)
    add("client", ("%s %s %s %s"):format(tostring(version), tostring(build), tostring(toc), GetLocale()))
    add("player", raw(UnitClass, "player") .. " / " .. raw(UnitLevel, "player"))
    add("instance", raw(IsInInstance))
    for _, unit in ipairs({ "target", "pet" }) do
        add(unit .. " exists", raw(UnitExists, unit))
        add(unit .. " UnitCreatureID", raw(UnitCreatureID, unit))
        add(unit .. " npcID", npcID(unit))
        add(unit .. " in data", ns.beasts[npcID(unit) or 0] ~= nil)
        add(unit .. " family", raw(UnitCreatureFamily, unit))
        add(unit .. " speed", raw(UnitAttackSpeed, unit))
        add(unit .. " level", raw(UnitLevel, unit))
    end
    ns.UpdatePet(); ns.UpdateKnown()
    local pet, known = {}, {}
    for id in pairs(petSpells()) do pet[#pet + 1] = id end
    for id in pairs(ns.char.known) do known[#known + 1] = ns.SpellLabel(id) end
    table.sort(pet); table.sort(known)
    add("pet spells", table.concat(pet, ", "))
    add("pet level, score now", ns.pet and (tostring(ns.pet.level) .. " / " .. table.concat(ns.Scores(ns.pet.family, ns.pet.speed, ns.PlayerLevel(), ns.pet) or {}, " ")))
    add("pet speed used", ns.pet and ns.pet.speed)
    add("known ranks (" .. #known .. ")", table.concat(known, ", "))
    add("data", ns.DATA_DATE)
    add("own observations", ns.SeenCount())
    add("IsPlayerSpell", type(IsPlayerSpell))
    add("tooltip hook", ns.hooked)
    add("pet frame", tostring(PetFrame ~= nil) .. " / " .. tostring(PetFrameManaBar ~= nil))
    add("pet experience", raw(GetPetExperience))
    add("nameplate icons", ns.db.icons)
    add("last error", ns.lastError or "none")
    return table.concat(out, "\n")
end

-- Commands and events ----------------------------------------------------------------
SLASH_PETSCORE1 = "/petscore"
SlashCmdList.PETSCORE = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "" then ns.ToggleWindow()
    elseif msg == "tooltip" then
        ns.db.tooltip = not ns.db.tooltip
        print_(L.TOOLTIP .. ": " .. (ns.db.tooltip and L.ON or L.OFF))
    elseif msg == "icons" then
        ns.db.icons = not ns.db.icons
        refreshIcons()
        print_(L.ICONS .. ": " .. (ns.db.icons and L.ON or L.OFF))
    elseif msg == "options" then ns.OpenOptions()
    elseif msg == "target" then
        ns.db.target = not ns.db.target
        ns.UpdateTarget()
        print_(L.TARGET_CARD .. ": " .. (ns.db.target and L.ON or L.OFF))
    elseif msg == "reset" then
        ns.ResetTargetCard(); ns.ResetZone()
        print_(L.RESET_DONE)
    elseif msg == "zone" then print_(L.ZONE_CARD .. ": " .. (ns.ToggleZone() and L.ON or L.OFF))
    elseif msg == "xp" then
        ns.db.xp = not ns.db.xp
        ns.UpdateXP()
        print_(L.XP_BAR .. ": " .. (ns.db.xp and L.ON or L.OFF))
    elseif msg == "export" then
        if ns.SeenCount() == 0 then print_(L.NOTHING_NEW) else ns.ShowReport(ns.Export()) end
    elseif msg == "debug" then ns.ShowReport(ns.Report())
    else print_(L.HELP) end
end
function PetScore_OnCompartmentClick() ns.ToggleWindow() end

local function update()
    ns.UpdateXP(); ns.UpdatePet(); ns.TameFinished(); ns.UpdateKnown(); refreshIcons(); ns.UpdateTarget(); ns.UpdateZone(); ns.RefreshCard()
    if ns.RefreshWindow then ns.RefreshWindow() end
end
-- Waits for the last event of a burst, then looks once more: the pet's spellbook and the
-- hunter's new ability can both arrive a few seconds after the event that announces them.
local wave = 0
local function queue()
    wave = wave + 1
    local mine = wave
    for _, delay in ipairs({ 0.7, 4 }) do
        C_Timer.After(delay, function() if mine == wave then guarded(update)() end end)
    end
end

-- "You have learned ..." links the hunter's own spell: known at once, no waiting.
local byHunterSpell = {}
for id, r in pairs(ns.ranks) do if r[4] > 0 then byHunterSpell[r[4]] = id end end
local function learned(message)
    for id in message:gmatch("|Hspell:(%d+)") do
        local rank = byHunterSpell[tonumber(id)]
        if rank then ns.char.known[rank] = true end
    end
end

local frame = CreateFrame("Frame")
ns.frame = frame
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", guarded(function(_, event, arg, _, spell)
    if event == "PLAYER_LOGIN" then
        PetScoreDB = PetScoreDB or {}
        PetScoreCharDB = PetScoreCharDB or {}
        ns.db, ns.char = PetScoreDB, PetScoreCharDB
        if ns.db.tooltip == nil then ns.db.tooltip = true end
        if ns.db.icons == nil then ns.db.icons = true end
        if ns.db.star == nil then ns.db.star = false end
        if ns.db.target == nil then ns.db.target = true end
        if ns.db.zone == nil then ns.db.zone = true end
        ns.db.peek = nil -- setting of 0.9.3 and older
        if type(ns.db.scale) ~= "number" then ns.db.scale = 80 end
        if ns.db.xp == nil then ns.db.xp = true end
        ns.db.families = ns.db.families or {}
        ns.char.known = ns.char.known or {}
        ns.known = {}
        ns.ApplySeen()
        if not isHunter() then return end
        guarded(ns.BuildOptions)()
        for _, e in ipairs({ "UNIT_PET", "SPELLS_CHANGED", "LEARNED_SPELL_IN_SKILL_LINE", "PET_BAR_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_REGEN_ENABLED",
            "CHAT_MSG_SYSTEM", "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED",
            "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "MODIFIER_STATE_CHANGED",
            "PLAYER_TARGET_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD", "UNIT_PET_EXPERIENCE", "UNIT_LEVEL", "PET_UI_UPDATE" }) do
            pcall(frame.RegisterEvent, frame, e)
        end
        update()
        print_(L.LOADED)
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if not isSecret(arg) and arg then plateUnits[arg] = true; showIcon(arg) end
    elseif event == "PLAYER_TARGET_CHANGED" then ns.UpdateTarget()
    elseif event == "UNIT_PET_EXPERIENCE" or event == "PET_UI_UPDATE" then ns.UpdateXP()
    elseif event == "UNIT_LEVEL" then
        if arg == "pet" or arg == "player" then ns.UpdateXP() end
    elseif event == "MODIFIER_STATE_CHANGED" then ns.RefreshCard()
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if not isSecret(arg) and arg then plateUnits[arg] = nil; hideIcon(arg) end
    elseif event == "CHAT_MSG_SYSTEM" then
        if not isSecret(arg) and type(arg) == "string" and arg:find("|Hspell:", 1, true) then learned(arg); guarded(update)(); queue() end
    elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
        if arg == "player" and not isSecret(spell) then ns.TameStarted(spell) end
    elseif event == "UNIT_PET" then
        if arg == "player" then ns.UpdateXP(); queue() end
    else queue() end
end))

if TooltipDataProcessor and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, guarded(onUnitTooltip))
    -- The game tooltip is shared: the card must go when it turns to something else.
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", function() ns.HideCard() end)
    ns.hooked = "TooltipDataProcessor"
end
