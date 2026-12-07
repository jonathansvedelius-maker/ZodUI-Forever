local _, ns = ...

-- Low health in the party: the same light as on the player's own frame, round the member's button.
-- Who sits on a button changes with the roster, in a fight too: the button is asked again each time.

local GLOW = 8 -- how far it reaches outside the ornament: the buttons stand close together
local lights = {} -- by the button's name
ns.partyLights = lights

local function Paint(l)
    local c, unit = ns.Curves(), l.unit
    local color
    if c and unit and UnitExists(unit) and ns.Known(UnitIsConnected(unit)) ~= false and not ns.Known(UnitIsDeadOrGhost(unit)) then
        color = UnitHealthPercent(unit, true, c.health)
    end
    ns.SetCurve(l.danger, color)
end

local function Watch(l)
    local unit = l.on and ns.Known(l.button:GetAttribute("unit")) or nil
    if type(unit) ~= "string" then unit = nil end
    if unit ~= l.unit then
        l.unit = unit
        l:UnregisterAllEvents()
        if unit then
            for _, e in ipairs({ "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION" }) do l:RegisterUnitEvent(e, unit) end
        end
    end
    Paint(l)
end

local function WatchAll()
    for _, l in pairs(lights) do Watch(l) end
end

local roster = CreateFrame("Frame")
roster:SetScript("OnEvent", function()
    WatchAll()
    C_Timer.After(0.2, WatchAll) -- the header may hand out its buttons after us
end)

-- Out of combat only (ns.ApplyDecor). find(name): the button, if it may be drawn on.
function ns.ApplyParty(names, find)
    local on = ns.db.enabled and ns.db.units.party and ns.db.effects.party
    roster:UnregisterAllEvents()
    for _, name in ipairs(names) do
        local button, l = on and find(name), lights[name]
        if button and button.GetAttribute then
            if not l then
                l = CreateFrame("Frame", nil, button)
                l:EnableMouse(false)
                l.danger = ns.NewBarLight(l)
                l:SetScript("OnEvent", Paint)
                lights[name] = l
            end
            local ornament = ns.ornaments[name]
            local out = (ornament and ornament.outset or 4) + GLOW
            l.button, l.on = button, true
            l:SetScript("OnShow", Watch)
            l:ClearAllPoints()
            l:SetPoint("TOPLEFT", button, "TOPLEFT", -out, out)
            l:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", out, -out)
            l:SetFrameLevel(button:GetFrameLevel() + 11) -- under EUI's text
            l:Show()
            Watch(l)
        elseif l then
            l.on = false
            Watch(l)
            l:Hide()
        end
    end
    if on then roster:RegisterEvent("GROUP_ROSTER_UPDATE") end
end
