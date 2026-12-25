local _, ns = ...

-- Learns from play: beasts missing in Data.lua and what a freshly tamed beast really
-- knows. It is used at once and can be exported for the next data release.
-- Only beast facts are stored, no character names. Nothing is sent anywhere.
local TAME_BEAST = 1515
local read = ns.read

local function entry(id)
    local seen = ns.db.seen
    seen[id] = seen[id] or {}
    return seen[id]
end

local function add(list, value)
    for _, v in ipairs(list) do if v == value then return false end end
    list[#list + 1] = value
    table.sort(list)
    return true
end

-- Puts saved observations over the shipped data. Returns true if anything was new.
local function apply(id, o)
    local b, changed = ns.beasts[id], false
    if not b then
        if not (o.family and o.min and ns.families[o.family]) then return false end
        b = { o.name or "?", o.family, o.min, o.max, o.speed, o.class or 0, {}, {} }
        ns.beasts[id] = b
        changed = true
    end
    if o.tamed and o.speed and (b[5] ~= o.speed or b[9]) then b[5], b[9], changed = o.speed, nil, true end
    if o.min and (not b[3] or o.min < b[3]) then b[3], changed = o.min, true end
    if o.max and (not b[4] or o.max > b[4]) then b[4], changed = o.max, true end
    for _, map in ipairs(o.maps or {}) do if #b[7] == 0 then add(b[7], map); changed = true end end
    for _, spell in ipairs(o.ranks or {}) do if ns.ranks[spell] then changed = add(b[8], spell) or changed end end
    if changed then ns.ResetCache() end
    return changed
end

function ns.ApplySeen()
    ns.db.seen = ns.db.seen or {}
    -- What a new data release already contains does not have to be kept.
    for id, o in pairs(ns.db.seen) do
        if not apply(id, o) then ns.db.seen[id] = nil end
    end
end

local CLASS = { elite = 1, rare = 2, rareelite = 3, worldboss = 1 }

-- A beast in the world that the data lacks. Called for tooltips and nameplates.
function ns.ObserveWild(unit, id, family)
    if not id or not family or (ns.beasts[id] and not ns.db.seen[id]) or ns.blocked[id] then return end
    -- Companions of players and NPCs can carry a family too.
    if read(UnitPlayerControlled, unit) or not read(UnitCanAttack, "player", unit) then return end
    local level, name = read(UnitLevel, unit), read(UnitName, unit)
    if type(level) ~= "number" or level < 1 or type(name) ~= "string" then return end
    local o = entry(id)
    o.name, o.family, o.class = name, family, CLASS[read(UnitClassification, unit) or ""] or 0
    o.min, o.max = math.min(o.min or level, level), math.max(o.max or level, level)
    if not o.tamed then
        local speed = read(UnitAttackSpeed, unit)
        if type(speed) == "number" and speed >= 0.9 and speed <= 3 then o.speed = math.floor(speed * 10 + 0.5) / 10 end
    end
    local map = C_Map and read(C_Map.GetBestMapForUnit, "player")
    o.maps = o.maps or {}
    if map then add(o.maps, map) end
    apply(id, o)
end

-- Taming: the spellbook of the new pet is proof, but only right after the tame,
-- before anything else has been taught.
local taming
function ns.TameStarted(spell)
    if spell ~= TAME_BEAST then return end
    local id = ns.npcID("target")
    if id then
        local _, family = read(UnitCreatureFamily, "target")
        taming = { id = id, family = family, level = read(UnitLevel, "target"), name = read(UnitName, "target"), at = GetTime() }
    end
end

function ns.TameFinished()
    local t = taming
    if not t or GetTime() - t.at > 40 then taming = nil return end
    local _, family = read(UnitCreatureFamily, "pet")
    if not family or family ~= t.family then return end
    local spells, any, speed = ns.petSpells(), false, 2
    local ranks = {}
    for id in pairs(spells) do
        any = true
        if ns.speedSpells[id] then speed = ns.speedSpells[id] end
        local r = ns.ranks[id]
        if r then ranks[#ranks + 1] = id end
    end
    if not any then return end
    taming = nil
    table.sort(ranks)
    local o = entry(t.id)
    o.name, o.family, o.tamed, o.speed, o.ranks = t.name or o.name, family, true, speed, ranks
    if type(t.level) == "number" then
        o.min, o.max = math.min(o.min or t.level, t.level), math.max(o.max or t.level, t.level)
    end
    if not apply(t.id, o) then ns.db.seen[t.id] = nil end
end

function ns.SeenCount()
    local n = 0
    for _ in pairs(ns.db.seen or {}) do n = n + 1 end
    return n
end

-- One line per beast, read by tools/update_data.py --observations.
function ns.Export()
    local out, ids = { "PETSCORE1 " .. ns.VERSION .. " " .. ns.DATA_DATE .. " " .. GetLocale() }, {}
    for id in pairs(ns.db.seen or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        local o = ns.db.seen[id]
        out[#out + 1] = table.concat({ id, o.family or "", o.min or "", o.max or "", o.speed or "", o.class or 0,
            o.tamed and 1 or 0, table.concat(o.maps or {}, ","), table.concat(o.ranks or {}, ","), (o.name or "?"):gsub(";", ",") .. "" }, ";")
    end
    return table.concat(out, "\n")
end
