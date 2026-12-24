local ADDON, ns = ...

-- Loot rules: agree how a group rolls before the first boss, and see who breaks it.
--   * /zod rules says the rules in your group's chat: Need only on what you will wear now,
--     and for Bind on Equip items the rule you pick here (everyone Greed, by default).
--   * While the rules stand, a Need on a Bind on Equip item against them is told to you
--     (from Loot rolls' picks) and kept.
--   * Grouping again with someone who broke them before tells you when that was.
-- Players ask for this on the WoW Forever forums: Need on BoE epics is the loot argument there.

local M = ns:NewModule("lootrules", {
    title = "Loot rules",
    desc = "/zod rules says your group's loot rules in its chat; a Need on a Bind on Equip item against them is told to you and kept, and grouping with that player again reminds you. Needs Loot rolls to see it.",
    defaults = { enabled = true, boe = "greed", remind = true },
    options = {
        { type = "note", text = "Only Everyone Greed is watched: who will wear an item now is not something ZodUI can know.", lines = 2 },
        { type = "cycle", key = "boe", label = "Bind on Equip items", choices = { { "greed", "Everyone Greed" },
            { "wear", "Need only to wear it now" } } },
        { type = "check", key = "remind", label = "Remind me when I group with someone who broke them before" },
    },
})

local KEEP = 100
local agreed -- the rule said to this group, until it breaks up
local seen = {}
local LASTS = 12 * 3600 -- seconds an agreement is taken up again after a /reload or a lost connection
local SETTLE = 10       -- seconds after login before "not in a group" is believed
local settled = false

local function Log()
    ns.db.lootBreaks = ns.db.lootBreaks or {}
    return ns.db.lootBreaks
end

local Short = ns.ShortName

function M:Text()
    local boe = self.db.boe == "greed" and "Bind on Equip items: Greed for everyone, no Need."
        or "Bind on Equip items: Need only if you will wear it now."
    return "Loot rules: Need only on what you will wear now. " .. boe .. " Thanks!"
end

-- Who is in the group now, without you, by ns.PersonKey.
local function Members()
    local out, any = {}, false
    if not (IsInGroup and IsInGroup() and GetNumGroupMembers) then return out, any end
    local unit = (IsInRaid and IsInRaid()) and "raid" or "party"
    for i = 1, GetNumGroupMembers() do
        local key = ns.UnitKey(unit .. i)
        if key and key ~= ns.PersonKey(ns.MyFullName()) then out[key], any = true, true end
    end
    return out, any
end

-- The agreement is kept with who was there, so it goes on after a /reload in the same group and not in another one.
local function Remember()
    if agreed then ns.chardb.lootAgreed = { rule = agreed, at = time(), with = Members() } end
end

local function TakeUp()
    local kept = ns.chardb.lootAgreed
    if type(kept) ~= "table" or agreed then return end
    local now, any = Members()
    if not any then return end
    if time() - (kept.at or 0) < LASTS then
        for name in pairs(now) do
            if kept.with and kept.with[name] then agreed = kept.rule return end
        end
    end
    ns.chardb.lootAgreed = nil
end

function M:Say()
    if not (IsInGroup and IsInGroup()) then ns.Print("you are not in a group. The rules would be: " .. self:Text()) return false end
    if not ns.Say(self:Text(), (IsInRaid and IsInRaid()) and "RAID" or "PARTY") then return false end
    agreed = self.db.boe
    Remember()
    local rolls = ns.modules.rolls
    if agreed == "greed" and rolls and not rolls.enabled then ns.Print("a Need against them will not be noticed. " .. ns.OffText(rolls)) end
    return true
end

local function BoE(link)
    return select(14, ns.ItemInfo(link)) == 2
end

-- A pick seen by Loot rolls.
function M:Pick(link, name, choice, mine)
    local rolls = ns.modules.rolls
    if mine or not agreed or not rolls or choice ~= rolls.NEED or agreed ~= "greed" then return end
    if not BoE(link) then return end
    local log = Log()
    local _, key = ns.FindPerson(Members(), name) -- the loot line may leave the surname out
    name = key or name
    table.insert(log, 1, { at = time(), name = Short(name), key = key, link = link })
    while #log > KEEP do table.remove(log) end
    ns.Alert(Short(name) .. " rolled Need on " .. link .. ", a Bind on Equip item, against the rules.", { kind = "error", page = "rolls", now = true })
end

local function Watch()
    local rolls = ns.modules.rolls
    if rolls and rolls.watchers and not M.watching then
        M.watching = true
        table.insert(rolls.watchers, function(...) if M.enabled then M:Pick(...) end end)
    end
end
function M:OnEnable()
    Watch()
    TakeUp()
    ns.After(SETTLE, function()
        settled = true
        if not (IsInGroup and IsInGroup()) then ns.chardb.lootAgreed = nil end
    end)
end

-- Who in the group broke the rules before: name on the screen -> the last time.
function M:Known()
    local out = {}
    if not (IsInGroup and IsInGroup()) or not GetNumGroupMembers then return out end
    local group = Members()
    for _, e in ipairs(Log()) do -- the newest first; older ones have no key
        local _, key = ns.FindPerson(group, e.key or e.name)
        local name = key and Short(key)
        if name then out[name] = out[name] or e end
    end
    return out
end

M:On("GROUP_ROSTER_UPDATE", function(self)
    if not (IsInGroup and IsInGroup()) then
        agreed, seen = nil, {}
        if settled then ns.chardb.lootAgreed = nil end
        return
    end
    TakeUp()
    Remember()
    if not self.db.remind then return end
    for name, e in pairs(self:Known()) do
        if not seen[name] then
            seen[name] = true
            ns.Alert(name .. " rolled Need on " .. e.link .. " against the rules, " .. ns.When(e.at, true) .. ".", { kind = "error", page = "rolls" })
        end
    end
end)

function M.Forget() agreed, seen = nil, {} end

function M:Slash(arg)
    local word = (arg or ""):lower():match("^%s*(%S*)")
    if word == "log" then
        local log = Log()
        if #log == 0 then ns.Print("no one broke the loot rules yet.") return end
        ns.Print("Need on Bind on Equip against the rules:")
        for i = 1, math.min(10, #log) do print("  " .. ns.When(log[i].at) .. "  " .. log[i].name .. "  " .. log[i].link) end
        return
    end
    self:Say()
end

-- /zod rules, shorter than /zod lootrules.
ns.pluginCommands.rules = function(rest)
    if ns.NeedsOn(M) then M:Slash(rest) end
end
