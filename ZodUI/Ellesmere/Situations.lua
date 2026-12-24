local _, ns = ...

-- Situations: a profile and nameplates of your choice for where you are: a dungeon, a raid, a battleground or arena, the world.
-- When you come into another kind of place, the rule for it goes on: EUI switches to the profile (ns.SwitchTo, as its own list),
-- then the nameplates go on live (Plates.lua, SetPlatesNow). Never in a fight: it waits until the fight is over. Only at a change
-- of the kind of place, so a profile you choose by hand in a dungeon stays until you leave it. Nothing is played for you: this only
-- changes how the interface looks. ns.db.situations = { on, tell, rules = kind -> { profile, plates } ("keep": as it is) }

ns.SITUATIONS = { { "dungeon", "Dungeon" }, { "raid", "Raid" }, { "pvp", "Battleground or arena" }, { "world", "The world" } }
local KIND = { party = "dungeon", scenario = "dungeon", raid = "raid", pvp = "pvp", arena = "pvp" }

-- The kind of place you are in now.
function ns.Situation()
    local _, kind = IsInInstance()
    return KIND[kind] or "world"
end

local last -- the kind of place the rules were last put on for

local function Put(kind)
    local s = ns.db and ns.db.situations
    if not (s and s.on) then return end
    local rule = s.rules[kind]
    if type(rule) ~= "table" then return end
    local EUI, done = ns.EUI, {}
    if rule.profile and rule.profile ~= "keep" and EUI and EUI.GetActiveProfileName and EUI.GetActiveProfileName() ~= rule.profile then
        local list = ns.ProfileNames()
        local there = false
        for _, n in ipairs(list) do if n == rule.profile then there = true end end
        if there then
            ns.SwitchTo(rule.profile)
            if EUI.GetActiveProfileName() == rule.profile then done[#done + 1] = "the " .. rule.profile .. " profile" end
        else
            ns.Print("the profile " .. rule.profile .. " for this kind of place is gone: the rule is left out.")
        end
    end
    if rule.plates and rule.plates ~= "keep" and ns.PLATES[rule.plates] and ns.db.plates.style ~= rule.plates then
        if ns.SetPlatesNow(rule.plates) then done[#done + 1] = ns.PLATES[rule.plates].name .. " nameplates" end
    end
    if s.tell and #done > 0 then ns.Print("here: " .. table.concat(done, " and ") .. ".") end
end

-- The rules again: at a change of the kind of place, or now (force: the rules were just changed).
function ns.CheckSituation(force)
    if not (ns.db and ns.db.situations.on) then last = nil return end
    local kind = ns.Situation()
    if kind == last and not force then return end
    last = kind
    ns.OutOfCombat("situation", function() Put(kind) end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:SetScript("OnEvent", function(_, event)
    -- after a loading screen EUI builds its frames and a preview left at a reload is undone first (Live.lua)
    C_Timer.After(event == "PLAYER_ENTERING_WORLD" and 3 or 0.5, function() ns.CheckSituation() end)
end)
