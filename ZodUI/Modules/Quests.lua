local ADDON, ns = ...
local T = ns.T

-- Quest overview: your quest log as a plan. How many quests are ready and where they are handed in, then where
-- the rest are done, each in a short walking order from where you stand. The plan follows your own log only and
-- never says which quests to take. Above it, when on, Next steps (Modules\Route.lua) says where to level now.
-- A widget on the screen, /zod quests in chat.
--
-- Where things are comes from QuestieDB when it is there (its public LibQuestieDB; nothing of it ships here),
-- else from the game's own quest marks. It is another addon's data: a shape this does not know is a quest
-- without a place, never an error. "Short" is the distance as the crow flies: no flight paths, boats or hills.

local M = ns:NewModule("questplan", {
    title = "Quest overview",
    desc = "Your quest log as a plan: how many quests are ready and where to hand them in, and where to do the rest, "
        .. "in a short walking order from where you stand. A click sets a waypoint. /zod quests.",
    needs = { "QuestieDB" },
    defaults = { enabled = true },
    options = {
        { type = "note", text = "/zod quests panel shows or hides it on the screen. Shift-drag its title to move it; right-click it to change its size and lines.", lines = 2 },
    },
})

local MOVED = 150       -- yards you walk before the order is worked out again
local SAME_STOP = 120   -- yards between two hand-ins that are one stop (a village)
local SAME_CAMP = 200   -- yards between two quests' places that are done on one walk
local SHARED = 200      -- yards a place may lie further off for each other quest done there too
local PERCENT = 30      -- about how many yards one percent of a zone map is, when the game gives no yards
local OVERSEAS, UNKNOWN = 100000, 50000 -- what another continent, or a place with no yards, costs
local SPREAD = 6        -- percent of the map one camp of a quest's monsters reaches
local CAMPS = 6         -- camps kept for a quest
local SOURCES = 20      -- monsters or objects looked at for one item
local POINTS = 400      -- spots looked at for one quest
local PASSES = 50

local Plain = ns.Plain

local function Num(v)
    v = Plain(v)
    return type(v) == "number" and v == v and v or nil
end

local function Str(v)
    v = Plain(v)
    return type(v) == "string" and v ~= "" and v or nil
end

local function Count(n, one) return n .. " " .. one .. (n == 1 and "" or "s") end

---------------------------------------------------------------------------
-- Places
---------------------------------------------------------------------------

-- A place: { map, x, y (0-100), who, place, c, wx, wy }; c, wx, wy is where it is in the world, in yards.
local function Spot(map, x, y, who, place)
    local s = { map = map, x = x, y = y, who = who, place = place }
    if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
        local c, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x / 100, y / 100))
        if Num(c) and type(pos) == "table" then
            local wx, wy = Num(pos.x), Num(pos.y)
            if wx and wy then s.c, s.wx, s.wy = Num(c), wx, wy end
        end
    end
    return s
end

local function Yards(a, b)
    if a.c and a.c == b.c then return math.sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
end

local function Cost(a, b)
    local yards = Yards(a, b)
    if yards then return yards end
    if a.map == b.map then return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) * PERCENT end
    return (a.c and b.c) and OVERSEAS or UNKNOWN
end

local here -- the last place you were seen: it stands in while the game gives none (a dungeon)
local function Here()
    local x, y, map = ns.Coords()
    if x and map then here = Spot(map, x, y) end
    return here
end

local function MapName(map)
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    return info and Str(info.name) or "?"
end

-- The village or field a place is in. The game says so only where you have been; else who stands there, or the zone.
local function PlaceName(s)
    if s.place then return s.place end
    if s.label == nil then
        local ok, name = pcall(function()
            local E = C_MapExplorationInfo
            if not (E and E.GetExploredAreaIDsAtPosition and C_Map.GetAreaInfo and CreateVector2D) then return nil end
            local areas = E.GetExploredAreaIDsAtPosition(s.map, CreateVector2D(s.x / 100, s.y / 100))
            return type(areas) == "table" and Num(areas[1]) and Str(C_Map.GetAreaInfo(areas[1])) or nil
        end)
        s.label = ok and name or false
    end
    return s.label or (s.who and (s.who .. ", " .. MapName(s.map))) or MapName(s.map)
end

local function Where(s)
    return string.format("%s (%.0f, %.0f)", MapName(s.map), s.x, s.y)
end

---------------------------------------------------------------------------
-- QuestieDB
---------------------------------------------------------------------------

local maps, doors -- area id -> map id; area id of a dungeon -> { name, at = { { area, x, y }, ... } }

local function DB()
    local db = rawget(_G, "LibQuestieDB")
    return type(db) == "table" and type(db.Quest) == "table" and type(db.Npc) == "table" and db or nil
end

-- One field of one entry: DB().Npc.spawns(id). nil for anything that is not there or fails.
local function Read(kind, field, id)
    local db = DB()
    local entity = db and db[kind]
    local get = type(entity) == "table" and entity[field]
    if type(get) ~= "function" or not Num(id) then return nil end
    local ok, v = pcall(get, id)
    return ok and v or nil
end

local function List(v) return type(v) == "table" and v or {} end

-- QuestieDB keeps "area id = map id" as text; the pairs are read out of it, not run.
local function Zones()
    if maps then return end
    local db = DB()
    if not db then return end
    maps, doors = {}, {}
    local zone = type(db.Support) == "table" and type(db.Support.Get) == "function" and db.Support.Get("ZoneDB")
    local p = type(zone) == "table" and List(zone.private) or {}
    for _, text in ipairs({ Str(p.areaIdToUiMapId) or "", Str(p.areaIdToUiMapIdOverride) or "" }) do
        for area, map in text:gmatch("%[(%d+)%]%s*=%s*(%d+)") do maps[tonumber(area)] = tonumber(map) end
    end
    for area, d in pairs(List(p.dungeons)) do
        if type(d) == "table" and type(d[4]) == "table" then
            local door = { name = Str(d[1]), at = d[4] }
            doors[area] = door
            for _, other in ipairs(List(d[2])) do doors[other] = doors[other] or door end
        end
    end
end

local function AddPoint(out, area, x, y, who, place)
    local map = maps[area]
    x, y = Num(x), Num(y)
    if map and map > 0 and x and y and x >= 0 and y >= 0 and #out < POINTS then
        out[#out + 1] = { map = map, x = x, y = y, who = who, place = place }
    end
end

-- The spots of a spawn list ({ [area] = { { x, y }, ... } }); one inside a dungeon is its entrance.
local function AddSpawns(out, spawns, who)
    for area, points in pairs(List(spawns)) do
        local door = doors[area]
        if door then
            for _, e in ipairs(door.at) do
                if type(e) == "table" then AddPoint(out, e[1], e[2], e[3], who, door.name) end
            end
        else
            for _, p in ipairs(List(points)) do
                if type(p) == "table" then AddPoint(out, area, p[1], p[2], who) end
            end
        end
    end
end

local function AddNpc(out, id) AddSpawns(out, Read("Npc", "spawns", id), Str(Read("Npc", "name", id))) end
local function AddObject(out, id) AddSpawns(out, Read("Object", "spawns", id), Str(Read("Object", "name", id))) end

local function AddItem(out, id)
    for i, npc in ipairs(List(Read("Item", "npcDrops", id))) do
        if i <= SOURCES then AddNpc(out, npc) end
    end
    for i, object in ipairs(List(Read("Item", "objectDrops", id))) do
        if i <= SOURCES then AddObject(out, object) end
    end
end

-- Whether the objective about `name` is met: every one of the quest's objectives that names it is.
local function Met(objectives, name)
    if not name then return false end
    name = name:lower()
    local named = false
    for _, o in ipairs(objectives) do
        if o.text:lower():find(name, 1, true) then
            if not o.done then return false end
            named = true
        end
    end
    return named
end

-- Spots close together as one camp, the biggest camps first; a stray or two beside a big camp is left out.
local function Camps(points, spread)
    local camps = {}
    for _, p in ipairs(points) do
        local into
        for _, c in ipairs(camps) do
            if c.map == p.map and c.place == p.place and math.abs(c.x - p.x) <= spread and math.abs(c.y - p.y) <= spread then into = c break end
        end
        if into then
            into.x = into.x + (p.x - into.x) / (into.n + 1)
            into.y = into.y + (p.y - into.y) / (into.n + 1)
            into.n = into.n + 1
        else
            camps[#camps + 1] = { map = p.map, x = p.x, y = p.y, who = p.who, place = p.place, n = 1 }
        end
    end
    table.sort(camps, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        if a.map ~= b.map then return a.map < b.map end
        if a.x ~= b.x then return a.x < b.x end
        return a.y < b.y
    end)
    local out = {}
    for i = 1, math.min(CAMPS, #camps) do
        local c = camps[i]
        if c.n * 7 >= camps[1].n then out[#out + 1] = Spot(c.map, c.x, c.y, c.who, c.place) end
    end
    return out
end

-- Where QuestieDB says to go for a quest: its hand-in when it is ready, else its objectives left.
local function FromQuestie(q)
    Zones()
    if not maps then return {} end
    local points = {}
    if q.ready then
        local by = List(Read("Quest", "finishedBy", q.id))
        for _, id in ipairs(List(by[1])) do AddNpc(points, id) end
        for _, id in ipairs(List(by[2])) do AddObject(points, id) end
        return Camps(points, 2)
    end
    local o = List(Read("Quest", "objectives", q.id))
    local function Each(list, kind, add)
        for _, t in ipairs(List(list)) do
            if type(t) == "table" and not (Met(q.objectives, Str(t[2])) or Met(q.objectives, Str(Read(kind, "name", t[1])))) then
                add(points, t[1])
            end
        end
    end
    Each(o[1], "Npc", AddNpc)
    Each(o[2], "Object", AddObject)
    Each(o[3], "Item", AddItem)
    for _, t in ipairs(List(o[5])) do -- any of several monsters counts
        if type(t) == "table" and not (Met(q.objectives, Str(t[3])) or Met(q.objectives, Str(Read("Npc", "name", t[2])))) then
            for i, id in ipairs(List(t[1])) do
                if i <= SOURCES then AddNpc(points, id) end
            end
        end
    end
    local trigger = List(Read("Quest", "triggerEnd", q.id))
    if not Met(q.objectives, Str(trigger[1])) then AddSpawns(points, trigger[2]) end
    if #points == 0 then
        for _, e in ipairs(List(Read("Quest", "extraObjectives", q.id))) do
            if type(e) == "table" then AddSpawns(points, e[1]) end
        end
    end
    return Camps(points, SPREAD)
end

-- Where the game's own map marks a quest.
local function FromGame(id)
    local log = C_QuestLog
    local ok, spot = pcall(function()
        local mine = C_Map and C_Map.GetBestMapForUnit and Num(C_Map.GetBestMapForUnit("player"))
        local its = GetQuestUiMapID and Num(GetQuestUiMapID(id))
        for _, map in ipairs({ mine or 0, its or 0 }) do
            if map > 0 and log.GetQuestsOnMap then
                for _, info in ipairs(log.GetQuestsOnMap(map) or {}) do
                    if info.questID == id and Num(info.x) and Num(info.y) then return Spot(map, info.x * 100, info.y * 100) end
                end
            end
        end
        if log.GetNextWaypoint then
            local map, x, y = log.GetNextWaypoint(id)
            if Num(map) and map > 0 and Num(x) and Num(y) then return Spot(map, x * 100, y * 100) end
        end
    end)
    return ok and spot and { spot } or {}
end

---------------------------------------------------------------------------
-- The quest log
---------------------------------------------------------------------------

local places = {} -- "id, state" -> QuestieDB's spots for it

local function SpotsOf(q)
    local key = q.id .. (q.ready and " ready " or " ")
    for _, o in ipairs(q.objectives) do key = key .. (o.done and "1" or "0") end
    if not places[key] then
        local ok, spots = pcall(FromQuestie, q)
        spots = ok and spots or {}
        if not DB() then return FromGame(q.id) end -- it may still be loading: ask again
        places[key] = spots
    end
    return #places[key] > 0 and places[key] or FromGame(q.id)
end

-- Your quests: { { id, title, level, ready, objectives = { { text, done } }, spots }, ... }.
local function Log()
    local log, out = C_QuestLog, {}
    if not (log and log.GetNumQuestLogEntries and log.GetInfo) then return out end
    for i = 1, log.GetNumQuestLogEntries() or 0 do
        local info = log.GetInfo(i)
        local id = info and not info.isHeader and not info.isHidden and not info.isTask and not info.isBounty and Num(info.questID)
        if id and id > 0 and not (log.IsFailed and Plain(log.IsFailed(id))) then
            local q = { id = id, title = Str(info.title) or ("Quest " .. id), level = Num(info.level), objectives = {} }
            for _, o in ipairs(log.GetQuestObjectives and log.GetQuestObjectives(id) or {}) do
                local text = Str(o.text)
                if text then q.objectives[#q.objectives + 1] = { text = text, done = Plain(o.finished) and true or false } end
            end
            -- A quest with nothing to do but see someone has no objectives, and the game does not call it complete.
            q.ready = (log.IsComplete and Plain(log.IsComplete(id)) and true) or #q.objectives == 0
            q.spots = SpotsOf(q)
            out[#out + 1] = q
        end
    end
    return out
end

-- The place helpers, lent to Map search (Modules\MapSearch.lua) so the two read QuestieDB and measure the same way.
M.Geo = {
    Spot = Spot, Cost = Cost, Yards = Yards, Here = Here, MapName = MapName, PlaceName = PlaceName, Where = Where,
    DB = DB, Read = Read, AddSpawns = AddSpawns, Log = Log,
    Zones = function() Zones() return maps end,
}

---------------------------------------------------------------------------
-- The order
---------------------------------------------------------------------------

local function Near(a, b, yards) return Cost(a, b) <= yards end

-- The stops in a short walking order from `from`: always the nearest next, then any stretch that is shorter
-- walked the other way round is turned (2-opt), until none is. A stop you already stand at stays first.
local function Order(from, stops)
    local path, left = {}, {}
    for i, s in ipairs(stops) do left[i] = s end
    local at = from or (left[1] and left[1].spot)
    while #left > 0 do
        local best, least = 1, math.huge
        for i, s in ipairs(left) do
            local c = Cost(at, s.spot)
            if c < least then best, least = i, c end
        end
        path[#path + 1] = table.remove(left, best)
        at = path[#path].spot
    end
    local n = #path
    local start = (from and path[1] and Near(from, path[1].spot, SAME_CAMP)) and 2 or 1
    for _ = 1, PASSES do
        local turned = false
        for i = start, n - 1 do
            for j = i + 1, n do
                local before = i == 1 and from or (path[i - 1] and path[i - 1].spot)
                local after = path[j + 1] and path[j + 1].spot
                local gain = (before and (Cost(before, path[i].spot) - Cost(before, path[j].spot)) or 0)
                    + (after and (Cost(path[j].spot, after) - Cost(path[i].spot, after)) or 0)
                if gain > 1 then
                    local a, b = i, j
                    while a < b do
                        path[a], path[b] = path[b], path[a]
                        a, b = a + 1, b - 1
                    end
                    turned = true
                end
            end
        end
        if not turned then break end
    end
    return path
end

local function Nearest(from, spots)
    local best, least = spots[1], math.huge
    for _, s in ipairs(spots) do
        local c = from and Cost(from, s) or 0
        if c < least then best, least = s, c end
    end
    return best
end

-- The ready quests by where they are handed in: { { spot, quests } }, quests in one village as one stop.
local function HandIns(from, quests)
    local stops = {}
    for _, q in ipairs(quests) do
        local spot, into = Nearest(from, q.spots), nil
        for _, s in ipairs(stops) do
            if Near(s.spot, spot, SAME_STOP) then into = s break end
        end
        if into then
            table.insert(into.quests, q)
        else
            stops[#stops + 1] = { spot = spot, quests = { q } }
        end
    end
    return Order(from, stops)
end

-- Which quests can be done at each camp does not depend on where the player stands.
local function SharedCamps(quests)
    local shared = {} -- spot -> the quests done around it
    for _, q in ipairs(quests) do
        for _, s in ipairs(q.spots) do
            shared[s] = {}
            for _, other in ipairs(quests) do
                for _, o in ipairs(other.spots) do
                    if other == q or Near(s, o, SAME_CAMP) then table.insert(shared[s], other) break end
                end
            end
        end
    end
    return shared
end

-- The places to do the rest: the nearest first, a place where several quests are done counting as nearer.
local function Work(from, quests, shared)
    local open, count, stops = {}, #quests, {}
    for _, q in ipairs(quests) do open[q] = true end
    local at = from
    while count > 0 do
        local best, least
        for _, q in ipairs(quests) do
            if open[q] then
                for _, s in ipairs(q.spots) do
                    local n = 0
                    for _, other in ipairs(shared[s]) do
                        if open[other] then n = n + 1 end
                    end
                    local c = (at and Cost(at, s) or 0) - SHARED * (n - 1)
                    if not least or c < least then best, least = s, c end
                end
            end
        end
        local stop = { spot = best, quests = {} }
        for _, q in ipairs(shared[best]) do
            if open[q] then
                open[q] = nil
                count = count - 1
                table.insert(stop.quests, q)
            end
        end
        stops[#stops + 1] = stop
        at = best
    end
    return Order(from, stops)
end

local plan, planFrom, previous, shared
local dirty = true

-- SpotsOf reuses Questie locations for the same objective state. Game marks are read afresh,
-- so a new mark always rebuilds the route. Two missing marks are equivalent.
local function SameStops(quests)
    if not previous or #previous ~= #quests then return false end
    for i, q in ipairs(quests) do
        local old = previous[i]
        if old.id ~= q.id or old.ready ~= q.ready then return false end
        if old.spots ~= q.spots and (#old.spots > 0 or #q.spots > 0) then return false end
    end
    return true
end

local function SameOrigin(a, b)
    return a == b or (a and b and a.map == b.map and a.x == b.x and a.y == b.y
        and a.c == b.c and a.wx == b.wx and a.wy == b.wy)
end

-- { total, ready, handins = stops, work = stops, lost = { quests with no known place } }. Kept until the log
-- changes, you change map, or you have walked a way: it must not reshuffle at every step.
function M:Plan()
    local from = Here()
    if plan and not dirty then
        if not from or (planFrom and planFrom.map == from.map and Cost(planFrom, from) < MOVED) then return plan end
    end
    local quests = Log()
    local reuse = SameStops(quests)
    if reuse then
        -- Both the stops and the camp lists refer to these quest tables. Keep progress current
        -- even when the only change was a kill count and the order can stay as it was.
        for i, q in ipairs(quests) do
            local old = previous[i]
            old.title, old.level, old.objectives = q.title, q.level, q.objectives
        end
        if SameOrigin(planFrom, from) then
            dirty = false
            return plan
        end
        quests = previous
    end
    local ready, todo, lost, count = {}, {}, {}, 0
    for _, q in ipairs(quests) do
        if q.ready then count = count + 1 end
        if #q.spots == 0 then
            lost[#lost + 1] = q
        else
            table.insert(q.ready and ready or todo, q)
        end
    end
    local camps = reuse and shared or SharedCamps(todo)
    plan = { total = #quests, ready = count, handins = HandIns(from, ready), work = Work(from, todo, camps), lost = lost }
    previous, shared, planFrom, dirty = quests, camps, from, false
    return plan
end

function M.Forget()
    previous, shared = nil, nil
    plan, planFrom, here, maps, doors, places, dirty = nil, nil, nil, nil, nil, {}, true
end

for _, event in ipairs({ "QUEST_LOG_UPDATE", "UNIT_QUEST_LOG_CHANGED", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
    "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
    M:On(event, function() dirty = true end)
end

---------------------------------------------------------------------------
-- Showing it
---------------------------------------------------------------------------

-- A waypoint to a stop.
function M:Pin(stop)
    local s = stop.spot
    if not ns.Waypoint(s.map, s.x / 100, s.y / 100) then
        ns.Print("no waypoint can be set there. It is in " .. Where(s) .. ".")
        return false
    end
    ns.Print("waypoint to " .. PlaceName(s) .. ": " .. Where(s) .. ".")
    return true
end

-- A waypoint to where a quest is handed in; with no id, to the nearest hand-in. False when no place is known.
function M:PinHandIn(id)
    for _, stop in ipairs(self:Plan().handins) do
        for _, q in ipairs(stop.quests) do
            if not id or q.id == id then return self:Pin(stop) end
        end
    end
    return false
end

local function Far(from, s)
    local yards = from and Yards(from, s)
    if not yards then return nil end
    return yards >= 1000 and string.format("%.1fk yd", yards / 1000) or (math.floor(yards / 10 + 0.5) * 10 .. " yd")
end

local function Titles(quests)
    local names = {}
    for i, q in ipairs(quests) do names[i] = q.title end
    return names
end

local function Tip(stop)
    local s = stop.spot
    return T.Paint(Where(s), T.GOLD) .. (s.who and ("\n" .. s.who) or "") .. "\n- " .. table.concat(Titles(stop.quests), "\n- ")
        .. "\n|cff999999Click sets a waypoint.|r"
end

-- "Hillsbrad Farmer slain: 3/10" and "3/10 Hillsbrad Farmer slain" both as "3/10", "Hillsbrad Farmer slain".
local function Split(text)
    local what, n = text:match("^(.-)%s*:%s*(%d+%s*/%s*%d+)$")
    if what then return n:gsub("%s", ""), what end
    n, what = text:match("^(%d+%s*/%s*%d+)%s+(.+)$")
    if what then return n:gsub("%s", ""), what end
    return nil, text
end

local function StopRow(left, stop, from)
    local far = Far(from, stop.spot)
    local right = (#stop.quests > 1 and Count(#stop.quests, "quest") or "") .. (far and ("  |cff999999" .. far .. "|r") or "")
    return { left = left, right = right, tip = Tip(stop), click = function() M:Pin(stop) end }
end

-- Next steps (Modules\Route.lua) above the plan, under a heading of their own.
local function Next(rows)
    local route = ns.modules.route
    local lines = route and route.enabled and route.Rows and route:Rows() or {}
    if #lines == 0 then return end
    rows[#rows + 1] = { left = T.Paint("Next steps", T.GOLD) }
    for _, r in ipairs(lines) do rows[#rows + 1] = r end
end

function M:Rows(most, objectives, route)
    local p, from = self:Plan(), Here()
    local rows = {}
    if route then Next(rows) end
    if p.total == 0 then return rows end
    local lostReady, lostTodo = {}, {}
    for _, q in ipairs(p.lost) do table.insert(q.ready and lostReady or lostTodo, q) end
    local function Lost(quests)
        if #quests == 0 then return end
        rows[#rows + 1] = { left = #quests == 1 and quests[1].title or Count(#quests, "more quest"), right = "no known place", dim = true,
            tip = "- " .. table.concat(Titles(quests), "\n- ") }
    end
    local function Missing() -- why places are missing, when an addon would know them
        if #p.lost > 0 and not DB() then
            rows[#rows + 1] = { left = "The QuestieDB addon knows more places", dim = true,
                tip = "Without it ZodUI only knows the places the game itself marks on the map." }
        end
    end
    if p.ready > 0 then
        rows[#rows + 1] = { left = T.Paint("Hand in", T.GREEN),
            right = #p.handins > 1 and Count(#p.handins, "stop") or nil }
        for i, stop in ipairs(p.handins) do rows[#rows + 1] = StopRow(i .. ". " .. PlaceName(stop.spot), stop, from) end
        Lost(lostReady)
    end
    if p.total > p.ready then
        rows[#rows + 1] = { left = T.Paint("Do now", T.BLUE), right = #p.work > 1 and Count(#p.work, "place") or nil }
        for i, stop in ipairs(p.work) do
            rows[#rows + 1] = StopRow(i .. ". " .. PlaceName(stop.spot), stop, from)
            if i == 1 and objectives then -- what is left to do at the first of them
                for _, q in ipairs(stop.quests) do
                    for _, o in ipairs(q.objectives) do
                        if not o.done then
                            local n, what = Split(o.text)
                            rows[#rows + 1] = { left = "    " .. what, right = n, dim = true, tip = q.title,
                                click = function() M:Pin(stop) end }
                        end
                    end
                end
            end
        end
        Lost(lostTodo)
    end
    Missing()
    if #rows > most then
        local more = #rows - most + 1
        for i = #rows, most, -1 do rows[i] = nil end
        rows[#rows + 1] = { left = Count(more, "more line"), dim = true, tip = "Right-click to give it more lines." }
    end
    return rows, p.ready > 0 and (p.ready .. " of " .. p.total .. " ready") or Count(p.total, "quest")
end

ns.AddWidget({
    key = "questplan", title = "Quest overview", module = "questplan", empty = "No quests in your log.", every = 2,
    defaults = { on = true, width = 270, rows = 14, combat = "fade", objectives = true, route = true },
    options = {
        { type = "check", key = "objectives", label = "What is left to do at the first place" },
        { type = "check", key = "route", label = "Next steps: zone, dungeon, talent and class quest" },
    },
    Rows = function(_, db, most) return M:Rows(most, db.objectives, db.route) end,
})

-- /zod quests: the plan in chat; /zod quests panel: the widget on or off.
function M:Slash(arg)
    local word = (arg or ""):lower():match("^%s*(.-)%s*$")
    if word == "panel" then
        local on = not ns.WidgetOn("questplan")
        ns.SetWidget("questplan", on)
        ns.Print("the quest overview is " .. (on and "on the screen." or "off the screen. /zod quests panel brings it back."))
        return
    elseif word ~= "" then
        ns.Print("use /zod quests for the plan, or /zod quests panel to show or hide it on the screen.")
        return
    end
    local p = self:Plan()
    if p.total == 0 then ns.Print("no quests in your log.") return end
    ns.Print(Count(p.total, "quest") .. ", " .. p.ready .. " ready to hand in.")
    for i, stop in ipairs(p.handins) do
        print("  Hand in " .. i .. ". " .. PlaceName(stop.spot) .. ": " .. table.concat(Titles(stop.quests), ", "))
    end
    for i, stop in ipairs(p.work) do
        print("  Do " .. i .. ". " .. PlaceName(stop.spot) .. ": " .. table.concat(Titles(stop.quests), ", "))
    end
    if #p.lost > 0 then print("  No known place: " .. table.concat(Titles(p.lost), ", ")) end
    if not DB() then print("  |cff999999With the QuestieDB addon it knows more places.|r") end
end

-- The module's key is questplan: an old module, long gone, was called quests, and its saved settings may linger.
ns.pluginCommands.quests = function(arg)
    if ns.NeedsOn(M) then M:Slash(arg) end
end

function M:Card()
    local p = self:Plan()
    if p.total == 0 then return nil end
    local lines = { { "Ready to hand in", p.ready .. " of " .. p.total } }
    if p.handins[1] then lines[#lines + 1] = { "First hand-in", PlaceName(p.handins[1].spot) } end
    if p.work[1] then lines[#lines + 1] = { "First to do", PlaceName(p.work[1].spot) } end
    return { title = "Quest overview", lines = lines }
end
