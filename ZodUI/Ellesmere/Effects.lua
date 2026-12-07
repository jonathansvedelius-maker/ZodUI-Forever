local ADDON, ns = ...

-- What the frames tell: light on the player's and the target's frame and portrait.
-- Health and mana may be secret: no code here reads them. The game runs them through a colour curve, and the colour goes
-- straight to a texture shown as added light, where black is nothing. So Lua can't choose between those lights,
-- and each has a place of its own: health round the bar and in the face, mana at the foot. Round the portrait their lights may meet.
-- The portrait's mood shows
-- one thing, the first that is true of: aggro, combat, resting (the player); boss, elite (the target).
-- Alone, every fight has aggro and combat, so those two wait for a group (db.calm).

local M = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Fx"
local EDGE = 0.60 -- tools/effects.py
local GLOW = 14 -- how far the bar's glow reaches outside the ornament

ns.EFFECTS = {
    { "health", "Low health", "Red, and beating like a heart, below 35% health. Brightest below 20%. A friendly target too." },
    { "mana", "Low mana", "Blue mist round your portrait, and a light at the foot of your frame, below 20% mana." },
    { "execute", "Target nearly dead", "An enemy below 20% health gets a golden frame." },
    { "aggro", "Aggro", "Lightning round your portrait when an enemy is on you. Only in a group, or with a pet when Calm while solo is off." },
    { "combat", "Combat", "Fire round your portrait while you fight. Not alone, unless Calm while solo is off." },
    { "resting", "Resting", "A slow blue glow round your portrait in an inn or a city." },
    { "elite", "Elites and bosses", "A halo round the target's portrait: gold for an elite, silver for a rare, red for a boss." },
    { "death", "Death", "The frame and the portrait of the dead turn grey." },
    { "burst", "Level up", "A burst of light when you gain a level or come back to life." },
    { "party", "Low health in the party", "A party member's frame turns red, and beats, below 35% health." },
}

local GOLD, RED, WHITE = { 1, 0.72, 0.2 }, { 1, 0.05, 0.03 }, { 1, 1, 1 }
local MOODS = { -- colour, and the seconds of a breath
    aggro = { 1, 0.5, 0.08, 0.5 }, combat = { 0.75, 0.75, 0.75, 1.6 }, resting = { 0.16, 0.38, 0.65, 4 },
    worldboss = { 1, 0.1, 0.06, 1.6 }, elite = { 0.8, 0.57, 0.16, 3 }, rareelite = { 0.8, 0.57, 0.16, 3 }, rare = { 0.6, 0.66, 0.75, 3 },
}
local NO_MANA = { WARRIOR = true, ROGUE = true, DEATHKNIGHT = true, DEMONHUNTER = true }

local fx = {} -- by unit
ns.fx = fx

local Known = ns.Known

---------------------------------------------------------------------------
-- Curves: share of health or mana -> colour
---------------------------------------------------------------------------

local curves
local function Curves()
    if curves or not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor and UnitHealthPercent and UnitPowerPercent) then return curves end
    local function Curve(...)
        local c = C_CurveUtil.CreateColorCurve()
        for _, p in ipairs({ ... }) do c:AddPoint(p[1], CreateColor(p[2], p[3], p[4], 1)) end
        return c
    end
    curves = { -- at 0 one is dead, which is dark
        health = Curve({ 0, 0, 0, 0 }, { 0.0001, 1, 0.05, 0.03 }, { 0.2, 1, 0.05, 0.03 }, { 0.35, 0.35, 0.015, 0.01 }, { 0.3501, 0, 0, 0 }, { 1, 0, 0, 0 }),
        execute = Curve({ 0, 0, 0, 0 }, { 0.0001, unpack(GOLD) }, { 0.2, unpack(GOLD) }, { 0.2001, 0, 0, 0 }, { 1, 0, 0, 0 }),
        -- in white, for the painted lights, which have their colour
        blood = Curve({ 0, 0, 0, 0 }, { 0.0001, 1, 1, 1 }, { 0.2, 1, 1, 1 }, { 0.35, 0.3, 0.3, 0.3 }, { 0.3501, 0, 0, 0 }, { 1, 0, 0, 0 }),
        mist = Curve({ 0, 1, 1, 1 }, { 0.1, 1, 1, 1 }, { 0.2, 0.5, 0.5, 0.5 }, { 0.2001, 0, 0, 0 }, { 1, 0, 0, 0 }),
        mana = Curve({ 0, 0.24, 0.55, 1 }, { 0.1, 0.24, 0.55, 1 }, { 0.2, 0.1, 0.24, 0.45 }, { 0.2001, 0, 0, 0 }, { 1, 0, 0, 0 }),
    }
    return curves
end

---------------------------------------------------------------------------
-- The lights
---------------------------------------------------------------------------

ns.Curves = Curves

-- steps: { alpha, seconds } in order, then again from the first.
local function Pulse(t, steps)
    local g = t:CreateAnimationGroup()
    g:SetLooping("REPEAT")
    t.steps = {}
    for i, s in ipairs(steps) do
        local a = g:CreateAnimation("Alpha")
        a:SetOrder(i)
        a:SetFromAlpha(steps[i == 1 and #steps or i - 1][1])
        a:SetToAlpha(s[1])
        a:SetDuration(s[2])
        t.steps[i] = a
    end
    t.pulse = g
end

local HEART = { { 1, 0.12 }, { 0.55, 0.16 }, { 0.9, 0.12 }, { 0.35, 0.7 } }
local BREATH = { { 1, 0.8 }, { 0.4, 0.8 } }

local function Light(parent, file, layer, steps)
    local t = parent:CreateTexture(nil, layer, nil, 3)
    t:SetTexture(M .. file)
    t:SetBlendMode("ADD")
    if steps then Pulse(t, steps) end
    t:SetShown(false)
    return t
end

-- A one-off: from bright to nothing, growing.
local function Flash(t, grow)
    t:SetAlpha(0)
    local g = t:CreateAnimationGroup()
    if grow then
        local s = g:CreateAnimation("Scale")
        s:SetOrder(1)
        s:SetScaleFrom(0.8, 0.8)
        s:SetScaleTo(1.25, 1.25)
        s:SetDuration(1.4)
        s:SetSmoothing("OUT")
    end
    for _, f in ipairs({ { 0, 1, 0, 0.15 }, { 1, 0, 0.15, 1.25 } }) do -- one after the other, beside the growth
        local a = g:CreateAnimation("Alpha")
        a:SetOrder(1)
        a:SetFromAlpha(f[1])
        a:SetToAlpha(f[2])
        a:SetStartDelay(f[3])
        a:SetDuration(f[4])
    end
    t.flash = g
    t:SetShown(true)
end

-- Shows t in the colour c, or not at all (c nil).
local function Set(t, c)
    t:SetShown(c ~= nil)
    if not c then
        if t.pulse then t.pulse:Stop() end
        if t.spin then t.spin:Stop() end
        return
    end
    t:SetVertexColor(c[1], c[2], c[3])
    if t.pulse and not t.pulse:IsPlaying() then t.pulse:Play() end
    if t.spin and not t.spin:IsPlaying() then t.spin:Play() end
end

-- The same, the colour from a curve.
local function SetCurve(t, color)
    if not (color and color.GetRGB) then return Set(t) end
    local r, g, b = color:GetRGB()
    if Known(r) and Known(g) and Known(b) and r + g + b <= 0 then return Set(t) end -- dark, and we may know it
    t:SetShown(true)
    t:SetVertexColor(r, g, b)
    if not t.pulse:IsPlaying() then t.pulse:Play() end
    if t.spin and not t.spin:IsPlaying() then t.spin:Play() end
end

ns.SetCurve = SetCurve

-- Animations stop when their frame hides.
local function Replay(list)
    return function()
        for _, t in ipairs(list) do
            if t:IsShown() then
                if t.pulse then t.pulse:Play() end
                if t.spin then t.spin:Play() end
            end
        end
    end
end

-- The beating light round a bar, filling f.
function ns.NewBarLight(f)
    local t = Light(f, "Bar", "OVERLAY", HEART)
    t:SetAllPoints(f)
    if t.SetTextureSliceMargins then t:SetTextureSliceMargins(24, 24, 24, 24) end
    return t
end

local function NewBar(frame)
    local f = CreateFrame("Frame", nil, frame)
    f:EnableMouse(false)
    f.danger = Light(f, "Bar", "OVERLAY", HEART)
    f.warn = Light(f, "Bar", "OVERLAY", { { 1, 0.25 }, { 0.4, 0.25 } })
    f.burst = Light(f, "Bar", "OVERLAY")
    for _, t in ipairs({ f.danger, f.warn, f.burst }) do
        t:SetAllPoints(f)
        if t.SetTextureSliceMargins then t:SetTextureSliceMargins(24, 24, 24, 24) end
    end
    Flash(f.burst)
    f.mana = Light(f, "Line", "OVERLAY", BREATH)
    f.mana:SetHeight(32)
    f.mana:SetPoint("LEFT", f, "BOTTOMLEFT", GLOW, GLOW + 4)
    f.mana:SetPoint("RIGHT", f, "BOTTOMRIGHT", -GLOW, GLOW + 4)
    f:SetScript("OnShow", Replay({ f.danger, f.warn, f.mana }))
    return f
end

local function NewRing(m)
    local f = CreateFrame("Frame", nil, m)
    f:EnableMouse(false)
    f:SetAllPoints(m)
    f.halo = Light(f, "Halo", "OVERLAY", BREATH)
    f.spark = Light(f, "Spark", "OVERLAY", { { 1, 0.12 }, { 0.55, 0.2 }, { 0.9, 0.08 }, { 0.5, 0.3 } })
    f.fire = Light(f, "Fire", "OVERLAY", BREATH)
    f.blood = Light(f, "Blood", "OVERLAY", HEART)
    f.mana = Light(f, "Mist", "OVERLAY", BREATH)
    f.heal = Light(f, "Heal", "OVERLAY")
    f.burst = Light(f, "Burst", "OVERLAY")
    f.face = Light(f, "Face", "ARTWORK", HEART)
    f.around = { f.halo, f.spark, f.fire, f.blood, f.mana, f.heal, f.burst }
    for _, t in ipairs(f.around) do t:SetPoint("CENTER") end
    f.face:SetPoint("CENTER")
    Flash(f.burst, true)
    Flash(f.heal, true)
    for t, seconds in pairs({ [f.spark] = 9, [f.mana] = 24 }) do -- these two turn
        local spin = t:CreateAnimationGroup()
        spin:SetLooping("REPEAT")
        local turn = spin:CreateAnimation("Rotation")
        turn:SetDegrees(-360)
        turn:SetDuration(seconds)
        t.spin = spin
    end
    f:SetScript("OnShow", Replay({ f.halo, f.spark, f.fire, f.blood, f.mana, f.face }))
    return f
end

-- name: "burst" or "heal", the light round the portrait. c: the bar's colour
local function Burst(x, name, c)
    if x.bar then x.bar.burst:SetVertexColor(c[1], c[2], c[3]) end
    for _, t in ipairs({ x.bar and x.bar.burst or false, x.ring and x.ring[name] or false }) do
        if t then
            t.flash:Stop()
            t.flash:Play()
        end
    end
end

---------------------------------------------------------------------------
-- What is true now
---------------------------------------------------------------------------

local function Grey(unit, on)
    local x = fx[unit]
    if x.grey == on then return end
    x.grey = on
    for _, list in ipairs({ x.ornament and x.ornament.corners or {}, x.ornament and x.ornament.edges or {}, x.medallion and { x.medallion.face, x.medallion.ring } or {} }) do
        for _, t in ipairs(list) do t:SetDesaturated(on) end
    end
end

-- Health, and what a death changes.
local function Health(unit)
    local x, on, c = fx[unit], ns.db.effects, Curves()
    local exists = UnitExists(unit)
    local dead = exists and Known(UnitIsDeadOrGhost(unit)) and true or false
    local curve
    if c and exists and not dead then
        if unit == "target" and Known(UnitCanAttack("player", unit)) then
            curve = on.execute and c.execute
        else
            curve = on.health and c.health
        end
    end
    local color = curve and UnitHealthPercent(unit, true, curve)
    if x.bar then SetCurve(x.bar.danger, color) end
    if x.ring then
        SetCurve(x.ring.face, color)
        SetCurve(x.ring.blood, curve and c and curve == c.health and UnitHealthPercent(unit, true, c.blood) or nil)
    end
    Grey(unit, on.death and dead)
    if unit == "player" then
        if x.dead and not dead and on.burst then Burst(x, "heal", { 1, 0.95, 0.8 }) end
        x.dead = dead
    end
    return dead
end

local function Mana()
    local x, c = fx.player, Curves()
    local _, class = UnitClass("player")
    local on = c and ns.db.effects.mana and not x.dead and class and not NO_MANA[class]
    local function Color(curve) return on and UnitPowerPercent("player", Enum.PowerType.Mana, false, curve) or nil end
    if x.bar then SetCurve(x.bar.mana, c and Color(c.mana)) end
    if x.ring then SetCurve(x.ring.mana, c and Color(c.mist)) end
end

local function MoodOf(unit, dead)
    local on = ns.db.effects
    if dead or not UnitExists(unit) then return nil end
    if unit == "target" then
        local kind = on.elite and Known(UnitClassification(unit))
        return MOODS[kind or ""] and kind or nil
    end
    local group = IsInGroup()
    local fights = group or not ns.db.calm
    if on.aggro and fights and (group or UnitExists("pet")) then
        local status = Known(UnitThreatSituation("player"))
        if status and status >= 2 then return "aggro" end
    end
    if on.combat and fights and UnitAffectingCombat("player") then return "combat" end
    if on.resting and IsResting() then return "resting" end
end

local function ShowMood(x, mood)
    local c = MOODS[mood or ""]
    if x.bar then Set(x.bar.warn, mood == "aggro" and { 0.5, 0.22, 0.03 } or nil) end
    if not x.ring then return end
    Set(x.ring.spark, mood == "aggro" and WHITE or nil)
    Set(x.ring.fire, mood == "combat" and c or nil)
    if c and x.breath ~= c[4] then
        x.breath = c[4]
        x.ring.halo.pulse:Stop()
        for _, a in ipairs(x.ring.halo.steps) do a:SetDuration(c[4] / 2) end
    end
    Set(x.ring.halo, mood ~= "aggro" and mood ~= "combat" and c or nil)
end

local testing -- a token while the lights are being shown off
local function Update(unit)
    if testing or not fx[unit] then return end
    local dead = Health(unit)
    if unit == "player" then Mana() end
    ShowMood(fx[unit], MoodOf(unit, dead))
end

local function UpdateAll()
    Update("player")
    Update("target")
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_TARGET_CHANGED" then
        Update("target")
    elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
        if not testing and fx[unit] then
            local was = fx[unit].was
            fx[unit].was = Health(unit)
            if fx[unit].was ~= was then Update(unit) end -- died, or came back
        end
    elseif event == "UNIT_POWER_UPDATE" then
        if not testing and fx.player then Mana() end
    elseif event == "PLAYER_LEVEL_UP" then
        if fx.player and ns.db.effects.burst then Burst(fx.player, "burst", GOLD) end
    else
        if event == "PLAYER_REGEN_DISABLED" then testing = nil end -- a fight is no time for a show
        UpdateAll()
    end
end)

-- Out of combat only (ns.ApplyDecor). found(unit): the unit's frame, if it may be drawn on.
function ns.ApplyEffects(found, level)
    local db = ns.db
    local any, want = false, false
    for _, e in ipairs(ns.EFFECTS) do want = want or e[1] ~= "party" and db.effects[e[1]] end -- Party.lua has that one
    for _, unit in ipairs({ "player", "target" }) do
        local frame, m = found(unit), ns.medallions[unit]
        local x = fx[unit] or {}
        local bar, ring = want and frame and db.units[unit], want and m and m:IsShown()
        if bar then
            x.bar = x.bar or NewBar(frame)
            x.bar:ClearAllPoints()
            local ornament = ns.ornaments[ns.FrameName(unit)]
            local out = (ornament and ornament.outset or db.outset) + GLOW
            x.bar:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out)
            x.bar:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out)
            x.bar:SetFrameLevel(level(frame) + 1)
        end
        if ring then
            x.ring = x.ring or NewRing(m)
            x.ring:SetFrameLevel(level(frame) + 4) -- the portrait is 3 above
            for _, t in ipairs(x.ring.around) do t:SetSize(m.ringSize / EDGE, m.ringSize / EDGE) end
            x.ring.face:SetSize(m.holeSize, m.holeSize)
        end
        for k, on in pairs({ bar = bar or false, ring = ring or false }) do
            if x[k] then
                if on then x[k]:Show() else x[k]:Hide() end
            end
        end
        -- Kept after everything is turned off too, to take the grey away.
        if x.bar or x.ring then
            fx[unit] = x
            x.ornament, x.medallion, x.grey = ns.ornaments[ns.FrameName(unit)], m, nil
            any = any or bar or ring
        end
    end
    events:UnregisterAllEvents()
    UpdateAll()
    if not any then return end
    for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "PLAYER_DEAD",
        "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_LEVEL_UP", "GROUP_ROSTER_UPDATE" }) do
        events:RegisterEvent(e)
    end
    events:RegisterUnitEvent("UNIT_HEALTH", "player", "target")
    events:RegisterUnitEvent("UNIT_MAXHEALTH", "player", "target")
    events:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
    events:RegisterUnitEvent("UNIT_THREAT_SITUATION_UPDATE", "player")
end

---------------------------------------------------------------------------
-- A show: each light for a moment, so one can see it without dying
---------------------------------------------------------------------------

local function Clear()
    for _, x in pairs(fx) do
        if x.bar then Set(x.bar.danger) Set(x.bar.mana) end
        if x.ring then Set(x.ring.face) Set(x.ring.blood) Set(x.ring.mana) end
        ShowMood(x, nil)
    end
end

local function Danger(x, c)
    if x.bar then Set(x.bar.danger, c) end
    if x.ring then Set(x.ring.face, c) end
end

local SHOW = {
    { "low health", "player", function(x)
        Danger(x, RED)
        if x.ring then Set(x.ring.blood, WHITE) end
    end },
    { "low mana", "player", function(x)
        if x.bar then Set(x.bar.mana, { 0.24, 0.55, 1 }) end
        if x.ring then Set(x.ring.mana, WHITE) end
    end },
    { "aggro", "player", function(x) ShowMood(x, "aggro") end },
    { "combat", "player", function(x) ShowMood(x, "combat") end },
    { "resting", "player", function(x) ShowMood(x, "resting") end },
    { "level up", "player", function(x) Burst(x, "burst", GOLD) end },
    { "back to life", "player", function(x) Burst(x, "heal", { 1, 0.95, 0.8 }) end },
    { "target nearly dead", "target", function(x) Danger(x, GOLD) end },
    { "elite", "target", function(x) ShowMood(x, "elite") end },
    { "boss", "target", function(x) ShowMood(x, "worldboss") end },
}
ns.SHOW = SHOW

function ns.ShowEffects()
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not (fx.player and (fx.player.bar or fx.player.ring)) then return ns.Print("no effect is turned on for your frame.") end
    local token = {}
    testing = token
    local function Step(i)
        if testing ~= token then return end
        Clear()
        local s = SHOW[i]
        while s and not (fx[s[2]] and UnitExists(s[2])) do -- no target: its lights are left out
            i = i + 1
            s = SHOW[i]
        end
        if not s then
            testing = nil
            return UpdateAll()
        end
        ns.Print(s[1])
        s[3](fx[s[2]])
        C_Timer.After(2.5, function() Step(i + 1) end)
    end
    Step(1)
end
