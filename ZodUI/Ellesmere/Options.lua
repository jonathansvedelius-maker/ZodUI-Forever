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
local HALO = { theme = "halo", enabled = true, style = "glow", size = 12, outset = 4, alpha = 100, portraitSize = 50, portraitX = -2, portraitY = 0,
    portraits = { player = true, target = true }, styles = { target = "who", focus = "who", boss = "crimson" }, suite = { gem = "class" } }

local PRESETS = {
    { header = "LOOKS", "Halo: thin glowing lines", HALO },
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

local function Mock(parent, name, r, g, b, unit)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(200, 34)
    f.unit = unit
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
    local b, t = theme.colors.back, theme.colors.text
    f.back:SetColorTexture(b[1], b[2], b[3], 0.95)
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

local function PaintPreview(p)
    PaintMock(p.player, "LEFT")
    PaintMock(p.target, "RIGHT")
    if ns.db.enabled and ns.db.suite.on then ns.PaintPiece(p.pendant, 56) else p.pendant:Hide() end
end

function ns.RefreshPreviews()
    for p in pairs(previews) do
        if p:IsVisible() then PaintPreview(p) end
    end
end

local HEADER_H = 120
local function BuildHeader(header, width)
    local p = CreateFrame("Frame", nil, header)
    p:SetPoint("TOPLEFT")
    p:SetSize(width, HEADER_H)
    p:SetClipsChildren(true) -- a large portrait stays inside
    p.player = Mock(p, "You", 0.25, 0.70, 0.25, "player")
    p.player:SetPoint("RIGHT", p, "CENTER", -40, 0)
    p.target = Mock(p, "Target", 0.75, 0.18, 0.14, "target")
    p.target:SetPoint("LEFT", p, "CENTER", 40, 0)
    p.pendant = ns.NewPiece(p, "pendant") -- the suite's metal and gem
    p.pendant:SetPoint("CENTER")
    previews[p] = true
    p:SetScript("OnShow", PaintPreview)
    PaintPreview(p)
    return HEADER_H
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------

-- EUI's widgets as rows, one under the other.
local function Rows(parent, y)
    local W, rows = ns.EUI.Widgets, {}
    local function Add(method, text, ...)
        local _, h = W[method](W, parent, text, y, ...)
        y = y - (h or 0)
    end
    function rows.Header(text) Add("SectionHeader", text) end
    function rows.Button(text, fn) Add("WideButton", text, fn) end
    function rows.Toggle(text, get, key, tip) -- get() returns the table, which a reset replaces
        Add("Toggle", text, function() return get()[key] end, function(v)
            get()[key] = v and true or false
            ns.Apply()
        end, tip)
    end
    local function Value(key, from) -- from(): the table, if not the settings themselves
        from = from or function() return ns.db end
        return function() return from()[key] end, function(v)
            from()[key] = v
            ns.Apply()
        end
    end
    function rows.Slider(text, key, lo, hi, step, from)
        Add("Slider", text, lo, hi, step, Value(key, from))
    end
    function rows.Dropdown(text, key, values, order, from)
        local get, set = Value(key, from)
        Add("Dropdown", text, values, get, set, order)
    end
    function rows.Choice(text, values, order, get, set) Add("Dropdown", text, values, get, set, order) end
    function rows.Color(text)
        Add("ColorPicker", text, function() return ns.db.tint.r, ns.db.tint.g, ns.db.tint.b end, function(r, g, b)
            ns.db.tint = { r = r, g = g, b = b }
            ns.Apply()
        end)
    end
    function rows.Height() return math.abs(y) end
    return rows
end

local function DB() return ns.db end
local function Units() return ns.db.units end
local function Effects() return ns.db.effects end
local function Styles() return ns.db.styles end
local function Portraits() return ns.db.portraits end

local function Rebuild()
    if ns.EUI.RefreshPage then ns.EUI:RefreshPage(true) end
end

local PAGES = {}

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

local function SetStyles(main, styles)
    ns.db.style = main or ns.db.style
    for unit in pairs(ns.db.styles) do ns.db.styles[unit] = styles[unit] or "same" end
    ns.Apply()
    Rebuild()
end

function PAGES.Styles(p)
    p.Header("QUICK CHOICES")
    p.Button("My class for me, red for enemies", function() SetStyles("myclass", { target = "who", focus = "who", boss = "crimson" }) end)
    p.Button("The same style everywhere", function() SetStyles(nil, {}) end)
    p.Header("A STYLE FOR EACH FRAME")
    p.Dropdown("Your frame", "style", StyleList(NONE, MINE))
    for _, u in ipairs(ns.UNITS) do
        if u[1] ~= "player" then
            local values, order
            if u[1] == "target" or u[1] == "focus" then -- a player's class, red for an enemy, gold for the rest
                values, order = StyleList(SAME, WHO, NONE, MINE)
            else
                values, order = StyleList(SAME, NONE, MINE)
            end
            p.Dropdown(u[2], u[1], values, order, Styles)
        end
    end
end

local function Looks()
    local values, order = {}, {}
    for _, key in ipairs({ "ashen", "halo" }) do
        values[key], order[#order + 1] = ns.themes[key].name, key
    end
    return values, order
end

function PAGES.Ornaments(p)
    p.Header("LOOK")
    local values, order = Looks()
    p.Choice("Look", values, order, function() return ns.db.theme end, function(v)
        ns.UseTheme(v)
        ns.Apply()
        Rebuild()
    end)
    p.Header("GENERAL")
    p.Toggle("Show ornaments", DB, "enabled", "Off hides everything this addon draws. Textures you chose in EllesmereUI stay.")
    p.Slider("Opacity (%)", "alpha", 10, 100, 5)
    p.Color("Tint")
    p.Toggle("Moving light", DB, "shine", "A glint that runs along the frame and round the portrait now and then.")
    p.Toggle("Class colour", DB, "classColor", "The Prism style takes your class colour. The class styles have theirs painted.")
    p.Header("FRAMES")
    p.Dropdown("Frame style", "style", StyleList(NONE, MINE))
    p.Toggle("Slim frames", DB, "slim", "The painted styles in a thinner edition. Small frames and the party always have it.")
    p.Slider("Corner size", "size", 8, 48, 1)
    p.Slider("Corner size on small frames", "smallSize", 6, 28, 1)
    p.Slider("Distance from the frame", "outset", 0, 20, 1)
    for _, u in ipairs(ns.UNITS) do p.Toggle(u[2], Units, u[1]) end
    p.Toggle("Cast bars", DB, "castbars", "A thin frame on the cast bars of the frames above.")
    p.Header("PORTRAITS")
    p.Toggle("Player portrait", Portraits, "player", "A portrait of its own beside the frame. EllesmereUI's portrait is not changed.")
    p.Toggle("Target portrait", Portraits, "target")
    p.Toggle("Focus portrait", Portraits, "focus")
    p.Toggle("Follow the frame's height", DB, "portraitFit", "A taller frame gets a larger portrait. The target's is as large as yours.")
    p.Slider("Portrait size", "portraitSize", 24, 140, 1)
    p.Slider("Overlap with the frame", "portraitX", -60, 80, 1)
    p.Slider("Height offset", "portraitY", -60, 60, 1)
    p.Header("MOVE EACH PORTRAIT")
    for _, u in ipairs({ { "player", "Player" }, { "target", "Target" }, { "focus", "Focus" } }) do
        local function Move() return ns.db.portraitMove[u[1]] end
        p.Slider(u[2] .. " X (left, right)", "x", -400, 400, 1, Move)
        p.Slider(u[2] .. " Y (down, up)", "y", -400, 400, 1, Move)
    end
end

local function Suite() return ns.db.suite end

local function Choices(list)
    local values, order = {}, {}
    for i, c in ipairs(list) do values[c[1]], order[i] = c[2], c[1] end
    return values, order
end

function PAGES.Suite(p)
    p.Header("THE WHOLE SCREEN")
    p.Toggle("Show the suite", Suite, "on", "Painted metal round your action bars, minimap, chat and more.")
    local values, order = Choices(ns.METALS)
    p.Dropdown("Metal", "metal", values, order, Suite)
    values, order = Choices(ns.GEMS)
    p.Dropdown("Gems", "gem", values, order, Suite)
    p.Header("A PROFILE THAT FITS")
    local suite = ns.OurProfile("suite")
    p.Button(suite and "Switch to the " .. suite .. " profile" or "Make a " .. ns.SUITE_PROFILE .. " profile", function() ns.ImportSuiteProfile() end)
    p.Toggle("Only in that profile", Suite, "only", "The suite is hidden in your other EllesmereUI profiles.")
    p.Header("WHERE")
    for _, s in ipairs(ns.SUITE) do p.Toggle(s[2], Suite, s[1], s[3]) end
    p.Toggle("Slim action bars", Suite, "slimBars", "A thin frame round your action bars instead of the wings.")
    p.Header("SIZES")
    p.Slider("Wings (% of the bars' height)", "wing", 100, 300, 5, Suite)
    p.Slider("Corners", "size", 24, 128, 2, Suite)
    p.Slider("Height of the chat tabs", "chatTabs", 0, 40, 1, Suite)
    p.Slider("Room above the raid", "raidTop", 0, 40, 1, Suite)
end

function PAGES.Effects(p)
    p.Header("EFFECTS")
    p.Toggle("Calm while solo", DB, "calm", "Alone, no light for combat or aggro. A pet is not a group.")
    for _, e in ipairs(ns.EFFECTS) do p.Toggle(e[2], Effects, e[1], e[3]) end
    p.Header("TRY THEM")
    p.Button("Show every effect", ns.ShowEffects)
end

function PAGES.Presets(p)
    p.Toggle("Slim frames", DB, "slim", "The painted styles in a thinner edition.")
    for i, preset in ipairs(PRESETS) do
        if preset.header then p.Header(preset.header) end
        p.Button(preset[1], function()
            ns.UsePreset(i)
            Rebuild()
        end)
    end
    -- A profile of its own for each look. The first click makes it from the profile in use (EUI asks you to confirm it), under a
    -- name no profile has; after that the click switches to it. No profile is written over.
    p.Header("ELLESMEREUI PROFILES")
    for _, key in ipairs({ "ashen", "halo" }) do
        local name, have = ns.themes[key].name, ns.OurProfile(key)
        p.Button(have and "Switch to the " .. have .. " profile" or "Make " .. (name:match("^[AEIOU]") and "an " or "a ") .. name .. " profile",
            function() ns.UseLookProfile(key) end)
        if have then p.Button("Update the " .. have .. " profile's look", function() ns.UpdateLookProfile(key) end) end
    end
end

function ns.RegisterOptions()
    local EUI = ns.EUI
    if not (EUI and EUI.RegisterPlugin) then return end
    EUI.RegisterPlugin(ADDON, {
        label = "ZodUI Ellesmere Extension",
        modules = { {
            key = "Theme",
            title = "Ashen Light",
            description = "Ornaments for your unit frames. The bar and border textures are in EllesmereUI's own texture lists.",
            pages = { "Ornaments", "Suite", "Styles", "Effects", "Presets" },
            buildPage = function(name, parent, y)
                local rows = Rows(parent, y)
                PAGES[name](rows)
                -- getHeaderBuilder only serves a page that is shown again; the page itself sets its first header.
                if EUI.SetContentHeader and not (EUI.IsSearchPrebuild and EUI.IsSearchPrebuild()) then
                    EUI:SetContentHeader(BuildHeader)
                end
                return rows.Height()
            end,
            getHeaderBuilder = function()
                if EUI.IsSearchPrebuild and EUI.IsSearchPrebuild() then return nil end
                return BuildHeader
            end,
            onPageCacheRestore = ns.RefreshPreviews,
            onReset = function()
                ns.Reset()
                Rebuild()
            end,
        } },
    })
end
