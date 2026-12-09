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
-- Looks: Ashen Light and Halo
---------------------------------------------------------------------------

-- ZodUI wears one of two looks, to go with ZodUI_Ellesmere's looks for EllesmereUI: Ashen Light, gold frames on dark slate,
-- and Halo, a dark outline with round corners on flat dark surfaces, no gold and no gems. Settings > General > Look picks
-- one, or follows ZodUI_Ellesmere's (api.FollowLook). Like the accent, it is put on in place at login, before any frame is
-- built: a new look shows after /reload.
local HALO = "Interface\\AddOns\\ZodUI\\Media\\Halo\\" -- drawn by tools/halo.py
T.HALO = HALO
T.SKINS = { { "auto", "Follow EllesmereUI's look" }, { "ashen", "Ashen Light" }, { "halo", "Halo" } }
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

local function Put(into, from)
    for i = 1, #from do
        if type(from[i]) == "table" then Put(into[i], from[i]) else into[i] = from[i] end
    end
end

-- The look `key` would wear: a chosen one, or with "auto" the one ZodUI_Ellesmere last said (Ashen Light without it).
function T.SkinFor(key, followed)
    if key == "ashen" or key == "halo" then return key end
    return followed == "halo" and "halo" or "ashen"
end

-- Puts on a look, in place. Only at login, before any frame is built; Ashen Light is already on.
function T.ApplySkin(key)
    if key ~= "halo" or T.skin == "halo" then return end
    T.skin = "halo"
    for name, c in pairs(HALO_PALETTE) do Put(T[name], c) end
    for state, c in pairs(HALO_STATES) do Put(T.STATES[state], c) end
    for state, c in pairs(HALO_CLOSE) do Put(T.CLOSE_STATES[state], c) end
    for kind, b in pairs(HALO_KINDS) do KINDS[kind] = b end
    T.FILL, T.TICK = HALO .. "Fill", HALO .. "Check"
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
    if font == "GameFontNormalLarge" and T.skin ~= "halo" then -- Halo keeps the game's reading face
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
    if not b.SetBackdropColor then return end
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

-- Halo's window: its background and dark round outline on a frame of its own, under the window's parts and 4 px out, so the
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
        back:SetBackdrop(T.HALO_WINDOW)
    end
    back:SetBackdropColor(color[1], color[2], color[3], alpha or 1)
    back:SetBackdropBorderColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
end

function T.Ornate(frame, color, alpha)
    if T.skin == "halo" then return HaloWindow(frame, color, alpha) end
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

-- A gold line with a diamond in its middle, along the foot of `parent` (Halo: a plain dark line).
function T.Rule(parent)
    local line = parent:CreateTexture(nil, "OVERLAY")
    line:SetTexture(T.WHITE)
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", 0, 0)
    if T.skin == "halo" then -- a dark line, no gem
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
