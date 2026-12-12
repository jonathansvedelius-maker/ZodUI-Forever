local ADDON, ns = ...
local T = ns.T

-- The design system behind T.Flat, T.Window, T.Button and the rest of Core\Theme.lua: what each kind of
-- surface is drawn with, and the type and parts of Ashen Light, ZodUI's look. A page never names a texture or a colour of its
-- own: it asks Theme.lua for a part, and the part asks here.
--
-- Surfaces (the last argument of T.Flat and T.Panel):
--   plain    a 1 px edge: small or often redrawn things (map pins, an icon's frame, a bar)
--   panel    cards, tables, widgets, notices
--   button   buttons
--   box      tick boxes and text fields
--   bar      a window's title bar: no edge

local MEDIA = "Interface\\AddOns\\ZodUI\\Media\\Ashen\\" -- drawn by tools/ashen.py
T.ASHEN = MEDIA
T.LOGO, T.TICK = MEDIA .. "Logo", MEDIA .. "Check"
T.FILL = MEDIA .. "Fill" -- what a progress bar is filled with

local PLAIN = { bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 }
local function Edged(bg, size, inset)
    return { bgFile = bg, edgeFile = MEDIA .. "EdgePanel", edgeSize = size,
        insets = { left = inset, right = inset, top = inset, bottom = inset } }
end
-- One table for each kind, shared by every frame: T.Flat runs often and must not make garbage.
local KINDS = {
    plain = PLAIN,
    panel = Edged(MEDIA .. "Panel", 12, 2),
    button = Edged(MEDIA .. "Fill", 10, 2),
    box = Edged(T.WHITE, 8, 1),
    bar = { bgFile = MEDIA .. "Fill" },
}

function T.Backdrop(kind)
    return KINDS[kind or "plain"] or PLAIN
end

---------------------------------------------------------------------------
-- Looks: Ashen Light, Halo, Signal, Linear and Enamel
---------------------------------------------------------------------------

-- ZodUI wears one of three looks, to go with ZodUI_Ellesmere's looks for EllesmereUI: Ashen Light, gold frames on dark slate;
-- Halo, a dark outline with round corners on flat dark surfaces, no gold and no gems; and Signal, flat and square, one hairline
-- edge, grey until something matters. Settings > General > Look picks
-- one, or follows ZodUI_Ellesmere's (api.FollowLook). Like the accent, it is put on in place at login, before any frame is
-- built: a new look shows after /reload.
local HALO = "Interface\\AddOns\\ZodUI\\Media\\Halo\\" -- drawn by tools/halo.py
T.HALO = HALO
local SIGNAL = "Interface\\AddOns\\ZodUI\\Media\\Signal\\" -- drawn by tools/signal.py
T.SIGNAL = SIGNAL
local LINEAR = "Interface\\AddOns\\ZodUI\\Media\\Linear\\" -- drawn by tools/linear.py
T.LINEAR = LINEAR
local ENAMEL = "Interface\\AddOns\\ZodUI\\Media\\Enamel\\" -- drawn by tools/enamel.py
T.ENAMEL = ENAMEL
T.SKINS = { { "auto", "Follow EllesmereUI's look" }, { "ashen", "Ashen Light" }, { "halo", "Halo" }, { "signal", "Signal" }, { "linear", "Linear" },
    { "enamel", "Enamel" } }
T.skin = "ashen"

local function HaloEdged(bg)
    return { bgFile = bg, edgeFile = HALO .. "EdgePanel", edgeSize = 8, insets = { left = 2, right = 2, top = 2, bottom = 2 } }
end
local HALO_KINDS = { panel = HaloEdged(T.WHITE), button = HaloEdged(HALO .. "Fill"), box = HaloEdged(T.WHITE), bar = { bgFile = T.WHITE } }
T.HALO_WINDOW = { bgFile = T.WHITE, edgeFile = HALO .. "EdgeWindow", edgeSize = 16, insets = { left = 2, right = 2, top = 2, bottom = 2 } }

-- What Halo changes, colour by colour; Ashen Light is what this file and Theme.lua start with.
local HALO_PALETTE = {
    WINDOW = { 0.055, 0.060, 0.070 }, PANEL = { 0.075, 0.080, 0.094 }, SURFACE = { 0.115, 0.123, 0.140 },
    HOVER = { 0.20, 0.22, 0.26 }, BORDER = { 0.04, 0.04, 0.05 }, -- the Halo profile's outline
    TEXT = { 0.92, 0.93, 0.95 }, DIM = { 0.66, 0.68, 0.72 }, MUTED = { 0.55, 0.57, 0.61 },
}
local HALO_STATES = {
    normal = { { 0.13, 0.14, 0.16 }, { 0.04, 0.04, 0.05 }, { 0.92, 0.93, 0.95 } },
    hover = { { 0.23, 0.25, 0.29 }, { 0.36, 0.38, 0.43 }, { 1, 1, 1 } },
    pressed = { { 0.09, 0.10, 0.11 }, { 0.04, 0.04, 0.05 }, { 0.85, 0.86, 0.89 } },
}
local HALO_CLOSE = {
    normal = { { 0.30, 0.08, 0.08 }, { 0.04, 0.04, 0.05 } },
    hover = { { 0.55, 0.12, 0.10 }, { 0.36, 0.38, 0.43 } },
    pressed = { { 0.22, 0.05, 0.05 }, { 0.04, 0.04, 0.05 } },
}

-- Signal: square and flat. One hairline edge a little lighter than the ground, so a card shows without a frame.
local function SignalEdged(bg)
    return { bgFile = bg, edgeFile = SIGNAL .. "EdgePanel", edgeSize = 8, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
end
local SIGNAL_KINDS = { panel = SignalEdged(T.WHITE), button = SignalEdged(SIGNAL .. "Fill"), box = SignalEdged(T.WHITE), bar = { bgFile = T.WHITE } }
local SIGNAL_WINDOW = { bgFile = T.WHITE, edgeFile = SIGNAL .. "EdgeWindow", edgeSize = 16, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local SIGNAL_PALETTE = {
    WINDOW = { 0.071, 0.075, 0.086 }, PANEL = { 0.090, 0.098, 0.110 }, SURFACE = { 0.141, 0.153, 0.173 },
    HOVER = { 0.20, 0.215, 0.24 }, BORDER = { 0.165, 0.176, 0.20 }, -- the hairline: #2A2D33
    TEXT = { 0.906, 0.914, 0.925 }, DIM = { 0.62, 0.64, 0.68 }, MUTED = { 0.50, 0.52, 0.56 },
}
local SIGNAL_STATES = {
    normal = { { 0.141, 0.153, 0.173 }, { 0.165, 0.176, 0.20 }, { 0.906, 0.914, 0.925 } },
    hover = { { 0.20, 0.215, 0.24 }, { 0.33, 0.35, 0.39 }, { 1, 1, 1 } },
    pressed = { { 0.10, 0.11, 0.12 }, { 0.165, 0.176, 0.20 }, { 0.85, 0.86, 0.89 } },
}
local SIGNAL_CLOSE = {
    normal = { { 0.30, 0.09, 0.08 }, { 0.165, 0.176, 0.20 } },
    hover = { { 0.72, 0.20, 0.16 }, { 0.33, 0.35, 0.39 } },
    pressed = { { 0.22, 0.06, 0.05 }, { 0.165, 0.176, 0.20 } },
}

-- Linear: quiet and flat. Near-black, one hairline edge a little lighter than the ground (#23252A), small round corners.
local function LinearEdged(bg)
    return { bgFile = bg, edgeFile = LINEAR .. "EdgePanel", edgeSize = 8, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
end
local LINEAR_KINDS = { panel = LinearEdged(T.WHITE), button = LinearEdged(LINEAR .. "Fill"), box = LinearEdged(T.WHITE), bar = { bgFile = T.WHITE } }
local LINEAR_WINDOW = { bgFile = T.WHITE, edgeFile = LINEAR .. "EdgeWindow", edgeSize = 16, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local LINEAR_PALETTE = {
    WINDOW = { 0.059, 0.063, 0.067 }, PANEL = { 0.078, 0.082, 0.086 }, SURFACE = { 0.11, 0.114, 0.125 },
    HOVER = { 0.16, 0.17, 0.19 }, BORDER = { 0.137, 0.145, 0.165 }, -- the hairline: #23252A
    TEXT = { 0.969, 0.973, 0.973 }, DIM = { 0.541, 0.561, 0.596 }, MUTED = { 0.384, 0.40, 0.427 },
}
local LINEAR_STATES = {
    normal = { { 0.11, 0.114, 0.125 }, { 0.17, 0.18, 0.20 }, { 0.969, 0.973, 0.973 } },
    hover = { { 0.16, 0.17, 0.19 }, { 0.369, 0.416, 0.824 }, { 1, 1, 1 } }, -- the indigo accent on what the mouse is on
    pressed = { { 0.08, 0.085, 0.095 }, { 0.369, 0.416, 0.824 }, { 0.88, 0.89, 0.90 } },
}
local LINEAR_CLOSE = {
    normal = { { 0.11, 0.114, 0.125 }, { 0.17, 0.18, 0.20 } },
    hover = { { 0.72, 0.22, 0.22 }, { 0.922, 0.341, 0.341 } },
    pressed = { { 0.45, 0.12, 0.12 }, { 0.17, 0.18, 0.20 } },
}

-- Enamel (Graphite): raised graphite, lit from the top left. A near-black edge with small round corners, buttons lit at the top and
-- shaded at the bottom, ivory text, one electric blue on what the mouse is on.
local function EnamelEdged(bg)
    return { bgFile = bg, edgeFile = ENAMEL .. "EdgePanel", edgeSize = 8, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
end
local ENAMEL_KINDS = { panel = EnamelEdged(T.WHITE), button = EnamelEdged(ENAMEL .. "Fill"), box = EnamelEdged(T.WHITE), bar = { bgFile = ENAMEL .. "Fill" } }
local ENAMEL_WINDOW = { bgFile = T.WHITE, edgeFile = ENAMEL .. "EdgeWindow", edgeSize = 16, insets = { left = 1, right = 1, top = 1, bottom = 1 } }
local ENAMEL_PALETTE = {
    WINDOW = { 0.067, 0.071, 0.078 }, PANEL = { 0.122, 0.125, 0.137 }, SURFACE = { 0.157, 0.161, 0.176 },
    HOVER = { 0.204, 0.212, 0.231 }, BORDER = { 0.039, 0.039, 0.043 }, -- a near-black edge, as the tiles' shadow side
    TEXT = { 0.957, 0.945, 0.918 }, DIM = { 0.702, 0.682, 0.643 }, MUTED = { 0.486, 0.467, 0.435 },
}
local ENAMEL_STATES = {
    normal = { { 0.204, 0.212, 0.231 }, { 0.039, 0.039, 0.043 }, { 0.957, 0.945, 0.918 } },
    hover = { { 0.239, 0.247, 0.267 }, { 0.239, 0.482, 1 }, { 1, 1, 1 } }, -- electric blue on what the mouse is on
    pressed = { { 0.122, 0.125, 0.137 }, { 0.239, 0.482, 1 }, { 0.88, 0.87, 0.85 } },
}
local ENAMEL_CLOSE = {
    normal = { { 0.204, 0.212, 0.231 }, { 0.039, 0.039, 0.043 } },
    hover = { { 0.80, 0.16, 0.22 }, { 1, 0.184, 0.294 } },
    pressed = { { 0.50, 0.10, 0.14 }, { 0.039, 0.039, 0.043 } },
}

-- What each look changes from Ashen Light. window: its window's backdrop (T.Ornate)
local LOOKS = {
    halo = { palette = HALO_PALETTE, states = HALO_STATES, close = HALO_CLOSE, kinds = HALO_KINDS, window = T.HALO_WINDOW, dir = HALO },
    signal = { palette = SIGNAL_PALETTE, states = SIGNAL_STATES, close = SIGNAL_CLOSE, kinds = SIGNAL_KINDS, window = SIGNAL_WINDOW, dir = SIGNAL },
    linear = { palette = LINEAR_PALETTE, states = LINEAR_STATES, close = LINEAR_CLOSE, kinds = LINEAR_KINDS, window = LINEAR_WINDOW, dir = LINEAR },
    enamel = { palette = ENAMEL_PALETTE, states = ENAMEL_STATES, close = ENAMEL_CLOSE, kinds = ENAMEL_KINDS, window = ENAMEL_WINDOW, dir = ENAMEL },
}

local function Put(into, from)
    for i = 1, #from do
        if type(from[i]) == "table" then Put(into[i], from[i]) else into[i] = from[i] end
    end
end

-- The look `key` would wear: a chosen one, or with "auto" the one ZodUI_Ellesmere last said (Ashen Light without it).
function T.SkinFor(key, followed)
    if key == "ashen" or LOOKS[key] then return key end
    return LOOKS[followed] and followed or "ashen"
end

-- Puts on a look, in place. Only at login, before any frame is built; Ashen Light is already on.
function T.ApplySkin(key)
    local look = LOOKS[key]
    if not look or T.skin ~= "ashen" then return end
    T.skin = key
    for name, c in pairs(look.palette) do Put(T[name], c) end
    for state, c in pairs(look.states) do Put(T.STATES[state], c) end
    for state, c in pairs(look.close) do Put(T.CLOSE_STATES[state], c) end
    for kind, b in pairs(look.kinds) do KINDS[kind] = b end
    T.FILL, T.TICK = look.dir .. "Fill", look.dir .. "Check"
    T.FLAT_WINDOW = look.window
    T.NAV_OPEN = { 1, 1, 1 }
    T.LINES = T.BORDER -- the widgets' accent line and glow, dark as the outline
    T.inkDim = "|c" .. T.Hex(T.DIM)
end

---------------------------------------------------------------------------
-- Colours of the parts
---------------------------------------------------------------------------

-- A button's fill, edge and label in each state.
T.STATES = {
    normal = { { 0.15, 0.18, 0.23 }, { 0.60, 0.49, 0.30 }, { 0.937, 0.886, 0.769 } },
    hover = { { 0.50, 0.37, 0.15 }, { 1, 0.85, 0.52 }, { 1, 0.97, 0.88 } },
    pressed = { { 0.33, 0.24, 0.10 }, { 0.86, 0.70, 0.40 }, { 1, 0.93, 0.76 } },
    off = { { 0.14, 0.15, 0.17 }, { 0.30, 0.30, 0.31 }, { 0.55, 0.54, 0.52 } },
}
T.CLOSE_STATES = {
    normal = { { 0.36, 0.08, 0.07 }, { 0.60, 0.40, 0.28 } },
    hover = { { 0.62, 0.13, 0.10 }, { 1, 0.80, 0.55 } },
    pressed = { { 0.26, 0.05, 0.05 }, { 0.80, 0.55, 0.38 } },
    off = T.STATES.off,
}

-- A notice's colour by what it tells (opts.kind).
T.KINDS = { success = "GREEN", warning = "EMBER", error = "RED", info = "BLUE" }
T.EMBER = { 0.95, 0.62, 0.25 }
function T.KindColor(kind)
    return T[T.KINDS[kind] or "GOLD"]
end

T.inkGold, T.inkDim = "|c" .. T.Hex(T.GOLD), "|c" .. T.Hex(T.DIM)

---------------------------------------------------------------------------
-- Type
---------------------------------------------------------------------------

-- Page titles get the game's display face; everything else keeps the game's reading face.
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local secret = issecretvalue

-- The pages write their gold and grey words with the codes |cffffd100 and |cff999999. Here those become the
-- palette's own gold and grey, in the one place every text passes.
local function Ink(self, s)
    if type(s) == "string" and not (secret and secret(s)) and s:find("|cff", 1, true) then
        s = s:gsub("|cffffd100", T.inkGold):gsub("|cff999999", T.inkDim)
    end
    return self.plainSetText(self, s)
end

-- A new text: its ink, its colour and, for a title, its face. Returns the size it starts from.
function T.StyleText(fs, font, size, flags)
    fs.plainSetText = fs.SetText
    fs.SetText = Ink
    if not font or font:find("Highlight", 1, true) then
        fs:SetTextColor(T.TEXT[1], T.TEXT[2], T.TEXT[3])
    else
        fs:SetTextColor(T.GOLD[1], T.GOLD[2], T.GOLD[3])
    end
    if font == "GameFontNormalLarge" and T.skin == "ashen" then -- Halo and Signal keep the game's reading face
        local ok = fs:SetFont(TITLE_FONT, size + 2, flags)
        if ok ~= false then return size + 2 end
    end
    return size
end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

-- What a button does, as the colour it turns under the mouse (b.variant): "danger" throws something away (red; a
-- button with b.confirm is one), "primary" confirms or adds (green). The fill takes a little of the colour, the
-- edge all of it, in every look; at rest a button looks like any other.
local VARIANT = { danger = "RED", primary = "GREEN" }
local function Variant(b, state, fill, edge)
    local key = VARIANT[b.variant or (b.confirm and "danger")]
    if not key or (state ~= "hover" and state ~= "pressed") then return fill, edge end
    local c, k = T[key], state == "pressed" and 0.22 or 0.32
    return { fill[1] + (c[1] - fill[1]) * k * 0.6, fill[2] + (c[2] - fill[2]) * k * 0.6, fill[3] + (c[3] - fill[3]) * k * 0.6 }, c
end

local function Paint(b, f, e)
    b:SetBackdropColor(f[1], f[2], f[3], 1)
    b:SetBackdropBorderColor(e[1], e[2], e[3], 1)
end

-- Puts a button in a state: "normal", "hover", "pressed" or "off". Hover and back fade over Motion.FAST, from the
-- colours it shows now; a press and greying out are at once, so a click never feels late.
function T.ButtonState(b, state)
    if not b.SetBackdropColor then return end
    local s = (b.states or T.STATES)[state]
    local fill, edge = Variant(b, state, s[1], s[2])
    b.label:SetPoint("CENTER", 0, state == "pressed" and -1 or 0)
    local M, from = ns.Motion, b.shownColors
    b.shownColors = b.shownColors or {}
    local to = b.shownColors
    if not (M and from and (state == "hover" or state == "normal")) then
        if M then M.Stop(b, "state") end
        to[1], to[2], to[3], to[4], to[5], to[6] = fill[1], fill[2], fill[3], edge[1], edge[2], edge[3]
        Paint(b, fill, edge)
        return
    end
    local a = { to[1], to[2], to[3], to[4], to[5], to[6] } -- where it is now
    local f2, e2 = {}, {}
    M.Tween(b, "state", 0, 1, function(p)
        for i = 1, 3 do
            f2[i] = a[i] + (fill[i] - a[i]) * p
            e2[i] = a[i + 3] + (edge[i] - a[i + 3]) * p
            to[i], to[i + 3] = f2[i], e2[i]
        end
        Paint(b, f2, e2)
    end, { dur = M.FAST, ease = "smooth" })
end

-- The ornate frame round a window. It is drawn outside the window's own edge, so no page loses any room to it.
local OUT, EDGE = 9, 28
local FRAME = { edgeFile = MEDIA .. "EdgeWindow", edgeSize = EDGE }

local function FitTrim(trim)
    local w = trim:GetWidth() or 0
    trim.star:SetShown(w >= 420) -- a small window is better without it
end

-- Halo's window (and Signal's, square): its background and dark round outline on a frame of its own, under the window's parts and 4 px out, so the
-- title bar's square corners lie inside the round ones.
local HALO_OUT = 4
local function HaloWindow(frame, color, alpha)
    frame:SetBackdrop(nil)
    local back = frame.halo
    if not back then
        back = CreateFrame("Frame", nil, frame, "BackdropTemplate")
        frame.halo = back
        back:SetPoint("TOPLEFT", -HALO_OUT, HALO_OUT)
        back:SetPoint("BOTTOMRIGHT", HALO_OUT, -HALO_OUT)
        back:SetFrameLevel(math.max(0, (frame:GetFrameLevel() or 1) - 1))
        back:EnableMouse(false)
        back:SetBackdrop(T.FLAT_WINDOW or T.HALO_WINDOW)
    end
    back:SetBackdropColor(color[1], color[2], color[3], alpha or 1)
    back:SetBackdropBorderColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
end

-- A soft shadow round `frame`, under it and fading out `size` px (default 14) from `out` px outside its edge (default
-- 0: what the frame draws outside itself, Halo's outline, lies over it). One frame of its own, drawn once; it takes no
-- mouse and costs nothing per frame. Lifts a window or a notice off the game behind it.
-- Settings > General > Soft shadow (general.shadow) shows or hides them all at once (T.ApplyShadow).
local SHADOW = { edgeFile = "Interface\\AddOns\\ZodUI\\Media\\Shadow", edgeSize = 14 }
local shadows = setmetatable({}, { __mode = "k" })
local function ShadowOn() return not (ns.db and ns.db.general and ns.db.general.shadow == false) end
function T.ApplyShadow()
    for sh in pairs(shadows) do sh:SetShown(ShadowOn()) end
end
function T.Shadow(frame, size, out, alpha)
    if frame.shadow then return frame.shadow end
    size, out = size or 14, out or 0
    local sh = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    sh:SetPoint("TOPLEFT", -(size + out), size + out)
    sh:SetPoint("BOTTOMRIGHT", size + out, -(size + out))
    sh:SetFrameLevel(math.max(0, (frame:GetFrameLevel() or 1) - 1))
    sh:EnableMouse(false)
    if size ~= SHADOW.edgeSize then
        sh:SetBackdrop({ edgeFile = SHADOW.edgeFile, edgeSize = size })
    else
        sh:SetBackdrop(SHADOW)
    end
    sh:SetBackdropBorderColor(0, 0, 0, alpha or 0.5)
    sh:SetShown(ShadowOn())
    shadows[sh] = true
    frame.shadow = sh
    return sh
end

function T.Ornate(frame, color, alpha)
    T.Shadow(frame, 16, T.skin ~= "ashen" and HALO_OUT or 4, 0.55)
    if T.skin ~= "ashen" then return HaloWindow(frame, color, alpha) end
    frame:SetBackdrop({ bgFile = MEDIA .. "Panel" })
    frame:SetBackdropColor(color[1], color[2], color[3], alpha or 1)
    if frame.trim then return end
    local trim = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    frame.trim = trim
    trim:SetPoint("TOPLEFT", -OUT, OUT)
    trim:SetPoint("BOTTOMRIGHT", OUT, -OUT)
    trim:SetFrameLevel((frame:GetFrameLevel() or 1) + 8) -- over the title bar and the list; it takes no mouse
    trim:EnableMouse(false)
    trim:SetBackdrop(FRAME)
    trim:SetBackdropBorderColor(1, 1, 1, 1)
    trim.star = trim:CreateTexture(nil, "OVERLAY")
    trim.star:SetTexture(MEDIA .. "Star")
    trim.star:SetSize(88, 44)
    trim.star:SetPoint("CENTER", trim, "TOP", 0, -5)
    trim:SetScript("OnSizeChanged", FitTrim)
    FitTrim(trim)
end

-- A soft light from the left, `color` fading out: a chosen row, a heading, a notice.
function T.Glow(parent, color, alpha, layer)
    local g = parent:CreateTexture(nil, layer or "BACKGROUND")
    g:SetTexture(MEDIA .. "Glow")
    g:SetVertexColor(color[1], color[2], color[3], alpha or 0.25)
    return g
end

-- A gold line with a diamond in its middle, along the foot of `parent` (Halo, Signal: a plain line in the edge's colour).
function T.Rule(parent)
    local line = parent:CreateTexture(nil, "OVERLAY")
    line:SetTexture(T.WHITE)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    if T.skin ~= "ashen" then -- a plain line, no gem
        line:SetVertexColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
        return line
    end
    line:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.55)
    local gem = parent:CreateTexture(nil, "OVERLAY", nil, 1)
    gem:SetTexture(MEDIA .. "Rule")
    gem:SetTexCoord(0.4375, 0.5625, 0, 1) -- only the middle: the line above is drawn whole at any width
    gem:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    gem:SetSize(26, 13)
    gem:SetPoint("CENTER", parent, "BOTTOM", 0, 0)
    return line
end

-- The pages with an icon of their own, Media\Icons\<page key>; a plugin's page gets the Modules one.
local HAS_ICON = {}
for key in ("home session history questlog cleanup kills loot deaths rolls runs zones story coach milestones gold rep "
    .. "alts items notes remind goals gather raids loans board widgets commands setup settings"):gmatch("%S+") do HAS_ICON[key] = true end

function T.PageIcon(key)
    return T.ICONS .. (key and HAS_ICON[key] and key or "setup")
end
