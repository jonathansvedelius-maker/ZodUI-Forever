local ADDON, ns = ...

-- ZodUI Ellesmere Extension: themes for EllesmereUI (EUI). See docs/FEASIBILITY.md for what it may touch and why.
-- The rules every file keeps:
--   * nothing of EUI's is replaced or hooked; only its public functions are called, each tested for first. EUI's settings change
--     only through them: an import, or live through EllesmereUI.ApplyProfileData and RefreshAllAddons (Live.lua)
--   * an EUI frame is only ever a parent and an anchor for frames of our own
--   * frames are made and placed out of combat (ns.OutOfCombat)

ns.EUI = type(EllesmereUI) == "table" and EllesmereUI or nil

ns.DEFAULTS = {
    version = 4,
    theme = "ashen",
    enabled = true,
    alpha = 100,
    tint = { r = 1, g = 1, b = 1 },
    classColor = true, -- on the styles made for it
    shine = true,
    calm = true, -- no light for combat and aggro while alone
    effects = { health = true, mana = true, execute = true, aggro = true, combat = true, resting = true, elite = true, death = true, burst = true, party = true },
    units = { player = true, target = true, focus = true, pet = true, targettarget = true, focustarget = true, boss = true, party = true },
    style = "corners", -- a key of the theme's styles, "myclass" or "none"
    -- another style on one kind of frame: "same" as style, or "who" (Themes.lua)
    styles = { target = "same", focus = "same", pet = "same", targettarget = "same", focustarget = "same", boss = "same", party = "same" },
    castbars = true,
    shadows = true, -- Enamel's shadow under each frame (Shadow.lua); only in a look that has one
    -- the metal round the rest of the screen (Suite.lua)
    suite = { on = true, only = false, metal = "ashen", gem = "class", bars = true, slimBars = false, minimap = true, chat = true, meters = true, raid = true, tooltips = true, castbars = true,
        size = 84, wing = 200, chatTabs = 18, raidTop = 16 },
    slim = true, -- the painted styles' thin edition
    size = 28,
    smallSize = 9, -- the most it is on the small frames
    outset = 6,
    portraits = { player = true, target = true, focus = false },
    portraitFit = true, -- its size and place follow the frame's height
    portraitSize = 50,
    portraitX = -2,
    portraitY = 0,
    -- and each one's own move: right and up
    portraitMove = { player = { x = 0, y = 0 }, target = { x = 0, y = 0 }, focus = { x = 0, y = 0 } },
    -- Kept, not settings: each look's settings as you left them (Themes.lua), and every EllesmereUI profile's as you left them
    -- (ns.CheckProfile). profile: the EUI profile the settings above belong to.
    looks = {},
    byProfile = {},
    profile = false,
    made = {}, -- the EllesmereUI profiles we made: a look's key (or "suite") -> the profile's name
    -- The nameplate gallery (Plates.lua), the same in every profile: the style ("look": the look's own), the level in front of
    -- the name, the elite and rare marks. platesBackup: each EUI profile's nameplates from before the gallery first changed them.
    plates = { style = "look", level = true, elite = true, scale = 100 }, -- scale: the enemy plates' size in percent
    platesBackup = {},
    -- The look a little different on this profile (Look, Tune; Profile.lua): corner, border, color, bar; nil is the look's own
    tune = { where = { uf = true, plates = true, raid = true } },
    -- Kept for every profile: your own nameplate styles (Plates.lua), the rules by where you are (Situations.lua), the
    -- snapshots of single modules and which modules the next one takes (Snapshots.lua)
    myPlates = {},
    myPlatesNext = 0,
    situations = { on = false, tell = true, rules = {
        dungeon = { profile = "keep", plates = "keep" }, raid = { profile = "keep", plates = "keep" },
        pvp = { profile = "keep", plates = "keep" }, world = { profile = "keep", plates = "keep" } } },
    snapshots = {},
    snapWhich = { uf = false, raid = true, plates = true },
}
-- What a profile's copy leaves out: the copies themselves, and the profiles we made, which are everyone's.
local KEPT = { byProfile = true, profile = true, version = true, made = true, haloOutline = true, plates = true, platesBackup = true,
    preview = true, myPlates = true, myPlatesNext = true, situations = true, snapshots = true, snapWhich = true }

-- A value the game keeps to itself counts as not known.
function ns.Known(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end
ns.Copy = Copy

-- Gives `db` every default it lacks or holds as the wrong type (an older or broken save).
local function Fill(db, defaults)
    for k, d in pairs(defaults) do
        if type(db[k]) ~= type(d) then
            db[k] = Copy(d)
        elseif type(d) == "table" then
            Fill(db[k], d)
        end
    end
    return db
end

-- The styles that were 0.11.0's Halo by default: a glow in a class's colour.
local HALO_GLOW = { glow = true, myclass = true, prism = true, who = true }
local HALO_FIX = 2 -- which of the changes below a save has had

-- 0.18.0: the Signal and Linear looks are gone. A save on one of them goes to Halo (as Halo was left in it, or Halo's own the first
-- time), what was kept for them goes, and so does Linear's status ring. Linear's round suite lines were Enamel's too: Enamel's.
local GONE = { signal = "halo", linear = "halo" }
local function Gone(t)
    if type(t) ~= "table" then return end
    if GONE[t.theme] then
        if type(t.looks) == "table" and type(t.styles) == "table" and type(t.suite) == "table" then
            ns.UseTheme(GONE[t.theme], t)
        else
            t.theme = GONE[t.theme]
        end
    end
    if type(t.looks) == "table" then t.looks.signal, t.looks.linear = nil, nil end
    if type(t.suite) == "table" and t.suite.metal == "linear" then t.suite.metal = "enamel" end
    t.statusRing = nil
end

-- 0.1.0 kept its defaults in the save: those the player left alone follow the new ones.
local OLD = { portraitSize = 58, portraitX = 4 }

function ns.LoadDB()
    local saved = ZodUIEllesmereDB
    if type(saved) == "table" and not saved.version then
        for k, v in pairs(OLD) do
            if saved[k] == v then saved[k] = nil end
        end
    end
    -- Before version 4 slim was off unless chosen, and there was a crest.
    if type(saved) == "table" and saved.version ~= ns.DEFAULTS.version then
        saved.slim, saved.version, saved.crest, saved.crestWidth, saved.crestPos = nil, nil, nil, nil, nil
    end
    -- 0.11.0 had, for a day, one portrait in the middle: it is gone
    if type(saved) == "table" then
        saved.portraitCenter = nil
        if type(saved.portraitMove) == "table" then saved.portraitMove.center = nil end
    end
    -- 0.11.0's Halo drew a square glowing line on the frames, over EllesmereUI's dark round outline: once, it goes, in the look in
    -- use, the one kept for later and those of the other profiles, and on the frames with a style of their own (the preset gave
    -- the target and focus "By who it is"; 0.11.1, haloOutline true, missed those). A glow chosen after this stays.
    if type(saved) == "table" and saved.haloOutline ~= HALO_FIX then
        local function Off(look)
            if HALO_GLOW[look.style] then look.style = "none" end
            for unit, key in pairs(type(look.styles) == "table" and look.styles or {}) do
                if HALO_GLOW[key] then look.styles[unit] = "same" end
            end
        end
        local function NoGlow(t)
            if type(t) ~= "table" then return end
            if t.theme == "halo" then Off(t) end
            local look = type(t.looks) == "table" and t.looks.halo
            if type(look) == "table" then Off(look) end
        end
        NoGlow(saved)
        for _, t in pairs(type(saved.byProfile) == "table" and saved.byProfile or {}) do NoGlow(t) end
    end
    ZodUIEllesmereDB = Fill(type(ZodUIEllesmereDB) == "table" and ZodUIEllesmereDB or {}, ns.DEFAULTS)
    ns.db = ZodUIEllesmereDB
    ns.db.haloOutline = HALO_FIX -- a new save has nothing to change
    Gone(ns.db)
    for _, t in pairs(ns.db.byProfile) do Gone(t) end
    ns.db.made.signal, ns.db.made.linear = nil, nil -- their EllesmereUI profiles stay, as any profile of yours, until you delete them
    ns.LoadMyPlates()
end

-- A copy of the settings, without what is kept for other profiles.
function ns.Snapshot(db)
    local t = {}
    for k, v in pairs(db) do
        if not KEPT[k] then t[k] = Copy(v) end
    end
    return t
end

-- Every EllesmereUI profile has its own: when EUI has switched to another, the settings left behind are kept for that one, and
-- the new one's are taken up (or, the first time, the ones in use go on). EUI tells no one of a switch: this is asked whenever we draw.
-- Returns true when it changed.
function ns.CheckProfile()
    local EUI, db = ns.EUI, ns.db
    local name = db and EUI and EUI.GetActiveProfileName and EUI.GetActiveProfileName()
    if type(name) ~= "string" or name == db.profile then return false end
    local old = db.profile
    if old then db.byProfile[old] = ns.Snapshot(db) end
    local saved = db.byProfile[name]
    if old and type(saved) == "table" then
        for k in pairs(db) do
            if not KEPT[k] then db[k] = nil end
        end
        for k, v in pairs(saved) do db[k] = Copy(v) end
        Fill(db, ns.DEFAULTS)
    end
    db.profile = name
    -- A profile we made for a look always comes with that look, not only the first time. Before 0.18.0 the look last chosen in it
    -- came back instead (a card picked while in another look's profile was saved with that profile): "Switch to it" then showed
    -- some other look than the one asked for.
    local key = ns.LookOfProfile(name)
    if key then ns.UseTheme(key) end
    return old ~= nil and old ~= false
end

-- The look whose own profile `name` is (db.made), or nil. Two looks never share one; if an old save says so, neither wins.
function ns.LookOfProfile(name)
    local found
    for key, made in pairs(ns.db and ns.db.made or {}) do
        if made == name and key ~= "suite" and ns.themes[key] then
            if found then return nil end
            found = key
        end
    end
    return found
end

-- This profile's settings back to the defaults; the other profiles' stay.
function ns.Reset()
    local kept = {}
    for k in pairs(KEPT) do kept[k] = ns.db[k] end
    wipe(ns.db)
    for k, v in pairs(kept) do ns.db[k] = v end
    Fill(ns.db, ns.DEFAULTS)
    ns.db.haloOutline = HALO_FIX
    ns.Apply()
end

function ns.Print(msg)
    print("|cffdcb873ZodUI Ellesmere:|r " .. msg)
end

-- Runs fn now, or when the fight is over. One waiting call for each key.
local waiting = {}
function ns.OutOfCombat(key, fn)
    if InCombatLockdown() then
        waiting[key] = fn
    else
        waiting[key] = nil
        fn()
    end
end

-- Shows the settings everywhere. Safe at any time and any number of times.
function ns.Apply()
    if not ns.db then return end
    ns.OutOfCombat("apply", function()
        -- EUI's profile first: a switch there brings this profile's own look. ZodUI told the look before it would hear the one
        -- left behind, then the new one at the next draw, and ask for a reload then (after a hearthstone, a quest).
        ns.CheckProfile()
        -- ZodUI's own windows and panels in the same look, when it is set to follow ours (an older ZodUI has no FollowLook)
        local Z = type(ZodUI) == "table" and type(ZodUI.api) == "table" and ZodUI.api
        if Z and type(Z.FollowLook) == "function" then Z.FollowLook(ns.Theme().follows or ns.db.theme) end -- a look may wear another's skin
        ns.ApplyDecor()
        ns.ApplySuite()
    end)
    ns.RefreshPreviews()
end

-- A unit frame changed its size: everything is fitted again, a moment later.
local fitting
function ns.Refit()
    if fitting then return end
    fitting = true
    C_Timer.After(0.2, function()
        fitting = nil
        ns.Apply()
    end)
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        f:UnregisterEvent("ADDON_LOADED")
        ns.LoadDB()
    elseif event == "PLAYER_LOGIN" then
        ns.RegisterOptions()
        -- EUI's options closed: a unit frame may have been turned on there.
        if ns.EUI and ns.EUI.RegisterOnHide then ns.EUI:RegisterOnHide(ns.Apply) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.Apply()
        C_Timer.After(2, ns.Apply) -- EUI may build its frames a moment later
    else -- the fight is over
        local todo = waiting
        waiting = {}
        for _, fn in pairs(todo) do fn() end
        C_Timer.After(1, ns.FollowProfile) -- EUI switches a spec's profile when a fight ends
    end
end)

-- EUI may have switched its profile (a spec's own, or in its options): ours follows.
function ns.FollowProfile()
    if not ns.db then return end
    local EUI = ns.EUI
    local name = EUI and EUI.GetActiveProfileName and EUI.GetActiveProfileName()
    if type(name) == "string" and name ~= ns.db.profile then ns.Apply() end
end
local spec = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do pcall(spec.RegisterEvent, spec, e) end
spec:SetScript("OnEvent", function() C_Timer.After(1, ns.FollowProfile) end)

function ns.Status()
    ns.Print("EllesmereUI plugin API " .. tostring(ns.EUI and ns.EUI.PLUGIN_API_VERSION or "none")
        .. ", SharedMedia " .. ns.MediaStatus()
        .. ", ornaments " .. (ns.db.enabled and "on" or "off") .. ".")
    local found, missing = ns.FoundFrames()
    ns.Print("frames found: " .. (#found > 0 and table.concat(found, ", ") or "none") .. "."
        .. (#missing > 0 and (" Not there (off in EllesmereUI?): " .. table.concat(missing, ", ") .. ".") or ""))
    for part, err in pairs(ns.suiteErrors) do ns.Print("the suite's " .. part .. " could not be drawn: " .. err) end
end

SLASH_ZODUIELLESMERE1 = "/zodeui"
SlashCmdList.ZODUIELLESMERE = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "status" then return ns.Status() end
    if msg == "effects" then return ns.ShowEffects() end
    local look = msg:match("^look%s*(%a*)$") or (ns.themes[msg] and msg) or (msg == "ashen light" and "ashen")
    if look then
        if look == "" then look = ({ ashen = "halo", halo = "enamel", enamel = "tww" })[ns.db.theme] or "ashen" end -- the next one
        if not ns.themes[look] then return ns.Print("looks: " .. table.concat(ns.LookKeys(), ", ") .. ".") end
        ns.ChooseLook(look)
        return ns.Print("the look is " .. ns.Theme().name .. ". /zodeui look switches to the next.")
    end
    local made = msg:match("^profile%s+(%a+)$") -- /zodeui profile enamel: the look's own EllesmereUI profile, made, or made again
    -- from itself with the look's latest settings (Profile.lua, UpdateLookProfile)
    if made then
        if not ns.themes[made] then return ns.Print("looks: " .. table.concat(ns.LookKeys(), ", ") .. ".") end
        if InCombatLockdown() then return ns.Print("not in combat.") end
        return ns.UpdateLookProfile(made)
    end
    if msg == "on" or msg == "off" then
        ns.db.enabled = msg == "on"
        ns.Apply()
        return ns.Print("ornaments are " .. msg .. ".")
    end
    if InCombatLockdown() then return ns.Print("the settings can't open in combat.") end
    if ns.EUI and ns.EUI.RegisterPlugin and ns.EUI.OpenPlugin then
        ns.EUI.OpenPlugin(ADDON)
    else
        ns.Print("this EllesmereUI has no plugin pages. /zodeui on, off and status still work.")
    end
end
