local ADDON, ns = ...

-- Skill-ups: how many points each skill gained today, on a Home card.
-- Weapon skills: the ones well under the most your level allows are named on Home, and
-- picking up a weapon whose skill lags behind is said once, because you miss far more
-- with it until the skill catches up. Weapon skills are known by their English names.

local M = ns:NewModule("skills", {
    title = "Skill-ups",
    desc = "Counts the points your professions and weapon skills gain each day and shows today's on Home, and says which weapon skills lag behind your level.",
    defaults = { enabled = true, weapons = true, lag = 25 },
    options = {
        { type = "check", key = "weapons", label = "Say when a weapon skill lags behind your level" },
        { type = "step", key = "lag", label = "Lagging means", min = 10, max = 100, step = 5,
            format = function(v) return v .. " points or more under the most" end },
    },
})

local pattern

-- "Your skill in %s has increased to %d." as a pattern capturing both.
local function Pattern()
    local format = _G.SKILL_RANK_UP
    if type(format) ~= "string" then return "^Your skill in (.+) has increased to (%d+)%.$" end
    local p = format:gsub("%%%d?%$?s", "\1"):gsub("%%%d?%$?d", "\2")
    p = p:gsub("[%(%)%.%+%-%*%?%[%]%^%$%%]", "%%%0")
    return "^" .. p:gsub("\1", "(.+)"):gsub("\2", "(%%d+)") .. "$"
end

local function Day()
    local day = ns.chardb.skillDay
    if not day or day.day ~= ns.Today() then
        day = { day = ns.Today(), by = {} }
        ns.chardb.skillDay = day
    end
    return day
end

function M:OnEnable()
    pattern = pattern or Pattern()
end

M:On("CHAT_MSG_SKILL", function(_, _, msg)
    if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
    local name, rank = msg:match(pattern)
    if not name then return end
    local entry = Day().by[name] or { gained = 0 }
    Day().by[name] = entry
    entry.gained, entry.rank = entry.gained + 1, tonumber(rank)
    ns.Refresh()
end)

function M:Card()
    local list = {}
    for name, e in pairs(Day().by) do list[#list + 1] = { name, e } end
    local lag = self.db.weapons and self:Lagging() or {}
    if #list == 0 and #lag == 0 then return nil end
    if #list == 0 then
        local lines = {}
        for i = 1, math.min(4, #lag) do lines[i] = { lag[i].name, lag[i].rank .. " of " .. lag[i].max } end
        return { title = "Weapon skills behind", lines = lines }
    end
    table.sort(list, function(a, b) return a[2].gained > b[2].gained end)
    local lines = {}
    for i = 1, math.min(4, #list) do
        lines[i] = { list[i][1], "+" .. list[i][2].gained .. "  |cff999999" .. (list[i][2].rank or "") .. "|r" }
    end
    return { title = "Skill-ups today", lines = lines }
end

---------------------------------------------------------------------------
-- Weapon skills
---------------------------------------------------------------------------

local WEAPON = { "Axes", "Two-Handed Axes", "Swords", "Two-Handed Swords", "Maces", "Two-Handed Maces", "Daggers", "Staves",
    "Polearms", "Fist Weapons", "Bows", "Guns", "Crossbows", "Thrown", "Wands", "Unarmed", "Defense" }
local IS_WEAPON = {}
for _, name in ipairs(WEAPON) do IS_WEAPON[name] = true end

-- Enum.ItemWeaponSubclass -> the skill that weapon uses
local SKILL_OF = { [0] = "Axes", [1] = "Two-Handed Axes", [2] = "Bows", [3] = "Guns", [4] = "Maces", [5] = "Two-Handed Maces",
    [6] = "Polearms", [7] = "Swords", [8] = "Two-Handed Swords", [10] = "Staves", [13] = "Fist Weapons", [15] = "Daggers",
    [16] = "Thrown", [18] = "Crossbows", [19] = "Wands" }
M.SKILL_OF = SKILL_OF

-- Your weapon skills: name -> { rank, max }.
function M.WeaponSkills()
    local list = {}
    if not (GetNumSkillLines and GetSkillLineInfo) then return list end
    for i = 1, GetNumSkillLines() or 0 do
        local name, header, _, rank, _, _, max = GetSkillLineInfo(i)
        if not header and IS_WEAPON[name] and type(rank) == "number" and type(max) == "number" and max > 0 then
            list[name] = { rank = rank, max = max }
        end
    end
    return list
end

-- The lagging ones, worst first: { { name, rank, max } ... }
function M:Lagging()
    local out = {}
    for name, s in pairs(M.WeaponSkills()) do
        if s.max - s.rank >= self.db.lag then out[#out + 1] = { name = name, rank = s.rank, max = s.max } end
    end
    table.sort(out, function(a, b)
        if (a.max - a.rank) ~= (b.max - b.rank) then return (a.max - a.rank) > (b.max - b.rank) end
        return a.name < b.name
    end)
    return out
end

local SLOTS = { 16, 17, 18 } -- main hand, off hand, ranged
local held = {} -- slot -> skill already said for what that slot holds

local function SkillOfSlot(slot)
    local id = GetInventoryItemID and GetInventoryItemID("player", slot)
    local info = id and C_Item and C_Item.GetItemInfoInstant
    if not info then return nil end
    local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(id)
    return classID == 2 and SKILL_OF[subclassID] or nil
end

function M:CheckWeapons(quiet)
    if not self.db.weapons then return end
    local skills = M.WeaponSkills()
    for _, slot in ipairs(SLOTS) do
        local skill = SkillOfSlot(slot)
        local s = skill and skills[skill]
        if skill ~= held[slot] then
            held[slot] = skill
            if s and not quiet and s.max - s.rank >= self.db.lag then
                ns.Alert("Your " .. skill .. " skill is " .. s.rank .. " of " .. s.max .. ": you will miss more with this weapon until it catches up.", { kind = "warning" })
            end
        end
    end
end

M:On("PLAYER_EQUIPMENT_CHANGED", function(self) self:CheckWeapons(false) end)

local enable = M.OnEnable
function M:OnEnable()
    enable(self)
    for k in pairs(held) do held[k] = nil end
    self:CheckWeapons(true) -- what you hold at login is not news
end

function M:Hints(add)
    if not self.db.weapons then return end
    local skills = M.WeaponSkills()
    for _, slot in ipairs(SLOTS) do
        local skill = SkillOfSlot(slot)
        local s = skill and skills[skill]
        if s and s.max - s.rank >= self.db.lag then
            add(skill .. " " .. s.rank .. " of " .. s.max .. ": fight weaker creatures with it to catch up", 40)
            return
        end
    end
end
