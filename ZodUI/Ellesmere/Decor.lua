local _, ns = ...

-- The ornaments on EUI's unit frames: a frame of our own, a child of the unit frame, so it shows, fades and scales
-- with it and needs no script. The unit frame itself is only asked for its frame level and height.

-- key in db.units -> the global names EUI gives that unit's frames
local FRAMES = {
    player = { "EllesmereUIUnitFrames_Player" },
    target = { "EllesmereUIUnitFrames_Target" },
    focus = { "EllesmereUIUnitFrames_Focus" },
    pet = { "EllesmereUIUnitFrames_Pet" },
    targettarget = { "EllesmereUIUnitFrames_TargetTarget" },
    focustarget = { "EllesmereUIUnitFrames_FocusTarget" },
    boss = { "EllesmereUIUnitFrames_Boss1", "EllesmereUIUnitFrames_Boss2", "EllesmereUIUnitFrames_Boss3",
        "EllesmereUIUnitFrames_Boss4", "EllesmereUIUnitFrames_Boss5" },
    -- the secure header's five buttons, made as EUI loads, and the player's own
    party = { "ERFPartyHeaderUnitButton1", "ERFPartyHeaderUnitButton2", "ERFPartyHeaderUnitButton3", "ERFPartyHeaderUnitButton4",
        "ERFPartyHeaderUnitButton5", "ERFPartySelfButton" },
}
ns.UNITS = { { "player", "Player" }, { "target", "Target" }, { "focus", "Focus" }, { "pet", "Pet" },
    { "targettarget", "Target of target" }, { "focustarget", "Focus target" }, { "boss", "Boss" }, { "party", "Party" } }
local LEVEL = 12 -- above EUI's own border (the frame's level + 10), under its text (+ 20)
-- The party frames stand close together, with their text at + 12 and a thin power bar: a thinner, tighter frame.
local PARTY = { level = 11, size = 11, outset = 4 }
ns.PARTY_LIMIT = PARTY -- the settings' preview draws its party the same way

-- Small frames, which a full frame would swallow: thin too, and their size is a setting of its own.
local SMALL = { pet = true, targettarget = true, focustarget = true }
local function Limit(unit)
    if unit == "party" then return PARTY end
    if SMALL[unit] then return { level = LEVEL, size = ns.db.smallSize, outset = math.floor(ns.db.smallSize * 0.4) } end
end

-- A cast bar: thin.
local CAST = { size = 9, outset = 3 }

local function Usable(f)
    if type(f) == "table" and f.GetFrameLevel and not (f.IsForbidden and f:IsForbidden()) then return f end
end

local function Find(name) return Usable(_G[name]) end

function ns.FrameName(unit) return FRAMES[unit][1] end

function ns.FoundFrames()
    local found, missing = {}, {}
    for _, u in ipairs(ns.UNITS) do
        local list = Find(FRAMES[u[1]][1]) and found or missing
        list[#list + 1] = u[2]
    end
    return found, missing
end

---------------------------------------------------------------------------
-- The frame ornament: eight textures, placed by anchors
---------------------------------------------------------------------------

-- Shows piece i of an edge strip of eight, without the 1/16 margin round it.
local function Piece(tex, i, turned)
    local l, r, t, b = (i + 0.0625) / 8, (i + 0.9375) / 8, 0.0625, 0.9375
    if turned then -- the top and bottom pieces lie on their side: the piece's left is up
        tex:SetTexCoord(l, b, r, b, l, t, r, t)
    else
        tex:SetTexCoord(l, r, t, b)
    end
end

local CORNERS = { { "TOPLEFT", 4 }, { "TOPRIGHT", 5 }, { "BOTTOMLEFT", 6 }, { "BOTTOMRIGHT", 7 } } -- point, strip piece
-- strip piece, turned, then the two corners it spans: corner, its point there, the corner's point
local EDGES = {
    { 0, false, 1, "TOPLEFT", "BOTTOMLEFT", 3, "BOTTOMRIGHT", "TOPRIGHT" },
    { 1, false, 2, "TOPLEFT", "BOTTOMLEFT", 4, "BOTTOMRIGHT", "TOPRIGHT" },
    { 2, true, 1, "TOPLEFT", "TOPRIGHT", 2, "BOTTOMRIGHT", "BOTTOMLEFT" },
    { 3, true, 3, "TOPLEFT", "TOPRIGHT", 4, "BOTTOMRIGHT", "BOTTOMLEFT" },
}

-- The frame, and so the ornament round it, has another size.
local function Resized(o, w, h)
    w, h = ns.Known(w), ns.Known(h)
    if not (w and h and o.outset) then return end
    w, h = math.floor(w - 2 * o.outset + 0.5), math.floor(h - 2 * o.outset + 0.5)
    if w == o.w and h == o.h then return end
    o.w, o.h = w, h
    ns.Refit()
end

function ns.NewOrnament(parent)
    local o = CreateFrame("Frame", nil, parent)
    o:EnableMouse(false)
    o.corners, o.edges = {}, {}
    for i, c in ipairs(CORNERS) do
        o.corners[i] = o:CreateTexture(nil, "OVERLAY", nil, 2)
        o.corners[i]:SetPoint(c[1])
    end
    for i, e in ipairs(EDGES) do
        local t = o:CreateTexture(nil, "OVERLAY", nil, 1)
        t:SetPoint(e[4], o.corners[e[3]], e[5])
        t:SetPoint(e[7], o.corners[e[6]], e[8])
        o.edges[i] = t
    end
    o.shine = ns.NewBarShine(o)
    o:SetScript("OnSizeChanged", Resized)
    return o
end

-- The tint, as r, g, b: the player's, and the class colour on a style made for it. A style may have a colour of its own (color),
-- or a class's (classOf).
local function Tint(style)
    local c = ns.db.tint
    local k
    if style and style.color then
        k = { r = style.color[1], g = style.color[2], b = style.color[3] }
    elseif style and style.classOf then
        k = RAID_CLASS_COLORS and RAID_CLASS_COLORS[style.classOf]
    elseif style and style.class and ns.db.classColor then
        local _, class = UnitClass("player")
        k = class and RAID_CLASS_COLORS[class]
    end
    if not k then return c.r, c.g, c.b end
    return c.r * k.r, c.g * k.g, c.b * k.b
end

-- The corner size that fits: on a low frame the top and bottom corners would run into each other.
local function CornerSize(frame, size, outset)
    local h = frame:GetHeight()
    if issecretvalue and issecretvalue(h) or type(h) ~= "number" or h <= 0 then return size end
    return math.min(size, math.floor((h + 2 * outset) * 0.45))
end

-- The ornament's pictures and colours; no place or size, so in a fight too.
local function Skin(o, style)
    local edge = style.kind == "edge"
    local r, g, b = Tint(style)
    for i, t in ipairs(o.corners) do
        t:SetTexture(style.file)
        t:SetVertexColor(r, g, b)
        if edge then
            Piece(t, CORNERS[i][2])
        else -- one corner, mirrored
            local right, bottom = i % 2 == 0, i > 2
            t:SetTexCoord(right and 1 or 0, right and 0 or 1, bottom and 1 or 0, bottom and 0 or 1)
        end
    end
    for i, t in ipairs(o.edges) do
        t:SetShown(edge)
        if edge then
            t:SetTexture(style.file)
            t:SetVertexColor(r, g, b)
            Piece(t, EDGES[i][1], EDGES[i][2])
        end
    end
end

-- Draws ornament `o` round `frame` as the settings say. limit: the most size and outset may be, or nil.
-- unit: whose style, a key of db.units.
function ns.PaintOrnament(o, frame, level, limit, unit)
    local db = ns.db
    local style = ns.Style(limit ~= nil, unit)
    if not style then
        o:Hide()
        return
    end
    local size, outset = db.size, db.outset
    if style.thin and not limit then size, outset = math.floor(size * 0.75 + 0.5), math.floor(outset * 0.5 + 0.5) end -- less metal in the same corner
    if limit then size, outset = math.min(size, limit.size), math.min(outset, limit.outset) end
    o.outset = outset -- for the effects
    size = CornerSize(frame, size, outset)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT", frame, "TOPLEFT", -outset, outset)
    o:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", outset, -outset)
    o:SetFrameLevel(level)
    o:SetAlpha(db.alpha / 100)
    for _, t in ipairs(o.corners) do t:SetSize(size, size) end
    Skin(o, style)
    o:Show()
    ns.PaintBarShine(o.shine, style, size, level, limit)
end

---------------------------------------------------------------------------
-- The portrait medallion: our own portrait in the theme's ring (EUI's is not touched)
---------------------------------------------------------------------------

function ns.NewMedallion(parent)
    local m = CreateFrame("Frame", nil, parent)
    m:EnableMouse(false)
    m.back = m:CreateTexture(nil, "BACKGROUND")
    m.face = m:CreateTexture(nil, "ARTWORK")
    m.ring = m:CreateTexture(nil, "OVERLAY")
    m.mask = m:CreateMaskTexture()
    for _, t in ipairs({ m.back, m.face, m.mask, m.ring }) do t:SetPoint("CENTER") end
    m.back:AddMaskTexture(m.mask)
    m.face:AddMaskTexture(m.mask)
    ns.NewRingShine(m)
    return m
end

-- The ring of the style of `unit`, and the face in it. m.across is set.
local function SkinRing(m, unit)
    local theme, style = ns.Theme(), ns.Style(nil, unit)
    local look = style and style.ring and style or theme -- whose ring
    local hole, ring = m.across * look.ringHole, m.across * look.ringScale
    m.ring:SetTexture(look.ring or theme.media.ring)
    m.ring:SetSize(ring, ring)
    m.ring:SetVertexColor(Tint(look))
    for _, t in ipairs({ m.back, m.face, m.mask }) do t:SetSize(hole, hole) end
    m.holeSize, m.ringSize = hole, m.across * look.ringWidth -- for the effects
end

-- The portrait's size and offsets in the settings are those on a frame this high.
local FIT = 35
local function Fit(frame)
    local h = ns.Known(frame:GetHeight())
    if not ns.db.portraitFit or type(h) ~= "number" or h <= 0 then return 1 end
    return math.max(0.5, math.min(2.5, h / FIT))
end

-- side: "LEFT" or "RIGHT", the side of `frame` it stands on. unit: whose style. measure: the frame whose height it follows, if another.
function ns.PaintMedallion(m, frame, level, side, unit, measure)
    local db, theme = ns.db, ns.Theme()
    local b, left, k = theme.colors.back, side == "LEFT", Fit(measure or frame)
    local move = db.portraitMove[unit]
    m.across = math.floor(db.portraitSize * k + 0.5)
    m:ClearAllPoints()
    m:SetPoint(left and "RIGHT" or "LEFT", frame, side, ((left and db.portraitX or -db.portraitX) + move.x) * k, (db.portraitY + move.y) * k)
    m:SetSize(m.across, m.across)
    m:SetFrameLevel(level)
    m:SetAlpha(db.alpha / 100)
    m.mask:SetTexture(theme.media.mask, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m.back:SetColorTexture(b[1], b[2], b[3], 1)
    SkinRing(m, unit)
    m:Show()
    ns.PaintRingShine(m, m.ringSize)
end

---------------------------------------------------------------------------
-- On the unit frames
---------------------------------------------------------------------------

-- Kept in tables of our own: never as fields on EUI's frames.
local ornaments, medallions = {}, {} -- by frame name; by unit
ns.ornaments, ns.medallions = ornaments, medallions
local SIDE = { player = "LEFT", target = "RIGHT", focus = "RIGHT" }
local casts = {} -- by cast bar
ns.casts = casts

-- A unit's cast bars: frame -> the level for the ornament, over EUI's border and under its text.
local CASTERS = { player = true, target = true, focus = true, pet = true, boss = true }
local function CastBars(unit)
    local bars = {}
    for _, name in ipairs(FRAMES[unit]) do
        local frame = Find(name)
        local bar = frame and frame.Castbar -- the status bar; EUI shows and places what it lies in
        local holder = type(bar) == "table" and bar.GetParent and Usable(bar:GetParent())
        if holder and holder ~= frame then bars[holder] = frame:GetFrameLevel() + 10 end
    end
    local own = unit == "player" and Find("ERB_CastBarFrame") -- the Resource Bars module's
    if own then bars[own] = own:GetFrameLevel() + 8 end
    return bars
end

-- "who": the one behind the frame is another, so the style may be. In a fight too.
local function Reskin(unit)
    if not ns.db.enabled or ns.db.styles[unit] ~= "who" or not UnitExists(unit) then return end
    local o, m = ornaments[FRAMES[unit][1]], medallions[unit]
    if o and o:IsShown() then Skin(o, ns.Style(nil, unit)) end
    for _, cast in pairs(casts) do
        if cast.unit == unit and cast:IsShown() then Skin(cast, ns.Style(true, unit)) end
    end
    if m and m:IsShown() then SkinRing(m, unit) end
end

local function Face(unit)
    local m = medallions[unit]
    if m and m:IsShown() and UnitExists(unit) then SetPortraitTexture(m.face, unit) end
end

local CHANGED = { PLAYER_TARGET_CHANGED = "target", PLAYER_FOCUS_CHANGED = "focus" }
local faces, focusFace = CreateFrame("Frame"), CreateFrame("Frame")
local function OnFace(_, event, unit)
    if CHANGED[event] then
        Reskin(CHANGED[event])
        Face(CHANGED[event])
    elseif event == "UNIT_PORTRAIT_UPDATE" then
        Face(unit)
    else
        for u in pairs(SIDE) do Face(u) end
    end
end
faces:SetScript("OnEvent", OnFace)
focusFace:SetScript("OnEvent", OnFace)

-- Out of combat only: call ns.Apply.
function ns.ApplyDecor()
    local db = ns.db
    for _, u in ipairs(ns.UNITS) do
        local on = db.enabled and db.units[u[1]]
        local limit = Limit(u[1])
        for _, name in ipairs(FRAMES[u[1]]) do
            local frame = on and Find(name)
            if frame then
                ornaments[name] = ornaments[name] or ns.NewOrnament(frame)
                ns.PaintOrnament(ornaments[name], frame, frame:GetFrameLevel() + (limit and limit.level or LEVEL), limit, u[1])
            elseif ornaments[name] then
                ornaments[name]:Hide()
            end
        end
    end
    local live = {}
    for unit in pairs(CASTERS) do
        for bar, level in pairs(db.enabled and db.castbars and db.units[unit] and CastBars(unit) or {}) do
            local o = casts[bar] or ns.NewOrnament(bar)
            casts[bar], live[bar], o.unit, o.bar = o, true, unit, bar
            -- With EUI's Blizzard look the game may not let us anchor to a cast bar: then it goes without.
            if not pcall(ns.PaintOrnament, o, bar, level, CAST, unit) then o:Hide() end
        end
    end
    for bar, o in pairs(casts) do
        if not live[bar] then o:Hide() end
    end
    local any = db.enabled and (db.styles.target == "who" or db.styles.focus == "who")
    for unit, side in pairs(SIDE) do
        local frame = db.enabled and db.portraits[unit] and Find(FRAMES[unit][1])
        if frame then
            any = true
            medallions[unit] = medallions[unit] or ns.NewMedallion(frame)
            ns.PaintMedallion(medallions[unit], frame, frame:GetFrameLevel() + LEVEL + 3, side, unit,
                unit == "target" and Find(FRAMES.player[1]) or nil) -- as large as the player's, though its frame may be taller; above the ornament's light
            Face(unit)
        elseif medallions[unit] then
            medallions[unit]:Hide()
        end
    end
    ns.ApplyEffects(function(unit) return db.enabled and Find(FRAMES[unit][1]) end, function(frame) return frame:GetFrameLevel() + LEVEL end)
    ns.ApplyParty(FRAMES.party, Find)
    ns.ApplyStatus(FRAMES, Find)
    ns.ApplyShadow(FRAMES, Find)
    -- Listens only while a portrait, or a style that changes, is shown.
    faces:UnregisterAllEvents()
    focusFace:UnregisterAllEvents()
    if any then
        for event in pairs(CHANGED) do faces:RegisterEvent(event) end
        faces:RegisterEvent("PORTRAITS_UPDATED")
        faces:RegisterUnitEvent("UNIT_PORTRAIT_UPDATE", "player", "target")
        focusFace:RegisterUnitEvent("UNIT_PORTRAIT_UPDATE", "focus")
    end
end
