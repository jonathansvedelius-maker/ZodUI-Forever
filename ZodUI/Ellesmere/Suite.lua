local ADDON, ns = ...

-- The suite: the painted metal round the rest of the screen. Wings beside the action bars, frames round the minimap, the chat, the
-- meters, the raid and the tooltips, caps on the cast bars. The pictures are in Art.lua (tools/suite.py).
-- As on the unit frames: frames of our own, and EUI's are only asked where they are. Placed out of combat only.

local M = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

ns.METALS = { { "ashen", "Ashen Throne" }, { "moonwell", "Moonwell" }, { "gravebound", "Gravebound" }, { "sunforged", "Sunforged" },
    { "scarlet", "Scarlet Hex" }, { "halo", "Halo (thin lines)" }, { "signal", "Signal (square lines)" }, { "linear", "Linear (round hairlines)" },
    { "enamel", "Enamel (graphite)" } }
ns.GEMS = { { "class", "Class colour" }, { "ruby", "Ruby" }, { "sapphire", "Sapphire" }, { "emerald", "Emerald" }, { "amethyst", "Amethyst" },
    { "amber", "Amber" }, { "diamond", "Diamond" } }
local GEM = { ruby = { 1, 0.12, 0.20 }, sapphire = { 0.20, 0.50, 1 }, emerald = { 0.16, 0.95, 0.42 }, amethyst = { 0.72, 0.36, 1 },
    amber = { 1, 0.64, 0.12 }, diamond = { 0.90, 0.97, 1 } }

-- Halo's lines (tools/halo.py). It has corners only: no wings, crests, caps or ornaments, so those parts are left out
-- and the action bars get a thin frame. color: the lines' own, before your tint: the dark of the Halo profile's outline, so
-- the minimap, chat and panels have the same soft edge as the frames (white glowing lines stood out). noGems: its corners are
-- bare, one even dark all round (the coloured dots in them broke it).
ns.ART.halo = {
    color = { 0.04, 0.04, 0.05 },
    noGems = true,
    corner = { file = "SuiteHaloCorner", w = 128, h = 128, W = 128, H = 128, gem = { 7, 7, 24, 24 }, inset = 0.12 },
    small = { file = "SuiteHaloSmall", w = 64, h = 64, W = 64, H = 64, gem = { 4, 4, 12, 12 }, inset = 0.12 },
}

-- Signal's (tools/signal.py): a square L in each corner, no glow and no gems; otherwise as Halo's. color: the hairline (#2A2D33), so
-- the minimap, chat and ZodUI's panels on the screen get the same quiet edge (a near-white one stood out in game).
ns.ART.signal = {
    color = { 0.165, 0.176, 0.20 },
    noGems = true,
    corner = { file = "SuiteSignalCorner", w = 128, h = 128, W = 128, H = 128, gem = { 7, 7, 24, 24 }, inset = 0.12 },
    small = { file = "SuiteSignalSmall", w = 64, h = 64, W = 64, H = 64, gem = { 4, 4, 12, 12 }, inset = 0.12 },
}

-- Linear's (tools/linear.py): a rounded L in each corner, no glow and no gems; otherwise as Signal's. color: the hairline (#23252A), so
-- the minimap, chat and ZodUI's panels get the concept's quiet edge (near-white stood out in game).
ns.ART.linear = {
    color = { 0.137, 0.145, 0.165 },
    noGems = true,
    corner = { file = "SuiteLinearCorner", w = 128, h = 128, W = 128, H = 128, gem = { 7, 7, 24, 24 }, inset = 0.12 },
    small = { file = "SuiteLinearSmall", w = 64, h = 64, W = 64, H = 64, gem = { 4, 4, 12, 12 }, inset = 0.12 },
}

-- Enamel's: Linear's rounded L in each corner (tinted), no glow and no gems, in a graphite a little lighter than Enamel's tiles.
ns.ART.enamel = {
    color = { 0.235, 0.243, 0.263 },
    noGems = true,
    corner = { file = "SuiteLinearCorner", w = 128, h = 128, W = 128, H = 128, gem = { 7, 7, 24, 24 }, inset = 0.12 },
    small = { file = "SuiteLinearSmall", w = 64, h = 64, W = 64, H = 64, gem = { 4, 4, 12, 12 }, inset = 0.12 },
}

local function Art(kind)
    return (ns.ART[ns.db.suite.metal] or ns.ART.ashen)[kind]
end
ns.SuiteArt = Art

-- The lines' colour: your tint, on the metal's own colour if it has one.
local function LineColor()
    local t, c = ns.db.tint, (ns.ART[ns.db.suite.metal] or ns.ART.ashen).color
    if not c then return t.r, t.g, t.b end
    return t.r * c[1], t.g * c[2], t.b * c[3]
end

local function GemColor()
    local c = GEM[ns.db.suite.gem]
    if c then return c[1], c[2], c[3] end
    local _, class = UnitClass("player")
    local k = class and RAID_CLASS_COLORS[class]
    if k then return k.r, k.g, k.b end
    return 1, 0.12, 0.20
end

---------------------------------------------------------------------------
-- A piece: one picture, and over it its gem
---------------------------------------------------------------------------

local pieces = {}
ns.suitePieces = pieces

function ns.NewPiece(parent, kind)
    local p = CreateFrame("Frame", nil, parent)
    p:EnableMouse(false)
    p.kind = kind
    p.art = p:CreateTexture(nil, "ARTWORK")
    p.art:SetPoint("TOPLEFT")
    p.art:SetPoint("BOTTOMRIGHT")
    p.gem = p:CreateTexture(nil, "ARTWORK", nil, 1)
    pieces[#pieces + 1] = p
    return p
end

-- How high a picture is when it is w wide.
local function Tall(kind, w)
    local a = Art(kind)
    return a and w * a.h / a.w or 0
end

-- w: how wide. right, down: mirrored, left to right or upside down.
function ns.PaintPiece(p, w, right, down)
    local a = Art(p.kind)
    if not a then -- this metal has no such picture
        p:Hide()
        return
    end
    local k = w / a.w
    local h, g = a.h * k, a.gem
    local u, v = a.w / a.W, a.h / a.H
    p:SetSize(w, h)
    p.art:SetTexture(M .. a.file)
    p.art:SetTexCoord(right and u or 0, right and 0 or u, down and v or 0, down and 0 or v)
    p.art:SetVertexColor(LineColor())
    p.gem:SetTexture(M .. a.file .. "Gem")
    p.gem:SetTexCoord(right and 1 or 0, right and 0 or 1, down and 1 or 0, down and 0 or 1)
    p.gem:SetVertexColor(GemColor())
    p.gem:SetSize(g[3] * k, g[4] * k)
    p.gem:ClearAllPoints()
    p.gem:SetPoint((down and "BOTTOM" or "TOP") .. (right and "RIGHT" or "LEFT"), (right and -1 or 1) * g[1] * k, (down and 1 or -1) * g[2] * k)
    if (ns.ART[ns.db.suite.metal] or ns.ART.ashen).noGems then p.gem:Hide() else p.gem:Show() end
    p:SetAlpha(ns.db.alpha / 100)
    p:Show()
end

---------------------------------------------------------------------------
-- A rail: the corner's own line, drawn out. A panel: four corners and four rails
---------------------------------------------------------------------------

local CUT = 0.955 -- where on the corner's picture its line runs alone
-- size: the corner's whose line it is
local function Corner(size) return size < 44 and "small" or "corner" end
local function Rail(t, side, size)
    local a = CUT
    t:SetTexture(M .. Art(Corner(size)).file)
    if side == "T" then
        t:SetTexCoord(a, a + 0.01, 0, 1)
    elseif side == "B" then
        t:SetTexCoord(a, a + 0.01, 1, 0)
    elseif side == "L" then
        t:SetTexCoord(0, 1, a, a + 0.01)
    else
        t:SetTexCoord(1, 0, a, a + 0.01)
    end
    t:SetVertexColor(LineColor())
    t:SetAlpha(ns.db.alpha / 100)
end

-- point, its two sides, mirrored, upside down
local CORNERS = { { "TOPLEFT", "T", "L", false, false }, { "TOPRIGHT", "T", "R", true, false },
    { "BOTTOMLEFT", "B", "L", false, true }, { "BOTTOMRIGHT", "B", "R", true, true } }
-- side, from which corner (its near and its far end), to which (the same)
local RAILS = { { "T", 1, "TOPLEFT", "TOPRIGHT", 2, "BOTTOMRIGHT", "BOTTOMLEFT" }, { "B", 3, "TOPLEFT", "TOPRIGHT", 4, "BOTTOMRIGHT", "BOTTOMLEFT" },
    { "L", 1, "TOPLEFT", "BOTTOMLEFT", 3, "BOTTOMRIGHT", "TOPRIGHT" }, { "R", 2, "TOPLEFT", "BOTTOMLEFT", 4, "BOTTOMRIGHT", "TOPRIGHT" } }

function ns.NewPanel(parent)
    local p = CreateFrame("Frame", nil, parent)
    p:EnableMouse(false)
    p.corners, p.rails = {}, {}
    for i in ipairs(CORNERS) do p.corners[i] = ns.NewPiece(p, "corner") end
    for i in ipairs(RAILS) do p.rails[i] = p:CreateTexture(nil, "ARTWORK", nil, -1) end
    return p
end

-- The panel `p` is placed already. size: a corner's. out: how far outside the panel its line runs. without: the sides at the screen's
-- edge ("L" and so on), which have no line; their corners' rails run on to the edge.
function ns.PaintPanel(p, size, out, without)
    local off = Art("corner").inset * size + out
    local level = p:GetFrameLevel()
    for i, c in ipairs(CORNERS) do
        local piece = p.corners[i]
        piece.kind = Corner(size)
        ns.PaintPiece(piece, size, c[4], c[5])
        piece:ClearAllPoints()
        piece:SetPoint(c[1], p, c[1], c[4] and off or -off, c[5] and -off or off)
        piece:SetFrameLevel(level)
        if without[c[2]] or without[c[3]] then piece:SetAlpha(0) end
    end
    for i, r in ipairs(RAILS) do
        local t = p.rails[i]
        Rail(t, r[1], size)
        local function End(corner, near, far)
            local c = CORNERS[corner]
            -- the corner at this end is not there: the line runs through its place
            local gone = without[c[2]] or without[c[3]]
            return p.corners[corner], gone and near or far
        end
        t:ClearAllPoints()
        t:SetPoint(r[3], End(r[2], r[3], r[4]))
        t:SetPoint(r[6], End(r[5], r[6], r[7]))
        t:SetShown(not without[r[1]])
    end
    p:Show()
end

---------------------------------------------------------------------------
-- Where things are, in the screen's pixels
---------------------------------------------------------------------------

local function Usable(name)
    local f = _G[name]
    if type(f) == "table" and f.GetFrameLevel and f.GetLeft and not (f.IsForbidden and f:IsForbidden()) then return f end
end

-- frame, l, r, b, t; nil when it is nowhere, or the game keeps it to itself.
local function Rect(f)
    local known = ns.Known
    local l, r, b, t, s = known(f:GetLeft()), known(f:GetRight()), known(f:GetBottom()), known(f:GetTop()), known(f:GetEffectiveScale())
    if not (l and r and b and t and s) or r - l < 8 or t - b < 8 then return nil end
    return { f = f, l = l * s, r = r * s, b = b * s, t = t * s, s = s }
end

ns.Rect, ns.Usable = Rect, Usable

local function Near(a, b, d) return math.abs(a - b) <= d end

-- Rectangles that stand edge to edge and make a larger rectangle become one: f stays that of the first.
function ns.Blocks(rects, gap)
    local list = {}
    for i, r in ipairs(rects) do list[i] = r end
    local again = true
    while again do
        again = false
        for i = 1, #list do
            for j = #list, i + 1, -1 do
                local a, c = list[i], list[j]
                local over = Near(a.l, c.l, 3) and Near(a.r, c.r, 3) and (Near(a.b, c.t, gap) or Near(a.t, c.b, gap))
                local beside = Near(a.t, c.t, 3) and Near(a.b, c.b, 3) and (Near(a.l, c.r, gap) or Near(a.r, c.l, gap))
                if over or beside then
                    list[i] = { f = a.f, s = a.s, l = math.min(a.l, c.l), r = math.max(a.r, c.r), b = math.min(a.b, c.b), t = math.max(a.t, c.t) }
                    table.remove(list, j)
                    again = true
                end
            end
        end
    end
    return list
end

local function Overlap(a, l, r, b, t) return a.l < r and a.r > l and a.b < t and a.t > b end

-- The sides of `r` that lie at the screen's edge.
-- near: how close that is.
local function Edges(r, near)
    near = near or 6
    local s = Rect(UIParent)
    if not s then return {} end
    return { L = r.l - s.l < near, R = s.r - r.r < near, B = r.b - s.b < near, T = s.t - r.t < near }
end

-- Lays our frame `p`, a child of r.f, over r.
local function Over(p, r)
    local own = Rect(r.f)
    if not own then return false end
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", r.f, "TOPLEFT", (r.l - own.l) / own.s, (r.t - own.t) / own.s)
    p:SetPoint("BOTTOMRIGHT", r.f, "BOTTOMRIGHT", (r.r - own.r) / own.s, (r.b - own.b) / own.s)
    return true
end

---------------------------------------------------------------------------
-- The parts. Each: function(live), which marks the frames of ours it shows
---------------------------------------------------------------------------

local made = {} -- our frames, by part and whose child they are
local function Get(part, owner, new)
    made[part] = made[part] or {}
    local p = made[part][owner]
    if not p then
        p = new(owner)
        made[part][owner] = p
    end
    return p
end
ns.suite = made

local PARTS = {}

local BARS = { "MainBar", "Bar2", "Bar3", "Bar4", "Bar5", "Bar6", "Bar7", "Bar8", "Bar9", "Bar10", "StanceBar", "PetBar" }

local function NewBlock(owner)
    local p = CreateFrame("Frame", nil, owner)
    p:EnableMouse(false)
    p.wings = { ns.NewPiece(p, "wing"), ns.NewPiece(p, "wing") }
    p.rail = p:CreateTexture(nil, "BACKGROUND")
    p.below = p:CreateTexture(nil, "BACKGROUND")
    p.frame = ns.NewPanel(p) -- slim: instead of the wings and their lines
    p.frame:SetPoint("TOPLEFT")
    p.frame:SetPoint("BOTTOMRIGHT")
    p.crests = { ns.NewPiece(p, "divider"), ns.NewPiece(p, "divider"), ns.NewPiece(p, "divider") }
    return p
end

-- The largest block of bars that is wider than it is high, and where every bar in sight is.
function ns.BarBlock()
    local rects = {}
    for _, key in ipairs(BARS) do
        local f = Usable("EABBar_" .. key)
        local r = f and f:IsVisible() and Rect(f)
        if r then
            r.key = key
            rects[#rects + 1] = r
        end
    end
    local best
    for _, b in ipairs(ns.Blocks(rects, 14)) do
        local w, h = b.r - b.l, b.t - b.b
        if w > 2 * h and (not best or w * h > (best.r - best.l) * (best.t - best.b)) then best = b end
    end
    return best, rects
end

-- A wing on each side, a line along the top, and one below if there is room. `line`: how far over the block it lies.
local function Wings(p, best, level, h, line)
    local a = Art("wing")
    -- The wing's post is centred on the block, but the wing doesn't go below the screen.
    local tall = math.max(110, math.min(280, h * ns.db.suite.wing / 100))
    local wide = tall * a.w / a.h
    local top = -h / 2 + tall * (a.top + a.bottom) / 2
    local screen = Rect(UIParent)
    local floor = screen and (screen.b - best.t) / best.s or -h
    top = math.max(top, floor + tall)
    for i, wing in ipairs(p.wings) do
        local right = i == 2
        ns.PaintPiece(wing, wide, right)
        wing:ClearAllPoints()
        wing:SetPoint(right and "TOPLEFT" or "TOPRIGHT", p, right and "TOPRIGHT" or "TOPLEFT", 0, top)
        wing:SetFrameLevel(level)
    end
    local corner = 64 -- the rail is a corner's, this large
    local up = line + Art("corner").inset * corner
    Rail(p.rail, "T", corner)
    p.rail:Show()
    p.rail:ClearAllPoints()
    p.rail:SetPoint("TOPLEFT", p, "TOPLEFT", -3, up) -- into the wings' posts
    p.rail:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", 3, up - corner)
    Rail(p.below, "B", corner)
    p.below:ClearAllPoints()
    p.below:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", -3, -up)
    p.below:SetPoint("TOPRIGHT", p, "BOTTOMRIGHT", 3, corner - up)
    p.below:SetShown(not Edges(best).B)
    p.frame:Hide()
end

-- Slim: a thin frame with corners, no wings.
local function Slim(p, best, level, h, line)
    for _, wing in ipairs(p.wings) do wing:Hide() end
    p.rail:Hide()
    p.below:Hide()
    p.frame:SetFrameLevel(level)
    -- Corners as large as the chat's. On low bars the upper and the lower one's arms run into each other, and are the side by themselves.
    local size, edges = math.min(ns.db.suite.size, math.floor(h * 0.92)), Edges(best)
    ns.PaintPanel(p.frame, size, line, edges)
    if not (edges.T or edges.B) and 2 * size >= h + 2 * (line + Art("corner").inset * size) then
        p.frame.rails[3]:Hide()
        p.frame.rails[4]:Hide()
    end
end

local OVER = 30 -- above a bar's own level: over its buttons, whose layers EUI puts up to 20 above them

function PARTS.bars(live)
    local best, rects = ns.BarBlock()
    if not best then return end
    local p = Get("bars", best.f, NewBlock)
    if not Over(p, best) then return end
    live[p] = true
    local level, line = best.f:GetFrameLevel(), 3 -- under the buttons
    p:SetFrameLevel(level)
    local w, h = (best.r - best.l) / best.s, (best.t - best.b) / best.s
    local slim = ns.db.suite.slimBars or not Art("wing")
    local draw = slim and Slim or Wings
    if slim then -- over the buttons of every bar in the block
        for _, r in ipairs(rects) do
            if r.l >= best.l - 4 and r.r <= best.r + 4 and r.b >= best.b - 4 and r.t <= best.t + 4 then level = math.max(level, r.f:GetFrameLevel()) end
        end
        level = level + OVER
    end
    draw(p, best, level, h, line)
    -- On the line: an ornament in the middle, or, if another bar stands there, one over each half.
    local dw = math.min(240, w * 0.26)
    local dh = Tall("divider", dw)
    local function Free(x) -- x: the ornament's middle, from the block's left
        local mid = best.l + x * best.s
        for _, r in ipairs(rects) do
            local inside = r.l >= best.l - 4 and r.r <= best.r + 4 and r.b >= best.b - 4 and r.t <= best.t + 4
            if not inside and Overlap(r, mid - dw / 2 * best.s, mid + dw / 2 * best.s, best.t, best.t + dh * best.s) then return false end
        end
        return true
    end
    local middle = Free(w / 2)
    for i, x in ipairs({ w / 2, w * 0.2, w * 0.8 }) do
        local c = p.crests[i]
        local want
        if i == 1 then want = middle else want = not middle and w > 500 and Free(x) end
        if want then
            ns.PaintPiece(c, dw)
            c:ClearAllPoints()
            c:SetPoint("CENTER", p, "TOPLEFT", x, line)
            c:SetFrameLevel(level)
        else
            c:Hide()
        end
    end
    p:Show()
end

local function Panel(live, part, r, size, out, level, frame, near)
    local p = Get(part, r.f, ns.NewPanel)
    if frame then
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", frame, "TOPLEFT")
        p:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT")
    elseif not Over(p, r) then
        return
    end
    live[p] = true
    p:SetFrameLevel(level)
    local low = math.min(r.r - r.l, r.t - r.b) / r.s -- a low frame's corners would meet
    ns.PaintPanel(p, math.min(size, math.floor(low * 0.55)), out, Edges(r, near))
end

local function NewRound(owner)
    local p = CreateFrame("Frame", nil, owner)
    p:EnableMouse(false)
    p.crest, p.pendant = ns.NewPiece(p, "crest"), ns.NewPiece(p, "pendant")
    return p
end

function PARTS.minimap(live)
    local map = Usable("Minimap")
    local r = map and Rect(map)
    if not r then return end
    if GetMinimapShape and GetMinimapShape() ~= "ROUND" then
        Panel(live, "minimap", r, ns.db.suite.size, 1, map:GetFrameLevel(), map, 3) -- as low as EUI's border: under its texts. Often close to the edge, but with room for a line
        return
    end
    -- A round one: a crest on top, a pendant below
    if not Art("crest") then return end
    local p = Get("round", map, NewRound)
    live[p] = true
    local w = (r.r - r.l) / r.s
    p:ClearAllPoints()
    p:SetPoint("TOPLEFT", map, "TOPLEFT")
    p:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT")
    p:SetFrameLevel(map:GetFrameLevel() + 1)
    for _, c in ipairs({ { p.crest, 0.62, "BOTTOM", "TOP", -0.10 }, { p.pendant, 0.24, "TOP", "BOTTOM", 0.04 } }) do
        ns.PaintPiece(c[1], w * c[2])
        c[1]:ClearAllPoints()
        c[1]:SetPoint(c[3], p, c[4], 0, w * c[5])
    end
    p:Show()
end

-- EUI's chat panel has no name. It lies round the chat window by fixed margins, and over it the tabs. Nothing may be anchored to the
-- chat window itself, or the game's own code for it would be tainted: the place is worked out and set on the screen.
local CHAT = { l = 10, r = 10, b = 26, t = 3, side = 30 }
function ns.ChatRect()
    local chat = Usable("ChatFrame1")
    local r, screen = chat and Rect(chat), chat and Rect(UIParent)
    if not (r and screen) then return end
    local k = screen.s
    r.f, r.s = UIParent, k
    r.l, r.r = r.l - (CHAT.l + CHAT.side) * k, r.r + CHAT.r * k
    r.b, r.t = r.b - CHAT.b * k, r.t + (CHAT.t + ns.db.suite.chatTabs) * k
    return r
end

function PARTS.chat(live)
    local r = ns.ChatRect()
    if not r then return end
    Panel(live, "chat", r, ns.db.suite.size, 1, 99)
    local p = made.chat and made.chat[UIParent]
    if p then p:SetFrameStrata("MEDIUM") end
end

-- EUI's damage meters; windows that stand edge to edge share a frame.
function PARTS.meters(live)
    local rects, level = {}, 0
    for i = 1, 5 do
        local f = Usable("EllesmereUIDMFrame" .. i)
        local r = f and f:IsVisible() and Rect(f)
        if r then
            rects[#rects + 1] = r
            level = math.max(level, f:GetFrameLevel())
        end
    end
    -- over the titles, the rows and the pages, which EUI puts some 25 above the window, in every window of a block
    for _, b in ipairs(ns.Blocks(rects, 14)) do Panel(live, "meters", b, ns.db.suite.size * 0.8, 1, level + 40) end
end

local function NewRaid(owner)
    local p = ns.NewPanel(owner)
    p.crest = ns.NewPiece(p, "crest")
    return p
end

-- One frame round the whole raid: its groups stand too close for one each. Room on top for EUI's group numbers.
function PARTS.raid(live)
    local box = Usable("EllesmereUIRaidFrameContainer")
    if not (box and IsInRaid and IsInRaid() and Rect(box)) then return end
    local all
    for i = 1, 9 do
        local f = Usable(i == 9 and "ERFFlatHeader" or "ERFGroupHeader" .. i)
        local r = f and f:IsVisible() and Rect(f)
        if r then
            all = all or { f = box, s = r.s, l = r.l, r = r.r, b = r.b, t = r.t }
            all.l, all.r, all.b, all.t = math.min(all.l, r.l), math.max(all.r, r.r), math.min(all.b, r.b), math.max(all.t, r.t)
        end
    end
    if not all then return end
    all.t = all.t + ns.db.suite.raidTop * all.s
    local p = Get("raid", box, NewRaid)
    Panel(live, "raid", all, ns.db.suite.size, 5, box:GetFrameLevel())
    local w = math.min(200, (all.r - all.l) / all.s * 0.4)
    ns.PaintPiece(p.crest, w)
    p.crest:ClearAllPoints()
    p.crest:SetPoint("BOTTOM", p, "TOP", 0, 5 - Tall("crest", w) * 0.10)
    p.crest:SetShown(Art("crest") ~= nil and not Edges(all).T)
end

-- The game sizes the tooltips, in a fight too: ours is only anchored to them.
local TIPS = { "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip" }
function PARTS.tooltips(live)
    for _, name in ipairs(TIPS) do
        local f = _G[name]
        if type(f) == "table" and f.GetFrameLevel and not (f.IsForbidden and f:IsForbidden()) then
            local p = Get("tooltips", f, ns.NewPanel)
            live[p] = true
            p:ClearAllPoints()
            p:SetPoint("TOPLEFT", f, "TOPLEFT")
            p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT")
            p:SetFrameLevel(f:GetFrameLevel() + 8)
            ns.PaintPanel(p, 30, 1, {})
        end
    end
end

local function NewCaps(owner)
    local p = CreateFrame("Frame", nil, owner)
    p:EnableMouse(false)
    p.caps = { ns.NewPiece(p, "cap"), ns.NewPiece(p, "cap") }
    return p
end

-- On the cast bars that have a frame (Decor.lua).
function PARTS.castbars(live)
    if not Art("cap") then return end
    for _, o in pairs(ns.casts) do
        local bar = o.bar
        local h = bar and o:IsShown() and (o.unit == "player" or o.unit == "target" or o.unit == "boss") and ns.Known(bar:GetHeight())
        if type(h) == "number" and h > 4 then
            local p = Get("castbars", o, NewCaps)
            live[p] = true
            p:ClearAllPoints()
            p:SetPoint("TOPLEFT", o, "TOPLEFT")
            p:SetPoint("BOTTOMRIGHT", o, "BOTTOMRIGHT")
            p:SetFrameLevel(o:GetFrameLevel())
            -- As high as the frame, and in over its end: its corners are cut, and a cap outside them would leave gaps.
            local w, over = math.min(90, (h + 2 * o.outset) * 1.08 / Tall("cap", 1)), o.outset + 1
            for i, cap in ipairs(p.caps) do
                local right = i == 2
                ns.PaintPiece(cap, w, right)
                cap:ClearAllPoints()
                cap:SetPoint(right and "LEFT" or "RIGHT", p, right and "RIGHT" or "LEFT", right and -over or over, 0)
                cap:SetFrameLevel(o:GetFrameLevel() + 1)
            end
            p:Show()
        end
    end
end

ns.SUITE = {
    { "bars", "Action bars", "A wing on each side of your action bars, or a thin frame (Slim action bars). Bars that stand edge to edge count as one." },
    { "minimap", "Minimap", "A frame on a square minimap, a crest and a pendant on a round one." },
    { "chat", "Chat", "A frame on EllesmereUI's chat panel. A side at the edge of the screen has none." },
    { "meters", "Damage meters", "A frame on EllesmereUI's damage meters." },
    { "raid", "Raid", "One frame with a crest round the whole raid." },
    { "tooltips", "Tooltips" },
    { "castbars", "Cast bar caps", "Blades at the ends of your cast bar, your target's and the bosses'. Needs the cast bars' frames." },
}

-- The suite's own EUI profile (Profile.lua). With `only`, the suite shows in no other.
ns.SUITE_PROFILE = "ZodUI Suite"
local function Wanted()
    local s, EUI = ns.db.suite, ns.EUI
    if not (ns.db.enabled and s.on) then return false end
    return not s.only or not (EUI and EUI.GetActiveProfileName) or EUI.GetActiveProfileName() == (ns.db and ns.db.made.suite or ns.SUITE_PROFILE)
end

-- Out of combat only: call ns.Apply. After ns.ApplyDecor, whose cast bars it adds to.
ns.suiteErrors = {}
function ns.ApplySuite()
    local db, live, wanted = ns.db, {}, Wanted()
    for _, s in ipairs(ns.SUITE) do
        ns.suiteErrors[s[1]] = nil
        if wanted and db.suite[s[1]] then
            -- One part the game or EUI won't let us draw must not take the rest with it.
            local ok, err = pcall(PARTS[s[1]], live)
            if not ok then ns.suiteErrors[s[1]] = tostring(err) end
        end
    end
    for _, list in pairs(made) do
        for _, p in pairs(list) do
            if not live[p] then p:Hide() end
        end
    end
    -- ZodUI's own panels (its widgets) in the metal's line colour, if it has one: Halo's soft dark. ZodUI's API, if it is there.
    local Z = type(ZodUI) == "table" and type(ZodUI.api) == "table" and ZodUI.api
    if Z and Z.PanelLines then
        local art = ns.ART[db.suite.metal]
        Z.PanelLines(wanted and art and art.color or nil)
    end
    -- The raid's size changes with who is in it.
    ns.suiteRoster:UnregisterAllEvents()
    if wanted and db.suite.raid then ns.suiteRoster:RegisterEvent("GROUP_ROSTER_UPDATE") end
end

ns.suiteRoster = CreateFrame("Frame")
ns.suiteRoster:SetScript("OnEvent", function()
    if not (IsInRaid and IsInRaid()) then return end -- the raid's frame is a child of EUI's, and hides with it
    ns.Refit()
    C_Timer.After(1.5, ns.Refit) -- EUI may place its groups after us
end)
