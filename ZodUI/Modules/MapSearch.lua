local ADDON, ns = ...
local T = ns.T

-- Map search: type what you are looking for and get where it is, nearest first; a click sets a waypoint.
--   a place       a zone or a city by part of its name ("tarren")
--   a service     @bank, @trainer, @inn, @flight, @vendor, @repair, @auction, @stable, @spirit; a word after it
--                 narrows it ("@trainer mage", "@vendor arrows" looks in the vendor's title)
--   someone       an NPC by part of its name ("farley")
--   a quest       one in your log, by part of its title: where to do it, or hand it in
--   coordinates   "42 65" on the map you are on, or "Elwynn 42.5, 65" on another
-- NPCs, their titles and where they stand come from QuestieDB (another addon; nothing of it ships here), read
-- through the Quest overview's helpers. Without it, places and coordinates still work.

local M = ns:NewModule("mapsearch", {
    title = "Map search",
    desc = "Search the map: a place, a service (@bank, @trainer, @inn, @flight...), an NPC, a quest in your log or "
        .. "coordinates, nearest first. A click sets a waypoint. /zod map <what>.",
    defaults = { enabled = true },
    options = {
        { type = "note", text = "/zod map @bank, /zod map @trainer mage, /zod map farley, /zod map 42 65. NPCs and services "
            .. "need QuestieDB.", lines = 2 },
    },
})

local MOST = 40          -- results kept
local NAME_MIN = 3       -- letters before NPC names are searched
local SPAWNS = 12        -- spots looked at for one NPC

-- Service words and the npcFlags bit they stand for (QuestieDB's names).
M.SERVICES = {
    bank = "BANKER", banker = "BANKER", trainer = "TRAINER", train = "TRAINER", inn = "INNKEEPER", innkeeper = "INNKEEPER",
    flight = "FLIGHT_MASTER", fly = "FLIGHT_MASTER", fp = "FLIGHT_MASTER", vendor = "VENDOR", shop = "VENDOR",
    repair = "REPAIR", auction = "AUCTIONEER", ah = "AUCTIONEER", stable = "STABLEMASTER", spirit = "SPIRIT_HEALER",
    tabard = "TABARD_DESIGNER", charter = "PETITIONER", battlemaster = "BATTLEMASTER",
}
local SERVICE_NAME = { BANKER = "Bank", TRAINER = "Trainer", INNKEEPER = "Inn", FLIGHT_MASTER = "Flight master", VENDOR = "Vendor",
    REPAIR = "Repair", AUCTIONEER = "Auction house", STABLEMASTER = "Stable master", SPIRIT_HEALER = "Spirit healer",
    TABARD_DESIGNER = "Tabard designer", PETITIONER = "Guild charter", BATTLEMASTER = "Battlemaster" }

local function Geo()
    local q = ns.modules.questplan
    return q and q.Geo
end

local function Str(v)
    v = ns.Plain(v)
    return type(v) == "string" and v ~= "" and v or nil
end

local function Num(v)
    v = ns.Plain(v)
    return type(v) == "number" and v == v and v or nil
end

local function Has(flags, bit)
    return flags and bit and bit > 0 and math.floor(flags / bit) % 2 == 1
end

local function MyFaction()
    local f = UnitFactionGroup and ns.Plain(UnitFactionGroup("player"))
    return f == "Alliance" and "A" or (f == "Horde" and "H" or nil)
end

-- Whether an NPC that is friendly to `friendly` ("A", "H", "AH" or nil) would talk to you.
local function Friendly(friendly)
    local mine = MyFaction()
    return type(friendly) == "string" and (not mine or friendly:find(mine, 1, true) ~= nil)
end

---------------------------------------------------------------------------
-- Places: the game's own maps
---------------------------------------------------------------------------

local places -- { { map, name, kind } }, built once
local KINDS = { [1] = "World", [2] = "Continent", [3] = "Zone", [4] = "Dungeon", [5] = "Area" }

function M.Places()
    if places then return places end
    if not (C_Map and C_Map.GetMapChildrenInfo) then return {} end
    local list, seen = {}, {}
    local roots = { 947, 1414, 1415, 1945 }
    local world = C_Map.GetFallbackWorldMapID and Num(C_Map.GetFallbackWorldMapID())
    if world then table.insert(roots, 1, world) end
    for _, root in ipairs(roots) do
        local ok, children = pcall(C_Map.GetMapChildrenInfo, root, nil, true)
        for _, info in ipairs(ok and type(children) == "table" and children or {}) do
            local map, name, kind = Num(info.mapID), Str(info.name), Num(info.mapType)
            if map and name and not seen[map] and kind and kind >= 2 and kind <= 5 then
                seen[map] = true
                list[#list + 1] = { map = map, name = name, kind = KINDS[kind] }
            end
        end
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    if #list > 0 then places = list end -- none yet (the maps not loaded): look again next time
    return list
end

-- The map called `name` (a whole name first, else the first that starts with it, else contains it).
function M.MapNamed(name)
    name = (name or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" then return nil end
    local starts, has
    for _, p in ipairs(M.Places()) do
        local n = p.name:lower()
        if n == name then return p end
        if not starts and n:sub(1, #name) == name then starts = p end
        if not has and n:find(name, 1, true) then has = p end
    end
    return starts or has
end

---------------------------------------------------------------------------
-- NPCs: QuestieDB
---------------------------------------------------------------------------

local npcs -- { { id, name, low, sub, lowSub, flags, friendly } }, built on the first search that needs them

local function DB()
    local g = Geo()
    return g and g.DB and g.DB()
end

function M.Npcs()
    if npcs then return npcs end
    local db = DB()
    local all = db and type(db.Npc.GetAllIds) == "function" and select(2, pcall(db.Npc.GetAllIds))
    if type(all) ~= "table" then return {} end -- not there, or still loading: ask again next time
    npcs = {}
    local g = Geo()
    for _, id in ipairs(all) do
        local name = Str(g.Read("Npc", "name", id))
        if name then
            local sub = Str(g.Read("Npc", "subName", id))
            npcs[#npcs + 1] = { id = id, name = name, low = name:lower(), sub = sub, lowSub = sub and sub:lower() or "",
                flags = Num(g.Read("Npc", "npcFlags", id)) or 0, friendly = Str(g.Read("Npc", "friendlyToFaction", id)) }
        end
    end
    return npcs
end

-- The spot of an NPC nearest to `from`, or nil.
local function NearestSpawn(g, id, who, from)
    g.Zones()
    local points = {}
    g.AddSpawns(points, g.Read("Npc", "spawns", id), who)
    local best, least
    for i, p in ipairs(points) do
        if i > SPAWNS then break end
        local s = g.Spot(p.map, p.x, p.y, p.who, p.place)
        local c = from and g.Cost(from, s) or 0
        if not least or c < least then best, least = s, c end
    end
    return best, least
end

---------------------------------------------------------------------------
-- The search
---------------------------------------------------------------------------

-- A result: { kind, name, detail, spot = { map, x, y } or nil, map = a map to open, cost }.
local function Coordinates(text, out)
    local zone, x, y = text:match("^(.-)%s*(%d+%.?%d*)%s*[,%s]%s*(%d+%.?%d*)$")
    x, y = tonumber(x), tonumber(y)
    if not (x and y) or x > 100 or y > 100 then return false end
    local map, name
    if zone and zone:gsub("%s", "") ~= "" then
        local p = M.MapNamed(zone)
        if not p then
            out[#out + 1] = { kind = "Coordinates", name = "No map called '" .. zone .. "'", detail = "" }
            return true
        end
        map, name = p.map, p.name
    else
        local _, _, here = ns.Coords()
        map = here or (C_Map and C_Map.GetBestMapForUnit and Num(C_Map.GetBestMapForUnit("player")))
        local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
        name = info and Str(info.name) or "this map"
    end
    if not map then return false end
    out[#out + 1] = { kind = "Coordinates", name = string.format("%s %.1f, %.1f", name, x, y), detail = "a waypoint there",
        spot = { map = map, x = x, y = y }, cost = 0 }
    return true
end

local function Services(word, rest, out, from)
    local key = M.SERVICES[word]
    local db = DB()
    local flags = db and type(db.Enum) == "table" and type(db.Enum.npcFlags) == "table" and db.Enum.npcFlags or nil
    local bit = key and flags and Num(flags[key])
    if not key then
        out[#out + 1] = { kind = "Service", name = "No service called @" .. word, detail = "try @bank, @trainer, @inn, @flight, @vendor, @repair, @auction" }
        return
    end
    if not bit then
        out[#out + 1] = { kind = "Service", name = SERVICE_NAME[key], detail = "needs QuestieDB" }
        return
    end
    local g = Geo()
    local found = {}
    for _, n in ipairs(M.Npcs()) do
        if Has(n.flags, bit) and Friendly(n.friendly) and (rest == "" or n.lowSub:find(rest, 1, true) or n.low:find(rest, 1, true)) then
            local spot, cost = NearestSpawn(g, n.id, n.name, from)
            if spot then found[#found + 1] = { kind = SERVICE_NAME[key], name = n.name, detail = n.sub or "", spot = spot, cost = cost or 0 } end
        end
    end
    for _, r in ipairs(found) do out[#out + 1] = r end
end

local function Npcs(text, out, from)
    if #text < NAME_MIN then return end
    local g = Geo()
    local mine = MyFaction()
    for _, n in ipairs(M.Npcs()) do
        if n.low:find(text, 1, true) then
            local spot, cost = NearestSpawn(g, n.id, n.name, from)
            if spot then
                local friendly = not n.friendly and "hostile" or ((mine and not n.friendly:find(mine, 1, true)) and "other faction" or nil)
                out[#out + 1] = { kind = "NPC", name = n.name, detail = (n.sub or "") .. (friendly and ((n.sub and ", " or "") .. friendly) or ""),
                    spot = spot, cost = cost or 0 }
            end
        end
    end
end

local function Quests(text, out, from)
    local g = Geo()
    if not (g and g.Log) then return end
    local ok, log = pcall(g.Log)
    for _, q in ipairs(ok and log or {}) do
        if q.title:lower():find(text, 1, true) then
            local best, least
            for _, s in ipairs(q.spots or {}) do
                local c = from and g.Cost(from, s) or 0
                if not least or c < least then best, least = s, c end
            end
            out[#out + 1] = { kind = "Quest", name = q.title, detail = best and ((q.ready and "hand in: " or "do it: ") .. g.PlaceName(best)) or "no place known",
                spot = best, cost = least or 0 }
        end
    end
end

local function PlacesNamed(text, out)
    for _, p in ipairs(M.Places()) do
        if p.name:lower():find(text, 1, true) then
            out[#out + 1] = { kind = p.kind, name = p.name, detail = "opens the map there", map = p.map, cost = -1 }
        end
    end
end

-- Everything that matches `text`, nearest first: a list of results, and how many there were before MOST.
function M.Search(text)
    text = tostring(text or ""):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local out = {}
    if text == "" then return out, 0 end
    local g = Geo()
    local from = g and g.Here and g.Here() or nil
    local lower = text:lower()
    local word, rest = lower:match("^@(%S+)%s*(.-)$")
    if word then
        Services(word, rest, out, from)
    elseif not Coordinates(text, out) then
        PlacesNamed(lower, out)
        if g then
            Quests(lower, out, from)
            Npcs(lower, out, from)
        end
    end
    table.sort(out, function(a, b)
        local x, y = a.cost or math.huge, b.cost or math.huge
        if x ~= y then return x < y end
        return a.name < b.name
    end)
    local n = #out
    for i = #out, MOST + 1, -1 do out[i] = nil end
    return out, n
end

-- Sets a waypoint to a result, or opens the map at it. Returns what to say.
function M.Go(r)
    if not r then return "nothing to go to." end
    if r.spot then
        local ok = ns.Waypoint(r.spot.map, r.spot.x / 100, r.spot.y / 100)
        local g = Geo()
        local where = g and g.Where and g.Where(r.spot) or string.format("%.1f, %.1f", r.spot.x, r.spot.y)
        return ok and ("waypoint to " .. r.name .. ", " .. where .. ".") or ("no waypoint can be set there; it is at " .. where .. ".")
    end
    if r.map and C_Map and C_Map.OpenWorldMap then
        pcall(C_Map.OpenWorldMap, r.map)
        return "the map of " .. r.name .. "."
    end
    return "no place known for " .. r.name .. "."
end

local function Far(r)
    if not r.cost or r.cost <= 0 then return "" end
    if r.cost >= 50000 then return "far" end
    return ns.Comma(r.cost) .. " yd"
end

local last = ""
local cached = { query = nil } -- the page's last search: it is redone only when the words change or Search is pressed

function M:Slash(arg)
    arg = arg or ""
    if arg:gsub("%s", "") == "" then ns.Show("mapsearch") return end
    local list, n = M.Search(arg)
    if #list == 0 then ns.Print("nothing on the map matches '" .. arg .. "'.") return end
    ns.Print(n .. (n == 1 and " match" or " matches") .. " for '" .. arg .. "'" .. (list[1].spot and "; a waypoint to the nearest:" or ":"))
    for i = 1, math.min(5, #list) do
        local r = list[i]
        print("  " .. r.kind .. ": " .. r.name .. (r.detail ~= "" and ("  |cff999999" .. r.detail .. "|r") or "") .. (Far(r) ~= "" and ("  |cff999999" .. Far(r) .. "|r") or ""))
    end
    if list[1].spot then ns.Print(M.Go(list[1])) end
    last, cached.query = arg, nil
    ns.Refresh()
end

-- Window search: places by name, so "tarren" finds Tarren Mill here too.
function M:Find(part, add, has)
    local n = 0
    for _, p in ipairs(M.Places()) do
        if n < 5 and has(p.name) then
            n = n + 1
            add(p.kind, p.name, "Map search: opens the map there", "mapsearch", p.name)
        end
    end
end

ns.AddPage({
    key = "mapsearch", title = "Map search", order = 46, group = "Planning", module = "mapsearch",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.off:SetPoint("TOPLEFT", 0, -4)
        page.off:SetText("Map search is off. Switch it on under Settings.")
        page.search = T.Edit(f, 260, 24)
        page.search.clearOnEscape = true
        page.search:SetPoint("TOPLEFT", 0, 0)
        page.search.edit:SetMaxLetters(60)
        page.search.edit:SetScript("OnEnterPressed", function(self)
            last, cached.query = self:GetText() or "", nil
            page:Refresh()
        end)
        page.go = T.Button(f, "Search", 90, function()
            last, cached.query = page.search.edit:GetText() or "", nil
            page:Refresh()
        end)
        page.go:SetPoint("LEFT", page.search, "RIGHT", 6, 0)
        page.hint = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.hint:SetPoint("LEFT", page.go, "RIGHT", 10, 0)
        page.hint:SetWidth(w - 260 - 6 - 90 - 10)
        page.hint:SetWordWrap(false)
        page.list = T.Table(f, { { "What", 110 }, { "Name", 220 }, { "Where", w - 110 - 220 - 90 }, { "Distance", 90, "RIGHT" } }, w,
            ns.PAGE_H - 34, nil, true)
        page.list:SetPoint("TOPLEFT", 0, -34)
        page.list.onClick = function(r) ns.Print(M.Go(r)) end
    end,
    Refresh = function(page, arg)
        if arg then
            last, cached.query = arg, nil
            page.search.edit:SetText(arg)
        end
        local on = M.enabled
        page.off:SetShown(not on)
        for _, k in ipairs({ "search", "go", "hint", "list" }) do page[k]:SetShown(on) end
        if not on then return end
        if cached.query ~= last then cached.query, cached.list, cached.n = last, M.Search(last) end
        local list, n = cached.list, cached.n
        local rows = {}
        for _, r in ipairs(list) do
            local g = Geo()
            local where = r.spot and g and g.Where and g.Where(r.spot) or ""
            rows[#rows + 1] = { r.kind, r.name, (r.detail ~= "" and r.detail or where) .. (r.detail ~= "" and where ~= "" and ("  |cff999999" .. where .. "|r") or ""),
                Far(r), data = r }
        end
        page.hint:SetText(last == "" and "A place, @bank, @trainer mage, an NPC, a quest, or 42 65."
            or (n > MOST and (n .. " match; the nearest " .. MOST .. " are shown. Click one for a waypoint.")
            or (n .. (n == 1 and " match." or " matches.") .. " Click one for a waypoint.")))
        page.list:SetRows(rows, last == "" and "Type what you look for and press Enter." or "Nothing on the map matches that.")
    end,
})

-- For tests: forget the places and NPCs read so far.
function M.Forget() places, npcs, last, cached.query = nil, nil, "", nil end
