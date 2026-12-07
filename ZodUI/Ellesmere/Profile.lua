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
    text = "The themed EllesmereUI profile is in place. Reload the interface to show it?",
    button1 = "Reload now",
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true,
}

function ns.ImportProfile()
    local EUI = ns.EUI
    if InCombatLockdown() then return ns.Print("not in combat.") end
    if not (EUI and EUI.ImportProfileInteractive) then return ns.Print("this EllesmereUI takes no profiles from addons.") end
    local ok, str, why = pcall(ns.BuildProfile)
    if not ok then str, why = nil, "EllesmereUI's profiles have changed" end
    if not str then return ns.Print("no profile made: " .. why .. ".") end
    local started, reason = EUI.ImportProfileInteractive({
        importString = str,
        profileName = ns.Theme().name,
        source = "ZodUI Ellesmere Extension",
        callback = function(done)
            if done then StaticPopup_Show("ZODUI_ELLESMERE_RELOAD") else ns.Print("no profile imported.") end
        end,
    })
    if started == false then ns.Print("EllesmereUI did not start the import: " .. tostring(reason) .. ".") end
end
