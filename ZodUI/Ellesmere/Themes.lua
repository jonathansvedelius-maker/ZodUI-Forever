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
        -- outline: that dark outline round the action buttons, the cooldown icons, the auras and the cast bar too, where they had EUI's
        -- light grey. cast: the cast bar's fill, EUI's own gold, as the game's (Profile.lua).
        outline = true, cast = { r = 0.898, g = 0.729, b = 0.267 } },
})
-- A glow in each class's colour, for "By who it is" and "My class"
for _, c in ipairs({ { "warrior", "Warrior" }, { "paladin", "Paladin" }, { "hunter", "Hunter" }, { "rogue", "Rogue" }, { "priest", "Priest" },
    { "shaman", "Shaman" }, { "mage", "Mage" }, { "warlock", "Warlock" }, { "druid", "Druid" } }) do
    local theme = ns.themes.halo
    theme.styles[c[1]] = Glow(c[2], { classOf = c[1]:upper() })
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
function ns.UseTheme(key)
    local theme, db = ns.themes[key], ns.db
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
    db.suite.metal = theme.metal or (db.suite.metal == "halo" and "ashen") or db.suite.metal
    for k, v in pairs(theme.sizes or {}) do db[k] = v end
end

-- With the extension: the library turns away a file the game does not know by the name it is given.
-- As the file loads, so that EUI finds the textures a profile names when it logs in.
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if LSM then
    for _, theme in pairs(ns.themes) do
        for name, file in pairs(theme.bars) do LSM:Register("statusbar", name, file .. ".tga") end
        for name, file in pairs(theme.borders) do LSM:Register("border", name, file .. ".tga") end
    end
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
