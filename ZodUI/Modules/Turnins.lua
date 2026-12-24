local ADDON, ns = ...
local T = ns.T

-- Turn-ins: the items a reputation quest takes again and again (Argent Dawn's scourgestones, the Cenarion Circle's
-- twilight texts, the Thorium Brotherhood's ore and cores, Timbermaw's feathers and beads, Morrowgrain), with how
-- many of each you have in your bags and bank and on your other characters, and how many turn-ins that makes.
-- The counts are the Items module's: bags as they change, the bank as of its last visit. How many a turn-in takes
-- is the repeatable quest's own number.

local M = ns:NewModule("turnins", {
    title = "Turn-ins",
    desc = "Reputation turn-ins (Argent Dawn, Cenarion Circle, Thorium Brotherhood, Timbermaw Hold, Morrowgrain): "
        .. "how much you have in bags, bank and on your other characters, and how many turn-ins that makes.",
    defaults = { enabled = true, hint = true },
    options = {
        { type = "check", key = "hint", label = "On Home, say when your bags hold enough for a turn-in" },
        { type = "note", text = "Needs the Items module on: it counts the bags of each character, and the bank when you open it.", lines = 2 },
    },
})

-- faction, its id, the item, how many a turn-in takes, and the item's name when the game has not cached it.
M.LIST = {
    { faction = "Argent Dawn", fid = 529, item = 12840, per = 20, name = "Minion's Scourgestone" },
    { faction = "Argent Dawn", fid = 529, item = 12841, per = 10, name = "Invader's Scourgestone" },
    { faction = "Argent Dawn", fid = 529, item = 12843, per = 1, name = "Corruptor's Scourgestone" },
    { faction = "Argent Dawn", fid = 529, item = 22525, per = 30, name = "Crypt Fiend Parts" },
    { faction = "Argent Dawn", fid = 529, item = 22526, per = 30, name = "Bone Fragments" },
    { faction = "Argent Dawn", fid = 529, item = 22527, per = 30, name = "Core of Elements" },
    { faction = "Argent Dawn", fid = 529, item = 22528, per = 30, name = "Dark Iron Scraps" },
    { faction = "Argent Dawn", fid = 529, item = 22529, per = 30, name = "Savage Frond" },
    { faction = "Argent Dawn", fid = 529, item = 22484, per = 30, name = "Necrotic Rune" },
    { faction = "Cenarion Circle", fid = 609, item = 20404, per = 10, name = "Encrypted Twilight Text" },
    { faction = "Cenarion Circle", fid = 609, item = 11040, per = 10, name = "Morrowgrain" },
    { faction = "Thorium Brotherhood", fid = 59, item = 11370, per = 10, name = "Dark Iron Ore" },
    { faction = "Thorium Brotherhood", fid = 59, item = 17010, per = 1, name = "Fiery Core" },
    { faction = "Thorium Brotherhood", fid = 59, item = 17011, per = 1, name = "Lava Core" },
    { faction = "Thorium Brotherhood", fid = 59, item = 17012, per = 2, name = "Core Leather" },
    { faction = "Thorium Brotherhood", fid = 59, item = 11382, per = 1, name = "Blood of the Mountain" },
    { faction = "Timbermaw Hold", fid = 576, item = 21377, per = 5, name = "Deadwood Headdress Feather" },
    { faction = "Timbermaw Hold", fid = 576, item = 21383, per = 5, name = "Winterfall Spirit Beads" },
}

local EXALTED = 8

local function ItemName(t)
    local known = ns.db.itemNames and ns.db.itemNames[t.item]
    return known and known.name or t.name
end

-- Your standing with a faction (1-8), or nil when the game does not say.
local function Standing(fid)
    local get = C_Reputation and C_Reputation.GetFactionDataByID
    if not get then return nil end
    local ok, d = pcall(get, fid)
    local r = ok and type(d) == "table" and tonumber(ns.Plain(d.reaction)) or nil
    return r
end

-- What every character has of one turn-in item: you, the others (most first), and the sum.
function M:Count(t)
    local mine = { bags = 0, bank = 0 }
    local others, total = {}, 0
    for key, char in pairs(ns.db.chars or {}) do
        local rec = char.items and char.items[t.item]
        if rec then
            local bags, bank = tonumber(rec.bags) or 0, tonumber(rec.bank) or 0
            total = total + bags + bank
            if key == ns.charKey then
                mine.bags, mine.bank = bags, bank
            elseif bags + bank > 0 then
                others[#others + 1] = { name = ns.CharLabel(char, key), class = char.class, n = bags + bank }
            end
        end
    end
    table.sort(others, function(a, b)
        if a.n ~= b.n then return a.n > b.n end
        return a.name < b.name
    end)
    return mine, others, total
end

-- Every turn-in someone has at least one of: { t, mine, others, total, turns, mineTurns }.
function M:Have()
    local out = {}
    for _, t in ipairs(self.LIST) do
        local mine, others, total = self:Count(t)
        if total > 0 then
            out[#out + 1] = { t = t, mine = mine, others = others, total = total, turns = math.floor(total / t.per),
                mineTurns = math.floor((mine.bags + mine.bank) / t.per), carried = math.floor(mine.bags / t.per) }
        end
    end
    return out
end

local function ItemsOn()
    local items = ns.modules.items
    return items and items.enabled and not items.unsupported
end

function M:Hints(add)
    if not self.db.hint or not ItemsOn() then return end
    for _, h in ipairs(self:Have()) do
        if h.carried > 0 and Standing(h.t.fid) ~= EXALTED then
            add(h.carried .. (h.carried == 1 and " turn-in" or " turn-ins") .. " of " .. ItemName(h.t) .. " in your bags for "
                .. h.t.faction, 30, "turnins")
        end
    end
end

function M:Find(part, add, has)
    for _, t in ipairs(self.LIST) do
        if has(ItemName(t)) or has(t.faction) then
            local _, _, total = self:Count(t)
            add("Turn-in", ItemName(t), t.faction .. ": " .. t.per .. " a turn-in, " .. total .. " across your characters", "turnins")
        end
    end
end

function M:Card()
    if not ItemsOn() then return nil end
    local list = self:Have()
    if #list == 0 then return nil end
    table.sort(list, function(a, b)
        if a.turns ~= b.turns then return a.turns > b.turns end
        return a.t.item < b.t.item
    end)
    local lines = {}
    for i = 1, math.min(4, #list) do
        local h = list[i]
        lines[i] = { ItemName(h.t), h.turns .. (h.turns == 1 and " turn-in" or " turn-ins") }
    end
    return { title = "Turn-ins", lines = lines, button = { "All", function() ns.Show("turnins") end } }
end

local function Mine(m)
    local n = m.bags + m.bank
    if n == 0 then return "-" end
    return tostring(n) .. (m.bank > 0 and (" |cff999999(" .. m.bank .. " in the bank)|r") or "")
end

ns.AddPage({
    key = "turnins", title = "Turn-ins", order = 22.5, group = "All characters", module = "turnins",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.off:SetPoint("TOPLEFT", 0, -4)
        page.off:SetWidth(w)
        page.sum = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.sum:SetPoint("TOPLEFT", 0, -4)
        page.sum:SetWidth(w - 254)
        page.mode = T.Tabs(f, { { false, "What you have" }, { true, "Every faction" } }, 120, function(v)
            M.db.all = v or nil -- kept across /reload
            page:Refresh()
        end)
        page.mode:SetPoint("TOPRIGHT", 0, 0)
        page.list = T.Table(f, { { "Item", 220 }, { "A turn-in", 70, "RIGHT" }, { "You", 130, "RIGHT" },
            { "Your other characters", w - 220 - 70 - 130 - 90 }, { "Turn-ins", 90, "RIGHT" } }, w, ns.PAGE_H - 34, nil, true)
        page.list:SetPoint("TOPLEFT", 0, -34)
        page.list.linkOf = function(d) return d and ("item:" .. d) or nil end
    end,
    Refresh = function(page)
        local on = M.enabled and ItemsOn()
        page.off:SetShown(not on)
        page.off:SetText(not M.enabled and ns.OffText(M)
            or "Turn-ins counts with the Items module, which is off. Switch Items on under Settings.")
        page.sum:SetShown(on)
        page.list:SetShown(on)
        page.mode:SetShown(on)
        if not on then return end
        local all = M.db.all or false
        page.mode:Pick(all)
        local byItem = {}
        local has = {} -- factions someone has something for
        for _, h in ipairs(M:Have()) do byItem[h.t.item], has[h.t.faction] = h, true end
        local rows, faction, turns = {}, nil, 0
        for _, t in ipairs(M.LIST) do
            local show = all or has[t.faction]
            if show and t.faction ~= faction then
                faction = t.faction
                local r = Standing(t.fid)
                local label = _G["FACTION_STANDING_LABEL" .. tostring(r)]
                rows[#rows + 1] = { T.Paint(faction, T.GOLD) .. (label and ("  |cff999999" .. label .. "|r") or ""), "", "", "", "" }
            end
            local h = byItem[t.item]
            local who = {}
            for i, o in ipairs(h and h.others or {}) do
                if i <= 4 then who[#who + 1] = "|c" .. ns.ClassHex(o.class) .. o.name .. "|r " .. o.n end
            end
            if h and #h.others > 4 then who[#who + 1] = "|cff999999+" .. (#h.others - 4) .. "|r" end
            turns = turns + (h and h.turns or 0)
            if show then rows[#rows + 1] = { "  " .. ItemName(t), t.per, h and Mine(h.mine) or "-", table.concat(who, ",  "),
                h and h.turns > 0 and T.Paint(tostring(h.turns), T.GREEN) or (h and "0" or ""), data = t.item } end
        end
        page.sum:SetText(turns > 0 and ("Enough for " .. turns .. (turns == 1 and " turn-in" or " turn-ins")
            .. " across your characters. The bank counts as of your last visit there.")
            or "Nothing for a turn-in yet. Bags are counted as they change, the bank when you open it.")
        page.list:SetRows(rows, "None of your characters has anything for a turn-in. Every faction lists what each one takes.")
    end,
})
