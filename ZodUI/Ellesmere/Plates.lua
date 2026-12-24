local _, ns = ...

-- The nameplate gallery: a style for EllesmereUI's nameplates, chosen apart from the look. Each style is EUI's own nameplate
-- settings and nothing else: the profile's nameplates go back to EUI's defaults (what is the player's own stays: friendly
-- plates, stacking, the click area) and the style's settings go on. Six come from the account's own EUI profiles (JaywiUI as the player tweaked it; Halo's two: as the player had it, and the original, which is the profile
-- the looks were made from with Halo's touches put on)
-- (PlatesData.lua); the rest are Plater and Platynator profiles redrawn in EUI's settings: their sizes, where the texts sit,
-- the colours, the target arrows. Plater's mods and scripts are code of their own: EUI has no place for them, so they are not here.
-- Two choices go on every style and on every look's profile: the level in front of the name, and the elite and rare marks.

local function C(r, g, b) return { r = r, g = g, b = b } end
local function Copy(v) return ns.Copy(v) end
local BLACK = C(0, 0, 0)

-- A Plater profile in EUI's terms. o: width and height of the health bar and the cast bar's height (Plater's sizes, a fifth
-- times SCALE), text size, where the name and the health go, colours.
-- All of it a third larger again (SCALE): drawn at Plater's own sizes they came out small next to JaywiUI's 200x24, which
-- looked right in game.
local SCALE = 1.3
local function Up(v, most) return math.min(math.floor(v * SCALE + 0.5), most or math.huge) end
local function Plater(o)
    o.size = Up(o.size, 16)
    local s = {
        healthBarWidth = Up(o.w, 250) - 150, -- EUI's width is 150 and this
        healthBarHeight = Up(o.h, 32),
        castBarHeight = Up(o.cast, 26),
        textSlotTop = "none", textSlotLeft = "none", textSlotRight = "none", textSlotCenter = "none", textSlotTopLeft = "none",
        textSlotTopRight = "none", textSlotBottomLeft = "none", textSlotBottomRight = "none",
        castNameSize = o.size, castTargetSize = o.size, castTimerSize = o.size,
        castTargetSide = o.castTarget and "right" or "none",
        showTargetArrows = o.arrows ~= nil, targetArrowStyle = o.arrows,
        bgColor = o.bg, bgAlpha = o.bgAlpha or 1,
        showBorder = true, borderSize = o.border or 1, borderColor = o.borderColor or BLACK,
        castBar = o.castColor, castBarUninterruptible = o.locked,
        font = o.font,
        nonTargetAlpha = o.dim,
    }
    for slot, el in pairs(o.text) do
        s["textSlot" .. slot] = el
        s["textSlot" .. slot .. "Size"] = o.size
    end
    for k, v in pairs(o.more or {}) do s[k] = v end
    return s
end

ns.PLATE_ORDER = { "look", "halooriginal", "halo", "jaywimine", "zodshock", "zodshock3", "jundies", "platynator", "jaywi", "n8", "kwertty", "pixel" }

-- preview: how the card draws it. fill and bg: the bar; name, health, level: where each text sits (top, topleft, left, center,
-- right, bottomright); arrows: the target arrows.
ns.PLATES = {
    look = { name = "The look's own", from = "Each look's nameplates",
        blurb = "The nameplates the look gives them, or the profile's own from before the gallery.",
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.12, 0.12, 0.12), name = "top", health = "right", level = "left" } },
    halooriginal = { name = "Halo (original)", from = "Halo's nameplates from before the gallery: your profile \"Claude UX V2\" with Halo's touches",
        blurb = "Halo Smooth bars with rounded corners and a dark outline, level and name above, percent in the bar, a light line on the target.",
        set = ns.PLATE_DATA.claudeux, exact = true, look = "halo",
        preview = { fill = C(1, 0.095, 0.095), bg = C(0.067, 0.067, 0.067), name = "topleft", level = "topleft", health = "right", h = 18 } },
    halo = { name = "Halo (saved)", from = "Your Halo profile's nameplates as they were on 12 December 2026",
        blurb = "Halo's soft bar with rounded corners, level and name in it, percent on the right, a green cast bar, bracket arrows.",
        set = ns.PLATE_DATA.halo, exact = true,
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.408, 0.404, 0.392), name = "left", level = "left", health = "right", arrows = true, h = 22 } },
    zodshock = { name = "Zodshock", from = "Your EllesmereUI profile \"Zodshock UX with Claude\" (retail)",
        blurb = "Level and name above the bar, health in it, an elite mark, crystal arrows, the target larger.",
        set = ns.PLATE_DATA.zodshock,
        preview = { fill = C(1, 0.095, 0.095), bg = C(0.067, 0.067, 0.067), name = "topleft", level = "topleft", health = "right", arrows = true, h = 20 } },
    zodshock3 = { name = "Zodshock v3", from = "Your EllesmereUI profile \"Zodshock v3\"",
        blurb = "Name in the bar, larger text, colours by the kind of mob, double arrows.",
        set = ns.PLATE_DATA.zodshock3,
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.12, 0.12, 0.12), name = "left", health = "right", arrows = true, h = 20 } },
    jundies = { name = "Jundies", from = "Your Plater profile \"Zodshock version of Jundies Plater\"",
        blurb = "Thin and wide: name and percent in the bar in small text, the spell's target by the cast bar, double arrows.",
        set = Plater({ w = 155, h = 18, cast = 8, size = 10, text = { Left = "enemyName", Right = "healthPercentNoSign" }, castTarget = true,
            arrows = "double", bg = C(0.212, 0.212, 0.212), castColor = C(1, 1, 0), locked = C(0.8, 0.302, 0.302), dim = 70 }),
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.212, 0.212, 0.212), name = "left", health = "right", arrows = true, h = 15 } },
    platynator = { name = "Platynator", from = "Your Platynator design",
        blurb = "Name above, the health as a number in the middle, elite mark beside, a purple line on hover.",
        set = Plater({ w = 150, h = 16, cast = 12, size = 12, text = { Top = "enemyName", Center = "healthNumber" }, castTarget = true,
            arrows = "simple", bg = C(0.30, 0.30, 0.30), castColor = C(0.988, 0.549, 0), locked = C(0.514, 0.753, 0.765),
            borderColor = C(0.161, 0.243, 0.227),
            more = { classificationSlot = "left", hoverGlowBorderColor = true, hoverBorderColor = C(0.694, 0.373, 0.922) } }),
        preview = { fill = C(1, 0, 0), bg = C(0.30, 0.30, 0.30), name = "top", health = "center", arrows = true, h = 16 } },
    jaywi = { name = "JaywiUI / ZerbyUI", from = "The EllesmereUI profiles \"JaywiUI\" and \"ZerbyUI\" (the same nameplates)",
        blurb = "A tall bar with the name and percent in it, simple arrows.",
        set = ns.PLATE_DATA.jaywi,
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.12, 0.12, 0.12), name = "left", health = "right", arrows = true, h = 24 } },
    jaywimine = { name = "JaywiUI (tweaked)", from = "JaywiUI as you tweaked it in game on 13 December 2026",
        blurb = "JaywiUI's tall bar on Halo Flat, level and name in it, smaller cast text, colours by threat and the kind of mob, simple arrows.",
        set = ns.PLATE_DATA.jaywimine, exact = true, -- saved at the 90% size, which its zodScale says: at 90 it is as it was
        preview = { fill = C(0.6745, 0, 0), bg = C(0.12, 0.12, 0.12), name = "left", level = "left", health = "right", arrows = true, h = 22 } },
    n8 = { name = "N8Plates", from = "Plater profile \"N8Plates 3.6\"",
        blurb = "Large and wide, name and percent in the bar, a tall green cast bar, brackets on the target.",
        set = Plater({ w = 210, h = 26, cast = 22, size = 11, text = { Left = "enemyName", Right = "healthPercentNoSign" },
            arrows = "bracket", bg = C(0.408, 0.404, 0.392), bgAlpha = 0.8, castColor = C(0, 1, 0.118), locked = C(0.761, 0.71, 0.698), dim = 70 }),
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.408, 0.404, 0.392), name = "left", health = "right", arrows = true, h = 24, w = 1.25 } },
    kwertty = { name = "KwerTTY", from = "Plater profile \"KwerTTY\"",
        blurb = "Wide, name and percent in the bar, the level under it, a red cast bar.",
        set = Plater({ w = 172, h = 17, cast = 17, size = 13, text = { Left = "enemyName", Right = "healthPercentNoSign", BottomRight = "level" },
            castTarget = true, bg = C(0.114, 0.114, 0.114), castColor = C(0.875, 0.227, 0.176), locked = C(0.765, 0.765, 0.765) }),
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.114, 0.114, 0.114), name = "left", health = "right", level = "bottomright", h = 17, w = 1.1 } },
    pixel = { name = "Better Pixel Perfect", from = "Plater profile \"Better Pixel Perfect\"",
        blurb = "The name above the bar's left edge, the percent in it, a see-through ground.",
        set = Plater({ w = 154, h = 20, cast = 12, size = 12, text = { TopLeft = "enemyName", Left = "healthPercentNoSign" }, castTarget = true,
            bg = C(0.043, 0.043, 0.043), bgAlpha = 0.5, castColor = C(1, 0.859, 0), locked = C(0.494, 0.498, 0.502), dim = 70 }),
        preview = { fill = C(0.80, 0.14, 0.14), bg = C(0.043, 0.043, 0.043), name = "topleft", health = "left", h = 17 } },
}

-- What a style leaves alone: the player's own (friendly plates, stacking, click area, debuff colours) and EUI's bookkeeping.
local OWN_PREFIX = { "_", "friendly", "nameOnly", "showFriendly", "debuffColors", "stacking", "hitbox" }
-- The style keys too (EUI, Blizzard, Classic, WoW Forever): EUI only takes a new one at a reload, so a style never changes them.
local OWN = { nameplateSize = true, showNPCTitles = true, showNPCRaidMarker = true, showFriendlyPlayers = true, useForeverStyle = true,
    useBlizzardStyle = true, useClassicStyle = true }
local function Own(k)
    if type(k) ~= "string" or OWN[k] or k:find("Seeded$") then return true end
    for _, p in ipairs(OWN_PREFIX) do
        if k:sub(1, #p) == p then return true end
    end
    return false
end
ns.PlateOwn = Own

-- The text slots and what an empty one holds on WoW Forever (EUI's defaults).
local SLOTS = { textSlotTop = "enemyName", textSlotLeft = "level", textSlotRight = "healthPercent", textSlotCenter = "none",
    textSlotTopLeft = "none", textSlotTopRight = "none", textSlotBottomLeft = "none", textSlotBottomRight = "none" }
local SLOT_ORDER = { "textSlotTop", "textSlotTopLeft", "textSlotLeft", "textSlotCenter", "textSlotTopRight", "textSlotRight",
    "textSlotBottomLeft", "textSlotBottomRight" }
local LEVEL = { level = true, levelName = true, nameLevel = true }

-- The level in front of the name, in its difficulty colour, unless the plate shows it already.
local function Level(t)
    for _, slot in ipairs(SLOT_ORDER) do
        if LEVEL[t[slot] or SLOTS[slot]] then return end
    end
    for _, slot in ipairs(SLOT_ORDER) do
        if (t[slot] or SLOTS[slot]) == "enemyName" then
            t[slot], t[slot .. "LevelDiffOn"] = "levelName", true
            return
        end
    end
end

-- The elite and rare marks on (WoW Forever's EUI starts its own style with them off), in their corner if they had none.
local function Elite(t)
    t.classificationHideRare = false
    if (t.classificationSlot or "topleft") == "none" then t.classificationSlot = "topleft" end
end

local MIN_W, MIN_H, MIN_CAST, WIDER = 200, 24, 14, 35

-- The size choice (db.plates.scale, in percent). EUI has no one scale for its plates (targetScale is the target's alone), so every
-- size of an enemy plate the table holds is multiplied: the bar, the cast bar, the texts, the auras, the icons, the arrows. A size
-- the table leaves out stays at EUI's default (its defaults are EUI's own and not copied here). Friendly plates are the player's
-- own and stay. zodScale: the scale already on the table, kept in it (EUI keeps a key it does not know), so it is never put on twice.
local PIXELS = { "healthBarHeight", "castBarHeight", "auraDurationTextSize", "auraStackTextSize", "bottomSlotSize", "buffIconSize",
    "buffTextSize", "castNameSize", "castTargetSize", "castTimerSize", "ccIconSize", "ccTextSize", "debuffIconSize", "enemyNameTextSize",
    "focusLetterSize", "leftSlotSize", "rightSlotSize", "topSlotSize", "topleftSlotSize", "toprightSlotSize", "nameRaidMarkerSize",
    "raidMarkerSize", "rareEliteIconSize", "questObjectiveTextSize", "rangeTextSize", "threatPctSize", "textSlotTopSize",
    "textSlotTopLeftSize", "textSlotTopRightSize", "textSlotLeftSize", "textSlotCenterSize", "textSlotRightSize",
    "textSlotBottomLeftSize", "textSlotBottomRightSize" }
local FACTORS = { "targetArrowScale", "castIconScale" }
local EUI_W = 150 -- EUI's bar is 150 wide plus healthBarWidth

local function Scale(t, want)
    local f = want / (tonumber(t.zodScale) or 1)
    if math.abs(f - 1) > 0.001 then
        for _, k in ipairs(PIXELS) do
            if type(t[k]) == "number" then t[k] = math.max(4, math.floor(t[k] * f + 0.5)) end
        end
        for _, k in ipairs(FACTORS) do
            t[k] = math.floor((tonumber(t[k]) or 1) * f * 100 + 0.5) / 100 -- 1: as EUI draws it
        end
        if type(t.healthBarWidth) == "number" then t.healthBarWidth = math.max(20, math.floor((EUI_W + t.healthBarWidth) * f + 0.5)) - EUI_W end
    end
    t.zodScale = want ~= 1 and want or nil
end
ns.ScalePlates = Scale

-- Puts the style `key` and the two choices on `t`, a profile's EllesmereUINameplates settings.
function ns.ApplyPlates(t, key)
    local style = ns.PLATES[key]
    if style and style.set then
        for k in pairs(t) do
            if not Own(k) then t[k] = nil end -- back to EUI's default
        end
        for k, v in pairs(style.set) do t[k] = Copy(v) end
        -- No bar smaller than JaywiUI's 200x24, which looked right in game, and every one WIDER still; the texts keep their size.
        if style.look then ns.LookPlates(t, style.look) end -- the look's corners, bar, lines and outline on them
        -- exact: a style saved from plates already in game, which had all this put on when they were made
        if not style.exact then
            t.healthBarWidth = math.max(t.healthBarWidth or 6, MIN_W - 150) + WIDER
            t.healthBarHeight = math.max(t.healthBarHeight or 17, MIN_H)
            t.castBarHeight = math.max(t.castBarHeight or 17, MIN_CAST)
        end
    end
    local o = ns.db.plates
    if o.level then Level(t) end
    if o.elite then Elite(t) end
    Scale(t, math.min(math.max(tonumber(o.scale) or 100, 50), 150) / 100) -- a style's own sizes start unscaled: its keys were wiped above
    -- EUI's one-time WoW Forever seeds would take the level and the marks off again
    t.foreverLevelSlotSeeded, t.foreverRareSeeded = true, true
    return t
end

-- The profile in use's nameplates with the chosen style (EUI's export, decoded), or nil and why not. The first time, the profile's own
-- nameplates are kept (db.platesBackup): "The look's own" puts them back.
function ns.BuildPlatesPayload()
    local EUI = ns.EUI
    if not (EUI and EUI.GetActiveProfileName and EUI.ExportProfile and EUI.DecodeImportString) then
        return nil, "this EllesmereUI can't hand out its profile"
    end
    local name = EUI.GetActiveProfileName()
    local exported = EUI.ExportProfile(name, { EllesmereUINameplates = true }, false, false, nil, false, false, false)
    local payload = exported and EUI.DecodeImportString(exported)
    local addons = type(payload) == "table" and type(payload.data) == "table" and payload.data.addons
    local t = type(addons) == "table" and addons.EllesmereUINameplates
    if type(t) ~= "table" then return nil, "the Nameplates module is off" end
    local backups, key = ns.db.platesBackup, ns.db.plates.style
    if backups[name] == nil then backups[name] = Copy(t) end
    if key == "look" then
        local keep = {} -- what is the player's own stays as it is now (a style flag the backup has otherwise would need a reload)
        for k, v in pairs(t) do if Own(k) then keep[k] = v end end
        wipe(t)
        for k, v in pairs(backups[name]) do if not Own(k) then t[k] = Copy(v) end end
        for k, v in pairs(keep) do t[k] = v end
    end
    ns.ApplyPlates(t, key)
    if ns.db.tune.where.plates ~= false then ns.ApplyTune({ EllesmereUINameplates = t }, ns.db.tune) end -- the look's tuning stays on
    return payload
end

-- The import string for the profile in use with the chosen nameplates, or nil and why not.
function ns.BuildPlatesProfile()
    local payload, why = ns.BuildPlatesPayload()
    if not payload then return nil, why end
    local str = ns.EUI.EncodePayload and ns.EUI.EncodePayload(payload)
    if not str then return nil, "EllesmereUI could not encode the profile" end
    return str
end

-- What the live bar calls the nameplates now chosen.
local function PlatesLabel()
    local style = ns.PLATES[ns.db.plates.style]
    return (style and style.name or "Nameplates") .. " nameplates at " .. (tonumber(ns.db.plates.scale) or 100) .. "%"
end

-- The style `key` on the profile in use. nil: the chosen one again, with the level, the marks and the size as set now. Live where
-- EUI takes it (Live.lua: on trial until kept); else EUI asks to confirm the import, then to reload. change: a function that changes
-- the gallery's other choices (the level, the marks, the size) once the preview holds the choices from before.
function ns.UsePlates(key, change)
    if key and not ns.PLATES[key] then return end
    if InCombatLockdown() then return ns.Print("not in combat.") end
    local EUI = ns.EUI
    local name = EUI and EUI.GetActiveProfileName and EUI.GetActiveProfileName()
    if type(name) ~= "string" then return ns.Print("this EllesmereUI can't hand out its profile.") end
    if ns.CanLive() then
        local had = ns.db.preview ~= nil
        local started, why = ns.LiveStart({ EllesmereUINameplates = true })
        if not started then return ns.Print("nothing changed: " .. why .. ".") end
        if key then ns.db.plates.style = key end
        if change then change() end
        local done = ns.Live(PlatesLabel(), function()
            local payload, err = ns.BuildPlatesPayload()
            return payload and payload.data.addons, err
        end)
        if not done and not had and ns.db.preview then -- nothing went on: the choices as they were
            ns.db.plates = ns.db.preview.plates
            ns.db.preview = nil
            ns.ShowLiveBar()
        end
        return done
    end
    if key then ns.db.plates.style = key end
    if change then change() end
    ns.ImportBuilt(ns.BuildPlatesProfile, name)
end

---------------------------------------------------------------------------
-- Your own styles: the nameplates of the profile in use, saved as a card of the gallery (ns.db.myPlates, the same on every
-- profile). Only the style's own settings: not what is the player's own (Own) or EUI's bookkeeping. zodScale comes with them, so
-- the size they were saved at is their 100 and the Size choice still works on them. key: "mine" and a number that is never used again.
---------------------------------------------------------------------------

local WHERE = { textSlotTop = "top", textSlotTopLeft = "topleft", textSlotLeft = "left", textSlotCenter = "center",
    textSlotRight = "right", textSlotBottomRight = "bottomright" }

-- How the card draws a saved style: its ground, where its name, level and health sit.
local function Preview(t)
    local v = { fill = C(0.80, 0.14, 0.14), bg = type(t.bgColor) == "table" and C(t.bgColor.r or 0.12, t.bgColor.g or 0.12, t.bgColor.b or 0.12)
        or C(0.12, 0.12, 0.12), h = math.min(math.max(tonumber(t.healthBarHeight) or 17, 12), 24), arrows = t.showTargetArrows and true or nil }
    for slot, at in pairs(WHERE) do
        local el = t[slot] or SLOTS[slot]
        if el == "enemyName" then v.name = at
        elseif el == "levelName" or el == "nameLevel" then v.name, v.level = at, at
        elseif el == "level" then v.level = at
        elseif type(el) == "string" and el:find("^health") then v.health = at end
    end
    v.name = v.name or "top"
    return v
end

local function Register(key, saved)
    ns.PLATES[key] = { name = saved.name, mine = true, exact = true, set = saved.set,
        from = "Saved by you from \"" .. tostring(saved.profile) .. "\" on " .. date("%d %b %Y %H:%M", saved.at or 0),
        blurb = "Your own nameplates as they were when saved.", preview = Preview(saved.set) }
end

-- Every card in the gallery's order, your own last.
function ns.PlateKeys()
    local keys = {}
    for _, k in ipairs(ns.PLATE_ORDER) do keys[#keys + 1] = k end
    local mine = {}
    for k in pairs(ns.db and ns.db.myPlates or {}) do mine[#mine + 1] = k end
    table.sort(mine, function(a, b) return (tonumber(a:match("%d+")) or 0) < (tonumber(b:match("%d+")) or 0) end)
    for _, k in ipairs(mine) do keys[#keys + 1] = k end
    return keys
end

-- The saved styles as cards: at login, and after each save.
function ns.LoadMyPlates()
    for k, style in pairs(ns.PLATES) do if style.mine then ns.PLATES[k] = nil end end
    for k, saved in pairs(ns.db.myPlates) do
        if type(saved) == "table" and type(saved.set) == "table" then Register(k, saved) else ns.db.myPlates[k] = nil end
    end
end

-- The nameplates of the profile in use saved as `name`. Returns the key, or nil and why.
function ns.SaveMyPlates(name)
    name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
    if name == "" then return nil, "no name" end
    local E = ns.EUI
    if not (ns.LiveExport and E and E.GetActiveProfileName) then return nil, "this EllesmereUI can't hand out its profile" end
    local addons = ns.LiveExport({ EllesmereUINameplates = true })
    local t = addons and addons.EllesmereUINameplates
    if type(t) ~= "table" then return nil, "the Nameplates module is off" end
    local set = {}
    for k, v in pairs(t) do
        if not Own(k) then set[k] = Copy(v) end
    end
    set.zodScale = tonumber(t.zodScale) or nil -- the size it is at now is its own
    ns.db.myPlatesNext = (tonumber(ns.db.myPlatesNext) or 0) + 1
    local key = "mine" .. ns.db.myPlatesNext
    ns.db.myPlates[key] = { name = name, set = set, at = time(), profile = E.GetActiveProfileName() }
    ns.LoadMyPlates()
    ns.db.plates.style = key -- in use already: it is what the profile has
    ns.db.plates.scale = math.floor((set.zodScale or 1) * 100 + 0.5)
    return key
end

-- A saved style deleted. The nameplates in game stay as they are.
function ns.DeleteMyPlates(key)
    if not (ns.db.myPlates[key]) then return end
    ns.db.myPlates[key] = nil
    ns.PLATES[key] = nil
    if ns.db.plates.style == key then ns.db.plates.style = "look" end
    for _, rule in pairs(ns.db.situations.rules) do
        if rule.plates == key then rule.plates = "keep" end
    end
end

-- The style `key` on the profile in use for good, with no bar: a situation's nameplates (Situations.lua). Only live.
function ns.SetPlatesNow(key)
    if not (ns.PLATES[key] and ns.CanLive()) or InCombatLockdown() then return false end
    if ns.db.preview then ns.LiveKeep() end
    ns.db.plates.style = key
    local payload = ns.BuildPlatesPayload()
    if not payload then return false end
    local ok = ns.LivePut(payload.data.addons)
    ns.Apply()
    return ok
end
