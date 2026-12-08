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
    profile = { bar = "sm:Ashen Glass", border = "sm:Ashen Light Slim", borderSize = 1, borderOffset = 3 },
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
