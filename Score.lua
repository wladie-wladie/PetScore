local _, ns = ...

-- PetScore model. Family modifiers are game values (percent). The role value of a
-- family ability (0 to 1) and the weights are this addon's own judgement.
-- Scores are scaled so that the best beast in the game for a role gets 100.
ns.ROLES = { "TANK", "DPS", "SOLO", "PVP" }

--            damage, armor, health, ability,             TANK  DPS  SOLO  PVP
ns.families = {
    [1]   = {   0,  5,  0, "furious-howl",         0.15, 1.00, 0.35, 0.35 },
    [2]   = {  10,  0, -2, "prowl",                0.10, 0.20, 0.30, 0.60 },
    [3]   = {   7,  0,  0, "web",                  0.35, 0.05, 0.45, 1.00 },
    [4]   = {  -9,  5,  8, "swipe",                0.80, 0.35, 0.75, 0.20 },
    [5]   = { -10,  9,  4, "charge",               0.65, 0.20, 0.65, 0.80 },
    [6]   = {   0, 10, -5, "dismember",            0.20, 0.10, 0.20, 0.80 },
    [7]   = {   0,  5,  0, "demoralizing-screech", 0.90, 0.35, 0.90, 0.40 },
    [8]   = {  -5, 13, -4, "pinch",                0.25, 0.05, 0.30, 0.60 },
    [9]   = {   2,  0,  4, "thunderstomp",         0.75, 0.50, 0.70, 0.35 },
    [11]  = {  10,  3, -5, "savage-rend",          0.35, 0.25, 0.40, 0.45 },
    [12]  = {   0,  0,  5, "dust-cloud",           0.30, 0.80, 0.45, 0.45 },
    [20]  = {  -6, 10,  0, "scorpid-poison",       0.45, 0.70, 0.55, 0.50 },
    [21]  = { -10, 13,  0, "shell-shield",         0.60, 0.00, 0.50, 0.40 },
    [24]  = {   7,  0,  0, "sonic-blast",          0.25, 0.05, 0.35, 0.85 },
    [25]  = {   0,  5,  0, "tendon-rip",           0.25, 0.05, 0.30, 0.60 },
    [26]  = {   7,  0,  0, "mine",                 0.45, 0.05, 0.40, 0.80 },
    [27]  = {   7,  0,  0, "lightning-breath",     0.45, 0.45, 0.55, 0.70 },
    [319] = {   0,  5,  0, "tricksters-dance",     0.50, 0.20, 0.45, 0.50 },
}

-- Attack speed counts in PvP only: hits get proportionally weaker, so damage per second
-- stays the same, but more hits interrupt casters more often.
--                 damage, survival, ability, speed, basic attacks
ns.weights = {
    TANK = { 12, 50, 33,  0,  5 },
    DPS  = { 68,  0, 22,  0, 10 },
    SOLO = { 35, 25, 35,  0,  5 },
    PVP  = { 20, 10, 40, 30,  0 },
}

-- Bite hits harder but has a cooldown, Claw fills the gaps. Families with both use focus best.
local BITE, CLAW = 0.4, 0.6

-- Pet spellbook passives that change the innate attack speed.
ns.speedSpells = {
    [1263110] = 1.0, [1263109] = 1.2, [1263107] = 1.3, [1263104] = 1.4, [1263102] = 1.5,
    [1263100] = 1.6, [1263099] = 1.7, [1263111] = 2.4, [1263113] = 2.5,
}

local function clamp(x) return math.max(0, math.min(1, x)) end

local firstLevel = {}
for _, r in pairs(ns.ranks) do
    if not firstLevel[r[1]] or r[3] < firstLevel[r[1]] then firstLevel[r[1]] = r[3] end
end
-- Highest rank a pet of this level can use, 0 if none.
local bestRank = {}
function ns.BestRank(key, level)
    local at = key .. level
    if not bestRank[at] then
        local best = 0
        for _, r in pairs(ns.ranks) do if r[1] == key and r[3] <= level and r[2] > best then best = r[2] end end
        bestRank[at] = best
    end
    return bestRank[at]
end
function ns.AbilityLevel(family) return firstLevel[ns.families[family][4]] or 1 end

-- The five parts of a score. Without pet: what the family can reach at this level, fully
-- trained. With pet: what that very pet knows now, lower ranks count in proportion.
local function parts(family, speed, role, level, pet)
    local f, w = ns.families[family], ns.weights[ns.ROLES[role]]
    -- The floors keep the gaps modest: families differ by tens of percent, not several times.
    local damage = (f[1] + 30) / 40
    -- Armor lowers only part of the damage taken, so it counts for half of health.
    local survival = ((1 + f[3] / 100) * (1 + f[2] / 200) - 0.80) / 0.31
    local function has(key, value)
        if ns.users[key] and not ns.users[key][family] then return 0 end
        local can = ns.BestRank(key, pet and pet.level or level)
        if can == 0 then return 0 end
        return pet and value * math.min(1, (pet.ranks[key] or 0) / can) or value
    end
    local fast = 2.5 - (speed or 2)
    return { w[1] * clamp(damage), w[2] * clamp(survival), w[3] * has(f[4], f[4 + role]),
        w[4] * clamp(fast / 1.5), w[5] * (has("bite", BITE) + has("claw", CLAW)) }
end
local function raw(...)
    local sum = 0
    for _, v in ipairs(parts(...)) do sum = sum + v end
    return sum
end

local top, bis, sums = {}, {}, {}
function ns.ResetCache() top, bis, sums = {}, {}, {} end

local function best(role, level)
    local key = role .. ":" .. level
    if not top[key] then
        local m = 0
        for _, b in pairs(ns.beasts) do m = math.max(m, raw(b[2], b[5], role, level)) end
        top[key] = m
    end
    return top[key]
end

-- Score relative to the best beast of the whole game for a hunter of this level.
function ns.Score(family, speed, role, level, pet)
    if not ns.families[family] then return nil end
    level = level or 60
    return math.floor(raw(family, speed, role, level, pet) / best(role, level) * 100 + 0.5)
end

function ns.Scores(family, speed, level, pet)
    if not ns.families[family] then return nil end
    local t = {}
    for i = 1, #ns.ROLES do t[i] = ns.Score(family, speed, i, level, pet) end
    return t
end

-- All roles together: of two beasts equal in one role the stronger overall is the better one.
-- A speed nobody has confirmed gives no advantage here.
local NORMAL_SPEED = 2
local function total(b, level)
    local speed = not b[9] and b[5] or NORMAL_SPEED
    local key = b[2] .. ":" .. speed .. ":" .. level
    if not sums[key] then
        local n = 0
        for i = 1, #ns.ROLES do n = n + ns.Score(b[2], speed, i, level) end
        sums[key] = n
    end
    return sums[key]
end

-- The same parts in score points, for the explanation in the card.
function ns.ScoreParts(family, speed, role, level, pet)
    local t = parts(family, speed, role, level, pet)
    for i, v in ipairs(t) do t[i] = v / best(role, level) * 100 end
    return t
end

-- True when every known home of the beast is on the not-tameable list.
local function never(id, b)
    local x = ns.blocked[id]
    if type(x) ~= "table" then return x == true end
    for _, map in ipairs(b[7]) do if not x[map] then return false end end
    return true
end

-- Highest score a hunter of this level can tame right now.
function ns.BestTameable(role, level)
    local key = role .. ":" .. level
    if not bis[key] then
        local m = 0
        for id, b in pairs(ns.beasts) do
            if b[3] and b[3] <= level and not never(id, b) then
                m = math.max(m, ns.Score(b[2], b[5], role, level))
            end
        end
        bis[key] = m
    end
    return bis[key]
end

-- Beasts of a map worth a tame: better than the pet in some role, at most a handful.
-- One row per family, but every rare beast has its own.
function ns.Better(map, level, pet, limit)
    local groups, out = {}, {}
    local mine = pet and ns.Scores(pet.family, pet.speed, level)
    for id, b in pairs(ns.beasts) do
        local here = ns.spots[id] and ns.spots[id][map]
        local bad = ns.blocked[id]
        if here and b[3] and b[3] <= level and not (bad == true or type(bad) == "table" and bad[map]) then
            local rare = b[6] >= 2
            local g = { id = id, beast = b, rare = rare, value = 0, role = 1, scores = ns.Scores(b[2], b[5], level), places = #here, total = total(b, level) }
            for i = 1, #ns.ROLES do
                local v = mine and g.scores[i] - mine[i] or g.scores[i]
                if v > g.value then g.value, g.role = v, i end
            end
            -- The better one stands for its family; of equals the stronger overall,
            -- and only of full equals the easiest: not elite, more places.
            local key = rare and id or "f" .. b[2]
            local o = groups[key]
            if not o or g.value > o.value or (g.value == o.value and (g.total > o.total or (g.total == o.total and (b[6] < o.beast[6]
                or (b[6] == o.beast[6] and (g.places > o.places or (g.places == o.places and id < o.id))))))) then
                groups[key] = g
            end
        end
    end
    for _, g in pairs(groups) do if g.value >= 5 then out[#out + 1] = g end end
    table.sort(out, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        if a.rare ~= b.rare then return b.rare end
        return a.id < b.id
    end)
    -- First the best for every role, then whatever else is good.
    local list, taken, roles = {}, {}, {}
    for _, g in ipairs(out) do if not roles[g.role] and #list < limit then roles[g.role], taken[g] = true, true; list[#list + 1] = g end end
    for _, g in ipairs(out) do if g.rare and not taken[g] and #list < limit then taken[g] = true; list[#list + 1] = g end end
    for _, g in ipairs(out) do if not taken[g] and #list < limit then list[#list + 1] = g end end
    table.sort(list, function(a, b) if a.value ~= b.value then return a.value > b.value end return a.id < b.id end)
    return list, mine ~= nil
end

-- The best families of the whole game for a role: level 60, everything trained.
-- Every family is shown by its best beast: the score in the role, then all roles together.
-- Only among full equals the one that is easiest to get: tameable now, not elite, friendly land.
local FINAL, ELITE, RARE, NO_PLACE, LATER = 60, 300, 15, 40, 100
function ns.BestInGame(role, level, limit)
    local groups, out = {}, {}
    for id, b in pairs(ns.beasts) do
        if b[3] and ns.families[b[2]] and not never(id, b) then
            local score, sum, g = ns.Score(b[2], b[5], role, FINAL), total(b, FINAL), groups[b[2]]
            if not g or score > g.score or (score == g.score and sum >= g.total) then
                local map, cost = ns.BeastMap(b, ns.blocked[id])
                if not (map and ns.spots[id] and ns.spots[id][map]) then cost = cost + NO_PLACE end
                cost = cost + (b[3] > level and LATER + b[3] - level or level - b[3])
                    + ((b[6] == 1 or b[6] == 3) and ELITE or 0) + (b[6] >= 2 and RARE or 0)
                if not g or score > g.score or sum > g.total or cost < g.cost or (cost == g.cost and id < g.id) then
                    groups[b[2]] = { id = id, beast = b, rare = b[6] >= 2, score = score, value = score, total = sum, cost = cost, map = map, role = role }
                end
            end
        end
    end
    for _, g in pairs(groups) do out[#out + 1] = g end
    table.sort(out, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.total ~= b.total then return a.total > b.total end
        return a.id < b.id
    end)
    for i = #out, limit + 1, -1 do out[i] = nil end
    return out
end

function ns.Spots(id, map)
    local t, out = ns.spots[id] and ns.spots[id][map] or "", {}
    for x, y in t:gmatch("(%d%d%d)(%d%d%d)") do out[#out + 1] = { tonumber(x) / 1000, tonumber(y) / 1000 } end
    return out
end

function ns.List(role, level, all)
    local t = {}
    for id, b in pairs(ns.beasts) do
        if b[3] and not never(id, b) and (all or b[3] <= level) then
            t[#t + 1] = { id = id, beast = b, score = ns.Score(b[2], b[5], role, level), total = total(b, level) }
        end
    end
    local function distance(e)
        local lo, hi = e.beast[3], e.beast[4]
        return level < lo and lo - level or (level > hi and level - hi or 0)
    end
    table.sort(t, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.total ~= b.total then return a.total > b.total end
        local x, y = distance(a), distance(b)
        if x ~= y then return x < y end
        return a.id < b.id
    end)
    return t
end
