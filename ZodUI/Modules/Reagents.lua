local ADDON, ns = ...

-- Reagents: what Alerts does for arrows and bullets, for the reagents your class's spells use:
-- an Ankh for Reincarnation, Soul Shards, runes for teleports and portals, the seed for
-- Rebirth, powders, candles, symbols. Said once when one runs low (bought back above the
-- line, it can be said again), and named on Home while you have too few.
-- Each reagent counts from the level its spell is learned; NaowhForever_QoL's Restock buys
-- them at a merchant, this tells you before you are far from one.

local M = ns:NewModule("reagents", {
    title = "Reagents",
    desc = "Says when you run low on the reagents your class's spells use (Ankhs, Soul Shards, runes, seeds, powders, candles, symbols) and names them on Home.",
    defaults = { enabled = true, skip = {} },
    options = {
        { type = "note", lines = 3, text = "Each reagent counts from the level its spell is learned. /zod reagents lists yours; "
            .. "/zod reagents skip <name> stops one being said (again to take it back)." },
    },
})

-- { id, name (English, until the game has the item's own), class, from level, to level (or nil), low (said below) }
local LIST = {
    { 17030, "Ankh", "SHAMAN", 30, nil, 1 },
    { 6265, "Soul Shard", "WARLOCK", 10, nil, 3 },
    { 17031, "Rune of Teleportation", "MAGE", 20, nil, 2 },
    { 17032, "Rune of Portals", "MAGE", 40, nil, 2 },
    { 17020, "Arcane Powder", "MAGE", 56, nil, 5 },
    { 17056, "Light Feather", "MAGE", 12, nil, 5 },
    { 17056, "Light Feather", "PRIEST", 34, nil, 5 },
    { 17028, "Holy Candle", "PRIEST", 48, 59, 5 },
    { 17029, "Sacred Candle", "PRIEST", 60, nil, 5 },
    { 17034, "Maple Seed", "DRUID", 20, 29, 1 },
    { 17035, "Stranglethorn Seed", "DRUID", 30, 39, 1 },
    { 17036, "Ashwood Seed", "DRUID", 40, 49, 1 },
    { 17037, "Hornbeam Seed", "DRUID", 50, 59, 1 },
    { 17038, "Ironwood Seed", "DRUID", 60, nil, 1 },
    { 17021, "Wild Berries", "DRUID", 50, 59, 5 },
    { 17026, "Wild Thornroot", "DRUID", 60, nil, 5 },
    { 5140, "Flash Powder", "ROGUE", 22, nil, 3 },
    { 5530, "Blinding Powder", "ROGUE", 34, nil, 3 },
    { 17033, "Symbol of Divinity", "PALADIN", 30, nil, 1 },
    { 21177, "Symbol of Kings", "PALADIN", 52, nil, 10 },
}
M.LIST = LIST

local function Count(id)
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    return count and (count(id) or 0) or 0
end

local function Name(r)
    local get = C_Item and C_Item.GetItemInfo or GetItemInfo
    local name = get and get(r[1])
    return type(name) == "string" and name or r[2]
end

-- The reagents your class uses at your level: { { id, name, have, low } ... }
function M:Mine()
    local _, class = ns.MyClass()
    local level = ns.Level()
    local out = {}
    for _, r in ipairs(LIST) do
        if r[3] == class and level >= r[4] and (not r[5] or level <= r[5]) and not self.db.skip[r[2]:lower()] then
            out[#out + 1] = { id = r[1], name = r[2], have = Count(r[1]), low = r[6] }
        end
    end
    return out
end

local warned = {} -- id -> true once said, until there are enough again

function M:Check(quiet)
    for _, r in ipairs(self:Mine()) do
        local low = r.have < r.low
        if low and not warned[r.id] and not quiet then
            ns.Alert(r.have == 0 and ("You are out of " .. r.name .. ".") or ("Only " .. r.have .. " " .. r.name .. " left."), { kind = "warning" })
        end
        warned[r.id] = low
    end
end

function M:OnEnable()
    for k in pairs(warned) do warned[k] = nil end
    self:Check(true) -- what is short at login is on Home, not news
end

M:On("BAG_UPDATE_DELAYED", function(self) self:Check(false) end)
M:On("PLAYER_LEVEL_UP", function(self) ns.After(2, function() self:Check(false) end) end)

function M:Hints(add)
    for _, r in ipairs(self:Mine()) do
        if r.have < r.low then
            add((r.have == 0 and "Out of " or ("Low on ")) .. r.name .. (r.have > 0 and (" (" .. r.have .. ")") or ""), 60)
        end
    end
end

function M:Slash(arg)
    local verb, rest = (arg or ""):match("^(%S*)%s*(.-)$")
    if verb == "skip" and rest ~= "" then
        local key = rest:lower()
        self.db.skip[key] = not self.db.skip[key] or nil
        ns.Print(rest .. (self.db.skip[key] and " is no longer said." or " is said again."))
        return
    end
    local mine = self:Mine()
    if #mine == 0 then
        ns.Print("no reagents for your class at this level.")
        return
    end
    for _, r in ipairs(mine) do
        ns.Print(Name({ r.id, r.name }) .. ": " .. r.have .. (r.have < r.low and "  (low)" or ""))
    end
end
