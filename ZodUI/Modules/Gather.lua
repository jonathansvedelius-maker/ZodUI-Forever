local ADDON, ns = ...
local T = ns.T

-- Gathering log: every vein, herb and skin you gather, what it gave, where and when.
--
-- A gathering cast (or, without one seen, ore or herbs in an object's loot window) marks the loot window as a
-- gather. What you got is then read from the loot lines in chat, not from the window, so what is left in the vein
-- is not counted. A vein takes several strikes: it counts once, by its GUID, and all it gives is added up.
--
-- ZodUICharDB.gather = { by = { [name] = { kind, n, items = { [id] = count }, last, map, x, y, zone } },
--   log = { { at, name, kind, zone, map, x, y, items } ... newest first }, names = { [id] = item name },
--   day = { day, n, items, secs, last } }

local M = ns:NewModule("gather", {
    title = "Gathering log",
    desc = "Keeps every vein, herb and skin you gather: what it gave, where and when, what today's is worth and how much that is an hour. Click one for a waypoint.",
    defaults = { enabled = true },
})

local KINDS = { herb = "Herb", mine = "Vein", skin = "Skin" }
local SPELLS = {
    [2366] = "herb", [2368] = "herb", [3570] = "herb", [11993] = "herb",
    [2575] = "mine", [2576] = "mine", [3564] = "mine", [10248] = "mine",
    [8613] = "skin", [8617] = "skin", [8618] = "skin", [10768] = "skin",
}
local BASE = { herb = 2366, mine = 2575, skin = 8613 } -- a rank with another id is known by the same name
local TRADE_GOODS, SUBCLASS = 7, { [6] = "skin", [7] = "mine", [9] = "herb" }
local LOG = 300
local CAST_WAIT, NAME_WAIT, AFTER_CLOSE = 3, 12, 3
local PAUSE = 600 -- a longer gap between two gathers is not time spent gathering
local MIN_SECS = 600 -- an hour's worth is said once there is this much to go by

local sent -- the gathering cast begun: { kind, name, at }
local done -- the one that finished
local window -- the loot window being read: { kind, name, guid, ids, closes, rec }
local last -- the last gather kept: { guid, rec }, for a vein's next strike

local function Data()
    local data = ns.chardb.gather
    if not data then
        data = { by = {}, log = {}, names = {} }
        ns.chardb.gather = data
    end
    return data
end

local function Day()
    local data = Data()
    if not data.day or data.day.day ~= ns.Today() then data.day = { day = ns.Today(), n = 0, items = {}, secs = 0 } end
    return data.day
end

local function SpellName(id)
    local name = C_Spell and C_Spell.GetSpellName and ns.Plain(C_Spell.GetSpellName(id))
    return type(name) == "string" and name ~= "" and name or nil
end

local function KindOf(spell)
    spell = ns.Plain(spell)
    if type(spell) ~= "number" then return nil end
    if SPELLS[spell] then return SPELLS[spell] end
    local name = SpellName(spell)
    if not name then return nil end
    for kind, id in pairs(BASE) do
        if SpellName(id) == name then return kind end
    end
end

M:On("UNIT_SPELLCAST_SENT", function(_, _, unit, target, _, spell)
    if unit ~= "player" then return end
    local kind = KindOf(spell)
    if not kind then return end
    target = ns.Plain(target)
    sent = { kind = kind, name = type(target) == "string" and target ~= "" and target or nil, at = GetTime() }
end)

M:On("UNIT_SPELLCAST_SUCCEEDED", function(_, _, unit, _, spell)
    if unit ~= "player" then return end
    local kind = KindOf(spell)
    if kind then done = { kind = kind, at = GetTime() } end
end)

-- The items in the loot window (a set of ids), what they say it was, and whose it is.
local function ReadWindow()
    local ids, kind, guid = {}, nil, nil
    for slot = 1, GetNumLootItems and GetNumLootItems() or 0 do
        local link = GetLootSlotLink and ns.Plain(GetLootSlotLink(slot))
        local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if id then
            ids[id] = true
            local info = C_Item and C_Item.GetItemInfoInstant
            if info and not kind then
                local _, _, _, _, _, class, sub = info(id)
                kind = class == TRADE_GOODS and SUBCLASS[sub] or nil
            end
        end
        if not guid and GetLootSourceInfo then
            local g = ns.Plain((GetLootSourceInfo(slot)))
            guid = type(g) == "string" and g or nil
        end
    end
    return ids, kind, guid
end

M:On("LOOT_READY", function()
    local now = GetTime()
    local ids, looks, guid = ReadWindow()
    if window and guid and window.guid == guid and not done then -- the same window, said twice
        for id in pairs(ids) do window.ids[id] = true end
        window.closes = nil
        return
    end
    window = nil
    local cast = sent and now - sent.at <= NAME_WAIT and sent or nil
    local kind = done and now - done.at <= CAST_WAIT and done.kind or nil
    if not kind and looks then
        if (looks ~= "skin" and guid and guid:find("^GameObject")) or (cast and cast.kind == looks) then kind = looks end
    end
    if kind and next(ids) then
        window = { kind = kind, name = cast and cast.kind == kind and cast.name or nil, guid = guid, ids = ids }
    end
    sent, done = nil, nil -- a cast belongs to one window
end)

M:On("LOOT_CLOSED", function()
    if window then window.closes = GetTime() + AFTER_CLOSE end
end)

-- A new gather: the line in the log that what it gives is added to.
local function Begin(w, itemName)
    local data, day, now = Data(), Day(), time()
    if last and w.guid and last.guid == w.guid then return last.rec end -- the vein's next strike
    local name = w.name or itemName
    local x, y, map = ns.Coords()
    local zone = GetRealZoneText and ns.Plain(GetRealZoneText()) or ""
    local rec = { at = now, name = name, kind = w.kind, zone = zone, map = map, x = x, y = y, items = {} }
    table.insert(data.log, 1, rec)
    while #data.log > LOG do table.remove(data.log) end
    local e = data.by[name] or { kind = w.kind, n = 0, items = {} }
    data.by[name] = e
    e.n, e.last, e.zone, e.map, e.x, e.y = e.n + 1, now, zone, map, x, y
    if day.last and now - day.last <= PAUSE then day.secs = day.secs + (now - day.last) end
    day.n, day.last = day.n + 1, now
    last = { guid = w.guid, rec = rec }
    return rec
end

M:On("CHAT_MSG_LOOT", function(_, _, msg)
    if not window then return end
    if window.closes and GetTime() > window.closes then
        window = nil
        return
    end
    local link, id, _, count, how = ns.modules.loot.Parse(msg)
    if not link or how ~= "loot" or not window.ids[id] then return end
    local itemName = link:match("|h%[(.-)%]|h") or ("Item " .. id)
    local rec = window.rec or Begin(window, itemName)
    window.rec = rec
    local data = Data()
    data.names[id] = itemName
    local e, day = data.by[rec.name], Day()
    rec.items[id] = (rec.items[id] or 0) + count
    if e then e.items[id] = (e.items[id] or 0) + count end
    day.items[id] = (day.items[id] or 0) + count
    ns.Refresh()
end)

---------------------------------------------------------------------------
-- What it comes to
---------------------------------------------------------------------------

-- What one is worth: Auctionator's last price when it has one, else what a merchant pays.
local function Price(id)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if api and api.GetAuctionPriceByItemID then
        local ok, price = pcall(api.GetAuctionPriceByItemID, "ZodUI", id)
        if ok and type(price) == "number" and price > 0 then return price end
    end
    local get = C_Item and C_Item.GetItemInfo
    return get and select(11, get(id)) or 0
end

local function Worth(items)
    local sum = 0
    for id, n in pairs(items) do sum = sum + Price(id) * n end
    return sum
end

-- "12 Iron Ore, 3 Heavy Stone", most first.
local function Got(items)
    local list, names = {}, Data().names
    for id, n in pairs(items) do list[#list + 1] = { n = n, name = names[id] or ("Item " .. id) } end
    table.sort(list, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.name < b.name
    end)
    for i, l in ipairs(list) do list[i] = l.n .. " " .. l.name end
    return table.concat(list, ", ")
end

-- How many today, what they are worth, and that an hour (nil until there is enough to go by).
function M:Today()
    local day = Day()
    local worth = Worth(day.items)
    return day.n, worth, day.secs >= MIN_SECS and worth / day.secs * 3600 or nil
end

function M:Card()
    local n, worth, hour = self:Today()
    if n == 0 then return nil end
    return {
        title = "Gathering today",
        lines = {
            { "Gathered", n },
            { "Worth", ns.Money(worth) },
            { "An hour", hour and ns.Money(hour, true) or "-" },
        },
        button = { "List", function() ns.Show("gather") end },
    }
end

function M:Find(part, add, has)
    for name, e in pairs(Data().by) do
        if has(name) then add("Gathering", name, e.n .. " times: " .. Got(e.items), "gather") end
    end
end

-- A waypoint to where it was gathered.
function M:Pin(d)
    if d.map and d.x and ns.Waypoint(d.map, d.x / 100, d.y / 100) then
        ns.Print("waypoint to " .. d.name .. " in " .. (d.zone or "") .. ".")
    else
        ns.Print("no waypoint can be set to " .. d.name .. (d.zone and (" in " .. d.zone) or "") .. ".")
    end
end

ns.AddPage({
    key = "gather", title = "Gathering", order = 15.5, group = "This character", module = "gather",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.off:SetPoint("TOPLEFT", 0, -4)
        page.off:SetText("The Gathering log module is off. Switch it on under Settings.")
        page.sum = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.sum:SetPoint("TOPLEFT", 0, -4)
        local function Click(d) M:Pin(d) end
        page.list = T.Table(f, { { "Gathered", 170 }, { "Kind", 60 }, { "Times", 60 }, { "Gave", w - 410 }, { "Last", 120, "RIGHT" } },
            w, ns.PAGE_H - 62)
        page.list:SetPoint("TOPLEFT", 0, -28)
        page.list.onClick = Click
        page.log = T.Table(f, { { "Gathered", 170 }, { "Where", 190 }, { "Gave", w - 480 }, { "When", 120, "RIGHT" } }, w, ns.PAGE_H - 62)
        page.log:SetPoint("TOPLEFT", 0, -28)
        page.log.onClick = Click
        page.mode = T.Button(f, "Newest first", 140, function()
            M.db.newest = not M.db.newest or nil -- kept across /reload
            page:Refresh()
        end)
        page.mode:SetPoint("BOTTOMLEFT", 0, 0)
    end,
    Refresh = function(page)
        local on, newest = M.enabled, M.db.newest
        page.off:SetShown(not on)
        page.sum:SetShown(on)
        page.mode:SetShown(on)
        page.list:SetShown(on and not newest)
        page.log:SetShown(on and newest or false)
        if not on then return end
        page.mode.label:SetText(newest and "By kind" or "Newest first")
        local data = Data()
        local n, worth, hour = M:Today()
        page.sum:SetText("Today: " .. n .. " gathered, worth " .. ns.Money(worth) .. (hour and (", " .. ns.Money(hour, true) .. " an hour") or "")
            .. ".  |cff999999Click one for a waypoint to " .. (newest and "where it was" or "where you last found it") .. ".|r")
        local rows = {}
        local empty = "What you mine, pick and skin from now on is listed here."
        if newest then
            for _, r in ipairs(data.log) do
                rows[#rows + 1] = { r.name, r.zone .. (r.x and (" |cff999999%.0f, %.0f|r"):format(r.x, r.y) or ""), Got(r.items),
                    ns.WhenCell(r.at), data = r }
            end
            page.log:SetRows(rows, empty)
            return
        end
        for name, e in pairs(data.by) do
            rows[#rows + 1] = { name, KINDS[e.kind] or "", ns.Comma(e.n), Got(e.items), ns.WhenCell(e.last), n = e.n,
                data = { name = name, map = e.map, x = e.x, y = e.y, zone = e.zone } }
        end
        table.sort(rows, function(a, b)
            if a.n ~= b.n then return a.n > b.n end
            return a[1] < b[1]
        end)
        page.list:SetRows(rows, empty)
    end,
})
