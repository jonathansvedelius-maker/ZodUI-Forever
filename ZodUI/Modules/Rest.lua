local ADDON, ns = ...

-- Rest stop: two small things about resting.
--   * Logging out where no rested XP builds (outside an inn or a city) is said while the
--     game counts down, with a click that cancels the logout. Rested XP builds four times
--     slower out in the world, so a night logged out in a field is most of a bubble lost.
--   * Eating or drinking, a notice and a sound the moment you are full: health for food,
--     mana for drink, both for food and drink. No more watching the bars.
-- Food and drink are known by their buff's name (English names only, as the game gives them).

local M = ns:NewModule("rest", {
    title = "Rest stop",
    desc = "Says when you log out where no rested XP builds, with a click that cancels it, and tells you the moment eating or drinking has made you full.",
    defaults = { enabled = true, logout = true, full = true, sound = true },
    options = {
        { type = "check", key = "logout", label = "Warn when logging out outside an inn or a city" },
        { type = "check", key = "full", label = "Say when eating or drinking has made you full" },
        { type = "check", key = "sound", label = "Play a sound when you are full" },
        { type = "note", lines = 2, text = "At the highest level there is no rested XP to lose, so the logout warning keeps quiet." },
    },
})

local MAX_LEVEL = 60

---------------------------------------------------------------------------
-- Logging out
---------------------------------------------------------------------------

-- Whether logging out here loses rested XP: nil when it doesn't.
function M.LosesRest()
    if IsResting and IsResting() then return false end
    if ns.Level() >= (GetMaxPlayerLevel and GetMaxPlayerLevel() or MAX_LEVEL) then return false end
    return true
end

local function Logout(self)
    if not self.db.logout or not M.LosesRest() then return end
    local cancel = CancelLogout and { hint = "Click: stay logged in and walk to an inn.", click = function() CancelLogout() end } or nil
    ns.Alert("You are logging out outside an inn or a city: rested XP builds four times slower here.", cancel)
end

M:On("PLAYER_CAMPING", Logout)
M:On("PLAYER_QUITING", Logout)

---------------------------------------------------------------------------
-- Full
---------------------------------------------------------------------------

local FOOD = { ["Food"] = "food", ["Drink"] = "drink", ["Food & Drink"] = "both", ["Refreshment"] = "both" }

-- What you are doing: "food", "drink", "both" or nil.
function M.Sitting()
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    local food, drink
    for i = 1, 40 do
        local ok, aura = pcall(get, "player", i, "HELPFUL")
        if not ok or type(aura) ~= "table" then break end
        local name = aura.name
        local kind = type(name) == "string" and not (issecretvalue and issecretvalue(name)) and FOOD[name]
        if kind == "food" or kind == "both" then food = true end
        if kind == "drink" or kind == "both" then drink = true end
    end
    if food and drink then return "both" end
    return food and "food" or drink and "drink" or nil
end

local function Full(now, most)
    if type(now) ~= "number" or type(most) ~= "number" then return nil end
    if issecretvalue and (issecretvalue(now) or issecretvalue(most)) then return nil end
    return most > 0 and now >= most
end

-- Whether what you eat or drink for is full; nil while it can't be told.
function M.IsFull(kind)
    local hp = Full(UnitHealth and UnitHealth("player"), UnitHealthMax and UnitHealthMax("player"))
    local mana = Full(UnitPower and UnitPower("player", 0), UnitPowerMax and UnitPowerMax("player", 0))
    local manaUser = UnitPowerMax and (tonumber(UnitPowerMax("player", 0)) or 0) > 0
    if kind == "food" then return hp end
    if kind == "drink" then
        if not manaUser then return nil end
        return mana
    end
    if kind == "both" then
        if hp == nil then return nil end
        if not manaUser then return hp end
        if mana == nil then return nil end
        return hp and mana
    end
    return nil
end

local sitting, said

function M:Check()
    if not self.db.full then return end
    local kind = M.Sitting()
    if kind ~= sitting then sitting, said = kind, false end
    if not kind or said then return end
    if M.IsFull(kind) then
        said = true
        ns.Alert(kind == "food" and "Full health: you can stop eating." or kind == "drink" and "Full mana: you can stop drinking."
            or "Full health and mana: off you go.")
        if self.db.sound and PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT.READY_CHECK or 8960) end
    end
end

function M:OnEnable() sitting, said = M.Sitting(), false end

M:On("UNIT_AURA", function(self, _, unit) if unit == "player" then self:Check() end end)
-- The bars fill between aura changes: a look twice a second, only while sitting.
ns.Every(0.5, function() if sitting then M:Check() end end, M)
