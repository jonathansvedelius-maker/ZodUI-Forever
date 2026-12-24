local ADDON, ns = ...

-- The settings, in EUI's panel (its plugin API), with a live preview above every page.

-- A painted style: its frame and its ring, the bar running out of the portrait.
local function Painted(style)
    return { enabled = true, style = style, size = 16, outset = 8, alpha = 100, portraitSize = 60, portraitX = 10, portraitY = 0,
        portraits = { player = true, target = true } }
end

-- The suite's metal goes with it; whether the suite shows is left as it is.
local function Scarlet()
    local p = Painted("scarlet")
    p.suite = { metal = "scarlet", gem = "ruby" }
    return p
end

-- Halo: the clean look (Themes.lua).
local HALO = { theme = "halo", enabled = true, style = "none", size = 12, outset = 4, alpha = 100, portraitSize = 50, portraitX = -2, portraitY = 0,
    portraits = { player = true, target = true }, styles = { target = "same", focus = "same", boss = "same" }, suite = { gem = "class" } }

-- Enamel and TWW, chosen by hand as Halo: their own line on every frame, and one colour on the target and the focus.
local ENAMEL = { theme = "enamel", enabled = true, style = "line", size = 12, outset = 3, alpha = 100, shadows = true,
    portraits = { player = false, target = false, focus = false }, styles = { target = "blue", focus = "coral", boss = "coral" } }
local TWW = { theme = "tww", enabled = true, style = "line", size = 12, outset = 3, alpha = 100,
    portraits = { player = false, target = false, focus = false }, styles = { target = "green", focus = "same", boss = "green" } }

-- defaults: the look's own preset, what its "defaults" button puts on.
local PRESETS = {
    { header = "LOOKS", "Halo: soft dark outlines", HALO, defaults = true },
    { "Enamel: graphite tiles, a blue target", ENAMEL },
    { "TWW: black lines, a green target", TWW },
    { header = "PRESETS", "Full", { enabled = true, style = "corners", size = 28, outset = 6, alpha = 100, portraitSize = 50, portraitX = -2,
        portraits = { player = true, target = true } } },
    { "Subtle", { enabled = true, style = "slim", size = 12, outset = 4, alpha = 100, portraits = { player = false, target = false } } },
    { "Grand", { enabled = true, style = "ornate", size = 16, outset = 5, alpha = 100, portraitSize = 50, portraitX = -2,
        portraits = { player = true, target = true } } },
    { header = "CLASSES", "My class", Painted("myclass") },
    { "Warrior", Painted("warrior") },
    { "Paladin", Painted("paladin") },
    { "Hunter", Painted("hunter") },
    { "Rogue", Painted("rogue") },
    { "Priest", Painted("priest") },
    { "Shaman", Painted("shaman") },
    { "Mage", Painted("mage") },
    { "Warlock", Painted("warlock") },
    { "Druid", Painted("druid") },
    { header = "FACTIONS", "Horde", Painted("horde") },
    { "Alliance", Painted("alliance") },
    { header = "STYLES", "Scarlet Hex", Scarlet() },
    { "Legendary", Painted("legendary") },
    { "Royal Gold", Painted("royal") },
    { "Sunblade", Painted("sunblade") },
    { "Ivory Court", Painted("ivory") },
    { "Obsidian", Painted("obsidian") },
    { "Amethyst", Painted("amethyst") },
    { "Crimson Regent", Painted("crimson") },
    { "Prism", Painted("prism") },
    { "Frozen Throne", Painted("frozen") },
    { "Emberforge", Painted("ember") },
    { "Void", Painted("void") },
    { "Moonwell", Painted("moonwell") },
    { "Dragonscale", Painted("dragon") },
}
for i, h in ipairs(ns.HEROES) do
    PRESETS[#PRESETS + 1] = { header = i == 1 and "HEROES" or nil, h[2], Painted(h[1]) }
end
ns.PRESETS = PRESETS

function ns.UsePreset(i)
    ns.UseTheme(PRESETS[i][2].theme or "ashen") -- the painted presets are Ashen Light's
    for k, v in pairs(PRESETS[i][2]) do
        if k == "theme" then -- done
        elseif type(v) == "table" then -- what the preset doesn't name stays
            for k2, v2 in pairs(v) do ns.db[k][k2] = v2 end
        else
            ns.db[k] = v
        end
    end
    ns.Apply()
end

---------------------------------------------------------------------------
-- Preview: made-up frames, drawn by the same functions as the real ones
---------------------------------------------------------------------------

local previews = setmetatable({}, { __mode = "k" })

-- The colours a look's profile gives its frames: its own bar and ground where it sets them
local function LookColors(theme, r, g, b)
    local sig = theme.profile and (theme.profile.signal or theme.profile.tww)
    local u, bg = sig and (sig.unit or sig.fill), sig and sig.bg
    if u then r, g, b = u.r, u.g, u.b end
    local back = bg and { bg.r, bg.g, bg.b } or theme.colors.back
    return r, g, b, back
end

local function Mock(parent, name, r, g, b, unit)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(200, 34)
    f.unit, f.r, f.g, f.b = unit, r, g, b
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetAllPoints(f)
    f.bar = f:CreateTexture(nil, "ARTWORK")
    f.bar:SetPoint("TOPLEFT")
    f.bar:SetPoint("BOTTOMRIGHT", unit == "target" and -60 or 0, 5)
    f.bar:SetVertexColor(r, g, b)
    f.power = f:CreateTexture(nil, "ARTWORK")
    f.power:SetPoint("BOTTOMLEFT")
    f.power:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, 4)
    f.power:SetVertexColor(0.2, 0.45, 0.9)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("CENTER", 0, 2)
    f.text:SetText(name)
    f.ornament, f.medallion = ns.NewOrnament(f), ns.NewMedallion(f)
    return f
end

local function PaintMock(f, side)
    local db, theme = ns.db, ns.Theme()
    local r, g, bl, b = LookColors(theme, f.r, f.g, f.b)
    local t = theme.colors.text
    f.back:SetColorTexture(b[1], b[2], b[3], 0.95)
    f.bar:SetVertexColor(r, g, bl)
    f.bar:SetTexture(theme.previewBar)
    f.power:SetTexture(theme.previewBar)
    f.text:SetTextColor(t[1], t[2], t[3])
    local level = f:GetFrameLevel()
    if db.enabled and db.units[f.unit] then
        ns.PaintOrnament(f.ornament, f, level + 2, nil, f.unit)
    else
        f.ornament:Hide()
    end
    if db.enabled and db.portraits[f.unit] then
        ns.PaintMedallion(f.medallion, f, level + 5, side, f.unit)
        SetPortraitTexture(f.medallion.face, "player")
    else
        f.medallion:Hide()
    end
end

-- The party: five small frames under the player and the target, in the party's thinner ornament
local PARTY = { { "Tank", "WARRIOR" }, { "Healer", "PRIEST" }, { "Mage", "MAGE" }, { "Rogue", "ROGUE" }, { "Druid", "DRUID" } }
local PARTY_W, PARTY_H, PARTY_GAP = 92, 36, 12

local function PartyMock(parent, name, class)
    local k = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(PARTY_W, PARTY_H)
    f.r, f.g, f.b = k and k.r or 0.5, k and k.g or 0.5, k and k.b or 0.5
    f.back = f:CreateTexture(nil, "BACKGROUND")
    f.back:SetAllPoints(f)
    f.bar = f:CreateTexture(nil, "ARTWORK")
    f.bar:SetPoint("TOPLEFT")
    f.bar:SetPoint("BOTTOMRIGHT", 0, 4)
    f.power = f:CreateTexture(nil, "ARTWORK")
    f.power:SetPoint("BOTTOMLEFT")
    f.power:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, 3)
    f.power:SetVertexColor(0.2, 0.45, 0.9)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    f.text:SetPoint("CENTER", 0, 2)
    f.text:SetText(name)
    f.ornament = ns.NewOrnament(f)
    return f
end

local function PaintPartyMock(f)
    local db, theme = ns.db, ns.Theme()
    local r, g, bl, b = LookColors(theme, f.r, f.g, f.b)
    local t = theme.colors.text
    f.back:SetColorTexture(b[1], b[2], b[3], 0.95)
    f.bar:SetTexture(theme.previewBar)
    f.bar:SetVertexColor(r, g, bl)
    f.power:SetTexture(theme.previewBar)
    f.text:SetTextColor(t[1], t[2], t[3])
    if db.enabled and db.units.party then
        ns.PaintOrnament(f.ornament, f, f:GetFrameLevel() + 2, ns.PARTY_LIMIT, "party")
    else
        f.ornament:Hide()
    end
end

local function PaintPreview(p)
    PaintMock(p.player, "LEFT")
    PaintMock(p.target, "RIGHT")
    for _, f in ipairs(p.party) do PaintPartyMock(f) end
    if ns.db.enabled and ns.db.suite.on then ns.PaintPiece(p.pendant, 56) else p.pendant:Hide() end
end

function ns.RefreshPreviews()
    for p in pairs(previews) do
        if p:IsVisible() then PaintPreview(p) end
    end
end

local HEADER_H = 176
local function BuildHeader(header, width)
    local p = CreateFrame("Frame", nil, header)
    p:SetPoint("TOPLEFT")
    p:SetSize(width, HEADER_H)
    p:SetClipsChildren(true) -- a large portrait stays inside
    p.player = Mock(p, "You", 0.25, 0.70, 0.25, "player")
    p.player:SetPoint("RIGHT", p, "TOP", -40, -56)
    p.target = Mock(p, "Target", 0.75, 0.18, 0.14, "target")
    p.target:SetPoint("LEFT", p, "TOP", 40, -56)
    p.pendant = ns.NewPiece(p, "pendant") -- the suite's metal and gem
    p.pendant:SetPoint("CENTER", p, "TOP", 0, -56)
    p.party = {}
    local row = #PARTY * PARTY_W + (#PARTY - 1) * PARTY_GAP
    for i, m in ipairs(PARTY) do
        local f = PartyMock(p, m[1], m[2])
        f:SetPoint("TOPLEFT", p, "TOP", -row / 2 + (i - 1) * (PARTY_W + PARTY_GAP), -112)
        p.party[i] = f
    end
    previews[p] = true
    p:SetScript("OnShow", PaintPreview)
    PaintPreview(p)
    return HEADER_H
end

---------------------------------------------------------------------------
---------------------------------------------------------------------------
-- Pages: four modules in EUI's sidebar (Look, Unit frames, Suite, Effects), two settings to a row (W:DualRow).
-- A setting that does nothing in the look in use is greyed, and says why, instead of doing nothing.
---------------------------------------------------------------------------

local function EUI() return ns.EUI end

-- After a change other rows read: re-read the page in place (EUI's fast path), no rebuild.
local function Refresh()
    if EUI().RefreshPage then EUI():RefreshPage() end
end
-- After a change that alters what a page holds (a look, a preset): every page is built again when it is next shown.
local function Rebuild()
    if EUI().InvalidatePageCache then EUI():InvalidatePageCache() end
    if EUI().RefreshPage then EUI():RefreshPage(true) end
end

-- The looks, in the order they came; a look added later (ns.AddTheme) comes after them.
local LOOK_ORDER = { "ashen", "halo", "enamel", "tww" }
local BLURB = {
    ashen = "Painted metal, a style for every class, the suite round the screen.",
    halo = "Soft dark outlines with round corners, thin rings, no metal.",
}
local function LookKeys()
    local keys, seen = {}, {}
    for _, k in ipairs(LOOK_ORDER) do
        if ns.themes[k] then keys[#keys + 1], seen[k] = k, true end
    end
    local rest = {}
    for k in pairs(ns.themes) do if not seen[k] then rest[#rest + 1] = k end end
    table.sort(rest)
    for _, k in ipairs(rest) do keys[#keys + 1] = k end
    return keys
end
ns.LookKeys = LookKeys

local function Looks()
    local values, order = {}, {}
    for _, key in ipairs(LookKeys()) do values[key], order[#order + 1] = ns.themes[key].name, key end
    return values, order
end

-- A profile switched to: the page is drawn again, so the cards show the look that profile has. Not after an import: EUI's window
-- is on its own import page then, and a rebuild there would lose it.
local function SwitchOrMake(key, fn)
    local had = ns.OurProfile(key)
    fn()
    if had then Rebuild() end
end

-- A card, the dropdown or "Switch to it": the look and, when it has one, its own profile (Profile.lua, ns.ChooseLook).
local function UseLook(key)
    ns.ChooseLook(key)
    Rebuild()
end

-- Why a setting is greyed, or nil. Each returns a function for a half's `disabled`, and its tooltip.
local function Off() return not ns.db.enabled end
-- A disabled tooltip that starts "This option" is shown as it is; EUI wraps any other in "This option requires ... to be enabled".
local OFF_TIP = "This option needs ornaments on: Look, Show ornaments."
local function NoSlim()
    for _, s in pairs(ns.Theme().styles) do if s.slim then return false end end
    return true
end
local function NoPortraits()
    local theme = ns.Theme()
    return theme.noPortraits or false
end
local function SuiteOff() return not (ns.db.enabled and ns.db.suite.on) end
local SUITE_TIP = "This option needs the suite on: Suite, Show the suite."
local function NoGems() return (ns.ART[ns.db.suite.metal] or ns.ART.ashen).noGems or false end
local function NoWings() return not ns.SuiteArt("wing") end
local function Either(a, b) return function() return a() or b() end end

-- One half of a row. kind: toggle, slider, dropdown, colorpicker, button, labeledButton, label.
local function Half(kind, text, t) t = t or {} t.type, t.text = kind, text return t end
local function Blank() return EllesmereUI.BlankRowCfg and EllesmereUI.BlankRowCfg() or { type = "label", text = "" } end

local function Toggle(text, get, key, tip, off, offTip)
    return Half("toggle", text, { tooltip = tip, disabled = off, disabledTooltip = offTip,
        getValue = function() return get()[key] and true or false end,
        setValue = function(v)
            get()[key] = v and true or false
            ns.Apply()
            Refresh()
        end })
end
local function Slider(text, get, key, lo, hi, step, tip, off, offTip)
    return Half("slider", text, { min = lo, max = hi, step = step, tooltip = tip, disabled = off, disabledTooltip = offTip,
        getValue = function() return get()[key] end,
        setValue = function(v)
            get()[key] = v
            ns.Apply()
        end })
end
local function Dropdown(text, values, order, get, set, tip, off, offTip)
    return Half("dropdown", text, { values = values, order = order, getValue = get, setValue = set, tooltip = tip,
        disabled = off, disabledTooltip = offTip })
end
local function Setting(text, get, key, values, order, tip, off, offTip)
    return Dropdown(text, values, order, function() return get()[key] end, function(v)
        get()[key] = v
        ns.Apply()
        Refresh()
    end, tip, off, offTip)
end
local function Button(text, label, fn, tip, off, offTip)
    return Half("labeledButton", text, { buttonText = label, onClick = fn, tooltip = tip, disabled = off, disabledTooltip = offTip })
end

-- A Delete that asks first: the first click turns it into the question, a second one within a few seconds goes through.
local sure = {}
local function DeleteButton(text, id, fn, tip)
    local asked = sure.id == id and GetTime() - sure.at < 6
    return Button(text, asked and "Sure? Click again" or "Delete", function()
        if sure.id == id and GetTime() - sure.at < 6 then
            sure.id = nil
            fn()
        else
            sure.id, sure.at = id, GetTime()
        end
        Rebuild()
    end, tip)
end

-- Rows, one under the other: a header, two halves side by side, a wide button.
local function Rows(parent, y)
    local W, rows = EUI().Widgets, {}
    function rows.Header(text)
        local _, h = W:SectionHeader(parent, text, y)
        y = y - (h or 0)
    end
    -- Without DualRow (an EUI before plugin API 9) every half is a row of its own.
    local function Single(c)
        if c.type == "label" and c.text == "" then return end
        local _, h
        if c.type == "toggle" then _, h = W:Toggle(parent, c.text, y, c.getValue, c.setValue, c.tooltip)
        elseif c.type == "slider" then _, h = W:Slider(parent, c.text, y, c.min, c.max, c.step, c.getValue, c.setValue)
        elseif c.type == "dropdown" then _, h = W:Dropdown(parent, c.text, y, c.values, c.getValue, c.setValue, c.order)
        elseif c.type == "colorpicker" then _, h = W:ColorPicker(parent, c.text, y, c.getValue, c.setValue)
        elseif c.type == "labeledButton" or c.type == "button" then _, h = W:WideButton(parent, c.buttonText or c.text, y, c.onClick)
        end
        y = y - (h or 0)
    end
    function rows.Dual(left, right)
        right = right or Blank()
        if W.DualRow then
            local _, h = W:DualRow(parent, y, left, right)
            y = y - (h or 0)
        else
            Single(left)
            Single(right)
        end
    end
    -- Halves two to a row; an odd one out gets a blank beside it.
    function rows.Pairs(list)
        for i = 1, #list, 2 do rows.Dual(list[i], list[i + 1]) end
    end
    function rows.Space(h) y = y - h end
    function rows.Y() return y end
    function rows.Parent() return parent end
    function rows.Height() return math.abs(y) end
    return rows
end

local function DB() return ns.db end
local function Units() return ns.db.units end
local function Effects() return ns.db.effects end
local function Styles() return ns.db.styles end
local function Portraits() return ns.db.portraits end
local function Suite() return ns.db.suite end

-- The styles for a dropdown, after the choices given as { key, name }.
local function StyleList(...)
    local theme, values, order = ns.Theme(), {}, {}
    for _, f in ipairs({ ... }) do
        values[f[1]] = f[2]
        order[#order + 1] = f[1]
    end
    for _, key in ipairs(theme.styleOrder) do
        values[key] = theme.styles[key].name
        order[#order + 1] = key
    end
    return values, order
end
local NONE, MINE, SAME, WHO = { "none", "None" }, { "myclass", "My class" }, { "same", "Same as mine" }, { "who", "By who it is" }

local function Choices(list)
    local values, order = {}, {}
    for i, c in ipairs(list) do values[c[1]], order[i] = c[2], c[1] end
    return values, order
end

local function SetStyles(main, styles)
    ns.db.style = main or ns.db.style
    for unit in pairs(ns.db.styles) do ns.db.styles[unit] = styles[unit] or "same" end
    ns.Apply()
    Rebuild()
end

---------------------------------------------------------------------------
-- The look cards: one for each look, the one in use framed in the accent. Drawn by us (EUI has no card widget), so the search
-- finds the page, not each card.
---------------------------------------------------------------------------

local CARD_H, CARD_GAP, PAD = 132, 14, 20

local function Accent()
    if EllesmereUI.GetAccentColor then return EllesmereUI.GetAccentColor() end
    return 0.86, 0.65, 0.5
end

local function Font(parent, size, r, g, b, a)
    local fs
    if EllesmereUI.MakeFont then
        fs = EllesmereUI.MakeFont(parent, size, nil, r, g, b, a)
    else
        fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetTextColor(r, g, b, a)
    end
    return fs
end

-- How a card answers the mouse, the same on look cards and nameplate cards: the accent's edge under the mouse
-- (the one in use brighter), a darker ground while pressed, and "In use" with a tick, so the choice is not
-- told by colour alone. tip(c) fills the tooltip; click runs on release over the card.
local IN_USE = "|TInterface\\RAIDFRAME\\ReadyCheck-Ready:13:13:0:0|t In use"
local function CardStates(c, active, tip, click)
    local PP = EllesmereUI.PanelPP
    local ar, ag, ab = Accent()
    local function Edge(a, accent)
        if not (PP and PP.SetBorderColor) then return end
        if accent then PP.SetBorderColor(c, ar, ag, ab, a) else PP.SetBorderColor(c, 1, 1, 1, a) end
    end
    local rest = active and 0.35 or 0.22
    c:SetScript("OnEnter", function()
        Edge(active and 1 or 0.55, true)
        c.bg:SetColorTexture(0, 0, 0, rest + 0.08)
        if tip and GameTooltip then
            GameTooltip:SetOwner(c, "ANCHOR_TOP")
            tip(c)
            GameTooltip:Show()
        end
    end)
    c:SetScript("OnLeave", function()
        if active then Edge(0.9, true) else Edge(0.12) end
        c.bg:SetColorTexture(0, 0, 0, rest)
        if GameTooltip then GameTooltip:Hide() end
    end)
    c:SetScript("OnMouseDown", function() c.bg:SetColorTexture(0, 0, 0, rest + 0.2) end)
    c:SetScript("OnMouseUp", function() c.bg:SetColorTexture(0, 0, 0, c:IsMouseOver() and rest + 0.08 or rest) end)
    if click then c:SetScript("OnClick", click) end
end

local function Card(parent, key, x, y, w)
    local theme, active = ns.themes[key], ns.db.theme == key
    local c = CreateFrame("Button", nil, parent)
    c:SetSize(w, CARD_H)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    c.bg = c:CreateTexture(nil, "BACKGROUND")
    c.bg:SetAllPoints(c)
    c.bg:SetColorTexture(0, 0, 0, active and 0.35 or 0.22)
    local PP = EllesmereUI.PanelPP
    local ar, ag, ab = Accent()
    if PP and PP.CreateBorder then
        PP.CreateBorder(c, active and ar or 1, active and ag or 1, active and ab or 1, active and 0.9 or 0.12)
    end
    -- A small frame in the look: its ground and its bar
    local r, g, bl, b = LookColors(theme, 0.25, 0.70, 0.25)
    c.back = c:CreateTexture(nil, "ARTWORK")
    c.back:SetSize(w - 120, 24)
    c.back:SetPoint("TOP", c, "TOP", 0, -20)
    c.back:SetColorTexture(b[1], b[2], b[3], 1)
    c.bar = c:CreateTexture(nil, "ARTWORK", nil, 1)
    c.bar:SetSize((w - 124) * 0.8, 20)
    c.bar:SetPoint("TOPLEFT", c.back, "TOPLEFT", 2, -2)
    c.bar:SetTexture(theme.previewBar)
    c.bar:SetVertexColor(r, g, bl)
    c.name = Font(c, 16, 1, 1, 1, 1)
    c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -62)
    c.name:SetText(theme.name)
    c.blurb = Font(c, 12, 1, 1, 1, 0.53)
    c.blurb:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -6)
    c.blurb:SetPoint("RIGHT", c, "RIGHT", -14, 0)
    c.blurb:SetText(theme.blurb or BLURB[key] or "")
    if active then
        c.used = Font(c, 12, ar, ag, ab, 1)
        c.used:SetPoint("TOPRIGHT", c, "TOPRIGHT", -12, -10)
        c.used:SetText(IN_USE)
    end
    CardStates(c, active, function()
        GameTooltip:SetText(theme.name, 1, 1, 1)
        GameTooltip:AddLine(active and "The look in use." or "A click switches to this look.", 0.7, 0.7, 0.7, true)
    end, not active and function() UseLook(key) end or nil)
    return c
end

local function LookCards(p)
    local keys = LookKeys()
    if EUI().IsSearchPrebuild and EUI().IsSearchPrebuild() then return end -- nothing to see in the search's pass
    local parent = p.Parent()
    local pad = EllesmereUI.CONTENT_PAD or PAD
    local total = (parent:GetWidth() or 0) - pad * 2
    if total < 300 then total = 900 end
    local perRow = math.min(#keys, 3)
    local w = math.floor((total - CARD_GAP * (perRow - 1)) / perRow)
    local y0 = p.Y() - 6
    for i, key in ipairs(keys) do
        local col, line = (i - 1) % perRow, math.floor((i - 1) / perRow)
        Card(parent, key, pad + col * (w + CARD_GAP), y0 - line * (CARD_H + CARD_GAP), w)
    end
    p.Space(6 + math.ceil(#keys / perRow) * (CARD_H + CARD_GAP))
end

---------------------------------------------------------------------------
-- Look
---------------------------------------------------------------------------

local PAGES = {}

function PAGES.Look(p)
    p.Header("CHOOSE A LOOK")
    LookCards(p)
    local theme, key = ns.Theme(), ns.db.theme
    local have = ns.OurProfile(key)
    p.Header(theme.name:upper() .. "'S ELLESMEREUI PROFILE")
    p.Dual(
        Button(have and ("Profile \"" .. have .. "\"") or ("No " .. theme.name .. " profile yet"), have and "Switch to it" or "Make one",
            function()
                local live = not have and ns.CanMakeLive() -- an import leaves the page alone: EUI's window is on its import page then
                SwitchOrMake(key, function() ns.UseLookProfile(key) end)
                if live then Rebuild() end
            end,
            ns.CanMakeLive() and not have
                and "Made at once from the profile in use, under a name no profile has, with the look on it: keep it or undo it in the bar at the top of the screen. Undone, you are back on the profile you were in. No profile is written over."
                or "Made from the profile in use the first time (EllesmereUI asks you to confirm), under a name no profile has. Then a click switches to it. No profile is written over."),
        have and Button("Colours, bars and borders", "Reapply look", function() ns.UpdateLookProfile(key) end,
            "Puts the look's latest colours, bars, borders and corners back on its profile. Your layout, sizes and everything else stay as you left them."
            .. (ns.CanLive() and " It shows at once: keep it or undo it in the bar at the top of the screen." or "")) or nil)
    local looks, lookOrder = Looks()
    p.Header("EVERYTHING")
    p.Dual(Toggle("Show ornaments", DB, "enabled", "Off hides everything this addon draws. Textures you chose in EllesmereUI stay."),
        Dropdown("Look", looks, lookOrder, function() return ns.db.theme end, UseLook,
            "The same as the cards above. /zodeui look switches to the next one."))
end

---------------------------------------------------------------------------
-- Tune: the look's corners, outline, outline colour and bar a little different on this profile (Profile.lua, ApplyTune). Each change
-- shows at once, on trial in the bar; a slider a moment after it stops.
---------------------------------------------------------------------------

local function TuneLabel()
    local t, parts = ns.db.tune, {}
    if t.corner then parts[#parts + 1] = "corners " .. t.corner end
    if t.border then parts[#parts + 1] = "outline " .. t.border .. " px" end
    if t.color then parts[#parts + 1] = (ns.TUNE_COLORS[t.color] or {}).name or t.color end
    if t.bar then parts[#parts + 1] = t.bar:gsub("^sm:", "") end
    return ns.Theme().name .. " tuned" .. (#parts > 0 and (": " .. table.concat(parts, ", ")) or "")
end
local tuning
local function TuneLater()
    if tuning then return end
    tuning = true
    C_Timer.After(0.3, function()
        tuning = nil
        ns.UseTune(TuneLabel())
    end)
end
-- A tuning value: on trial at once (sliders a moment later). The settings from before go in the preview first. An EUI that
-- takes nothing live gets it at the next Reapply look.
local function SetTune(field, v, later)
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not ns.CanLive() then ns.db.tune[field] = v return Refresh() end
    local want = {}
    for k, folder in pairs(ns.TUNE_FOLDERS) do
        if ns.db.tune.where[k] ~= false then want[folder] = true end
    end
    if next(want) and not ns.LiveStart(want) then return end
    ns.db.tune[field] = v
    if later then TuneLater() else ns.UseTune(TuneLabel()) Refresh() end
end
local function NoLive() return not ns.CanLive() end
local LIVE_TIP = "This option needs an EllesmereUI that takes changes live."

-- The bar textures of every look, by their names in EllesmereUI.
local function Bars()
    local values, order = { look = "The look's own" }, { "look" }
    for _, k in ipairs(LookKeys()) do
        for name in pairs(ns.themes[k].bars or {}) do
            local v = "sm:" .. name
            if not values[v] then values[v], order[#order + 1] = name, v end
        end
    end
    return values, order
end

function PAGES.Tune(p)
    local theme = ns.Theme()
    local look = theme.profile or {}
    local soft = look.soft or {}
    p.Header(theme.name:upper() .. " ON THIS PROFILE")
    p.Dual(Half("slider", "Corner radius", { min = 0, max = 12, step = 1,
            tooltip = "How round the corners of the frames, the nameplates and the raid frames are. EllesmereUI rounds its own solid, glow and shadow outlines.",
            getValue = function() return ns.db.tune.corner or soft.frames or 0 end, setValue = function(v) SetTune("corner", v, true) end }),
        Half("slider", "Outline (px)", { min = 0, max = 4, step = 1,
            tooltip = "How thick the outline round the frames, the nameplates and the raid frames is.",
            getValue = function() return ns.db.tune.border or look.borderSize or 1 end, setValue = function(v) SetTune("border", v, true) end }))
    local colors, colorOrder = { look = "The look's own" }, { "look" }
    for _, k in ipairs(ns.TUNE_COLOR_ORDER) do colors[k], colorOrder[#colorOrder + 1] = ns.TUNE_COLORS[k].name, k end
    local bars, barOrder = Bars()
    p.Dual(Dropdown("Outline colour", colors, colorOrder, function() return ns.db.tune.color or "look" end,
            function(v) SetTune("color", v ~= "look" and v or nil) end, "The outline's colour. Its see-through stays as the look has it."),
        Dropdown("Bar texture", bars, barOrder, function() return ns.db.tune.bar or "look" end,
            function(v) SetTune("bar", v ~= "look" and v or nil) end, "The health bars' texture, every look's to choose from."))
    p.Header("WHERE")
    local function Where(text, key)
        return Half("toggle", text, { tooltip = "The tuning on these. Off: they stay as they are.",
            getValue = function() return ns.db.tune.where[key] ~= false end,
            setValue = function(v) ns.db.tune.where[key] = v and true or false Refresh() end })
    end
    p.Dual(Where("Unit frames", "uf"), Where("Nameplates", "plates"))
    p.Dual(Where("Raid and party frames", "raid"), Blank())
    p.Header("BACK")
    local key, have = ns.db.theme, ns.OurProfile(ns.db.theme)
    p.Dual(Button("The look as it came", "Reset", function()
            local t = ns.db.tune
            t.corner, t.border, t.color, t.bar = nil, nil, nil, nil
            if have and EUI().GetActiveProfileName() == have then ns.UpdateLookProfile(key) end
            Rebuild()
        end, have and "Forgets the tuning and puts the look's own colours, bars and borders back on its profile, on trial in the bar."
            or "Forgets the tuning. The frames keep what is on them until the look is put on again (Look, Reapply look)."),
        Half("label", "The tuning stays with this profile and goes on again with Reapply look."))
end

-- The presets of the look in use. Ashen Light's are its painted styles, grouped as in the list they came in; the others have
-- their own defaults and a line for every frame.
local GROUPS = { PRESETS = "Start from", CLASSES = "Class", FACTIONS = "Faction", STYLES = "Style", HEROES = "Hero" }
local lastPick = {}

local function Groups()
    local groups, current = {}, nil
    for i, preset in ipairs(PRESETS) do
        if preset.header then current = preset.header end
        if current ~= "LOOKS" then
            local g = groups[current]
            if not g then
                g = { values = { pick = "Choose..." }, order = { "pick" } }
                groups[current] = g
            end
            g.values[tostring(i)] = preset[1]
            g.order[#g.order + 1] = tostring(i)
        end
    end
    return groups
end

local function UsePreset(i)
    ns.UsePreset(i)
    Rebuild()
end

-- A look's own defaults: its preset under LOOKS, or one made from its sizes.
local function LookDefaults(key)
    for i, preset in ipairs(PRESETS) do
        if preset.defaults and preset[2].theme == key then return function() UsePreset(i) end end
    end
    return function()
        ns.UseTheme(key)
        local theme = ns.themes[key]
        ns.db.enabled, ns.db.style = true, theme.defaultStyle or "none"
        for unit in pairs(ns.db.styles) do ns.db.styles[unit] = "same" end
        for k, v in pairs(theme.sizes or {}) do
            if type(v) == "table" then for k2, v2 in pairs(v) do ns.db[k][k2] = v2 end else ns.db[k] = v end
        end
        ns.Apply()
        Rebuild()
    end
end

function PAGES.Presets(p)
    local theme, key = ns.Theme(), ns.db.theme
    if key == "ashen" then
        local groups = Groups()
        local function Pick(header)
            local g = groups[header]
            return Dropdown(GROUPS[header], g.values, g.order, function() return lastPick[header] or "pick" end, function(v)
                if v == "pick" then return end
                lastPick[header] = v
                UsePreset(tonumber(v))
            end)
        end
        p.Header("START FROM")
        p.Dual(Pick("PRESETS"), Toggle("Slim frames", DB, "slim", "The painted styles in a thinner edition. Small frames and the party always have it."))
        p.Header("PAINTED STYLES")
        p.Dual(Pick("CLASSES"), Pick("FACTIONS"))
        p.Dual(Pick("STYLES"), Pick("HEROES"))
    else
        local lines, lineOrder = StyleList(NONE)
        p.Header(theme.name:upper())
        p.Dual(Button(theme.name .. "'s defaults", "Use them", LookDefaults(key), "Its line, sizes and portraits as they came. The look stays."),
            Dropdown("One line on every frame", lines, lineOrder,
                function() return ns.db.style end, function(v) SetStyles(v, {}) end, "The same style on all frames. Each frame's own is under Unit frames."))
    end
    p.Header("LOOK PRESETS")
    local looks = {}
    for i, preset in ipairs(PRESETS) do
        if preset[2].theme and ns.themes[preset[2].theme] then
            looks[#looks + 1] = Button(preset[1], "Use it", function() UsePreset(i) end,
                "The look and its line, sizes and portraits as chosen for it. In the profile in use; the look's own profile is under Look.")
        end
    end
    p.Pairs(looks)
    p.Header("OTHER LOOKS")
    local others = {}
    for _, k in ipairs(LookKeys()) do
        if k ~= key then others[#others + 1] = Button(ns.themes[k].name, "Switch to it", function() UseLook(k) end, BLURB[k] or ns.themes[k].blurb) end
    end
    p.Pairs(others)
    -- Your own EllesmereUI profiles (not those ZodUI made for a look): a switch, as EllesmereUI's own list does
    local active = EUI().GetActiveProfileName and EUI().GetActiveProfileName()
    local mine = {}
    for _, name in ipairs(ns.ProfileNames(true)) do
        mine[#mine + 1] = name == active and Half("label", name .. " (in use)")
            or Button(name, "Switch to it", function() ns.SwitchTo(name) Rebuild() end,
                "Your EllesmereUI profile, as it is. ZodUI's settings follow it: each profile keeps its own.")
    end
    if #mine > 0 then
        p.Header("MY ELLESMEREUI PROFILES")
        p.Pairs(mine)
    end
end

---------------------------------------------------------------------------
-- Unit frames
---------------------------------------------------------------------------

function PAGES.Frames(p)
    p.Header("STYLE ON EACH FRAME")
    p.Dual(Button("My class, enemies red", "Use", function() SetStyles("myclass", { target = "who", focus = "who", boss = "crimson" }) end,
            "Your class's style on your frame, a player's class or red for an enemy on target and focus, red on bosses.", Off, OFF_TIP),
        Button("One style everywhere", "Use", function() SetStyles(nil, {}) end, "Every frame takes the style of yours.", Off, OFF_TIP))
    local values, order = StyleList(NONE, MINE)
    local list = { Setting("Your frame", DB, "style", values, order, nil, Off, OFF_TIP) }
    for _, u in ipairs(ns.UNITS) do
        if u[1] ~= "player" then
            local values, order
            if u[1] == "target" or u[1] == "focus" then -- a player's class, red for an enemy, gold for the rest
                values, order = StyleList(SAME, WHO, NONE, MINE)
            else
                values, order = StyleList(SAME, NONE, MINE)
            end
            list[#list + 1] = Setting(u[2], Styles, u[1], values, order, nil, Off, OFF_TIP)
        end
    end
    p.Pairs(list)
    p.Header("WHICH FRAMES")
    list = {}
    for _, u in ipairs(ns.UNITS) do list[#list + 1] = Toggle(u[2], Units, u[1], nil, Off, OFF_TIP) end
    list[#list + 1] = Toggle("Cast bars", DB, "castbars", "A thin frame on the cast bars of the frames above.", Off, OFF_TIP)
    if ns.themes.enamel then
        list[#list + 1] = Toggle("Shadows", DB, "shadows",
            "A soft shadow under the player's, the target's, the focus's and each party member's frame, as if each were a raised tile. Enamel only.",
            function() return Off() or ns.db.theme ~= "enamel" end, "This option is for Enamel only.")
    end
    p.Pairs(list)
    p.Header("SIZE AND FINISH")
    p.Dual(Slider("Ornament size", DB, "size", 8, 48, 1, nil, Off, OFF_TIP), Slider("On small frames", DB, "smallSize", 6, 28, 1, nil, Off, OFF_TIP))
    p.Dual(Slider("Gap to the frame", DB, "outset", 0, 20, 1, "How far outside the frame the ornament sits.", Off, OFF_TIP),
        Slider("Opacity (%)", DB, "alpha", 10, 100, 5, nil, Off, OFF_TIP))
    p.Dual(Half("colorpicker", "Tint", { tooltip = "Colours the ornaments and the suite.", disabled = Off, disabledTooltip = OFF_TIP,
            getValue = function() return ns.db.tint.r, ns.db.tint.g, ns.db.tint.b end,
            setValue = function(r, g, b)
                ns.db.tint = { r = r, g = g, b = b }
                ns.Apply()
            end }),
        Toggle("Moving light", DB, "shine", "A glint that runs along the frame and round the portrait now and then.", Off, OFF_TIP))
    p.Dual(Toggle("Class colour", DB, "classColor", "A style made for it (Prism, Class glow, Class line) takes your class colour.", Off, OFF_TIP),
        Toggle("Slim frames", DB, "slim", "The painted styles in a thinner edition. Small frames and the party always have it.", Either(Off, NoSlim),
            "This option is for the painted styles of Ashen Light only."))
end

function PAGES.Portraits(p)
    local off = Either(Off, NoPortraits)
    local function Tip() return Off() and OFF_TIP or "This option is not in " .. ns.Theme().name .. ": it has no portraits." end
    local tip = Tip -- EUI takes a string or a function for the disabled tooltip
    p.Header("PORTRAITS")
    p.Dual(Toggle("Player portrait", Portraits, "player", "A portrait of its own beside the frame. EllesmereUI's portrait is not changed.", off, tip),
        Toggle("Target portrait", Portraits, "target", nil, off, tip))
    p.Dual(Toggle("Focus portrait", Portraits, "focus", nil, off, tip),
        Toggle("Follow the frame's height", DB, "portraitFit", "A taller frame gets a larger portrait. The target's is as large as yours.", off, tip))
    p.Header("SIZE")
    p.Dual(Slider("Portrait size", DB, "portraitSize", 24, 140, 1, nil, off, tip),
        Slider("Overlap with the frame", DB, "portraitX", -60, 80, 1, "How far the portrait reaches in over the frame.", off, tip))
    p.Dual(Slider("Height offset", DB, "portraitY", -60, 60, 1, nil, off, tip))
    p.Header("MOVE EACH PORTRAIT")
    for _, u in ipairs({ { "player", "Player" }, { "target", "Target" }, { "focus", "Focus" } }) do
        local function Move() return ns.db.portraitMove[u[1]] end
        local function Hidden() return off() or not ns.db.portraits[u[1]] end
        local function Why() return off() and Tip() or "This option needs the " .. u[2]:lower() .. " portrait on." end
        p.Dual(Slider(u[2] .. ": left, right", Move, "x", -400, 400, 1, nil, Hidden, Why),
            Slider(u[2] .. ": down, up", Move, "y", -400, 400, 1, nil, Hidden, Why))
    end
end

---------------------------------------------------------------------------
-- Suite
---------------------------------------------------------------------------

function PAGES.Suite(p)
    local setByLook = function() return SuiteOff() or ns.Theme().metal ~= nil end
    local function MetalWhy() return SuiteOff() and SUITE_TIP or "This option is set by " .. ns.Theme().name .. ": it has lines of its own." end
    local function GemWhy() return SuiteOff() and SUITE_TIP or "This option is not for these lines: they have no gems." end
    p.Header("THE WHOLE SCREEN")
    p.Dual(Toggle("Show the suite", Suite, "on", "Painted metal round your action bars, minimap, chat and more.", Off, OFF_TIP),
        Toggle("Only in its profile", Suite, "only", "The suite is hidden in your other EllesmereUI profiles.", SuiteOff, SUITE_TIP))
    local values, order = Choices(ns.METALS)
    local gems, gemOrder = Choices(ns.GEMS)
    p.Dual(Setting("Metal", Suite, "metal", values, order, nil, setByLook, MetalWhy),
        Setting("Gems", Suite, "gem", gems, gemOrder, nil, Either(SuiteOff, NoGems), GemWhy))
    local have = ns.OurProfile("suite")
    p.Dual(Button(have and ("Profile \"" .. have .. "\"") or ("A " .. ns.SUITE_PROFILE .. " profile"), have and "Switch to it" or "Make one",
        function() SwitchOrMake("suite", ns.ImportSuiteProfile) end,
        "A copy of your EllesmereUI profile with room for the metal: bars, chat, minimap and meters come in from the screen's edge. The profile you have is not changed."))
    p.Header("WHERE")
    local list = {}
    for _, s in ipairs(ns.SUITE) do list[#list + 1] = Toggle(s[2], Suite, s[1], s[3], SuiteOff, SUITE_TIP) end
    list[#list + 1] = Toggle("Slim action bars", Suite, "slimBars", "A thin frame round your action bars instead of the wings.", Either(SuiteOff, NoWings),
        function() return SuiteOff() and SUITE_TIP or "This option is not for these lines: they have no wings, so the action bars always get a thin frame." end)
    p.Pairs(list)
end

function PAGES.Sizes(p)
    p.Header("SIZES")
    p.Dual(Slider("Wings (% of the bars' height)", Suite, "wing", 100, 300, 5, nil, Either(SuiteOff, NoWings),
            function() return SuiteOff() and SUITE_TIP or "This option is not for these lines: they have no wings." end),
        Slider("Corners", Suite, "size", 24, 128, 2, nil, SuiteOff, SUITE_TIP))
    p.Dual(Slider("Height of the chat tabs", Suite, "chatTabs", 0, 40, 1, nil, SuiteOff, SUITE_TIP),
        Slider("Room above the raid", Suite, "raidTop", 0, 40, 1, nil, SuiteOff, SUITE_TIP))
end

---------------------------------------------------------------------------
-- Effects
---------------------------------------------------------------------------

function PAGES.Effects(p)
    p.Header("WHEN")
    p.Dual(Toggle("Calm while solo", DB, "calm", "Alone, no light for combat or aggro. A pet is not a group.", Off, OFF_TIP),
        Half("button", "Show every effect", { onClick = ns.ShowEffects, tooltip = "Plays each effect on your frames once. /zodeui effects does the same." }))
    p.Header("EFFECTS")
    local list = {}
    for _, e in ipairs(ns.EFFECTS) do list[#list + 1] = Toggle(e[2], Effects, e[1], e[3], Off, OFF_TIP) end
    p.Pairs(list)
end

---------------------------------------------------------------------------
-- Nameplates: the gallery (Plates.lua). A card for each style with a small plate drawn in it; a click puts the style on the
-- profile in use (EllesmereUI asks to confirm, then to reload).
---------------------------------------------------------------------------

local PLATE_H = 118

-- Where a text sits on the small plate: its point on the bar, and how it is aligned.
local AT = {
    top = { "BOTTOM", "TOP", 0, 3 }, topleft = { "BOTTOMLEFT", "TOPLEFT", 0, 3 }, left = { "LEFT", "LEFT", 4, 0 },
    center = { "CENTER", "CENTER", 0, 0 }, right = { "RIGHT", "RIGHT", -4, 0 }, bottomright = { "TOPRIGHT", "BOTTOMRIGHT", 0, -2 },
}

local function PlateText(c, bar, where, text, r, g, b)
    local at = AT[where]
    if not at then return end
    local fs = Font(c, 11, r or 1, g or 1, b or 1, 1)
    fs:SetPoint(at[1], bar, at[2], at[3], at[4])
    fs:SetText(text)
    return fs
end

local function PlateCard(parent, key, x, y, w)
    local style, active = ns.PLATES[key], ns.db.plates.style == key
    local v = style.preview
    local c = CreateFrame("Button", nil, parent)
    c:SetSize(w, PLATE_H)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    c.bg = c:CreateTexture(nil, "BACKGROUND")
    c.bg:SetAllPoints(c)
    c.bg:SetColorTexture(0, 0, 0, active and 0.35 or 0.22)
    local PP = EllesmereUI.PanelPP
    local ar, ag, ab = Accent()
    if PP and PP.CreateBorder then
        PP.CreateBorder(c, active and ar or 1, active and ag or 1, active and ab or 1, active and 0.9 or 0.12)
    end
    -- The small plate: its ground, the health in it, the texts where the style puts them
    local bw, bh = math.min(w - 40, math.floor((w - 70) * (v.w or 1))), math.min(v.h or 17, 24)
    local bar = CreateFrame("Frame", nil, c)
    bar:SetSize(bw, bh)
    bar:SetPoint("TOP", c, "TOP", 0, -30)
    bar.back = bar:CreateTexture(nil, "ARTWORK")
    bar.back:SetAllPoints(bar)
    bar.back:SetColorTexture(v.bg.r, v.bg.g, v.bg.b, 1)
    bar.fill = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    bar.fill:SetPoint("TOPLEFT")
    bar.fill:SetSize(bw * 0.64, bh)
    bar.fill:SetColorTexture(v.fill.r, v.fill.g, v.fill.b, 1)
    -- the level: where the style has it, or in front of the name when "Show the level" puts it there
    local combo = v.level == v.name or (not v.level and ns.db.plates.level)
    PlateText(c, bar, v.name, combo and "60 | Mob" or "Mob")
    if v.level and v.level ~= v.name then PlateText(c, bar, v.level, "60", 1, 0.82, 0) end
    if v.health then PlateText(c, bar, v.health, v.health == "center" and "4 210" or "64%") end
    if v.arrows then
        local l, r = Font(c, 14, 1, 1, 1, 1), Font(c, 14, 1, 1, 1, 1)
        l:SetPoint("RIGHT", bar, "LEFT", -4, 0) l:SetText(">")
        r:SetPoint("LEFT", bar, "RIGHT", 4, 0) r:SetText("<")
    end
    c.name = Font(c, 14, 1, 1, 1, 1)
    c.name:SetPoint("TOPLEFT", c, "TOPLEFT", 12, -66)
    c.name:SetText(style.name)
    c.blurb = Font(c, 11, 1, 1, 1, 0.53)
    c.blurb:SetPoint("TOPLEFT", c.name, "BOTTOMLEFT", 0, -4)
    c.blurb:SetPoint("RIGHT", c, "RIGHT", -12, 0)
    c.blurb:SetJustifyH("LEFT")
    c.blurb:SetText(style.blurb)
    if active then
        c.used = Font(c, 11, ar, ag, ab, 1)
        c.used:SetPoint("TOPRIGHT", c, "TOPRIGHT", -10, -8)
        c.used:SetText(IN_USE)
    end
    CardStates(c, active, function()
        GameTooltip:SetText(style.name, 1, 1, 1)
        GameTooltip:AddLine(style.from, 1, 1, 1, true)
        GameTooltip:AddLine(active and "In use. A click puts it on again."
            or ns.CanLive() and "A click puts it on at once. Keep it or undo it in the bar at the top of the screen."
            or "A click puts it on this profile. EllesmereUI asks to confirm, then to reload.", 0.7, 0.7, 0.7, true)
    end, function() ns.UsePlates(key) end)
    return c
end

local function PlateCards(p)
    if EUI().IsSearchPrebuild and EUI().IsSearchPrebuild() then return end
    local keys = ns.PlateKeys()
    local parent = p.Parent()
    local pad = EllesmereUI.CONTENT_PAD or PAD
    local total = (parent:GetWidth() or 0) - pad * 2
    if total < 300 then total = 900 end
    local perRow = total >= 860 and 4 or 3
    local w = math.floor((total - CARD_GAP * (perRow - 1)) / perRow)
    local y0 = p.Y() - 6
    for i, key in ipairs(keys) do
        local col, line = (i - 1) % perRow, math.floor((i - 1) / perRow)
        PlateCard(parent, key, pad + col * (w + CARD_GAP), y0 - line * (PLATE_H + CARD_GAP), w)
    end
    p.Space(6 + math.ceil(#keys / perRow) * (PLATE_H + CARD_GAP))
end

-- The slider's last value, put on a moment after it stops moving: every step drawn again would be every step at once.
local sizing
local function SizeLater()
    if sizing then return end
    sizing = true
    C_Timer.After(0.3, function()
        sizing = nil
        ns.UsePlates()
    end)
end

function PAGES.Nameplates(p)
    local name = EUI().GetActiveProfileName and EUI().GetActiveProfileName() or "this profile"
    local live = ns.CanLive()
    -- Live: each choice shows at once (kept or undone in the bar at the top of the screen); else they wait for the button.
    local function Choose(field, v)
        if not live then ns.db.plates[field] = v return Refresh() end
        if field == "scale" then
            if InCombatLockdown() then return end
            local started = ns.LiveStart({ EllesmereUINameplates = true }) -- the size from before goes in the preview
            if started then ns.db.plates.scale = v SizeLater() end
            return
        end
        ns.UsePlates(nil, function() ns.db.plates[field] = v end)
        Refresh()
    end
    local after = live and " Shows at once." or ""
    p.Header("ON EVERY STYLE")
    p.Dual(Half("toggle", "Show the level", { tooltip = "The level in front of the name, in its difficulty colour, where a style shows none. Also on every look's profile." .. after,
            getValue = function() return ns.db.plates.level end, setValue = function(v) Choose("level", v and true or false) end }),
        Half("toggle", "Elite and rare marks", { tooltip = "The elite and rare marks beside the plate. Also on every look's profile." .. after,
            getValue = function() return ns.db.plates.elite end, setValue = function(v) Choose("elite", v and true or false) end }))
    p.Dual(Half("slider", "Size (%)", { min = 50, max = 150, step = 5,
            tooltip = "Every enemy nameplate larger or smaller, whatever the style: the bar, the cast bar, the texts, the auras and the icons. 80 for four fifths. Also on every look's profile."
                .. (live and " Shows a moment after you let go." or " Put on with the button beside it."),
            getValue = function() return ns.db.plates.scale end, setValue = function(v) Choose("scale", v) end }),
        live and Blank() or Button("These on \"" .. name .. "\"", "Put them on", function() ns.UsePlates() end,
        "The style in use again, with the level, the marks and the size as set here. EllesmereUI asks to confirm, then to reload."))
    p.Header("CHOOSE NAMEPLATES")
    PlateCards(p)
    p.Header("YOUR OWN")
    p.Dual(Button("The nameplates \"" .. name .. "\" has now", "Save as a style",
            function() ns.AskName("Save these nameplates as a style called:", "My nameplates", function(text)
                local key, why = ns.SaveMyPlates(text)
                if not key then return ns.Print("not saved: " .. why .. ".") end
                ns.Print("saved as \"" .. ns.PLATES[key].name .. "\": its card is last in the gallery.")
                Rebuild()
            end) end,
            "Whatever you have set on the nameplates in EllesmereUI becomes a card here, on every profile. Its size now is its 100%.",
            NoLive, LIVE_TIP),
        Blank())
    local mine = {}
    for _, key in ipairs(ns.PlateKeys()) do
        local style = ns.PLATES[key]
        if style.mine then
            mine[#mine + 1] = DeleteButton(style.name, key, function() ns.DeleteMyPlates(key) end,
                style.from .. ". Deleting it leaves the nameplates in game as they are.")
        end
    end
    p.Pairs(mine)
end

---------------------------------------------------------------------------
-- Situations (Situations.lua): a profile and nameplates for each kind of place
---------------------------------------------------------------------------

-- A name typed in a small window, then fn(name).
StaticPopupDialogs["ZODUI_ELLESMERE_NAME"] = {
    text = "%s", button1 = ACCEPT or "Save", button2 = CANCEL or "Cancel", hasEditBox = true, maxLetters = 40,
    OnShow = function(self, data)
        local box = self.GetEditBox and self:GetEditBox() or self.editBox or self.EditBox
        if box then box:SetText(data and data.default or "") box:HighlightText() end
    end,
    OnAccept = function(self, data)
        local box = self.GetEditBox and self:GetEditBox() or self.editBox or self.EditBox
        if box and data then data.fn(box:GetText()) end
    end,
    EditBoxOnEnterPressed = function(box)
        local popup = box:GetParent()
        local data = popup and popup.data
        if data then data.fn(box:GetText()) end
        if popup then popup:Hide() end
    end,
    EditBoxOnEscapePressed = function(box) local popup = box:GetParent() if popup then popup:Hide() end end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
function ns.AskName(text, default, fn)
    StaticPopup_Show("ZODUI_ELLESMERE_NAME", text, nil, { default = default, fn = fn })
end

local function SituationsOff() return not ns.db.situations.on end
local SITUATIONS_TIP = "This option needs the rules on: Situations, Switch by where I am."

function PAGES.Situations(p)
    local s = ns.db.situations
    p.Header("BY WHERE I AM")
    p.Dual(Half("toggle", "Switch by where I am", { tooltip = "When you come into another kind of place, its profile and nameplates below go on. Never in a fight: then once it is over.",
            getValue = function() return s.on end,
            setValue = function(v) s.on = v and true or false if s.on then ns.CheckSituation(true) end Refresh() end }),
        Half("toggle", "Say so in the chat", { tooltip = "A line in the chat when a rule switches something.", disabled = SituationsOff,
            disabledTooltip = SITUATIONS_TIP, getValue = function() return s.tell end, setValue = function(v) s.tell = v and true or false end }))
    local profiles, profileOrder = { keep = "Leave as it is" }, { "keep" }
    for _, n in ipairs(ns.ProfileNames()) do profiles[n], profileOrder[#profileOrder + 1] = n, n end
    local plates, plateOrder = { keep = "Leave as they are" }, { "keep" }
    for _, k in ipairs(ns.PlateKeys()) do plates[k], plateOrder[#plateOrder + 1] = ns.PLATES[k].name, k end
    local here = ns.Situation()
    for _, kind in ipairs(ns.SITUATIONS) do
        local rule = s.rules[kind[1]]
        p.Header(kind[2]:upper() .. (kind[1] == here and " (YOU ARE HERE)" or ""))
        p.Dual(Dropdown("Profile", profiles, profileOrder, function() return profiles[rule.profile] and rule.profile or "keep" end,
                function(v) rule.profile = v if kind[1] == here then ns.CheckSituation(true) end Refresh() end,
                "The EllesmereUI profile here. ZodUI's look follows it, as when you switch by hand.", SituationsOff, SITUATIONS_TIP),
            Dropdown("Nameplates", plates, plateOrder, function() return plates[rule.plates] and rule.plates or "keep" end,
                function(v) rule.plates = v if kind[1] == here then ns.CheckSituation(true) end Refresh() end,
                "The nameplate style here, from the gallery, with your level, marks and size.", Either(SituationsOff, NoLive), SITUATIONS_TIP))
    end
end

---------------------------------------------------------------------------
-- Snapshots (Snapshots.lua): single modules saved and put back
---------------------------------------------------------------------------

function PAGES.Snapshots(p)
    p.Header("TAKE A SNAPSHOT OF")
    local which = {}
    for _, k in ipairs(ns.SNAP_KINDS) do
        which[#which + 1] = Half("toggle", k[3], { tooltip = "Its settings go in the next snapshot.",
            getValue = function() return ns.db.snapWhich[k[1]] and true or false end,
            setValue = function(v) ns.db.snapWhich[k[1]] = v and true or false end })
    end
    which[#which + 1] = Button("Of this profile, now", "Save",
        function() ns.AskName("Call the snapshot:", date("%d %b %H:%M"), function(text)
            local ok, why = ns.SaveSnapshot(text)
            if not ok then return ns.Print("no snapshot: " .. why .. ".") end
            Rebuild()
        end) end, "The chosen modules' settings as they are now. Kept for every profile.", NoLive, LIVE_TIP)
    p.Pairs(which)
    p.Header("SAVED")
    if #ns.db.snapshots == 0 then
        p.Dual(Half("label", "No snapshots yet."), Blank())
        return
    end
    for i, snap in ipairs(ns.db.snapshots) do
        p.Dual(Button(snap.name .. "  |cff888888" .. table.concat(ns.SnapKinds(snap.addons), ", ") .. ", " .. date("%d %b %H:%M", snap.at or 0)
                .. ", " .. tostring(snap.profile) .. "|r", "Put back", function() ns.RestoreSnapshot(i) end,
                "Back on the profile in use, at once: keep it or undo it in the bar at the top of the screen. The other modules stay.", NoLive, LIVE_TIP),
            DeleteButton("", snap, function() ns.DeleteSnapshot(i) end))
    end
end

---------------------------------------------------------------------------
-- Registration
---------------------------------------------------------------------------

ns.MODULES = {
    { key = "Look", title = "Look", pages = { "Look", "Tune", "Presets" },
        description = "Which look ZodUI paints, its presets and its own EllesmereUI profile." },
    { key = "Frames", title = "Unit frames", pages = { "Frames", "Portraits" },
        description = "The ornament on each frame, which frames get one, and the portraits." },
    { key = "Suite", title = "Suite", pages = { "Suite", "Sizes" },
        description = "Metal or lines round the rest of the screen: action bars, minimap, chat, meters, raid." },
    { key = "Effects", title = "Effects", pages = { "Effects" },
        description = "Light that tells you something: low health, aggro, a target nearly dead." },
    { key = "Plates", title = "Nameplates", pages = { "Nameplates" },
        description = "A style for EllesmereUI's nameplates, apart from the look: your old profiles and others' from Plater." },
    { key = "Situations", title = "Situations", pages = { "Situations" },
        description = "A profile and nameplates for each kind of place: dungeon, raid, battleground, the world." },
    { key = "Snapshots", title = "Snapshots", pages = { "Snapshots" },
        description = "Unit frames, raid frames or nameplates saved apart, to put back later without the rest." },
}

function ns.RegisterOptions()
    local E = ns.EUI
    if not (E and E.RegisterPlugin) then return end
    local function Build(name, parent, y)
        local rows = Rows(parent, y)
        PAGES[name](rows)
        -- getHeaderBuilder only serves a page that is shown again; the page itself sets its first header.
        if E.SetContentHeader and not (E.IsSearchPrebuild and E.IsSearchPrebuild()) then
            E:SetContentHeader(BuildHeader)
        end
        return rows.Height()
    end
    local function Header()
        if E.IsSearchPrebuild and E.IsSearchPrebuild() then return nil end
        return BuildHeader
    end
    local function Reset()
        ns.Reset()
        Rebuild()
    end
    local modules = {}
    for i, m in ipairs(ns.MODULES) do
        modules[i] = { key = m.key, title = m.title, description = m.description, pages = m.pages,
            buildPage = Build, getHeaderBuilder = Header, onPageCacheRestore = ns.RefreshPreviews, onReset = Reset }
    end
    E.RegisterPlugin(ADDON, { label = "ZodUI", modules = modules })
end
