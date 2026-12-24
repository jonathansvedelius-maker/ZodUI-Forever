local _, ns = ...

-- A themed EUI profile: the player's own unit frames with the theme's bars and borders, under a new name. EUI exports
-- the active profile, we change a few values in that copy, and EUI's own import window asks the player to confirm it.
-- The profile they had is not changed.

local FOLDER = "EllesmereUIUnitFrames"
local ROUND = { solid = true, glow = true, shadow = true } -- the borders EUI rounds

-- Changes the copy's unit tables, those it has. Returns how many.
function ns.ThemeUnitFrames(data, look)
    local n, soft = 0, look.soft
    for _, u in ipairs(ns.UNITS) do
        local s = data[u[1]]
        if type(s) == "table" then
            n = n + 1
            s.healthBarTexture = look.bar
            s.borderTexture = look.border
            s.borderSize = look.borderSize
            s.borderSizePx = false -- an exact size belongs to the border it was chosen for
            local c = look.borderColor or { r = 1, g = 1, b = 1 }
            s.borderColor = { r = c.r, g = c.g, b = c.b }
            s.borderAlpha = look.borderAlpha or 1
            s.borderTextureOffset, s.borderTextureOffsetY = look.borderOffset, look.borderOffset
            s.borderTextureShiftX, s.borderTextureShiftY = 0, 0
            s.borderClassColored, s.borderGradientEnabled = look.classColored or false, false
            if soft then
                s.cornerRadius = soft.frames
                s.auraBorderCornerRadius = soft.auras
                if not ROUND[s.auraBorderTexture or "solid"] then s.auraBorderTexture = "solid" end
            end
        end
    end
    return n
end

-- Sets a raid frame setting, and the party's own copy of it where the party has one.
local function Both(t, key, v)
    t[key] = v
    if t["party_" .. key] ~= nil then t["party_" .. key] = v end
end

-- The soft look on what we cannot draw on ourselves: EUI's nameplates and raid frames, by their own settings.
local SOFTEN = {
    EllesmereUINameplates = function(t, look)
        t.cornerRadius = look.soft.plates
        t.cornerRadiusAuras = true -- the auras' corners as the plate's
        t.wrapBorderCastbar = false -- EUI rounds no border wrapped round the cast bar
        t.healthBarTexture = look.bar
    end,
    EllesmereUIRaidFrames = function(t, look)
        Both(t, "healthBarTexture", look.bar)
        if not ROUND[t.borderTexture or "solid"] then Both(t, "borderTexture", "solid") end
        Both(t, "cornerRadius", look.soft.raid)
        if look.borderColor then -- the same dark outline, the party's own included
            local c = look.borderColor
            Both(t, "borderColor", { r = c.r, g = c.g, b = c.b })
            Both(t, "borderAlpha", look.borderAlpha or 1)
            Both(t, "borderSize", look.borderSize)
            Both(t, "borderClassColored", false)
            t.party_borderColor = t.party_borderColor and { r = c.r, g = c.g, b = c.b } -- a table each: EUI may change one in place
        end
    end,
}
ns.SOFTEN = SOFTEN

-- everyBar (each look has it): the look's bar texture on every bar the profile has, not the unit frames' alone: a look is the same
-- everywhere, the resource, cast, GCD, swing, data, XP, reputation and meter bars too. The live settings
-- only; EUI's stored styles (_styleSlots) stay as they are. A module or bar the profile does not have is left out, not made.
local function Set(t, key, v) if type(t) == "table" then t[key] = v end end
local EVERY_BAR = {
    EllesmereUIActionBars = function(t, bar)
        local bars = t.bars
        if type(bars) == "table" then Set(bars.XPBar, "barTexture", bar) Set(bars.RepBar, "barTexture", bar) end
    end,
    EllesmereUIDataBars = function(t, bar)
        for _, b in pairs(type(t.bars) == "table" and t.bars or {}) do Set(b, "barTexture", bar) end
    end,
    EllesmereUIDamageMeters = function(t, bar) Set(t.dm, "barTexture", bar) end,
    EllesmereUINameplates = function(t, bar) t.healthBarTexture, t.castBarTexture = bar, bar end,
    EllesmereUIRaidFrames = function(t, bar) Both(t, "healthBarTexture", bar) end,
    EllesmereUIResourceBars = function(t, bar)
        for _, k in ipairs({ "general", "health", "primary" }) do Set(t[k], "barTexture", bar) end
        for _, k in ipairs({ "castBar", "gcdBar", "swingTimer" }) do Set(t[k], "texture", bar) end
    end,
}
ns.EVERY_BAR = EVERY_BAR

-- outline (Halo): the look's dark outline round what is not a unit frame too: the action buttons, the cooldown manager's icons and
-- bars, the cast bar, the auras, the nameplates and the buff reminders. Only a border in EUI's light grey or its gold, the colours
-- its profiles come with; one the player gave a colour of their own keeps it, and so do EUI's stored styles and presets.
local OUTLINE = { EllesmereUIActionBars = true, EllesmereUICooldownManager = true, EllesmereUIResourceBars = true, EllesmereUIUnitFrames = true,
    EllesmereUINameplates = true, EllesmereUIAuraBuffReminders = true }
ns.OUTLINE = OUTLINE

local EUI_GOLD = { 0.863, 0.655, 0.498 } -- EUI's gold, on the target's and the hovered nameplate and the buff reminders

local function Grey(r, g, b)
    if not (type(r) == "number" and type(g) == "number" and type(b) == "number") then return false end
    if r > 0.08 and r < 0.6 and math.abs(r - g) < 0.02 and math.abs(g - b) < 0.02 then return true end
    return math.abs(r - EUI_GOLD[1]) < 0.06 and math.abs(g - EUI_GOLD[2]) < 0.06 and math.abs(b - EUI_GOLD[3]) < 0.06
end

-- highlight (Halo): the line round the target's nameplate, the hovered one and a hovered unit frame: the look's light, not EUI's gold.
local function Highlight(addons, c)
    local function Light(t, key)
        if type(t) == "table" and type(t[key]) == "table" then t[key].r, t[key].g, t[key].b = c.r, c.g, c.b end -- its alpha stays
    end
    Light(addons.EllesmereUINameplates, "targetBorderColor")
    Light(addons.EllesmereUINameplates, "hoverBorderColor")
    for _, u in ipairs(ns.UNITS) do Light(type(addons[FOLDER]) == "table" and addons[FOLDER][u[1]], "highlightColor") end
end

-- borderColor = { r, g, b } and its kin (shapeBorderColor, bgBorderColor), and borderR/G/B and its kin (auraBorderR/G/B).
local function Outline(t, c, depth)
    if depth > 8 then return end
    for k, v in pairs(t) do
        if type(k) ~= "string" then
            if type(v) == "table" then Outline(v, c, depth + 1) end -- a list's entries
        elseif k:sub(1, 1) == "_" or k:find("Presets$") then -- stored styles and presets stay as they are
        elseif type(v) == "table" and k:find("[bB]orderColor$") and Grey(v.r, v.g, v.b) then
            v.r, v.g, v.b = c.r, c.g, c.b -- in place: an alpha or anything else the colour holds stays
        elseif type(v) == "table" then
            Outline(v, c, depth + 1)
        elseif k:find("[bB]orderR$") then
            local base = k:sub(1, -2)
            if Grey(v, t[base .. "G"], t[base .. "B"]) then t[k], t[base .. "G"], t[base .. "B"] = c.r, c.g, c.b end
        end
    end
end
ns.Outline = Outline

-- What a look does to the nameplates alone (`t`, a profile's EllesmereUINameplates settings): its round corners, its bar, its
-- target and hover line, its outline. For a gallery style that is a look's plates (Plates.lua: Halo (original)).
function ns.LookPlates(t, key)
    local theme = ns.themes[key]
    local look = theme and theme.profile
    if not look then return t end
    if look.soft then SOFTEN.EllesmereUINameplates(t, look) end
    if look.everyBar then EVERY_BAR.EllesmereUINameplates(t, look.bar) end
    if look.highlight then Highlight({ EllesmereUINameplates = t }, look.highlight) end
    if look.outline and look.borderColor then Outline(t, look.borderColor, 0) end
    return t
end

-- cast (Halo): the player's cast bar: the look's fill, a gradient from fill to to (Themes.lua), the spell and the time on the bar,
-- not over it, as the game's.
local function CastBar(cb, cast)
    if type(cb) ~= "table" then return end
    local f, to = cast.fill, cast.to
    cb.classColored = false
    cb.fillR, cb.fillG, cb.fillB = f.r, f.g, f.b
    cb.gradientEnabled = to ~= nil
    if to then cb.gradientR, cb.gradientG, cb.gradientB, cb.gradientDir = to.r, to.g, to.b, "HORIZONTAL" end
    cb.spellTextY, cb.timerY = 0, 0
    cb.spellTextSize = math.min(tonumber(cb.spellTextSize) or 11, 12)
    cb.timerSize = math.min(tonumber(cb.timerSize) or 11, 12)
end

-- signal (Signal): what makes the look, by EUI's own settings. Unit frames: the health bar in class or reaction colour (grey read as empty
-- in game at full health), a dark ground for what is missing, the names in class colour
-- (reaction colour for an NPC), no portrait, incoming heals, and an enemy's cast amber when you can interrupt it, grey when no one can.
-- Raid and party: the same bars, names in class colour, the health missing as the text, heals on the way in green, and a dispellable
-- debuff as a border in its type's colour instead of a fill. The player's own text layout stays as it is. A table each, never shared:
-- EUI may change one in place.
local function C(c) return { r = c.r, g = c.g, b = c.b } end
local function Put(t, key, v) if t[key] ~= nil then t[key] = v end end -- only a key the unit has (EUI's per-unit defaults differ)

function ns.SignalUnitFrames(data, sig)
    data.portraitStyle = "none"
    for _, u in ipairs(ns.UNITS) do
        local s = data[u[1]]
        if type(s) == "table" then
            -- Enamel's own frames: a light neutral bar (grey on grey read as empty in game), red from 20% down.
            s.healthClassColored = false
            s.healthColorMode = "customDynamic"
            s.customFillColor = C(sig.unit)
            s.dynamicColor100, s.dynamicColor50, s.dynamicColor0 = C(sig.unit), C(sig.unit), C(sig.red)
            if u[1] == "player" or u[1] == "target" or u[1] == "focus" then -- a thinner bar, as the concept's
                -- set even when absent: EUI's export may leave out a key still at its default (46 and 6), and these three have them
                s.healthHeight, s.powerHeight = sig.thin.health, sig.thin.power
            end
            s.customBgColor, s.bgClassColored = C(sig.bg), false
            s.leftTextClassColor = true
            s.portraitStyle = "none"
            if u[1] == "player" or u[1] == "target" or u[1] == "focus" then s.healPrediction = true end
            if s.castbarFillColor ~= nil then s.castbarFillColor = C(sig.castFill) end
            if s.castbarClassColored ~= nil then s.castbarClassColored = false end
            if s.castbarInterruptReadyColor ~= nil then s.castbarInterruptReadyColor = C(sig.interrupt) end
            if s.castbarUninterruptibleColor ~= nil then s.castbarUninterruptibleColor = C(sig.locked) end
        end
    end
end

function ns.SignalRaidFrames(t, sig)
    local function Both(key, v) -- the party's own copy too, where it has one: a table each
        t[key] = v
        if t["party_" .. key] ~= nil then t["party_" .. key] = type(v) == "table" and C(v) or v end
    end
    Both("healthColorMode", "customDynamic")
    Both("customFillColor", C(sig.grey))
    Both("dynamicColor100", C(sig.grey))
    Both("dynamicColor50", C(sig.grey))
    Both("dynamicColor0", C(sig.red))
    Both("dynamicLow", 20) -- red from 20% down: EUI's lowest stop goes no higher
    Both("dynamicHigh", 100)
    Both("customBgColor", C(sig.bg))
    if sig.bgAlpha then -- EUI's name, but it is the ground's opacity in percent (50: the world shows through)
        Both("bgDarkness", sig.bgAlpha)
        -- the party's own too, even where the export left it out: an unsynced party reads only its own (it showed 10 in game)
        t.party_bgDarkness, t.party_customBgColor = sig.bgAlpha, C(sig.bg)
    end
    Both("bgClassColored", false)
    Both("nameColorMode", "class")
    Both("healthTextMode", "missing")
    Both("healthTextColorMode", "custom")
    Both("healthTextCustomColor", C(sig.missing))
    Both("healthTextSize", 10) -- small: the name leads, the missing health is a note under it
    Both("healthTextPosition", "bottomright") -- in the corner, as in the concept, out of the name's way
    Both("healthTextOffsetX", -3)
    Both("healthTextOffsetY", 2)
    Both("healPrediction", true)
    Both("healPredColor", C(sig.heal))
    Both("healPredOpacity", 55)
    Both("dispelOverlay", "none")
    Both("dispelCustomBorder", true)
    Both("dispelBorderSize", 2)
end

-- The player's cast bar (EUI's resource bars): one quiet fill; a cast that can't be interrupted grey, as the target's.
local function SignalCastBar(cb, sig)
    if type(cb) ~= "table" then return end
    Put(cb, "uninterruptibleOverride", true)
    if cb.uninterruptibleR ~= nil then cb.uninterruptibleR, cb.uninterruptibleG, cb.uninterruptibleB = sig.locked.r, sig.locked.g, sig.locked.b end
end

-- tww (TWW): the player's own EUI profile "Zodshock v2" from The War Within, by EUI's own settings. Unit frames: a flat green bar on a
-- dark warm grey, names in class colour, no portrait, no power bar on the player and target, the health and its percent as text; each
-- frame's cast bar in its own colour. Raid and party: the same green filling the tile, names in class colour, no health text, heals on
-- the way in bright green, a dispellable debuff as a fill. Nameplates: coloured by the kind of mob. Sizes as that profile had them.
function ns.TwwUnitFrames(data, tw)
    data.portraitStyle = "none"
    for _, u in ipairs(ns.UNITS) do
        local s = data[u[1]]
        if type(s) == "table" then
            s.healthClassColored, s.healthColorMode = false, "none"
            s.customFillColor = C(tw.fill)
            s.customBgColor, s.customBgAlpha, s.bgClassColored = C(tw.bg), tw.bgAlpha, false
            -- names in white on the own frames, as in the screenshots; target of target and focus a bar in class colour
            s.leftTextClassColor, s.rightTextClassColor, s.centerTextClassColor = false, false, false
            s.leftTextColorR, s.leftTextColorG, s.leftTextColorB = 1, 1, 1
            s.highlightColor, s.highlightAlpha = C(tw.accent), 1
            s.portraitStyle = "none"
            local cast = tw.cast[u[1]]
            s.castbarClassColored = cast == nil
            if cast then s.castbarFillColor = C(cast) end
            if u[1] == "targettarget" or u[1] == "focus" then s.healthClassColored = true end
            if u[1] == "player" or u[1] == "target" then
                -- set even when absent: EUI's export may leave out a key still at its default
                s.frameWidth, s.healthHeight, s.powerHeight = tw.own.width, tw.own.health, 0
                s.healPrediction = true
                -- the name left and the health and its percent right, inside the bar (as the screenshots; the profile in use may
                -- have them above or below it). Set even when absent: the export leaves out a key at its default.
                s.leftTextContent, s.rightTextContent, s.centerTextContent = "name", "both", "none"
                s.leftTextX, s.leftTextY, s.rightTextX, s.rightTextY = 4, 0, -4, 0
                s.leftTextSize, s.rightTextSize = 15, 15
                s.bottomTextBarHeight = 0
            elseif u[1] == "focus" or u[1] == "targettarget" then
                s.frameWidth, s.healthHeight = tw.small.width, tw.small.health
                s.leftTextContent, s.rightTextContent, s.centerTextContent = "none", "none", "name" -- the name alone, centred inside
                s.centerTextX, s.centerTextY, s.centerTextSize = 0, 0, 13
                s.bottomTextBarHeight = 0
                if u[1] == "focus" then s.healPrediction = true end
            end
        end
    end
end

function ns.TwwRaidFrames(t, tw)
    local function Both(key, v) -- the party's own copy too, even where the export left it out: a table each
        t[key] = v
        t["party_" .. key] = type(v) == "table" and C(v) or v
    end
    Both("healthColorMode", "custom")
    Both("customFillColor", C(tw.fill))
    Both("customBgColor", C(tw.bg))
    t.bgDarkness, t.party_bgDarkness = tw.raidBgAlpha, tw.raidBgAlpha -- EUI's name for the ground's opacity
    Both("bgClassColored", false)
    Both("nameColorMode", "class")
    Both("healthTextMode", "none")
    Both("healPrediction", true)
    Both("healPredColor", C(tw.heal))
    t.dispelOverlay, t.party_dispelOverlay = "fill", "gradient"
    Both("dispelCustomBorder", false)
    Both("hoverBorderEnabled", true)
    Both("hoverBorderColor", C(tw.accent)) -- the gold accent on the hovered member
    Both("statusColorDead", C(tw.dead))
    Both("statusColorOffline", C(tw.offline))
    -- WoW Forever runs a modern client: absorbs are there (UnitGetTotalAbsorbs), shown striped as in the old screenshots
    Both("absorbStyle", "striped")
    Both("absorbOpacity", 90)
    Both("absorbColor", { r = 1, g = 1, b = 1 })
    -- The raid's names as "1-Lamb": EUI's own name hidden, a custom text of the group and the name in its place, class coloured.
    -- The raid only: in a party there is no group number.
    t.namePosition = "none"
    t.customText1Format, t.customText1Position = "[group]-[name]", "top"
    t.customText1ColorMode, t.customText1Size = "class", 14
    t.customText1OffsetX, t.customText1OffsetY = 0, 0
    t.nameMaxLength = 4
    -- The raid's health percent in orange in the middle, under the name
    t.healthTextMode, t.healthTextPosition, t.healthTextSize = "percent", "center", 14
    t.healthTextColorMode, t.healthTextCustomColor = "custom", C(tw.hpText)
    -- The party: its own name inside in class colour, no group number (EUI copies the raid's texts to the party
    -- unless the party has its own)
    -- The name at the top, the health percent in orange in the middle
    t.party_namePosition, t.party_nameOffsetX, t.party_nameOffsetY, t.party_nameSize = "top", 0, 0, 14
    t.party_healthTextMode, t.party_healthTextPosition, t.party_healthTextSize = "percent", "center", 14
    t.party_healthTextColorMode, t.party_healthTextCustomColor = "custom", C(tw.hpText)
    t.party_customText1Position, t.party_customText1Format = "none", ""
    t.frameWidth, t.frameHeight = tw.raid.width, tw.raid.height
    -- A thin power bar under every raid member, every role, as in the old screenshots; none in the party
    t.powerShowForHealer, t.powerShowForTank, t.powerShowForDPS = true, true, true
    t.powerHeight = tw.raid.power
    t.party_powerShowForHealer, t.party_powerShowForTank, t.party_powerShowForDPS = false, false, false
    t.partyFrameWidth, t.partyFrameHeight = tw.party.width, tw.party.height
end

function ns.TwwNameplates(t, tw)
    for key, c in pairs(tw.plates) do t[key] = C(c) end
    t.questMobColorEnabled = true
    t.bgAlpha = 0.7
    t.customBorderEnabled, t.customBorderTexture, t.customBorderSize = true, "shadow", 2
    t.healthBarHeight = 17
    -- The same text as the other looks: the level (in its difficulty colour) and the name above the bar, the health percent in it
    t.textSlotTopLeft, t.textSlotTopLeftLevelDiffOn, t.textSlotTopLeftColorMode = "levelName", true, "custom"
    t.textSlotLeft, t.textSlotRight = "none", "healthPercentNoSign"
end

-- A look's settings on a copy of the profile in use (EUI's export, decoded), or nil and why not.
function ns.BuildProfilePayload(key)
    local EUI = ns.EUI
    if not (EUI and EUI.GetActiveProfileName and EUI.ExportProfile and EUI.DecodeImportString) then
        return nil, "this EllesmereUI can't hand out its profile"
    end
    local look = (ns.themes[key] or ns.Theme()).profile
    -- Only what the look changes: no layout, cooldown spells, global settings, overrides or window skins. The rest comes from the
    -- profile in use, as EUI imports it.
    local want = { [FOLDER] = true }
    if look.soft then
        for folder in pairs(SOFTEN) do want[folder] = true end
    end
    if look.everyBar then
        for folder in pairs(EVERY_BAR) do want[folder] = true end
    end
    if look.outline then
        for folder in pairs(OUTLINE) do want[folder] = true end
    end
    if look.cast then want.EllesmereUIResourceBars = true end
    if look.signal then want.EllesmereUIRaidFrames, want.EllesmereUIResourceBars = true, true end
    if look.highlight then want.EllesmereUINameplates = true end
    if look.tww then want.EllesmereUIRaidFrames, want.EllesmereUINameplates = true, true end
    want.EllesmereUINameplates = true -- the gallery's nameplates (Plates.lua), or at least the level and the elite marks
    local exported = EUI.ExportProfile(EUI.GetActiveProfileName(), want, false, false, nil, false, false, false)
    local payload = exported and EUI.DecodeImportString(exported)
    local addons = type(payload) == "table" and type(payload.data) == "table" and payload.data.addons
    local data = type(addons) == "table" and addons[FOLDER]
    if type(data) ~= "table" then return nil, "the Unit Frames module is off" end
    if ns.ThemeUnitFrames(data, look) == 0 then return nil, "the profile has no unit frames" end
    if look.soft then
        for folder, fn in pairs(SOFTEN) do
            if type(addons[folder]) == "table" then fn(addons[folder], look) end
        end
    end
    if look.everyBar then
        for folder, fn in pairs(EVERY_BAR) do
            if type(addons[folder]) == "table" then fn(addons[folder], look.bar) end
        end
    end
    if look.cast and type(addons.EllesmereUIResourceBars) == "table" then CastBar(addons.EllesmereUIResourceBars.castBar, look.cast) end
    if look.signal then
        ns.SignalUnitFrames(data, look.signal)
        if type(addons.EllesmereUIRaidFrames) == "table" then ns.SignalRaidFrames(addons.EllesmereUIRaidFrames, look.signal) end
        if type(addons.EllesmereUIResourceBars) == "table" then SignalCastBar(addons.EllesmereUIResourceBars.castBar, look.signal) end
    end
    if look.tww then
        ns.TwwUnitFrames(data, look.tww)
        if type(addons.EllesmereUIRaidFrames) == "table" then ns.TwwRaidFrames(addons.EllesmereUIRaidFrames, look.tww) end
        if type(addons.EllesmereUINameplates) == "table" then ns.TwwNameplates(addons.EllesmereUINameplates, look.tww) end
        local rb = type(addons.EllesmereUIResourceBars) == "table" and addons.EllesmereUIResourceBars.castBar
        if type(rb) == "table" then rb.classColored = true end -- the player's cast bar in class colour
    end
    if look.highlight then Highlight(addons, look.highlight) end
    if look.tww and type(addons.EllesmereUINameplates) == "table" then
        -- TWW's nameplates wear a soft "shadow" border: in the gold accent it showed as an orange glow round the target's plate,
        -- brightest at the bar's ends. The old profile marked the target with its arrows alone, so the plate's border stays black
        -- whether it is the target or under the mouse; the gold stays on the unit frames.
        local t = addons.EllesmereUINameplates
        t.targetBorderColor, t.hoverBorderColor = { r = 0, g = 0, b = 0 }, { r = 0, g = 0, b = 0 }
        t.targetGlowBorderColor, t.hoverGlowBorderColor = false, false
    end
    if look.outline and look.borderColor then -- after the unit frames are themed: their outline is the look's already
        for folder in pairs(OUTLINE) do
            if type(addons[folder]) == "table" then Outline(addons[folder], look.borderColor, 0) end
        end
    end
    -- Last: the nameplate style chosen in the gallery, whatever the look (Plates.lua), then the look's tuning on top
    if type(addons.EllesmereUINameplates) == "table" then ns.ApplyPlates(addons.EllesmereUINameplates, ns.db.plates.style) end
    ns.ApplyTune(addons, ns.db.tune)
    return payload
end

---------------------------------------------------------------------------
-- Tuning (Look, Tune): the look's corners, outline, outline colour and bar, a little different on this profile. ns.db.tune, kept
-- with the profile (it is in its copy, ns.Snapshot): corner, border (px), color (a key of TUNE_COLORS), bar (an EUI texture name),
-- where = { uf, plates, raid }. A value left nil is the look's own. Put on the live settings, on the look's profile and on the
-- gallery's nameplates, after everything else.
---------------------------------------------------------------------------

ns.TUNE_COLORS = {
    black = { name = "Black", r = 0, g = 0, b = 0 },
    dark = { name = "Near black", r = 0.04, g = 0.04, b = 0.05 },
    grey = { name = "Grey", r = 0.25, g = 0.25, b = 0.25 },
    gold = { name = "EllesmereUI gold", r = 0.863, g = 0.655, b = 0.498 },
    amber = { name = "TWW gold", r = 1, g = 0.659, b = 0 },
    green = { name = "TWW green", r = 0.008, g = 0.514, b = 0.271 },
    blue = { name = "Electric blue", r = 0.2, g = 0.55, b = 1 },
    white = { name = "Ivory", r = 0.92, g = 0.93, b = 0.95 },
}
ns.TUNE_COLOR_ORDER = { "black", "dark", "grey", "gold", "amber", "green", "blue", "white" }
ns.TUNE_FOLDERS = { uf = FOLDER, plates = "EllesmereUINameplates", raid = "EllesmereUIRaidFrames" }

-- A colour table changed in place (its alpha stays), or a new one where there was none.
local function Paint(t, key, c)
    if type(t[key]) == "table" then t[key].r, t[key].g, t[key].b = c.r, c.g, c.b else t[key] = { r = c.r, g = c.g, b = c.b } end
end

function ns.ApplyTune(addons, tune)
    if type(addons) ~= "table" or type(tune) ~= "table" then return end
    local where = type(tune.where) == "table" and tune.where or {}
    local color = tune.color and ns.TUNE_COLORS[tune.color]
    local uf = where.uf ~= false and addons[FOLDER]
    if type(uf) == "table" then
        for _, u in ipairs(ns.UNITS) do
            local s = uf[u[1]]
            if type(s) == "table" then
                if tune.corner then s.cornerRadius = tune.corner end
                if tune.border then s.borderSize, s.borderSizePx = tune.border, false end
                if color then Paint(s, "borderColor", color) end
                if tune.bar then s.healthBarTexture = tune.bar end
            end
        end
    end
    local np = where.plates ~= false and addons.EllesmereUINameplates
    if type(np) == "table" then
        if tune.corner then np.cornerRadius = tune.corner end
        if tune.border then np.borderSize = tune.border end
        if color then Paint(np, "borderColor", color) end
        if tune.bar then np.healthBarTexture, np.castBarTexture = tune.bar, tune.bar end
    end
    local raid = where.raid ~= false and addons.EllesmereUIRaidFrames
    if type(raid) == "table" then
        if tune.corner then Both(raid, "cornerRadius", tune.corner) end
        if tune.border then Both(raid, "borderSize", tune.border) end
        if color then
            Paint(raid, "borderColor", color)
            if type(raid.party_borderColor) == "table" then Paint(raid, "party_borderColor", color) end
        end
        if tune.bar then Both(raid, "healthBarTexture", tune.bar) end
    end
end

-- Has the tuning anything to put on.
function ns.Tuned(tune)
    tune = tune or ns.db.tune
    return type(tune) == "table" and (tune.corner or tune.border or tune.color or tune.bar) and true or false
end

-- The tuning on the profile in use, live (on trial in the bar). Only the modules it is to go on.
function ns.UseTune(label)
    if not ns.CanLive() then return ns.Print("this EllesmereUI can't take changes live.") end
    local want = {}
    for k, folder in pairs(ns.TUNE_FOLDERS) do
        if ns.db.tune.where[k] ~= false then want[folder] = true end
    end
    if not next(want) then return ns.Print("nothing to tune: every kind of frame is off under Where.") end
    return ns.Live(label, function()
        local addons = ns.LiveExport(want)
        if not addons then return nil, "EllesmereUI could not hand out its profile" end
        ns.ApplyTune(addons, ns.db.tune)
        return addons
    end)
end

-- The import string for a look's profile, made from the profile in use, or nil and why not.
function ns.BuildProfile(key)
    local payload, why = ns.BuildProfilePayload(key)
    if not payload then return nil, why end
    local str = ns.EUI.EncodePayload and ns.EUI.EncodePayload(payload)
    if not str then return nil, "EllesmereUI could not encode the profile" end
    return str
end

StaticPopupDialogs["ZODUI_ELLESMERE_RELOAD"] = {
    text = "The new EllesmereUI profile is in place. Reload the interface to show it?",
    button1 = "Reload now",
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}
StaticPopupDialogs["ZODUI_ELLESMERE_SWITCHED"] = {
    text = "This profile has its own font, window skins or style. Reload the interface to show them?",
    button1 = "Reload now",
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

-- EUI's profiles, by name.
local function Profiles()
    local EUI = ns.EUI
    if not (EUI and EUI.GetProfileList) then return {} end
    local _, list = EUI.GetProfileList()
    return type(list) == "table" and list or {}
end

-- The names of EUI's profiles, sorted; mine: only those ZodUI did not make.
function ns.ProfileNames(mine)
    local ours = {}
    for _, name in pairs(ns.db and ns.db.made or {}) do ours[name] = true end
    local names = {}
    for name in pairs(Profiles()) do
        if type(name) == "string" and not (mine and ours[name]) then names[#names + 1] = name end
    end
    table.sort(names)
    return names
end

-- `base`, or `base 2`, `base 3` and so on: a name no profile has. EUI's import writes over one of the same name.
function ns.FreeName(base)
    local list = Profiles()
    if list[base] == nil then return base end
    for i = 2, 99 do
        if list[base .. " " .. i] == nil then return base .. " " .. i end
    end
end

-- The profile we made for `key` (a look's key, or "suite"), if it is still there.
function ns.OurProfile(key)
    local name = ns.db and ns.db.made[key]
    return name and Profiles()[name] ~= nil and name or nil
end

-- Switches EUI to the profile `name`, as EUI's own profile list does; ours follows.
function ns.SwitchTo(name)
    local EUI = ns.EUI
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not (EUI and EUI.SwitchProfile and EUI.GetActiveProfileName) then return ns.Print("this EllesmereUI can't switch profiles for an addon.") end
    if EUI.GetActiveProfileName() == name then return ns.Print("you are in the " .. name .. " profile.") end
    local data, reload = Profiles()[name], false
    for _, f in ipairs({ "ProfileChangesFont", "ProfileChangesWindowSkins", "ProfileChangesStyle" }) do
        if EUI[f] then
            local ok, changes = pcall(EUI[f], data)
            reload = reload or (ok and changes and true) or false
        end
    end
    if ns.db.preview then ns.LiveKeep() end -- a change on trial stays with the profile it was made in
    local ok = pcall(EUI.SwitchProfile, name)
    if not ok or EUI.GetActiveProfileName() ~= name then return ns.Print("EllesmereUI did not switch to " .. name .. ".") end
    if EUI.RefreshAllAddons then pcall(EUI.RefreshAllAddons, true) end
    ns.Apply()
    ns.Print("the " .. name .. " profile is on. Your other profiles are as they were.")
    if reload then StaticPopup_Show("ZODUI_ELLESMERE_SWITCHED") end
end

local function Import(build, name, key)
    local EUI = ns.EUI
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not (EUI and EUI.ImportProfileInteractive) then return ns.Print("this EllesmereUI takes no profiles from addons.") end
    if not name then return ns.Print("no profile made: too many profiles of that name.") end
    local ok, str, why = pcall(build)
    if not ok then str, why = nil, "EllesmereUI's profiles have changed" end
    if not str then return ns.Print("no profile made: " .. why .. ".") end
    local started, reason = EUI.ImportProfileInteractive({
        importString = str,
        profileName = name,
        source = "ZodUI Ellesmere Extension",
        callback = function(done)
            if not done then return ns.Print("no profile imported.") end
            -- The player may have named it otherwise in EUI's import page: then it is the one EUI is in
            local made = Profiles()[name] ~= nil and name or EUI.GetActiveProfileName and EUI.GetActiveProfileName()
            if key and ns.db and made then ns.db.made[key] = made end
            StaticPopup_Show("ZODUI_ELLESMERE_RELOAD")
        end,
    })
    if started == false and tostring(reason):find("pending") then
        -- One import at a time in EUI: one left open (its page in EUI's window, or the window closed in a fight) holds the next
        ns.Print("EllesmereUI has an import open already. Finish it or close EllesmereUI's window, then try again.")
    elseif started == false then
        ns.Print("EllesmereUI did not start the import: " .. tostring(reason) .. ".")
    end
    return started ~= false
end
ns.ImportBuilt = Import

-- A look's new profile made live: EUI's public SaveCurrentAsProfile copies the profile in use under a name no profile has and
-- switches to the copy (the same font, skins and styles, so no reload), then the look goes on it as on trial (Live.lua). Undone, EUI
-- goes back to the profile from before and the copy is deleted.
function ns.CanMakeLive()
    local E = ns.EUI
    return ns.CanLive() and E.SaveCurrentAsProfile and E.SwitchProfile and true or false
end

function ns.MakeLookProfile(key)
    local E = ns.EUI
    if InCombatLockdown() then return ns.Print("not in combat.") end
    local name, from = ns.FreeName(ns.themes[key].name), E.GetActiveProfileName()
    if not name then return ns.Print("no profile made: too many profiles of that name.") end
    if ns.db.preview then ns.LiveKeep() end -- a change on trial stays with the profile it was made in
    local ok = pcall(E.SaveCurrentAsProfile, name)
    if ok and E.GetActiveProfileName() ~= name and Profiles()[name] ~= nil then ok = pcall(E.SwitchProfile, name) end
    if not ok or E.GetActiveProfileName() ~= name then return ns.Print("EllesmereUI did not make the profile " .. name .. ".") end
    ns.db.made[key] = name
    ns.Apply() -- ours follows EUI into the new profile, with the look it is made for (ns.CheckProfile)
    local on = ns.Live(ns.themes[key].name .. "'s new profile \"" .. name .. "\"", function()
        local payload, why = ns.BuildProfilePayload(key)
        return payload and payload.data.addons, why
    end)
    if on then
        ns.db.preview.made = { key = key, name = name, from = from }
    else
        ns.Print("the profile " .. name .. " is made, as a copy of " .. tostring(from) .. ": Reapply look puts the look on it.")
    end
    return on
end

-- A new look profile undone (ns.LiveUndo): EUI back to the profile it was made from, the copy deleted where EUI lets an addon.
function ns.UnmakeLookProfile(p, quiet)
    local E, m = ns.EUI, p.made
    local ok = Profiles()[m.from] ~= nil and pcall(E.SwitchProfile, m.from)
    if ok and E.RefreshAllAddons then pcall(E.RefreshAllAddons, true) end
    if ns.db.made[m.key] == m.name then ns.db.made[m.key] = nil end
    local gone = ok and E.GetActiveProfileName() == m.from and E.DeleteProfile and pcall(E.DeleteProfile, m.name) and Profiles()[m.name] == nil
    if gone then ns.db.byProfile[m.name] = nil end
    ns.Apply()
    ns.ShowLiveBar()
    if not ok then return ns.Print("EllesmereUI did not go back to " .. tostring(m.from) .. ": the new profile stays.") end
    if not gone then ns.Print("the profile " .. m.name .. " stays in EllesmereUI's list: delete it there if you don't want it.") end
    if not quiet then ns.Print(m.name .. " undone: back on " .. m.from .. ".") end
end

-- A look's own profile: made the first time, from the profile in use, under a name no profile has (live where EUI lets us, else
-- by its import); after that, switched to.
function ns.UseLookProfile(key)
    key = ns.themes[key] and key or ns.db.theme
    local name = ns.OurProfile(key)
    if name then return ns.ChooseLook(key) end
    if ns.CanMakeLive() then return ns.MakeLookProfile(key) end
    Import(function() return ns.BuildProfile(key) end, ns.FreeName(ns.themes[key].name), key)
end
function ns.ImportProfile() ns.UseLookProfile(ns.db.theme) end

-- Choosing a look (a card, the dropdown, "Switch to it", /zodeui look): the look, and its own profile when it has one, so the frames
-- and the ornaments are the same look. EUI goes to that profile first and ours follows it (ns.CheckProfile takes up the look the
-- profile was made for). Already in it, or no profile made yet: the look alone, in the profile in use.
function ns.ChooseLook(key)
    if not (ns.themes[key] and ns.db) then return end
    local EUI, name = ns.EUI, ns.OurProfile(key)
    if name and EUI.GetActiveProfileName and EUI.GetActiveProfileName() ~= name then
        ns.SwitchTo(name) -- says why when it can't (in combat, an old EUI)
        if EUI.GetActiveProfileName() ~= name then return end
    end
    ns.UseTheme(key) -- done already after a switch; in the profile in use, the look asked for
    ns.Apply()
end

-- A look's profile made again from itself, with the look's latest bars, borders and corners; the rest of it as you left it. Only our
-- own profile, under its own name, so it is switched to first. Live where EUI takes it (Live.lua: on trial until kept); else EUI's
-- import writes it over, as it does for the addon that asks for that name, and asks to reload.
function ns.UpdateLookProfile(key)
    local name, EUI = ns.OurProfile(key), ns.EUI
    if not name then return ns.UseLookProfile(key) end
    if EUI.GetActiveProfileName() ~= name then
        ns.SwitchTo(name)
        if EUI.GetActiveProfileName() ~= name then return end
    end
    if ns.CanLive() then
        return ns.Live(ns.themes[key].name .. "'s colours, bars and borders again", function()
            local payload, why = ns.BuildProfilePayload(key)
            return payload and payload.data.addons, why
        end)
    end
    Import(function() return ns.BuildProfile(key) end, name, key)
end

---------------------------------------------------------------------------
-- The suite's profile: the same way, the player's own layout with room for the metal
---------------------------------------------------------------------------

local ROOM = 18 -- between a frame and the screen's edge, in the screen's pixels: what a corner reaches outside its frame

-- How far, in the screen's pixels, `r` must go to be ROOM from each edge it is too close to. One too far off the screen is the player's choice.
local function Move(r, screen)
    local function Gap(d) return d < ROOM and d > -8 and ROOM - d or 0 end
    local left, right = Gap(r.l - screen.l), Gap(screen.r - r.r)
    local down, up = Gap(r.b - screen.b), Gap(screen.t - r.t)
    return left > 0 and left or -right, down > 0 and down or -up
end

local function Shift(pos, dx, dy)
    if type(pos) ~= "table" or type(pos.x) ~= "number" or type(pos.y) ~= "number" then return end
    if pos.x == 0 and pos.y == 0 then return end -- EUI's mark for "tied to another frame"
    pos.x, pos.y = pos.x + dx, pos.y + dy
end

local FIT = {}

-- The bars' block goes up with what stands on it. A bar tied to another in EUI follows that one.
function FIT.EllesmereUIActionBars(data, screen)
    for _, bar in pairs(type(data.bars) == "table" and data.bars or {}) do
        -- larger key names cover the icons
        if type(bar) == "table" and type(bar.keybindFontSize) == "number" then bar.keybindFontSize = math.min(bar.keybindFontSize, 13) end
    end
    local block, rects = ns.BarBlock()
    if not block or type(data.barPositions) ~= "table" then return end
    local _, dy = Move(block, screen)
    if dy <= 0 then return end
    for _, r in ipairs(rects) do
        if r.b >= block.b - 4 and r.b < block.t + 60 and r.l < block.r and r.r > block.l then Shift(data.barPositions[r.key], 0, dy / r.s) end
    end
end

-- The map comes in from the edge. A clock or a zone name laid across its border would lie across the metal.
function FIT.EllesmereUIMinimap(data, screen)
    local m, f = data.minimap, ns.Usable("Minimap")
    local r = f and ns.Rect(f)
    if type(m) ~= "table" or not r then return end
    local dx, dy = Move(r, screen)
    Shift(m.position, dx / r.s, dy / r.s)
    if (m.clockPosition or "top") == "top" and (m.clockOffsetY or 0) > 0 then
        m.clockOffsetY = -1
        m.clockScale = math.min(m.clockScale or 1.15, 1.6)
    end
    if (m.locationPosition or "bottom") == "bottom" and (m.locationOffsetY or 0) < 0 then
        m.locationPosition, m.locationOffsetY = "belowMap", -3
        m.locationScale = math.min(m.locationScale or 1.15, 1.2)
    end
end

-- The chat's frame lies round EUI's panel, which is larger than the chat window.
function FIT.EllesmereUIChat(data, screen)
    local c, r = data.chat, ns.ChatRect()
    if type(c) ~= "table" or not r then return end
    local dx, dy = Move(r, screen)
    Shift(c.chatPosition, dx / screen.s, dy / screen.s)
end

-- Meters at the right edge get narrower: their left side stays clear of what stands beside them.
function FIT.EllesmereUIDamageMeters(data, screen)
    local windows = type(data.dm) == "table" and data.dm.windows
    if type(windows) ~= "table" then return end
    local rects, up, down = {}, 0, 0
    for i = 1, 5 do
        local f = ns.Usable("EllesmereUIDMFrame" .. i)
        rects[i] = f and f:IsVisible() and ns.Rect(f) or nil
        if rects[i] and type(windows[i]) == "table" then
            local _, dy = Move(rects[i], screen)
            up, down = math.max(up, dy), math.min(down, dy)
        end
    end
    local dy = up > 0 and up or down -- all the same way: they stand on each other
    for i = 1, 5 do
        local r, w = rects[i], windows[i]
        if r and type(w) == "table" then
            local dx = Move(r, screen)
            if dx < 0 and type(w.width) == "number" and w.width + dx / r.s >= 180 then
                w.width = w.width + dx / r.s
                local p = type(w.position) == "table" and w.position.point or "TOPLEFT"
                dx = p:find("LEFT") and 0 or p:find("RIGHT") and dx or dx / 2
            end
            Shift(w.position, dx / r.s, dy / r.s)
        end
    end
end
ns.FIT = FIT

function ns.BuildSuiteProfile()
    local EUI = ns.EUI
    if not (EUI and EUI.GetActiveProfileName and EUI.ExportProfile and EUI.DecodeImportString and EUI.EncodePayload) then
        return nil, "this EllesmereUI can't hand out its profile"
    end
    -- The frames are measured where they stand: in the suite's own profile there is nothing to do, and over itself it can't be imported.
    local mine = ns.db.made.suite or ns.SUITE_PROFILE
    if EUI.GetActiveProfileName() == mine then return nil, "you are in the " .. mine .. " profile; switch to your own first" end
    local screen = ns.Rect(UIParent)
    if not screen then return nil, "the screen has no size" end
    local want = {}
    for folder in pairs(FIT) do want[folder] = true end
    local exported = EUI.ExportProfile(EUI.GetActiveProfileName(), want, false, false, nil, false, false, false)
    local payload = exported and EUI.DecodeImportString(exported)
    local addons = type(payload) == "table" and type(payload.data) == "table" and payload.data.addons
    if type(addons) ~= "table" or not next(addons) then return nil, "none of EllesmereUI's modules the suite is drawn on is on" end
    for folder, fit in pairs(FIT) do
        if type(addons[folder]) == "table" then fit(addons[folder], screen) end
    end
    local str = EUI.EncodePayload(payload)
    if not str then return nil, "EllesmereUI could not encode the profile" end
    return str
end

-- The same: made once, then switched to.
function ns.ImportSuiteProfile()
    local name = ns.OurProfile("suite")
    if name then return ns.SwitchTo(name) end
    Import(ns.BuildSuiteProfile, ns.FreeName(ns.SUITE_PROFILE), "suite")
end
