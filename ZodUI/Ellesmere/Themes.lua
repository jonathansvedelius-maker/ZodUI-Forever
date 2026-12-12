local ADDON, ns = ...

-- Themes. One table describes a theme; every other file only asks ns.Theme().
--   media      ornament textures
--   styles     frame styles: kind "corners" (one corner, mirrored) or "edge" (a backdrop edge strip of eight pieces).
--              A style may bring its own ring, with its ringHole, ringScale and ringWidth. band: how much of the corner size
--              is metal, for the moving light. class: coloured as the player's class. slim: the same style, thinner
--   bars, borders   what SharedMedia lists, and so EUI too
--   profile    what a themed EUI profile uses

ns.themes = {}

function ns.AddTheme(key, theme)
    ns.themes[key] = theme
end

function ns.Theme()
    return ns.themes[ns.db and ns.db.theme] or ns.themes.ashen
end

-- The style for who `unit` is: a player's class, an enemy's red, else gold.
local function Who(unit)
    local known = ns.Known
    if not UnitExists(unit) then return "crimson" end
    if known(UnitIsPlayer(unit)) then
        local _, class = UnitClass(unit)
        class = known(class)
        return class and ns.Theme().styles[class:lower()] and class:lower() or "prism"
    end
    return known(UnitCanAttack("player", unit)) and "crimson" or "royal"
end
ns.Who = Who

-- The frame style of `unit` (a key of db.units; nil: the main one), or nil. slim: its thin one, if it has one,
-- whatever the settings say.
-- "myclass": the style whose key is the player's class; Prism takes the colour of any other class.
function ns.Style(slim, unit)
    local styles, key = ns.Theme().styles, unit and ns.db.styles[unit] or "same"
    if key == "same" then key = ns.db.style end
    if key == "who" then key = Who(unit) end
    local style = styles[key]
    if key == "myclass" then
        local _, class = UnitClass("player")
        style = class and styles[class:lower()] or styles.prism
    end
    return (slim or ns.db.slim) and style and style.slim or style
end

local M = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- A style cut from a painting by tools/painted.py: a frame and a ring that belong together.
-- board: which painting, for the rings differ. Hole and scale: see tools/painted.py.
local HOLE, SCALE = { 0.80, 0.76, 0.73, 0.73 }, { 1.34, 1.47, 1.505, 1.505 }
local SLIM_HOLE, SLIM_SCALE = { 0.88, 0.89, 0.87, 0.87 }, { 1.341, 1.393, 1.446, 1.446 }
local function Painted(name, file, board)
    board = board or 1
    local class = file == "Prism" or nil
    return { name = name, kind = "edge", file = M .. "Edge" .. file, ring = M .. "Ring" .. file, band = 0.55, ringWidth = 1,
        ringHole = HOLE[board], ringScale = SCALE[board], class = class,
        slim = { name = name, kind = "edge", file = M .. "SlimEdge" .. file, ring = M .. "SlimRing" .. file, band = 0.38, ringWidth = 1,
            ringHole = SLIM_HOLE[board], ringScale = SLIM_SCALE[board], class = class, thin = true } }
end

-- Its rings are painted by themselves (tools/rings.py); its frame is Crimson Regent's.
local function Scarlet()
    local s = Painted("Scarlet Hex", "Crimson")
    s.ring, s.ringHole, s.ringScale = M .. "RingScarlet", 0.75, 1.404
    s.slim.ring, s.slim.ringHole, s.slim.ringScale = M .. "SlimRingScarlet", 0.87, 1.43
    return s
end

-- The heroes: a ring of their own (tools/rings.py: Ring<Key>), full and slim alike, and another style's frame. Key, name, frame.
ns.HEROES = {
    { "runecore", "Runecore", "Crimson" }, { "vanguard", "Vanguard", "Mage" }, { "stormforge", "Stormforge", "Frozen" }, { "raven", "Raven", "Obsidian" }, { "eagle", "Golden Eagle", "Crimson" },
    { "verdant", "Verdant", "Hunter" }, { "violet", "Violet Orb", "Warlock" }, { "falcon", "Steel Falcon", "Horde" }, { "trickster", "Trickster", "Dragon" }, { "thunderbolt", "Thunderbolt", "Crimson" },
    { "frostshard", "Frostshard", "Frozen" }, { "magma", "Magma", "Ember" }, { "cosmos", "Cosmos", "Amethyst" }, { "dawn", "Dawnbringer", "Alliance" }, { "engine", "Emerald Engine", "Dragon" },
    { "ironclad", "Ironclad", "Horde" }, { "glacier", "Glacier", "Mage" }, { "seraph", "Seraph", "Ivory" }, { "abyss", "Abyss", "Ember" }, { "sorcerer", "Sorcerer", "Crimson" },
}

ns.AddTheme("ashen", {
    name = "Ashen Light",
    defaultStyle = "corners",
    sizes = { size = 28, outset = 6, portraitSize = 50 }, -- what switching to it sets
    media = { ring = M .. "Ring", mask = M .. "Mask", glint = M .. "Glint", ringGlint = M .. "RingGlint" },
    colors = { back = { 0.063, 0.075, 0.094 }, text = { 0.937, 0.886, 0.769 } },
    styles = {
        corners = { name = "Corners", kind = "corners", file = M .. "Corner" },
        slim = { name = "Slim frame", kind = "edge", file = M .. "EdgeSlim", band = 0.32 },
        ornate = { name = "Ornate frame", kind = "edge", file = M .. "EdgeOrnate", band = 0.35 },
        royal = Painted("Royal Gold", "Royal"),
        sunblade = Painted("Sunblade", "Sunblade"),
        ivory = Painted("Ivory Court", "Ivory"),
        obsidian = Painted("Obsidian", "Obsidian"),
        amethyst = Painted("Amethyst", "Amethyst"),
        crimson = Painted("Crimson Regent", "Crimson"),
        prism = Painted("Prism", "Prism", 2),
        frozen = Painted("Frozen Throne", "Frozen", 2),
        ember = Painted("Emberforge", "Ember", 2),
        void = Painted("Void", "Void", 2),
        moonwell = Painted("Moonwell", "Moonwell", 2),
        dragon = Painted("Dragonscale", "Dragon", 2),
        -- keys: the class tokens, for ns.Style
        warrior = Painted("Warrior", "Warrior", 3),
        paladin = Painted("Paladin", "Paladin", 3),
        hunter = Painted("Hunter", "Hunter", 3),
        rogue = Painted("Rogue", "Rogue", 3),
        priest = Painted("Priest", "Priest", 3),
        shaman = Painted("Shaman", "Shaman", 3),
        mage = Painted("Mage", "Mage", 4),
        warlock = Painted("Warlock", "Warlock", 4),
        druid = Painted("Druid", "Druid", 4),
        horde = Painted("Horde", "Horde", 4),
        alliance = Painted("Alliance", "Alliance", 4),
        legendary = Painted("Legendary", "Legendary", 4),
        scarlet = Scarlet(),
    },
    styleOrder = { "scarlet", "prism", "frozen", "ember", "void", "moonwell", "dragon", "royal", "sunblade", "ivory", "obsidian", "amethyst", "crimson",
        "warrior", "paladin", "hunter", "rogue", "priest", "shaman", "mage", "warlock", "druid",
        "horde", "alliance", "legendary", "corners", "slim", "ornate" },
    ringHole = 0.69, -- how much of the portrait's size the face fills
    ringWidth = 0.87, -- how wide the ring itself is, for the moving light
    ringScale = 1, -- the ring texture's size; more than 1 when something stands out from the ring
    bars = { ["Ashen Glass"] = M .. "BarGlass", ["Ashen Smooth"] = M .. "BarSmooth", ["Ashen Stone"] = M .. "BarStone",
        ["Ashen Liquid"] = M .. "BarLiquid", ["Ashen Silk"] = M .. "BarSilk", ["Ashen Crystal"] = M .. "BarCrystal" }, -- more below
    borders = { ["Ashen Light Slim"] = M .. "EdgeSlim", ["Ashen Light Ornate"] = M .. "EdgeOrnate" },
    previewBar = M .. "BarGlass",
    profile = { bar = "sm:Ashen Glass", everyBar = true, border = "sm:Ashen Light Slim", borderSize = 1, borderOffset = 3 },
})

for i, h in ipairs(ns.HEROES) do
    local s, theme = Painted(h[2], h[3]), ns.themes.ashen
    local ring = M .. "Ring" .. h[1]:gsub("^%l", string.upper)
    local hole = i <= 5 and 0.75 or 0.78 -- the first five are painted with a wider band
    s.ring, s.ringHole, s.ringScale = ring, hole, 1.4
    s.slim.ring, s.slim.ringHole, s.slim.ringScale = ring, hole, 1.4
    theme.styles[h[1]] = s
    table.insert(theme.styleOrder, 1 + i, h[1]) -- after Scarlet Hex
end

-- Those cut from a painting by tools/bars.py
for _, name in ipairs({ "Satin", "Gemstone", "Elixir", "Marble", "Dragonscale", "Damascus", "Aurora",
    "Runic", "Flat", "Fade", "Gloss", "Mist", "Mirror", "Waves",
    "Pearl", "Sail", "Tube", "Brushed", "Horizon", "Twist", "Chrome", "Dunes" }) do
    ns.themes.ashen.bars["Ashen " .. name] = M .. "Bar" .. name
end

-- Halo: the clean look. Thin lines that glow in a colour and a thin glowing ring instead of painted metal (tools/halo.py).
-- metal: the suite's.
local function Glow(name, extra)
    local s = { name = name, kind = "edge", file = M .. "HaloEdge", band = 0.3,
        ring = M .. "HaloRing", ringHole = 0.86, ringScale = 1.5, ringWidth = 1.03 }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end

ns.AddTheme("halo", {
    name = "Halo",
    -- No line of ours on the frames: EllesmereUI's dark round outline (profile, below) is the look, and a square line on top hid it.
    -- The glows are there to choose.
    defaultStyle = "none",
    metal = "halo",
    sizes = { size = 12, outset = 4, portraitSize = 50 },
    media = { ring = M .. "HaloRing", mask = M .. "Mask", glint = M .. "Glint", ringGlint = M .. "RingGlint" },
    colors = { back = { 0.035, 0.04, 0.05 }, text = { 0.92, 0.93, 0.95 } },
    -- The portraits' ring with no style of the frames': dark, as the profile's outline (a white one stood out)
    color = { 0.04, 0.04, 0.05 },
    styles = {
        glow = Glow("Class glow", { class = true }),
        line = Glow("White line"),
        crimson = Glow("Red", { color = { 1, 0.16, 0.12 } }),
        royal = Glow("Gold", { color = { 1, 0.78, 0.3 } }),
        emerald = Glow("Green", { color = { 0.2, 0.95, 0.4 } }),
        sapphire = Glow("Blue", { color = { 0.25, 0.55, 1 } }),
        prism = Glow("Class glow", { class = true }), -- "By who it is", for a class it has no style for
    },
    styleOrder = { "glow", "line", "crimson", "royal", "emerald", "sapphire" },
    ringHole = 0.86,
    ringWidth = 1.03,
    ringScale = 1.5,
    bars = { ["Halo Flat"] = M .. "BarFlat", ["Halo Smooth"] = M .. "BarSmooth" },
    borders = { ["Halo Glow"] = M .. "HaloEdge" },
    previewBar = M .. "BarFlat",
    -- A dark outline with round corners round a light bar: what makes it soft, on any ground. EllesmereUI's own solid border:
    -- EUI rounds only its own solid, glow and shadow borders.
    -- soft: the corners' radius on the unit frames, their auras, the nameplates (and theirs) and the raid and party frames.
    profile = { bar = "sm:Halo Smooth", everyBar = true, border = "solid", borderSize = 2, borderColor = { r = 0.04, g = 0.04, b = 0.05 }, borderAlpha = 0.9,
        soft = { frames = 8, auras = 4, plates = 4, raid = 8 },
        -- outline: that dark outline round the action buttons, the cooldown icons, the auras, the nameplates and the cast bar too, where
        -- they had EUI's light grey or gold. highlight: the target's and the hovered frame's line, the look's light (its text colour).
        -- cast: the cast bar, a gradient from violet to amber (Profile.lua).
        outline = true, highlight = { r = 0.92, g = 0.93, b = 0.95 },
        cast = { fill = { r = 0.414, g = 0, b = 1 }, to = { r = 1, g = 0.66, b = 0 } } },
})
-- A glow in each class's colour, for "By who it is" and "My class"
for _, c in ipairs({ { "warrior", "Warrior" }, { "paladin", "Paladin" }, { "hunter", "Hunter" }, { "rogue", "Rogue" }, { "priest", "Priest" },
    { "shaman", "Shaman" }, { "mage", "Mage" }, { "warlock", "Warlock" }, { "druid", "Druid" } }) do
    local theme = ns.themes.halo
    theme.styles[c[1]] = Glow(c[2], { classOf = c[1]:upper() })
    theme.styleOrder[#theme.styleOrder + 1] = c[1]
end

-- Enamel (Graphite): raised graphite tiles lit from the top left, a soft shadow under each frame (Shadow.lua), the bars lit at the
-- top and shaded at the bottom, small round corners. Ivory health turning red, coral and one electric blue for what you can act on.
local function Glaze(name, extra)
    local s = { name = name, kind = "edge", file = M .. "EnamelEdge", band = 0.2,
        ring = M .. "HaloRing", ringHole = 0.86, ringScale = 1.5, ringWidth = 1.03 }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end
local ENAMEL_BLUE = { r = 0.239, g = 0.482, b = 1 } -- #3D7BFF
local ENAMEL_RED = { r = 1, g = 0.184, b = 0.294 } -- #FF2F4B
ns.AddTheme("enamel", {
    name = "Enamel",
    blurb = "Raised graphite tiles with a soft shadow under each frame, ivory bars lit from above, small round corners, coral and one electric blue",
    noPortraits = true,
    shadow = { alpha = 0.75 }, -- Shadow.lua draws it in this look only
    defaultStyle = "none",
    metal = "enamel",
    sizes = { size = 12, outset = 3, portraitSize = 50, portraits = { player = false, target = false, focus = false } },
    media = { ring = M .. "HaloRing", mask = M .. "Mask", glint = M .. "Glint", ringGlint = M .. "RingGlint" },
    colors = { back = { 0.157, 0.161, 0.176 }, text = { 0.957, 0.945, 0.918 } },
    color = { 0.039, 0.039, 0.043 },
    styles = {
        line = Glaze("Dark edge", { color = { 0.039, 0.039, 0.043 } }),
        blue = Glaze("Electric blue", { color = { ENAMEL_BLUE.r, ENAMEL_BLUE.g, ENAMEL_BLUE.b } }),
        coral = Glaze("Coral", { color = { 1, 0.416, 0.271 } }),
        glow = Glaze("Class line", { class = true }),
        prism = Glaze("Class line", { class = true }),
    },
    styleOrder = { "line", "blue", "coral", "glow" },
    ringHole = 0.86,
    ringWidth = 1.03,
    ringScale = 1.5,
    bars = { ["Enamel Bevel"] = M .. "BarEnamel" },
    borders = { ["Enamel Edge"] = M .. "EnamelEdge" },
    previewBar = M .. "BarEnamel",
    -- A 1 px near-black edge with small round corners (3), the same round the action buttons, icons, auras, nameplates, buff
    -- reminders and cast bar (outline). Every bar Enamel Bevel: lit at the top, shaded at the bottom. highlight: the target's and the
    -- hovered frame's line in electric blue. signal: the flat settings (Profile.lua, once the Signal look's) in Enamel's colours: own frames, target and
    -- focus an ivory bar turning red, party and raid a warm sand bar turning red over a near-black opaque ground, the missing health
    -- in grey, an enemy cast electric blue when you can interrupt it.
    profile = { bar = "sm:Enamel Bevel", everyBar = true, border = "solid", borderSize = 1, borderColor = { r = 0.039, g = 0.039, b = 0.043 }, borderAlpha = 1,
        soft = { frames = 3, auras = 2, plates = 2, raid = 3 },
        outline = true, highlight = ENAMEL_BLUE, cast = { fill = { r = 0.937, g = 0.902, b = 0.824 } },
        signal = { unit = { r = 0.86, g = 0.82, b = 0.74 }, thin = { health = 26, power = 5 }, grey = { r = 0.64, g = 0.61, b = 0.55 }, red = ENAMEL_RED,
            bg = { r = 0.031, g = 0.035, b = 0.039 }, bgAlpha = 100,
            missing = { r = 0.70, g = 0.68, b = 0.64 }, heal = { r = 0.42, g = 0.80, b = 0.58 },
            interrupt = ENAMEL_BLUE, locked = { r = 0.48, g = 0.47, b = 0.44 }, castFill = { r = 0.937, g = 0.902, b = 0.824 } } },
})
for _, c in ipairs({ { "warrior", "Warrior" }, { "paladin", "Paladin" }, { "hunter", "Hunter" }, { "rogue", "Rogue" }, { "priest", "Priest" },
    { "shaman", "Shaman" }, { "mage", "Mage" }, { "warlock", "Warlock" }, { "druid", "Druid" } }) do
    local theme = ns.themes.enamel
    theme.styles[c[1]] = Glaze(c[2], { classOf = c[1]:upper() })
    theme.styleOrder[#theme.styleOrder + 1] = c[1]
end

-- TWW: the player's own UI from The War Within, from their EUI profile "Zodshock v2" (2026-12-11). Flat green bars on a dark warm
-- grey, a 1 px black outline, square corners, names in class colour, no portraits; nameplates coloured by the kind of mob. Its suite
-- lines and ZodUI's own windows flat and square (follows: ZodUI's skin of that kind, still called "signal" there).
local function Black(name, extra)
    local s = { name = name, kind = "edge", file = M .. "SignalEdge", band = 0.2,
        ring = M .. "HaloRing", ringHole = 0.86, ringScale = 1.5, ringWidth = 1.03 }
    for k, v in pairs(extra or {}) do s[k] = v end
    return s
end
local function RGB(hex) return { r = tonumber(hex:sub(1, 2), 16) / 255, g = tonumber(hex:sub(3, 4), 16) / 255, b = tonumber(hex:sub(5, 6), 16) / 255 } end
ns.RGB = RGB
ns.AddTheme("tww", {
    name = "TWW",
    blurb = "Your old retail UI: flat green bars on dark grey, a black outline, names in class colour, nameplates by the kind of mob",
    noPortraits = true,
    defaultStyle = "none",
    metal = "signal",
    follows = "signal", -- ZodUI's own windows (api.FollowLook): its flat, square skin (once Signal's, kept by that key)
    sizes = { size = 12, outset = 3, portraitSize = 50, portraits = { player = false, target = false, focus = false } },
    media = { ring = M .. "HaloRing", mask = M .. "Mask", glint = M .. "Glint", ringGlint = M .. "RingGlint" },
    colors = { back = { 0.196, 0.149, 0.137 }, text = { 1, 1, 1 } },
    color = { 0, 0, 0 },
    styles = {
        line = Black("Black line", { color = { 0, 0, 0 } }),
        green = Black("Green", { color = { 0.008, 0.514, 0.271 } }),
        glow = Black("Class line", { class = true }),
        prism = Black("Class line", { class = true }),
    },
    styleOrder = { "line", "green", "glow" },
    ringHole = 0.86,
    ringWidth = 1.03,
    ringScale = 1.5,
    bars = { ["TWW Flat"] = M .. "BarSignal" }, -- a plain white bar: EUI tints it
    borders = { ["TWW Line"] = M .. "SignalEdge" },
    previewBar = M .. "BarSignal",
    -- outline: black round the action buttons, icons, auras, nameplates, buff reminders and cast bar. highlight: the target's nameplate
    -- and a hovered frame in gold (#FFA800, the old profile's own). cast: the player's cast bar, then made class coloured by tww. tww: Profile.lua's Tww*(): the profile's own colours and sizes.
    profile = { bar = "sm:TWW Flat", everyBar = true, border = "solid", borderSize = 1, borderColor = { r = 0, g = 0, b = 0 }, borderAlpha = 1,
        soft = { frames = 0, auras = 0, plates = 0, raid = 0 },
        outline = true, highlight = RGB("ffa800"), cast = { fill = RGB("dcd1a3") },
        tww = {
            fill = RGB("028345"), bg = RGB("322623"), bgAlpha = 60, raidBgAlpha = 70, heal = RGB("0bff00"), accent = RGB("ffa800"),
            dead = RGB("c81d1d"), offline = RGB("666666"), hpText = RGB("ff9a1f"), -- the party's health percent
            -- Proportions measured in the old screenshots (ElvUI "Zodshock green"): player 260x44 px, party 158x63, raid 93x45
            own = { width = 245, health = 41 }, small = { width = 112, health = 24 }, -- player and target; target of target and focus
            party = { width = 170, height = 66 }, raid = { width = 100, height = 48, power = 4 },
            cast = { target = RGB("7a00ff"), focus = RGB("ffce02") }, -- the player's own in class colour, as in the screenshots
            plates = { hostile = RGB("631c17"), neutral = RGB("cfb830"), caster = RGB("00feff"), miniboss = RGB("9a34ff"), boss = RGB("da00ff"),
                questMobColor = RGB("da8328"), castBar = RGB("ebff00"), interruptReady = RGB("eb5933"), castBarUninterruptible = RGB("737373"),
                enemyInCombat = RGB("ff1818"), tapped = RGB("808080"), focus = RGB("0dd19e"), bgColor = RGB("222222"),
                customBorderColor = RGB("000000"), borderColor = RGB("111111") },
        } },
})
for _, c in ipairs({ { "warrior", "Warrior" }, { "paladin", "Paladin" }, { "hunter", "Hunter" }, { "rogue", "Rogue" }, { "priest", "Priest" },
    { "shaman", "Shaman" }, { "mage", "Mage" }, { "warlock", "Warlock" }, { "druid", "Druid" } }) do
    local theme = ns.themes.tww
    theme.styles[c[1]] = Black(c[2], { classOf = c[1]:upper() })
    theme.styleOrder[#theme.styleOrder + 1] = c[1]
end

-- What belongs to a look, and goes with it when it is left and comes back when it is chosen again. The tint, opacity, effects
-- and which frames have ornaments are yours, whatever the look.
local LOOK = { "style", "styles", "slim", "size", "smallSize", "outset", "portraits", "portraitSize", "portraitX", "portraitY",
    "portraitFit", "portraitMove", "classColor" }
local SUITE_LOOK = { "metal", "gem", "slimBars" }

local function Copy(v)
    return type(v) == "table" and ns.Copy(v) or v
end

-- Switches the look. The one left is kept as it is; one chosen before comes back as you left it. The first time, styles it
-- lacks fall back to its own, and its metal and sizes come with it.
-- db: another profile's saved settings (ns.LoadDB's move off a look that is gone); the ones in use when nil.
function ns.UseTheme(key, db)
    local theme = ns.themes[key]
    db = db or ns.db
    if not (theme and db) or key == db.theme then return end
    local keep = { suite = {} }
    for _, k in ipairs(LOOK) do keep[k] = Copy(db[k]) end
    for _, k in ipairs(SUITE_LOOK) do keep.suite[k] = db.suite[k] end
    db.looks[db.theme] = keep
    db.theme = key
    local saved = db.looks[key]
    if type(saved) == "table" then
        for _, k in ipairs(LOOK) do
            if saved[k] ~= nil then db[k] = Copy(saved[k]) end
        end
        for _, k in ipairs(SUITE_LOOK) do
            if type(saved.suite) == "table" and saved.suite[k] ~= nil then db.suite[k] = saved.suite[k] end
        end
        return
    end
    local function Fits(s) return s == "none" or s == "myclass" or s == "same" or s == "who" or theme.styles[s] ~= nil end
    if not Fits(db.style) then db.style = theme.defaultStyle end
    for unit, s in pairs(db.styles) do
        if not Fits(s) then db.styles[unit] = "same" end
    end
    db.suite.metal = theme.metal or ((db.suite.metal == "halo" or db.suite.metal == "signal" or db.suite.metal == "enamel") and "ashen") or db.suite.metal
    for k, v in pairs(theme.sizes or {}) do db[k] = Copy(v) end
end

-- With the extension: the library turns away a file the game does not know by the name it is given.
-- As the file loads, so that EUI finds the textures a profile names when it logs in.
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if LSM then
    for _, theme in pairs(ns.themes) do
        for name, file in pairs(theme.bars) do LSM:Register("statusbar", name, file .. ".tga") end
        for name, file in pairs(theme.borders) do LSM:Register("border", name, file .. ".tga") end
    end
    -- The Signal and Linear looks are gone (0.18.0), but an EllesmereUI profile made with them still names their textures: those
    -- names stay, on the same files, so such a profile keeps its bars and borders until it is deleted.
    LSM:Register("statusbar", "Signal Flat", M .. "BarSignal.tga")
    LSM:Register("statusbar", "Linear Flat", M .. "BarSignal.tga")
    LSM:Register("border", "Signal Line", M .. "SignalEdge.tga")
    LSM:Register("border", "Linear Line", M .. "SignalEdge.tga")
end

-- What the library took, and what it turned away.
function ns.MediaStatus()
    if not (LSM and LSM.IsValid) then return "missing" end
    local took, refused = {}, {}
    local theme = ns.Theme()
    for kind, list in pairs({ statusbar = theme.bars, border = theme.borders }) do
        for name in pairs(list) do
            local t = LSM:IsValid(kind, name) and took or refused
            t[#t + 1] = name
        end
    end
    table.sort(refused)
    return #refused == 0 and ("has all " .. #took .. " textures") or ("refused " .. table.concat(refused, ", "))
end
