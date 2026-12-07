local ADDON, ns = ...

-- ZodUI Ellesmere Extension: themes for EllesmereUI (EUI). See docs/FEASIBILITY.md for what it may touch and why.
-- The rules every file keeps:
--   * nothing of EUI's is replaced, hooked or written to; only its public functions are called, each tested for first
--   * an EUI frame is only ever a parent and an anchor for frames of our own
--   * frames are made and placed out of combat (ns.OutOfCombat)

ns.EUI = type(EllesmereUI) == "table" and EllesmereUI or nil

ns.DEFAULTS = {
    version = 3,
    theme = "ashen",
    enabled = true,
    alpha = 100,
    tint = { r = 1, g = 1, b = 1 },
    classColor = true, -- on the styles made for it
    shine = true,
    units = { player = true, target = true, focus = true, pet = true, targettarget = true, focustarget = true, boss = true, party = true },
    style = "corners", -- a key of the theme's styles, "myclass" or "none"
    size = 28,
    outset = 6,
    portraits = { player = true, target = true },
    portraitSize = 50,
    portraitX = -2,
    portraitY = 0,
    crest = false,
    crestWidth = 320,
    -- crestPos = { point, relPoint, x, y }, once moved
}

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

-- 0.1.0 kept its defaults in the save: those the player left alone follow the new ones.
local OLD = { portraitSize = 58, portraitX = 4 }

function ns.LoadDB()
    local saved = ZodUIEllesmereDB
    if type(saved) == "table" and not saved.version then
        for k, v in pairs(OLD) do
            if saved[k] == v then saved[k] = nil end
        end
    end
    -- Before version 3 the presets turned the crest on by themselves.
    if type(saved) == "table" and saved.version ~= ns.DEFAULTS.version then
        saved.crest, saved.version = nil, nil
    end
    ZodUIEllesmereDB = Fill(type(ZodUIEllesmereDB) == "table" and ZodUIEllesmereDB or {}, ns.DEFAULTS)
    ns.db = ZodUIEllesmereDB
    if type(ns.db.crestPos) ~= "table" then ns.db.crestPos = nil end
end

function ns.Reset()
    wipe(ns.db)
    Fill(ns.db, ns.DEFAULTS)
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
        ns.ApplyDecor()
        ns.ApplyCrest()
    end)
    ns.RefreshPreviews()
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
        ns.RegisterCrest()
        -- EUI's options closed: a unit frame may have been turned on there.
        if ns.EUI and ns.EUI.RegisterOnHide then ns.EUI:RegisterOnHide(ns.Apply) end
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.Apply()
        C_Timer.After(2, ns.Apply) -- EUI may build its frames a moment later
    else -- the fight is over
        local todo = waiting
        waiting = {}
        for _, fn in pairs(todo) do fn() end
    end
end)

function ns.Status()
    ns.Print("EllesmereUI plugin API " .. tostring(ns.EUI and ns.EUI.PLUGIN_API_VERSION or "none")
        .. ", SharedMedia " .. ns.MediaStatus()
        .. ", ornaments " .. (ns.db.enabled and "on" or "off") .. ".")
    local found, missing = ns.FoundFrames()
    ns.Print("frames found: " .. (#found > 0 and table.concat(found, ", ") or "none") .. "."
        .. (#missing > 0 and (" Not there (off in EllesmereUI?): " .. table.concat(missing, ", ") .. ".") or ""))
end

SLASH_ZODUIELLESMERE1 = "/zodeui"
SlashCmdList.ZODUIELLESMERE = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "status" then return ns.Status() end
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
