local _, ns = ...

-- A themed EUI profile: the player's own unit frames with the theme's bars and borders, under a new name. EUI exports
-- the active profile, we change a few values in that copy, and EUI's own import window asks the player to confirm it.
-- The profile they had is not changed.

local FOLDER = "EllesmereUIUnitFrames"

-- Changes the copy's unit tables, those it has. Returns how many.
function ns.ThemeUnitFrames(data, look)
    local n = 0
    for _, u in ipairs(ns.UNITS) do
        local s = data[u[1]]
        if type(s) == "table" then
            n = n + 1
            s.healthBarTexture = look.bar
            s.borderTexture = look.border
            s.borderSize = look.borderSize
            s.borderSizePx = false -- an exact size belongs to the border it was chosen for
            s.borderColor = { r = 1, g = 1, b = 1 }
            s.borderAlpha = 1
            s.borderTextureOffset, s.borderTextureOffsetY = look.borderOffset, look.borderOffset
            s.borderTextureShiftX, s.borderTextureShiftY = 0, 0
            s.borderClassColored, s.borderGradientEnabled = false, false
        end
    end
    return n
end

-- The import string, or nil and why not.
function ns.BuildProfile()
    local EUI = ns.EUI
    if not (EUI and EUI.GetActiveProfileName and EUI.ExportProfile and EUI.DecodeImportString and EUI.EncodePayload) then
        return nil, "this EllesmereUI can't hand out its profile"
    end
    -- Unit Frames only: no layout, cooldown spells, global settings, overrides or window skins.
    local exported = EUI.ExportProfile(EUI.GetActiveProfileName(), { [FOLDER] = true }, false, false, nil, false, false, false)
    local payload = exported and EUI.DecodeImportString(exported)
    local addons = type(payload) == "table" and type(payload.data) == "table" and payload.data.addons
    local data = type(addons) == "table" and addons[FOLDER]
    if type(data) ~= "table" then return nil, "the Unit Frames module is off" end
    if ns.ThemeUnitFrames(data, ns.Theme().profile) == 0 then return nil, "the profile has no unit frames" end
    local str = EUI.EncodePayload(payload)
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

local function Import(build, name)
    local EUI = ns.EUI
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not (EUI and EUI.ImportProfileInteractive) then return ns.Print("this EllesmereUI takes no profiles from addons.") end
    local ok, str, why = pcall(build)
    if not ok then str, why = nil, "EllesmereUI's profiles have changed" end
    if not str then return ns.Print("no profile made: " .. why .. ".") end
    local started, reason = EUI.ImportProfileInteractive({
        importString = str,
        profileName = name,
        source = "ZodUI Ellesmere Extension",
        callback = function(done)
            if done then StaticPopup_Show("ZODUI_ELLESMERE_RELOAD") else ns.Print("no profile imported.") end
        end,
    })
    if started == false then ns.Print("EllesmereUI did not start the import: " .. tostring(reason) .. ".") end
end

function ns.ImportProfile() Import(ns.BuildProfile, ns.Theme().name) end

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
    if EUI.GetActiveProfileName() == ns.SUITE_PROFILE then return nil, "you are in the " .. ns.SUITE_PROFILE .. " profile; switch to your own first" end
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

function ns.ImportSuiteProfile() Import(ns.BuildSuiteProfile, ns.SUITE_PROFILE) end
