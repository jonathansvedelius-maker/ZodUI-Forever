local ADDON, ns = ...
local T = ns.T

-- Next steps: where to level now, shown at the top of the quest overview (Modules\Quests.lua).
--   zone        where the most quests you have not done wait at your level, from QuestieDB (nothing of it
--               ships here), weighed by your own XP per hour there (Leveling coach)
--   dungeon     the best dungeon for your level from Dungeon quests (ForeverDungeonJournal); a leveling
--               guide's pick goes first when one is installed
--   talent      the next talent point by a leveling guide, in the spec your points so far follow
--   class quest the next quest only your class can take, from QuestieDB
--
-- Guides are not part of ZodUI. A separate addon may set the global ZodUI_RouteData, read here as data
-- and checked field by field, never run:
--   ZodUI_RouteData = {
--       talents = { WARRIOR = { guide = "...", author = "...", specs = { { name = "Arms", levels = { [10] = "Improved Rend", ... } } } } },
--       dungeons = { Horde = { { level = 13, name = "Ragefire Chasm", must = true }, ... }, Alliance = { ... } },
--   }
-- Without it the zone, dungeon and class quest still show; only the talent and the guide's dungeon pick need it.

local M = ns:NewModule("route", {
    title = "Next steps",
    desc = "Where to level now, at the top of the quest overview: the zone with the most quests left at your level, "
        .. "the dungeon to run, your next talent point and your next class quest. Built from open sources (QuestieDB, "
        .. "ForeverDungeonJournal): most quests left first, weighed by how fast you level there.",
    defaults = { enabled = true },
    options = {
        { type = "note", text = "Shown at the top of the Quests panel; its right-click menu switches the lines off. "
            .. "Talents and a guide's dungeon picks need a guide data addon (ZodUI_RouteData).", lines = 3 },
    },
})

local BELOW, ABOVE = 2, 3   -- quests this many levels under or over yours count for a zone
local SOON = 1              -- quests you may take at one level more count too
local GREY = 0.6            -- a quest under your level counts for this much
local ZONE_MIN = 600        -- seconds in a zone before your own XP per hour there counts
local PACE_LOW, PACE_HIGH = 0.75, 1.5
local SHOWN = 3             -- zones named in the tooltip
local GUIDE_EARLY, GUIDE_LATE = 1, 6 -- a guide's dungeon is its pick from a level before to this many after
local AGAIN = 60            -- seconds before quests done ask for the zones to be counted again
local ZONE_TYPE = 3         -- Enum.UIMapType.Zone

local Plain = ns.Plain
local function Num(v)
    v = Plain(v)
    return type(v) == "number" and v == v and v or nil
end
local function Str(v)
    v = Plain(v)
    return type(v) == "string" and v ~= "" and v or nil
end
local function List(v) return type(v) == "table" and v or {} end

-- a & b for whole numbers, with the game's bit library when it is there.
local function Band(a, b)
    if bit and bit.band then return bit.band(a, b) end
    local out, p = 0, 1
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then out = out + p end
        a, b, p = math.floor(a / 2), math.floor(b / 2), p * 2
    end
    return out
end

local function DB()
    local db = rawget(_G, "LibQuestieDB")
    return type(db) == "table" and type(db.Quest) == "table" and db or nil
end

local function Read(field, id)
    local db = DB()
    local get = db and db.Quest[field]
    if type(get) ~= "function" then return nil end
    local ok, v = pcall(get, id)
    return ok and v or nil
end

local function Done(id)
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and Plain(C_QuestLog.IsQuestFlaggedCompleted(id)) and true or false
end

local function InLog(id)
    return C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id) ~= nil or false
end

local function Faction()
    return UnitFactionGroup and Str(UnitFactionGroup("player"))
end

local function Class()
    local _, token, id = UnitClass("player")
    return Str(token), Num(id)
end

---------------------------------------------------------------------------
-- Reading QuestieDB once a level
---------------------------------------------------------------------------

-- Which quests are yours to take: the race and class masks, read from QuestieDB's own enums.
local function Masks(db)
    local enum = type(db.Enum) == "table" and db.Enum or {}
    local races = type(enum.factionRaceMasks) == "table" and Num(enum.factionRaceMasks[Faction() or ""]) or nil
    local token, id = Class()
    local classes = type(enum.classKeys) == "table" and token and Num(enum.classKeys[token]) or nil
    if not classes and id and id > 0 then classes = 2 ^ (id - 1) end
    return races, classes
end

local function Allowed(mask, mine)
    mask = Num(mask)
    if not mask or mask == 0 or not mine then return true end
    return Band(mask, mine) ~= 0
end

-- Whether a quest's prerequisites are done: any one of preQuestSingle, every one of preQuestGroup.
local function Open(id)
    local single = List(Read("preQuestSingle", id))
    if #single > 0 then
        local any = false
        for _, p in ipairs(single) do
            if Num(p) and Done(p) then any = true break end
        end
        if not any then return false end
    end
    for _, p in ipairs(List(Read("preQuestGroup", id))) do
        if Num(p) and not Done(p) then return false end
    end
    return true
end

local function Repeats(id)
    local flags = Num(Read("specialFlags", id))
    return flags and Band(flags, 1) ~= 0 or false
end

local counted       -- { level, at, zones = { { map, name, quests, score, pace } }, class = { now, soon } }
local dirtyAt = 0   -- when quests were done since the count

local function MapInfo(map)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    return type(info) == "table" and info or nil
end

-- Your own XP per hour in a zone against your pace (Leveling coach): above 1 levels faster there.
local function PaceIn(name)
    local coach = ns.modules.coach
    local z = ns.chardb and ns.chardb.coach and ns.chardb.coach.zones and ns.chardb.coach.zones[name]
    if not (coach and coach.enabled and coach.Pace and type(z) == "table" and (Num(z.time) or 0) >= ZONE_MIN and (Num(z.xp) or 0) > 0) then return nil end
    local pace = coach:Pace()
    if not pace or pace <= 0 then return nil end
    return math.max(PACE_LOW, math.min(PACE_HIGH, (z.xp / z.time * 3600) / pace))
end

-- A few thousand quests read in one frame is a hitch at every new level, so this is run as a coroutine: Rest hands the
-- frame back now and then.
local CHUNK = 300 -- quests looked at in one go
local function Rest(n)
    if n % CHUNK == 0 then coroutine.yield() end
end

local function Count(level)
    local db = DB()
    local all = db and type(db.Quest.GetAllIds) == "function" and select(2, pcall(db.Quest.GetAllIds))
    if type(all) ~= "table" then return nil end
    local geo = ns.modules.questplan and ns.modules.questplan.Geo
    local maps = geo and geo.Zones() or {}
    local races, classes = Masks(db)
    local byMap, classNow, classSoon = {}, nil, nil
    for n, id in ipairs(all) do
        Rest(n)
        id = Num(id)
        local need = id and Num(Read("requiredLevel", id)) or 0
        if id and need <= level + SOON and not Done(id) and not Repeats(id) and Allowed(Read("requiredRaces", id), races) then
            local ql = Num(Read("questLevel", id)) or need
            local forClass = Num(Read("requiredClasses", id))
            if forClass and forClass > 0 then
                -- A class quest: yours, open now or the next to open.
                if Allowed(forClass, classes) and not InLog(id) and Open(id) then
                    local q = { id = id, name = Str(Read("name", id)) or ("Quest " .. id), need = need, level = ql }
                    if need <= level then
                        if not classNow or need > classNow.need then classNow = q end
                    elseif not classSoon or need < classSoon.need then
                        classSoon = q
                    end
                end
            elseif ql >= level - BELOW and ql <= level + ABOVE then
                local area = Num(Read("zoneOrSort", id))
                local map = area and area > 0 and maps[area]
                if map then
                    local z = byMap[map] or { map = map, quests = 0, score = 0 }
                    z.quests = z.quests + 1
                    z.score = z.score + (ql >= level and 1 or GREY)
                    byMap[map] = z
                end
            end
        end
    end
    -- The class quests past your level: the next to open.
    if not classSoon then
        for n, id in ipairs(all) do
            Rest(n)
            id = Num(id)
            local need = id and Num(Read("requiredLevel", id))
            local forClass = id and Num(Read("requiredClasses", id))
            if need and need > level + SOON and forClass and forClass > 0 and Allowed(forClass, classes)
                and Allowed(Read("requiredRaces", id), races) and not Done(id) and not Repeats(id)
                and (not classSoon or need < classSoon.need) and #List(Read("preQuestSingle", id)) == 0 and #List(Read("preQuestGroup", id)) == 0 then
                classSoon = { id = id, name = Str(Read("name", id)) or ("Quest " .. id), need = need }
            end
        end
    end
    local zones = {}
    for map, z in pairs(byMap) do
        local info = MapInfo(map)
        if not info or Num(info.mapType) == nil or Num(info.mapType) == ZONE_TYPE then
            z.name = info and Str(info.name) or ("Map " .. map)
            z.pace = PaceIn(z.name)
            z.score = z.score * (z.pace or 1)
            zones[#zones + 1] = z
        end
    end
    table.sort(zones, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.name < b.name
    end)
    return { level = level, at = GetTime and GetTime() or 0, zones = zones, class = { now = classNow, soon = classSoon } }
end

local job -- { level, co, at }: the count being made

local function Step()
    if not job then return end
    local mine = job
    local ok, result = coroutine.resume(mine.co, mine.level)
    if job ~= mine then return end
    if ok and coroutine.status(mine.co) ~= "dead" then
        ns.After(0.01, function() if job == mine then Step() end end)
        return
    end
    job = nil
    if not ok then error(result, 0) end
    counted = result or nil
    if counted then counted.at = mine.at end -- quests done while it was counting still count as news
    if mine.later then ns.Refresh() end
end

-- The count for your level: made again at a new level, and a while after quests are done. A large one takes some frames:
-- until it is there you get the last one for this level, or nil.
function M:Counted()
    local level = ns.Level() or 1
    local now = GetTime and GetTime() or 0
    if counted and counted.level == level and not (dirtyAt > counted.at and now - counted.at >= AGAIN) then return counted end
    if not DB() then counted = nil return nil end
    if not job or job.level ~= level then
        job = { level = level, co = coroutine.create(Count), at = now }
        Step()
        if job then job.later = true end
    end
    return counted and counted.level == level and counted or nil
end

function M.Forget() counted, dirtyAt, job = nil, 0, nil end

M:On("QUEST_TURNED_IN", function() dirtyAt = GetTime and GetTime() or 0 end)
M:On("PLAYER_LEVEL_UP", function() counted, job = nil, nil end)

---------------------------------------------------------------------------
-- A leveling guide, when one is installed
---------------------------------------------------------------------------

local function Guide()
    local g = rawget(_G, "ZodUI_RouteData")
    return type(g) == "table" and g or nil
end

-- The names of the talents you have points in.
local function Learned()
    local out = {}
    if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then return out end
    pcall(function()
        for tab = 1, GetNumTalentTabs() or 0 do
            for i = 1, GetNumTalents(tab) or 0 do
                local name, _, _, _, rank = GetTalentInfo(tab, i)
                if Str(name) and (Num(rank) or 0) > 0 then out[name] = true end
            end
        end
    end)
    return out
end

-- The guide's spec your points so far follow: the one with the most of its talents up to your level learned.
function M.Spec(level)
    local g = Guide()
    local token = Class()
    local mine = g and type(g.talents) == "table" and token and g.talents[token]
    if type(mine) ~= "table" then return nil end
    local learned, best, most = Learned(), nil, -1
    for _, spec in ipairs(List(mine.specs)) do
        if type(spec) == "table" and type(spec.levels) == "table" then
            local n = 0
            for l = 10, level do
                local name = Str(spec.levels[l])
                if name and learned[name] then n = n + 1 end
            end
            if n > most then best, most = spec, n end
        end
    end
    return best, mine
end

local function Unspent()
    local ok, n = pcall(function() return UnitCharacterPoints and UnitCharacterPoints("player") end)
    return ok and Num(n) or 0
end

-- { level, name, spec, guide, now }: the talent for the point you have to spend, else the next one.
function M:Talent()
    local level = ns.Level() or 1
    local spec, guide = M.Spec(level)
    if not spec then return nil end
    local now = Unspent() > 0
    local at = now and math.max(10, level - Unspent() + 1) or math.max(10, level + 1)
    for l = at, 60 do
        local name = Str(spec.levels[l])
        if name then
            return { level = l, name = name, spec = Str(spec.name) or "?", guide = Str(guide.guide), author = Str(guide.author), now = now and l <= level }
        end
    end
    return nil
end

-- The guide's dungeon for your level: { name, level, must }.
function M.GuidePick(level)
    local g = Guide()
    local mine = g and type(g.dungeons) == "table" and g.dungeons[Faction() or ""]
    local best
    for _, d in ipairs(List(mine)) do
        local at, name = type(d) == "table" and Num(d.level), type(d) == "table" and Str(d.name)
        if at and name and level >= at - GUIDE_EARLY and level <= at + GUIDE_LATE then
            if not best or (d.must and not best.must) or (not d.must == not best.must and at > best.level) then
                best = { name = name, level = at, must = d.must and true or false }
            end
        end
    end
    return best
end

local function Same(a, b)
    a, b = a:lower():gsub("^the ", ""), b:lower():gsub("^the ", "")
    return a:find(b, 1, true) or b:find(a, 1, true)
end

-- { name, range, quests, blues, pick (a guide's), soon }: the dungeon to run now.
function M:Dungeon()
    local level = ns.Level() or 1
    local pick = M.GuidePick(level)
    local dq = ns.modules.dungeons
    local ranked = dq and dq.enabled and dq.Rank and dq:Rank(level) or {}
    if pick then
        for _, r in ipairs(ranked) do
            if Same(r.dungeon.name, pick.name) then
                return { name = r.dungeon.name, min = r.dungeon.min, max = r.dungeon.max, quests = #r.left, blues = r.blues, pick = pick, soon = r.soon }
            end
        end
        return { name = pick.name, pick = pick }
    end
    local r = ranked[1]
    if r then return { name = r.dungeon.name, min = r.dungeon.min, max = r.dungeon.max, quests = #r.left, blues = r.blues, soon = r.soon } end
    return nil
end

---------------------------------------------------------------------------
-- The lines
---------------------------------------------------------------------------

local function Plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local function ZoneTip(c)
    local lines = { T.Paint("Quests left at your level", T.GOLD) }
    for i = 1, math.min(SHOWN, #c.zones) do
        local z = c.zones[i]
        lines[#lines + 1] = z.name .. ": " .. Plural(z.quests, "quest")
            .. (z.pace and string.format("  |cff999999you level %s here|r", z.pace >= 1 and "faster" or "slower") or "")
    end
    lines[#lines + 1] = "|cff999999From QuestieDB: quests you have not done, " .. BELOW .. " levels under to " .. ABOVE .. " over yours. Click opens the map.|r"
    return table.concat(lines, "\n")
end

-- The rows for the quest overview: { left, right, tip, click, dim }.
function M:Rows()
    if not self.enabled then return {} end
    local rows = {}
    local level = ns.Level() or 1
    local c = level < 60 and self:Counted() or nil
    local z = c and c.zones[1]
    if z then
        rows[#rows + 1] = { left = "Zone: " .. z.name, right = Plural(z.quests, "quest"), tip = ZoneTip(c),
            click = function() if C_Map and C_Map.OpenWorldMap then pcall(C_Map.OpenWorldMap, z.map) end end }
    end
    local d = level < 60 and self:Dungeon() or nil
    if d then
        local right = d.pick and d.pick.must and "guide: must" or (d.min and (d.min .. "-" .. d.max)) or ("from " .. d.pick.level)
        local tip = { T.Paint(d.name, T.GOLD) }
        if d.quests then tip[#tip + 1] = Plural(d.quests, "quest") .. " left" .. (#d.blues > 0 and (", blue: " .. table.concat(d.blues, ", ")) or "") end
        if d.soon then tip[#tip + 1] = "Opens at " .. d.min .. ": pick its quests up on the way." end
        if d.pick then tip[#tip + 1] = "|cff999999A leveling guide's pick from level " .. d.pick.level .. (d.pick.must and ", not to skip" or "") .. ".|r" end
        tip[#tip + 1] = "|cff999999The Dungeon quests page lists its quests.|r"
        rows[#rows + 1] = { left = "Dungeon: " .. d.name, right = right, tip = table.concat(tip, "\n") }
    end
    local t = level < 60 and self:Talent() or nil
    if t then
        rows[#rows + 1] = { left = (t.now and T.Paint("Talent: ", T.GREEN) or "Talent: ") .. t.name,
            right = t.now and "spend now" or ("at " .. t.level),
            tip = T.Paint(t.spec, T.GOLD) .. (t.guide and ("\n" .. t.guide .. (t.author and (" by " .. t.author) or "")) or "")
                .. "\n|cff999999The spec your points so far follow.|r" }
    end
    local q = c and (c.class.now or c.class.soon)
    if q then
        local now = q.need <= level
        rows[#rows + 1] = { left = "Class quest: " .. q.name, right = now and "take it now" or ("at " .. q.need),
            tip = q.name .. "\n|cff999999Only your class can take it. From QuestieDB.|r" }
    end
    return rows
end
