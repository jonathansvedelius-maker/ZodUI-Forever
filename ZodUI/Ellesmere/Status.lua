local ADDON, ns = ...

-- Linear's status ring: a small ring before the player's, the target's, the focus's and each party member's frame, as an issue's
-- status in a list. A green disc with a tick at full health; below it a grey ring whose pie fills in eighths, amber under 70% and
-- red under 35%; a grey cross when dead; a dashed ring when offline.
-- Health may be secret: no code here reads it. Each piece is a texture shown as added light over a dark disc, and its colour comes
-- from a colour curve the game runs the health through, black (nothing) where that piece is not shown. So the eighth slice of the
-- pie is a curve that is black below 7/8 health, and the colour of the health's tier from there.
-- Only in a look that has the ring (theme.statusRing) and with db.statusRing on. Frames are made and placed out of combat.

local M = "Interface\\AddOns\\" .. ADDON .. "\\Media\\Status"
local SLICES = 8
local GAP = 6 -- between the ring and the frame
local GREEN, GREY, AMBER, RED = { 0.298, 0.718, 0.51 }, { 0.541, 0.561, 0.596 }, { 0.949, 0.788, 0.298 }, { 0.922, 0.341, 0.341 }
local DEAD = { 0.384, 0.40, 0.427 }
local BLACK = { 0, 0, 0 }
local STEP = 0.0001

local rings = {} -- by the frame's name
ns.statusRings = rings

-- The colour of share p of health, for the ring and its pie: dead, red, amber, grey, full.
local function Tier(p)
    if p <= 0 then return DEAD end
    if p < 0.35 then return RED end
    if p < 0.70 then return AMBER end
    if p < 1 then return GREY end
    return GREEN
end
ns.StatusTier = Tier

-- The points a curve for fn needs: a step on each side of every place its colour changes.
local BREAKS = { 0, 0.35, 0.70, 1 }
local function Points(fn, extra)
    local at = { 0, STEP, 1 } -- just above 0 is alive
    for _, b in ipairs(BREAKS) do at[#at + 1] = b end
    if extra then at[#at + 1] = extra end
    local list = {}
    for _, b in ipairs(at) do
        if b - STEP > 0 then list[#list + 1] = b - STEP end
        list[#list + 1] = b
    end
    table.sort(list)
    local points, last = {}, nil
    for _, p in ipairs(list) do
        if p ~= last then points[#points + 1] = { p, fn(p) } end
        last = p
    end
    return points
end
ns.StatusPoints = Points

-- The pieces: each a function of the share of health, a colour or black.
local PIECES = { ring = Tier, check = function(p) return p >= 1 and GREEN or BLACK end, dead = function(p) return p <= 0 and DEAD or BLACK end }
for k = 1, SLICES do
    local from = k / SLICES
    PIECES["slice" .. k] = function(p) return (p >= from - STEP / 2 and p < 1 and p > 0) and Tier(p) or BLACK end
end
ns.STATUS_PIECES = PIECES

local curves
local function Curves()
    if curves or not (C_CurveUtil and C_CurveUtil.CreateColorCurve and CreateColor and UnitHealthPercent) then return curves end
    curves = {}
    for key, fn in pairs(PIECES) do
        local c = C_CurveUtil.CreateColorCurve()
        local extra = key:match("^slice(%d)$")
        for _, p in ipairs(Points(fn, extra and tonumber(extra) / SLICES)) do c:AddPoint(p[1], CreateColor(p[2][1], p[2][2], p[2][3], 1)) end
        curves[key] = c
    end
    return curves
end

local function Piece(r, file, layer)
    local t = r:CreateTexture(nil, "OVERLAY", nil, layer or 2)
    t:SetTexture(M .. file)
    t:SetAllPoints()
    t:SetBlendMode("ADD")
    return t
end

local function New(parent)
    local r = CreateFrame("Frame", nil, parent)
    r:EnableMouse(false)
    r.back = r:CreateTexture(nil, "ARTWORK")
    r.back:SetTexture(M .. "Back")
    r.back:SetAllPoints()
    r.back:SetVertexColor(0.059, 0.063, 0.067, 0.92)
    r.pieces = { ring = Piece(r, "Ring"), check = Piece(r, "Check", 3), dead = Piece(r, "Dead", 3) }
    for k = 1, SLICES do r.pieces["slice" .. k] = Piece(r, "Slice" .. k) end
    r.offline = r:CreateTexture(nil, "OVERLAY", nil, 4)
    r.offline:SetTexture(M .. "Offline")
    r.offline:SetAllPoints()
    r.offline:SetVertexColor(DEAD[1], DEAD[2], DEAD[3])
    return r
end

local function Clear(r)
    for _, t in pairs(r.pieces) do t:Hide() end
end

-- Paints the ring for its unit now.
local function Paint(r)
    local unit, c = r.unit, Curves()
    if not (unit and UnitExists(unit)) then Clear(r) r.offline:Hide() return end
    if ns.Known(UnitIsConnected(unit)) == false then
        Clear(r)
        r.offline:Show()
        return
    end
    r.offline:Hide()
    if not c then -- a client without curves: the outline alone, grey
        Clear(r)
        r.pieces.ring:SetVertexColor(GREY[1], GREY[2], GREY[3])
        r.pieces.ring:Show()
        return
    end
    for key, t in pairs(r.pieces) do
        local color = UnitHealthPercent(unit, true, c[key])
        if color and color.GetRGB then
            t:SetVertexColor(color:GetRGB())
            t:Show()
        else
            t:Hide()
        end
    end
end
ns.PaintStatus = Paint

local EVENTS = { "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_CONNECTION" }
local function Watch(r)
    local unit = r.fixed or (r.button and ns.Known(r.button:GetAttribute("unit"))) or nil
    if type(unit) ~= "string" then unit = nil end
    if unit ~= r.unit then
        r.unit = unit
        r:UnregisterAllEvents()
        if unit then for _, e in ipairs(EVENTS) do r:RegisterUnitEvent(e, unit) end end
    end
    Paint(r)
end

local function WatchAll()
    for _, r in pairs(rings) do
        if r.on then Watch(r) end
    end
end

-- Who a ring shows changes: a new target or focus, the party's roster.
local changed = CreateFrame("Frame")
changed:SetScript("OnEvent", function()
    WatchAll()
    C_Timer.After(0.2, WatchAll) -- the party's header may hand out its buttons after us
end)

-- Is the ring on in this look?
function ns.StatusOn()
    local db, theme = ns.db, ns.Theme()
    return db and db.enabled and db.statusRing ~= false and theme and theme.statusRing and true or false
end

local UNITS = { player = "player", target = "target", focus = "focus" }

-- Out of combat only (ns.ApplyDecor). frames: unit -> the global names of its frames (Decor.lua). find(name): the frame, if it
-- may be drawn on.
function ns.ApplyStatus(frames, find)
    local on = ns.StatusOn()
    changed:UnregisterAllEvents()
    local live = {}
    for unit in pairs({ player = true, target = true, focus = true, party = true }) do
        for _, name in ipairs(frames[unit] or {}) do
            local frame = on and ns.db.units[unit] and find(name)
            local r = rings[name]
            if frame then
                r = r or New(frame)
                rings[name] = r
                r.fixed, r.button, r.on = UNITS[unit], unit == "party" and frame or nil, true
                local h = ns.Known(frame:GetHeight()) or 30
                local size = math.floor(math.max(14, math.min(22, h * 0.55)) + 0.5)
                r:SetSize(size, size)
                r:ClearAllPoints()
                r:SetPoint("RIGHT", frame, "LEFT", -GAP, 0)
                r:SetFrameLevel(frame:GetFrameLevel() + 12)
                r:SetScript("OnEvent", Paint)
                r:SetScript("OnShow", Watch)
                r:Show()
                live[name] = true
                Watch(r)
            end
        end
    end
    for name, r in pairs(rings) do
        if not live[name] then
            r.on, r.unit = false, nil
            r:UnregisterAllEvents()
            r:Hide()
        end
    end
    if on then
        for _, e in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "GROUP_ROSTER_UPDATE" }) do changed:RegisterEvent(e) end
    end
end
