local _, ns = ...

-- Live: EllesmereUI's settings changed while you watch, with no import and no reload (the player's choice, 2026-12-13).
-- The new settings are made as before, on a copy of the profile in use (EUI's own export), and handed to EUI's public
-- EllesmereUI.ApplyProfileData, the step its own import uses: it puts the copy in the profile's tables and fills what the copy
-- leaves out with EUI's defaults. EllesmereUI.RefreshAllAddons then draws every module again, as a switch of profile in EUI's
-- own list does. What EUI only takes at a reload (the font, the window skins, a module's style) is never in these copies.
--
-- A change is a preview until it is kept: the bar at the top of the screen keeps it or undoes it. Undone, the profile's
-- settings from before the first change go back, the same way. Not kept before a reload or a crash: put back at the next login.
-- ns.db.preview = { profile = the EUI profile, before = folder -> settings, plates = the gallery's choices before, tune = the
-- look's tuning before (Profile.lua), label, made = { key, name, from } when the change is a look's new profile (MakeLookProfile) }

-- This EllesmereUI takes changes live.
function ns.CanLive()
    local E = ns.EUI
    return (E and E.ApplyProfileData and E.RefreshAllAddons and E.ExportProfile and E.DecodeImportString
        and E.GetActiveProfileName) and true or false
end

-- A copy of the profile in use, its modules `want` (folder -> true) only, or nil.
local function Export(want)
    local E = ns.EUI
    local ok, exported = pcall(E.ExportProfile, E.GetActiveProfileName(), want, false, false, nil, false, false, false)
    local payload = ok and exported and E.DecodeImportString(exported)
    local addons = type(payload) == "table" and type(payload.data) == "table" and payload.data.addons
    return type(addons) == "table" and addons or nil
end
ns.LiveExport = Export

-- The preview starts: the settings of `folders` as they are now, kept to go back to. Again in the same preview: only the
-- modules it does not hold yet. False, and why, when nothing may change now.
function ns.LiveStart(folders)
    if InCombatLockdown() then return false, "not in combat" end
    if not ns.CanLive() then return false, "this EllesmereUI can't take changes live" end
    local name = ns.EUI.GetActiveProfileName()
    local p = ns.db.preview
    if p and p.profile ~= name then -- EUI is in another profile now: that preview can't be undone here, so it stays
        ns.db.preview, p = nil, nil
    end
    if not p then
        p = { profile = name, before = {}, plates = ns.Copy(ns.db.plates), tune = ns.Copy(ns.db.tune) }
        ns.db.preview = p
    end
    local missing
    for folder in pairs(folders) do
        if p.before[folder] == nil then
            missing = missing or {}
            missing[folder] = true
        end
    end
    if missing then
        local now = Export(missing)
        if not now then
            if not next(p.before) then ns.db.preview = nil end
            return false, "EllesmereUI could not hand out its profile"
        end
        for folder in pairs(missing) do p.before[folder] = now[folder] or false end -- false: the module is off
    end
    return true
end

-- How many of the plain settings in `addons` the profile does not hold after the refresh: EUI's spec overrides go on first.
local function Held(addons)
    local E = ns.EUI
    local data = E.GetActiveProfileData and E.GetActiveProfileData()
    local live = type(data) == "table" and type(data.addons) == "table" and data.addons
    if not live then return 0 end
    local n = 0
    for folder, t in pairs(addons) do
        local l = live[folder]
        if type(t) == "table" and type(l) == "table" then
            for k, v in pairs(t) do
                if type(v) ~= "table" and type(k) == "string" and k:sub(1, 1) ~= "_" and l[k] ~= v then n = n + 1 end
            end
        end
    end
    return n
end

-- `addons` (folder -> settings, a copy) on the profile in use, live. True, or false and why.
local function Put(addons)
    local E = ns.EUI
    local ok = pcall(E.ApplyProfileData, { addons = addons })
    if not ok then return false, "EllesmereUI did not take the settings" end
    pcall(E.RefreshAllAddons, true) -- true: in slices, as EUI's own profile switch
    if E.InvalidatePageCache then E:InvalidatePageCache() end -- EUI's own pages show the new values when next opened
    return true
end

-- `addons` on the profile in use for good, with no preview: a situation's nameplates (Situations.lua). A change on trial is kept first.
function ns.LivePut(addons)
    if InCombatLockdown() or not ns.CanLive() then return false end
    if ns.db.preview then ns.LiveKeep() end
    return Put(addons)
end

-- A change, live: build() makes the settings (folder -> settings, a copy of the profile's own with the change) or returns nil
-- and why. label: what the bar calls it. True when it is on.
function ns.Live(label, build)
    if InCombatLockdown() then ns.Print("not in combat.") return false end
    local ok, addons, why = pcall(build)
    if not ok then addons, why = nil, "EllesmereUI's profiles have changed" end
    if type(addons) ~= "table" or not next(addons) then
        ns.Print("nothing changed: " .. (why or "no settings") .. ".")
        return false
    end
    local want = {}
    for folder in pairs(addons) do want[folder] = true end
    local started, reason = ns.LiveStart(want)
    if not started then ns.Print("nothing changed: " .. reason .. ".") return false end
    local put, err = Put(addons)
    if not put then ns.Print("nothing changed: " .. err .. ".") return false end
    ns.db.preview.label = label
    local held = Held(addons)
    if held > 0 then
        ns.Print(held .. (held == 1 and " setting stays" or " settings stay") .. " as EllesmereUI's spec overrides have "
            .. (held == 1 and "it" or "them") .. ".")
    end
    ns.Apply()
    ns.ShowLiveBar()
    return true
end

-- The preview stays: nothing to go back to.
function ns.LiveKeep()
    if not ns.db.preview then return end
    ns.db.preview = nil
    ns.ShowLiveBar()
end

-- The preview undone: the profile's settings from before it, and the gallery's choices.
function ns.LiveUndo(quiet)
    local p = ns.db.preview
    if not p then return ns.ShowLiveBar() end
    if InCombatLockdown() then return ns.OutOfCombat("liveundo", function() ns.LiveUndo(quiet) end) end
    local E = ns.EUI
    if not ns.CanLive() or E.GetActiveProfileName() ~= p.profile then
        ns.db.preview = nil
        ns.ShowLiveBar()
        return ns.Print("EllesmereUI is in another profile now, so the change on \"" .. tostring(p.profile) .. "\" stays.")
    end
    ns.db.preview = nil
    if type(p.plates) == "table" then ns.db.plates = p.plates end
    if type(p.made) == "table" then return ns.UnmakeLookProfile(p, quiet) end -- the new profile goes again, and EUI back to the one before
    if type(p.tune) == "table" then ns.db.tune = p.tune end
    local back = {}
    for folder, t in pairs(p.before) do
        if type(t) == "table" then back[folder] = t end
    end
    local put = not next(back) or Put(back)
    ns.Apply()
    ns.ShowLiveBar()
    if not put then return ns.Print("EllesmereUI did not take the settings back.") end
    if not quiet then ns.Print((p.label or "the change") .. " undone.") end
end

---------------------------------------------------------------------------
-- The bar: what is on trial, Keep, Undo. At the top of the screen, so the frames can be seen with EUI's window closed.
---------------------------------------------------------------------------

local bar

local function Font(parent, size)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    local E = ns.EUI
    local path = E and E.GetFontPath and E.GetFontPath() or STANDARD_TEXT_FONT
    if fs.SetFont then fs:SetFont(path, size, "") end
    if fs.SetShadowOffset then fs:SetShadowOffset(1, -1) end
    return fs
end

local function BarButton(parent, text, fn)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(84, 24)
    local E = ns.EUI
    if E and E.MakeStyledButton and E.WB_COLOURS then
        E.MakeStyledButton(b, text, 12, E.WB_COLOURS, fn)
    else
        local fs = Font(b, 12)
        fs:SetPoint("CENTER", b, "CENTER", 0, 0)
        fs:SetText(text)
        b:SetScript("OnClick", fn)
    end
    return b
end

local function Bar()
    if bar then return bar end
    bar = CreateFrame("Frame", nil, UIParent)
    bar:SetSize(460, 40)
    bar:SetPoint("TOP", UIParent, "TOP", 0, -90)
    if bar.SetFrameStrata then bar:SetFrameStrata("DIALOG") end
    bar.bg = bar:CreateTexture(nil, "BACKGROUND")
    bar.bg:SetAllPoints(bar)
    if bar.bg.SetColorTexture then bar.bg:SetColorTexture(0.05, 0.05, 0.05, 0.92) end
    local E = ns.EUI
    if E and E.PP and E.PP.CreateBorder then
        local r, g, b = 1, 1, 1
        if E.GetAccentColor then r, g, b = E.GetAccentColor() end
        E.PP.CreateBorder(bar, r, g, b, 0.8)
    end
    bar.text = Font(bar, 13)
    bar.text:SetPoint("LEFT", bar, "LEFT", 12, 0)
    bar.undo = BarButton(bar, "Undo", function() ns.LiveUndo() end)
    bar.undo:SetPoint("RIGHT", bar, "RIGHT", -8, 0)
    bar.keep = BarButton(bar, "Keep", function() ns.LiveKeep() end)
    bar.keep:SetPoint("RIGHT", bar.undo, "LEFT", -6, 0)
    return bar
end

-- The bar while a change is on trial, none otherwise.
function ns.ShowLiveBar()
    local p = ns.db and ns.db.preview
    if not p then
        if bar then bar:Hide() end
        return
    end
    local b = Bar()
    b.text:SetText("Trying: " .. (p.label or "a change"))
    b:Show()
end

-- A preview left at a reload or a logout: put back once EUI has built its frames.
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function()
    f:UnregisterEvent("PLAYER_ENTERING_WORLD")
    if not (ns.db and ns.db.preview) then return end
    C_Timer.After(1, function()
        if not ns.db.preview then return end
        local label = ns.db.preview.label or "a change"
        ns.LiveUndo(true)
        ns.Print(label .. " was not kept before the reload, so it is undone.")
    end)
end)
