local ADDON, ns = ...
local T = ns.T

-- The design system behind T.Flat, T.Window, T.Button and the rest of Core\Theme.lua: what each look gives a
-- kind of surface, and Ashen Light's palette, type and parts. A page never names a texture or a colour of its
-- own: it asks Theme.lua for a part, and the part asks here.
--
-- Surfaces (the last argument of T.Flat and T.Panel):
--   plain    a 1 px edge: small or often redrawn things (map pins, an icon's frame, a bar)
--   panel    cards, tables, widgets, notices
--   button   buttons
--   box      tick boxes and text fields
--   bar      a window's title bar: no edge
-- Only Ashen Light draws them differently; in the other looks every one is plain.

local MEDIA = "Interface\\AddOns\\ZodUI\\Media\\Ashen\\" -- drawn by tools/ashen.py
T.ASHEN = MEDIA

local PLAIN = { bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 }
local function Edged(bg, size, inset)
    return { bgFile = bg, edgeFile = MEDIA .. "EdgePanel", edgeSize = size,
        insets = { left = inset, right = inset, top = inset, bottom = inset } }
end
-- One table for each kind, shared by every frame: T.Flat runs often and must not make garbage.
local ASHEN = {
    plain = PLAIN,
    panel = Edged(MEDIA .. "Panel", 12, 2),
    button = Edged(MEDIA .. "Fill", 10, 2),
    box = Edged(T.WHITE, 8, 1),
    bar = { bgFile = MEDIA .. "Fill" },
}

function T.Backdrop(kind)
    return T.look == "ashen" and ASHEN[kind or "plain"] or PLAIN
end

---------------------------------------------------------------------------
-- Ashen Light: palette
---------------------------------------------------------------------------

local PALETTE = {
    WINDOW = { 0.075, 0.088, 0.112 }, PANEL = { 0.098, 0.115, 0.145 }, SURFACE = { 0.145, 0.172, 0.212 },
    HOVER = { 0.30, 0.25, 0.16 }, BORDER = { 0.46, 0.38, 0.25 },
    TEXT = { 0.937, 0.886, 0.769 }, DIM = { 0.70, 0.67, 0.60 }, MUTED = { 0.60, 0.58, 0.53 },
    GREEN = { 0.45, 0.80, 0.50 }, RED = { 0.93, 0.42, 0.36 }, BLUE = { 0.45, 0.66, 0.86 },
}
local GOLD = { 0.86, 0.72, 0.45 } -- the palette's #C5A66A, a little lighter: it is mostly small text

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

-- Runs at login before any frame is built (T.ApplyLook).
function T.ApplyAshen(accent)
    for name, c in pairs(PALETTE) do
        T[name][1], T[name][2], T[name][3] = c[1], c[2], c[3]
    end
    if not accent or accent == "gold" then T.GOLD[1], T.GOLD[2], T.GOLD[3] = GOLD[1], GOLD[2], GOLD[3] end
    T.LOGO, T.TICK, T.FILL = MEDIA .. "Logo", MEDIA .. "Check", MEDIA .. "Fill"
    T.inkGold, T.inkDim = "|c" .. T.Hex(T.GOLD), "|c" .. T.Hex(T.DIM)
end

---------------------------------------------------------------------------
-- Type
---------------------------------------------------------------------------

-- Page titles get the game's display face; everything else keeps the game's reading face.
local TITLE_FONT = "Fonts\\MORPHEUS.TTF"
local secret = issecretvalue

-- The pages write their gold and grey words with the codes |cffffd100 and |cff999999. Here those become the
-- look's own gold and grey, in the one place every text passes.
local function Ink(self, s)
    if type(s) == "string" and not (secret and secret(s)) and s:find("|cff", 1, true) then
        s = s:gsub("|cffffd100", T.inkGold):gsub("|cff999999", T.inkDim)
    end
    return self.plainSetText(self, s)
end

-- A new text in Ashen Light: its ink, its colour and, for a title, its face. Returns the size it starts from.
function T.StyleText(fs, font, size, flags)
    fs.plainSetText = fs.SetText
    fs.SetText = Ink
    if not font or font:find("Highlight", 1, true) then
        fs:SetTextColor(T.TEXT[1], T.TEXT[2], T.TEXT[3])
    else
        fs:SetTextColor(T.GOLD[1], T.GOLD[2], T.GOLD[3])
    end
    if font == "GameFontNormalLarge" then
        local ok = fs:SetFont(TITLE_FONT, size + 2, flags)
        if ok ~= false then return size + 2 end
    end
    return size
end

---------------------------------------------------------------------------
-- Parts
---------------------------------------------------------------------------

-- Puts a button in a state: "normal", "hover", "pressed" or "off".
function T.ButtonState(b, state)
    if b.game or not b.SetBackdropColor then return end
    if T.look ~= "ashen" then
        local over = state == "hover" or state == "pressed"
        local bg, edge = over and T.HOVER or T.SURFACE, over and T.GOLD or T.BORDER
        b:SetBackdropColor(bg[1], bg[2], bg[3], 1)
        b:SetBackdropBorderColor(edge[1], edge[2], edge[3], 1)
        return
    end
    local s = (b.states or T.STATES)[state]
    b:SetBackdropColor(s[1][1], s[1][2], s[1][3], 1)
    b:SetBackdropBorderColor(s[2][1], s[2][2], s[2][3], 1)
    b.label:SetPoint("CENTER", 0, state == "pressed" and -1 or 0)
end

-- The ornate frame round a window. It is drawn outside the window's own edge, so no page loses any room to it.
local OUT, EDGE = 9, 28
local FRAME = { edgeFile = MEDIA .. "EdgeWindow", edgeSize = EDGE }

local function FitTrim(trim)
    local w = trim:GetWidth() or 0
    trim.star:SetShown(w >= 420) -- a small window is better without it
end

function T.Ornate(frame, color, alpha)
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

-- A soft light from the left, `color` fading out: a chosen row, a heading, a notice. nil in the other looks.
function T.Glow(parent, color, alpha, layer)
    if T.look ~= "ashen" then return nil end
    local g = parent:CreateTexture(nil, layer or "BACKGROUND")
    g:SetTexture(MEDIA .. "Glow")
    g:SetVertexColor(color[1], color[2], color[3], alpha or 0.25)
    return g
end

-- A gold line with a diamond in its middle, along the foot of `parent`. nil in the other looks.
function T.Rule(parent)
    if T.look ~= "ashen" then return nil end
    local line = parent:CreateTexture(nil, "OVERLAY")
    line:SetTexture(T.WHITE)
    line:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.55)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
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
    .. "alts items notes remind goals raids loans board widgets commands setup settings"):gmatch("%S+") do HAS_ICON[key] = true end

function T.PageIcon(key)
    return T.ICONS .. (key and HAS_ICON[key] and key or "setup")
end
