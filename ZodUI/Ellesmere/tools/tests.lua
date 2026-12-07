-- Run by tools/run.js, which sets SRC (file -> text) and ORDER (the TOC's files).
unpack = unpack or table.unpack
local fails, checks = 0, 0
local function ok(v, what)
    checks = checks + 1
    if not v then
        fails = fails + 1
        print("FAIL  " .. what)
    end
end

local height = 30
local READS = { GetHeight = true, GetFrameLevel = true, IsForbidden = true }
local combat, timers, frames, made, popup, printed, portraits, reloads
local noop = function() end

-- A widget of ours: records what matters, accepts the rest. Anything placed or made in a fight fails the test.
local function Widget(parent)
    local w = { parent = parent, shown = true, events = {}, scripts = {}, points = {}, level = 1 }
    made = made + 1
    ok(not combat, "a frame or texture is made in combat")
    local api = {}
    function api:Show() ok(not combat, "Show in combat"); self.shown = true end
    function api:Hide() ok(not combat, "Hide in combat"); self.shown = false end
    function api:SetShown(v) self.shown = v and true or false end
    function api:IsShown() return self.shown end
    function api:IsVisible() return self.shown end
    function api:SetPoint(...) ok(not combat, "SetPoint in combat"); table.insert(self.points, { ... }) end
    function api:ClearAllPoints() self.points = {} end
    function api:SetSize(x, y) ok(type(x) == "number" and type(y) == "number", "SetSize numbers"); self.size = { x, y } end
    function api:SetAlpha(a) self.alpha = a end
    function api:SetHeight(h) self.height = h end
    function api:GetWidth() return self.width or 0 end
    function api:CreateAnimationGroup()
        local g = { anims = {} }
        function g:SetLooping(l) self.looping = l end
        function g:Play() self.playing = true end
        function g:Stop() self.playing = false end
        function g:IsPlaying() return self.playing end
        function g:CreateAnimation(kind)
            local a = setmetatable({ kind = kind }, { __index = function(_, m)
                if m:find("^Set") then return function(s, ...) s[m:sub(4)] = { ... } end end
            end })
            self.anims[#self.anims + 1] = a
            return a
        end
        return g
    end
    function api:SetFrameLevel(l) self.level = l end
    function api:GetHeight() return self.size and self.size[2] or 0 end
    function api:GetFrameLevel() return self.level end
    function api:SetTexture(t) ok(type(t) == "string", "SetTexture path"); self.texture = t end
    function api:SetTexCoord(...) self.coord = { ... } end
    function api:SetVertexColor(r, g, b) self.color = { r, g, b } end
    function api:CreateTexture() return Widget(self) end
    function api:CreateMaskTexture() return Widget(self) end
    function api:CreateFontString() return Widget(self) end
    function api:RegisterEvent(e) self.events[e] = true end
    function api:RegisterUnitEvent(e) self.events[e] = true end
    function api:UnregisterEvent(e) self.events[e] = nil end
    function api:UnregisterAllEvents() self.events = {} end
    function api:SetScript(s, fn) self.scripts[s] = fn end
    for _, m in ipairs({ "EnableMouse", "SetAllPoints", "AddMaskTexture", "SetColorTexture", "SetText", "SetTextColor", "SetFrameStrata", "SetClipsChildren", "SetBlendMode" }) do
        api[m] = noop
    end
    return setmetatable(w, { __index = api })
end

-- One of EUI's frames: may be asked the methods in READS. Any other field or a write is an error.
local function Guarded()
    local real = { GetHeight = function() return height end, GetFrameLevel = function() return 5 end, IsForbidden = function() return false end }
    return setmetatable({}, {
        __index = function(_, k)
            if not READS[k] then error("reads EUI frame field " .. tostring(k), 2) end
            return real[k]
        end,
        __newindex = function(_, k) error("writes EUI frame field " .. tostring(k), 2) end,
    })
end

local UNITFRAMES = { "Player", "Target", "Focus", "Pet", "TargetTarget", "FocusTarget", "Boss1", "Boss2", "Boss3", "Boss4", "Boss5" }

local function Fire(event, ...)
    local list = {}
    for _, f in ipairs(frames) do if f.events[event] then list[#list + 1] = f end end
    for _, f in ipairs(list) do f.scripts.OnEvent(f, event, ...) end
end

local function EUIMock()
    local e = { PLUGIN_API_VERSION = 7, unlock = {}, refreshed = 0 }
    function e.RegisterPlugin(id, cfg) e.plugin = { id = id, cfg = cfg } end
    function e.OpenPlugin(id) e.opened = id return true end
    function e.GetPluginModuleKey(id, k) return id .. ":" .. k end
    function e.IsSearchPrebuild() return e.prebuild end
    function e:SetContentHeader(fn) e.header = fn fn(Widget(), 800) end
    function e:RefreshPage() e.refreshed = e.refreshed + 1 end
    function e:RegisterOnHide(fn) e.onHide = fn end
    function e.MakeUnlockElement(t) return t end
    function e:RegisterUnlockElements(list, folder) e.unlock, e.folder = list, folder end
    function e.GetActiveProfileName() return "Mine" end
    function e.ExportProfile(name, folders, ...)
        e.exportArgs = { name, folders, ... }
        return "str"
    end
    function e.DecodeImportString()
        return { data = { addons = { EllesmereUIUnitFrames = {
            player = { healthBarTexture = "beautiful", borderTexture = "pixels", keep = 42 }, target = {}, other = { a = 1 } } } } }
    end
    function e.EncodePayload(p) e.encoded = p return "new" end
    function e.ImportProfileInteractive(t) e.import = t return true end
    e.rows = {}
    e.Widgets = setmetatable({}, { __index = function(_, m)
        return function(_, parent, text, y, ...)
            ok(parent ~= nil and type(text) == "string" and type(y) == "number", m .. " arguments")
            e.rows[text] = { kind = m, y = y, ... }
            return {}, 30
        end
    end })
    return e
end

-- Loads the addon afresh. eui: the EllesmereUI table or nil; saved: ZodUIEllesmereDB.
local function Load(eui, saved, noFrames)
    combat, timers, frames, made, popup, printed, portraits, reloads = false, {}, {}, 0, nil, {}, {}, 0
    for _, n in ipairs(UNITFRAMES) do _G["EllesmereUIUnitFrames_" .. n] = not noFrames and Guarded() or nil end
    for i = 1, 5 do _G["ERFPartyHeaderUnitButton" .. i] = not noFrames and Guarded() or nil end
    ERFPartySelfButton = not noFrames and Guarded() or nil
    EllesmereUI, ZodUIEllesmereDB = eui, saved
    UIParent = Widget()
    function CreateFrame(_, name, parent)
        local w = Widget(parent)
        frames[#frames + 1] = w
        if name then _G[name] = w end
        return w
    end
    ZodUIEllesmereCrest = nil
    function InCombatLockdown() return combat end
    class = "DRUID"
    function UnitClass() return "Name", class end
    RAID_CLASS_COLORS = { DRUID = { r = 1, g = 0.5, b = 0.04 } }
    function UnitExists(u) return u == "player" or _G.hasTarget end
    function SetPortraitTexture(t, u) portraits[u] = (portraits[u] or 0) + 1 end
    C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
    StaticPopupDialogs, SlashCmdList = {}, {}
    function StaticPopup_Show(n) popup = n end
    function ReloadUI() reloads = reloads + 1 end
    function wipe(t) for k in pairs(t) do t[k] = nil end return t end
    local media = {}
    function LibStub() return eui and { Register = function(_, kind, name, file) media[kind .. ":" .. name] = file end,
        IsValid = function(_, kind, name) return media[kind .. ":" .. name] ~= nil end } or nil end
    local ns = {}
    local realPrint = print
    ns.media = media
    print = function(s) printed[#printed + 1] = s end
    for _, file in ipairs(ORDER) do
        local fn, err = load(SRC[file], "@" .. file)
        if not fn then error(err) end
        fn("ZodUI_Ellesmere", ns)
    end
    Fire("ADDON_LOADED", "Other")
    ok(ns.db == nil, "waits for its own ADDON_LOADED")
    Fire("ADDON_LOADED", "ZodUI_Ellesmere")
    combat = fightAtLogin or false
    Fire("PLAYER_LOGIN")
    Fire("PLAYER_ENTERING_WORLD")
    for _, fn in ipairs(timers) do fn() end
    print = realPrint
    return ns
end
local function Count(t, shown)
    local n = 0
    for _, w in pairs(t) do if not shown or w.shown then n = n + 1 end end
    return n
end
local function Slash(s)
    local p = print
    print = function(x) printed[#printed + 1] = x end
    SlashCmdList.ZODUIELLESMERE(s)
    print = p
end

-- A normal login
local eui = EUIMock()
hasTarget = true
local ns = Load(eui)
ok(Count(ns.ornaments, true) == 17, "an ornament on each of the 17 frames")
ok(Count(ns.medallions, true) == 2, "two portraits")
ok(portraits.player and portraits.target, "portraits are drawn")
ok(ns.ornaments.EllesmereUIUnitFrames_Player.parent == EllesmereUIUnitFrames_Player, "the ornament is the unit frame's child")
ok(ns.ornaments.EllesmereUIUnitFrames_Player.level > 15, "over EUI's border")
ok(ns.media["statusbar:Ashen Glass"] and ns.media["border:Ashen Light Slim"], "SharedMedia")
for name, file in pairs(ns.media) do ok(MEDIA[file:match("([^\\]+)%.tga$")], name .. " has its file, with its extension: " .. file) end
ok(ns.MediaStatus() == "has all 8 textures", "every texture is taken")
local glass = ns.media["statusbar:Ashen Glass"]
ns.media["statusbar:Ashen Glass"] = nil
ok(ns.MediaStatus() == "refused Ashen Glass", "a texture turned away is named")
ns.media["statusbar:Ashen Glass"] = glass
for _, theme in pairs(ns.themes) do
    ok(ns.media["statusbar:" .. theme.profile.bar:match("sm:(.*)")] and ns.media["border:" .. theme.profile.border:match("sm:(.*)")], "profile textures exist")
    for _, key in ipairs(theme.styleOrder) do
        local style = theme.styles[key]
        ok(MEDIA[style.file:match("([^\\]+)$")], "style file " .. key)
        ok(not style.ring or MEDIA[style.ring:match("([^\\]+)$")] and style.ringHole and style.ringScale, "style ring " .. key)
    end
    for k, file in pairs(theme.media) do ok(MEDIA[file:match("([^\\]+)$")], "media file " .. k) end
end

-- A painted style brings its ring; the others keep the theme's
ns.db.style, ns.db.size, ns.db.outset = "royal", 16, 8
ns.Apply()
local med = ns.medallions.player
ok(med.ring.texture:find("RingRoyal$") and math.abs(med.ring.size[1] - 50 * 1.34) < 0.01 and med.face.size[1] == 40, "a style's own ring")
-- The party: thinner and closer than the rest, under EUI's text
local po, uo = ns.ornaments.ERFPartyHeaderUnitButton1, ns.ornaments.EllesmereUIUnitFrames_Player
ok(po.parent == ERFPartyHeaderUnitButton1 and po.level == 5 + 11, "the party ornament lies under the text")
ok(po.points[1][5] == 4 and uo.points[1][5] == 8 and po.corners[1].size[1] == 11 and uo.corners[1].size[1] == 16, "a thin frame on the party")
ns.db.style, ns.db.size, ns.db.outset = "corners", 28, 6
ns.Apply()
ok(med.ring.texture:find("Ring$") and med.ring.size[1] == 50, "the theme's ring again")

-- The class colour, on Prism only
ns.db.style = "prism"
ns.Apply()
ok(uo.corners[1].color[2] == 0.5 and uo.edges[1].color[2] == 0.5 and med.ring.color[2] == 0.5, "Prism in the class colour")
ns.db.classColor = false
ns.Apply()
ok(uo.corners[1].color[2] == 1 and med.ring.color[2] == 1, "Prism as painted")
ns.db.classColor, ns.db.style = true, "frozen"
ns.Apply()
ok(uo.corners[1].color[2] == 1, "no class colour on the rest")

-- My class: the class's own style, whatever the character
ns.db.style = "myclass"
for _, c in ipairs({ "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID" }) do
    class = c
    ns.Apply()
    local file = c:sub(1, 1) .. c:sub(2):lower()
    ok(med.ring.texture:find("Ring" .. file .. "$") and uo.corners[1].texture:find("Edge" .. file .. "$") and uo.shown, "my class " .. c)
end
ok(uo.corners[1].color[2] == 1, "a class style is not tinted")
for _, c in ipairs({ "DEATHKNIGHT", false }) do
    class = c or nil
    ns.Apply()
    ok(med.ring.texture:find("RingPrism$") and uo.shown, "Prism for a class without a style")
end
class = "DRUID"
ns.db.style = "frozen"
ns.Apply()

-- The moving light
ok(uo.shine.shown and uo.shine.groups[1].playing and uo.shine.groups[2].playing and med.shineGroups[1].playing, "the light moves")
ok(uo.shine.moves[1].Offset[1] == 264 and uo.shine.groups[1].looping == "REPEAT", "a width not known yet")
for _, c in ipairs(uo.shine.clips) do c.width = 180 end
ns.Apply()
ok(uo.shine.moves[1].Offset[1] == 224 and uo.shine.moves[2].Offset[1] == 224 and uo.shine.groups[1].playing, "the light crosses the whole bar")
ok(not po.shine.shown, "the party is kept calm")
local secs = { 0, 0 }
for _, a in ipairs(med.shineGroups[2].anims) do secs[1] = secs[1] + a.StartDelay[1] + a.Duration[1] + a.EndDelay[1] end
local mv = uo.shine.moves[1]
ok(math.abs(secs[1] - 8) < 0.001 and math.abs(mv.StartDelay[1] + mv.Duration[1] + mv.EndDelay[1] - 8) < 0.001, "ring and bar keep time")
combat = true -- the target comes and goes in a fight
uo.shine.groups[1].playing, med.shineGroups[1].playing = false, false
uo.shine.scripts.OnShow(uo.shine)
med.scripts.OnShow(med)
ok(uo.shine.groups[1].playing and med.shineGroups[1].playing, "it starts again when the frame shows, in combat too")
combat = false
ns.db.shine = false
ns.Apply()
ok(not uo.shine.shown and not med.shine.shown and not med.shineGroups[1].playing, "the light is off")
med.scripts.OnShow(med)
ok(not med.shineGroups[1].playing, "and stays off")
ns.db.shine, ns.db.style = true, "corners"
ns.Apply()
ok(not uo.shine.shown and med.shine.shown, "no metal edge, no light on it")

-- Again and again: nothing is made twice
local before = made
for _ = 1, 5 do ns.Apply() end
Fire("PLAYER_ENTERING_WORLD")
ok(made == before, "Apply makes nothing new")

-- Targeting, in combat too; the settings wait for the fight to end
combat = true
portraits = {}
Fire("PLAYER_TARGET_CHANGED")
Fire("UNIT_PORTRAIT_UPDATE", "target")
ok(portraits.target == 2 and not portraits.player, "the target's portrait follows in combat")
hasTarget = false
Fire("PLAYER_TARGET_CHANGED")
ok(portraits.target == 2, "no target, no portrait drawn")
ns.db.enabled = false
ns.Apply()
ok(Count(ns.ornaments, true) == 17, "nothing changes in combat")
Slash("")
ok(eui.opened == nil, "the settings stay shut in combat")
combat = false
Fire("PLAYER_REGEN_ENABLED")
ok(Count(ns.ornaments, true) == 0 and Count(ns.medallions, true) == 0, "hidden once the fight is over")
portraits = {}
Fire("PLAYER_TARGET_CHANGED")
ok(next(portraits) == nil, "no events while the portraits are off")
Slash("on")
ok(Count(ns.ornaments, true) == 17, "/zodeui on")
Slash("status")
Slash("")
ok(eui.opened == "ZodUI_Ellesmere", "/zodeui opens the page")

-- Every style; each part off by itself
for _, style in ipairs({ "corners", "slim", "ornate", "royal", "sunblade", "ivory", "obsidian", "amethyst", "crimson",
    "prism", "frozen", "ember", "void", "moonwell", "dragon", "horde", "alliance", "legendary", "myclass" }) do
    ns.db.style = style
    ns.Apply()
    local o = ns.ornaments.EllesmereUIUnitFrames_Player
    ok(o.shown and o.edges[1].shown == (style ~= "corners"), "style " .. style)
end
ok(#ns.ornaments.EllesmereUIUnitFrames_Player.edges[3].coord == 8 and #ns.ornaments.EllesmereUIUnitFrames_Player.edges[1].coord == 4, "top edge is turned")
for _, style in ipairs({ "none", "gone-theme-style" }) do
    ns.db.style = style
    ns.Apply()
    ok(Count(ns.ornaments, true) == 0 and Count(ns.medallions, true) == 2, "style " .. style)
end
ns.db.style = "corners"
for _, u in ipairs(ns.UNITS) do
    ns.db.units[u[1]] = false
    ns.Apply()
    ok(Count(ns.ornaments, true) == (u[1] == "boss" and 12 or u[1] == "party" and 11 or 16), u[1] .. " off")
    ns.db.units[u[1]] = true
end
ns.db.portraits.target = false
ns.Apply()
ok(ns.medallions.player.shown and not ns.medallions.target.shown, "one portrait off")

-- A frame turned on in EUI later
EllesmereUIUnitFrames_Focus = nil
ns = Load(eui)
EllesmereUIUnitFrames_Pet = nil
eui.onHide()
ok(not ns.ornaments.EllesmereUIUnitFrames_Pet.shown, "a frame that went away")
ns = Load(eui, nil, true)
ok(Count(ns.ornaments) == 0, "no frames, no ornaments")
EllesmereUIUnitFrames_Player = Guarded()
eui.onHide()
ok(Count(ns.ornaments, true) == 1 and ns.medallions.player, "a frame turned on is found as the options close")

-- Options
local cfg = eui.plugin.cfg
local module = cfg.modules[1]
ok(eui.plugin.id == "ZodUI_Ellesmere" and #cfg.label <= 32 and not cfg.label:find("^E[lU]"), "plugin id and label")
ns = Load(eui)
module = eui.plugin.cfg.modules[1]
for _, page in ipairs(module.pages) do
    eui.rows, eui.header = {}, nil
    ok(module.buildPage(page, Widget(), -6) > 50, "page " .. page)
    ok(eui.header == module.getHeaderBuilder(page), "the preview shows the first time too: " .. page)
    for text, row in pairs(eui.rows) do
        if row.kind == "Toggle" then
            local was = row[1]()
            ok(type(was) == "boolean", text .. " reads a boolean")
            row[2](not was)
            ok(row[1]() == not was, text .. " toggles")
            row[2](was)
        elseif row.kind == "Slider" then
            local v = row[4]()
            ok(v >= row[1] and v <= row[2], text .. " default is in range")
            row[5](row[2])
            ok(row[4]() == row[2], text .. " slides")
            row[5](v)
        elseif row.kind == "Dropdown" then
            for _, key in ipairs(row[4]) do
                ok(row[1][key], "dropdown name " .. key)
                row[3](key)
                ok(row[2]() == key, "dropdown " .. key)
            end
        elseif row.kind == "ColorPicker" then
            row[2](0.1, 0.2, 0.3)
            local r, g, b = row[1]()
            ok(r == 0.1 and g == 0.2 and b == 0.3, "tint")
            ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].color[1] == 0.1, "tint shows")
        end
    end
end
eui.prebuild, eui.header = true, nil
module.buildPage("Ornaments", Widget(), -6)
ok(eui.header == nil, "no preview set for the search")
ok(module.getHeaderBuilder("Ornaments") == nil, "no preview for the search")
eui.prebuild = false
ok(module.getHeaderBuilder("Ornaments") == module.getHeaderBuilder("Presets"), "one header builder")
ok(module.getHeaderBuilder("Ornaments")(Widget(), 800) > 100, "the preview")
module.onPageCacheRestore()
combat = false
for i = 1, #ns.PRESETS do
    ns.UsePreset(i)
    ok(ns.Style(), "preset " .. i)
end
ns.db.portraits.player = false
ns.UsePreset(3)
ok(ns.db.portraits.player == true, "a preset is not changed by its use")

-- The crest, which no preset turns on
ok(not ZodUIEllesmereCrest or not ZodUIEllesmereCrest.shown, "no crest from a preset")
ns.db.crest = true
ns.Apply()
local el = eui.unlock[1]
ok(eui.folder == "ZodUI_Ellesmere" and el.key:find("^ZodUI_Ellesmere"), "mover key")
ok(ZodUIEllesmereCrest.shown and el.getFrame() == ZodUIEllesmereCrest and not el.isHidden(), "the crest shows")
el.savePos(el.key, "TOP", "TOP", 5, -6)
ok(el.loadPos().y == -6 and ZodUIEllesmereCrest.points[1][1] == "TOP", "the crest moves")
el.clearPos()
ok(el.loadPos() == nil, "the crest goes back")
module.onReset()
ok(not ZodUIEllesmereCrest.shown and el.isHidden() and ns.db.size == 28 and eui.refreshed > 0, "reset")

-- The profile
ns.ImportProfile()
local a = eui.exportArgs
ok(a[1] == "Mine" and a[2].EllesmereUIUnitFrames and a[3] == false and a[4] == false, "only unit frames are exported")
local d = eui.encoded.data.addons.EllesmereUIUnitFrames
ok(d.player.healthBarTexture == "sm:Ashen Glass" and d.player.borderTexture == "sm:Ashen Light Slim" and d.player.keep == 42, "player is themed")
ok(d.other.borderTexture == nil and d.focus == nil, "nothing else is")
ok(eui.import.importString == "new" and eui.import.profileName == "Ashen Light", "imported under a new name")
ok(popup == nil, "no reload before the player says yes")
eui.import.callback(true)
ok(popup == "ZODUI_ELLESMERE_RELOAD" and reloads == 0, "then asks to reload")
local function Quiet(fn) local p = print print = function(x) printed[#printed + 1] = x end fn() print = p end
eui.import = nil
combat = true
Quiet(ns.ImportProfile)
combat = false
eui.DecodeImportString = function() error("changed") end
Quiet(ns.ImportProfile)
eui.DecodeImportString = function() return { data = {} } end
Quiet(ns.ImportProfile)
ok(eui.import == nil, "no import in combat, or when EUI's profiles change")

-- EUI without its newer functions, or not there at all; broken saved settings
for _, e in ipairs({ {}, false }) do
    ns = Load(e or nil, nil, not e)
    Slash("")
    Slash("status")
    Quiet(ns.ImportProfile)
    ns.Apply()
    ok(Count(ns.ornaments) == (e and 17 or 0), "works with less EUI")
end
ns = Load(EUIMock(), { size = "x", units = 5, tint = { r = 0.5 }, crestPos = 3, outset = 9, theme = "gone" })
ok(ns.db.size == 28 and ns.db.units.player and ns.db.tint.r == 0.5 and ns.db.tint.g == 1 and ns.db.crestPos == nil and ns.db.outset == 9, "saved settings are mended")
-- The corners fit the frame, whatever its height
for _, case in ipairs({ { 30, 18 }, { 21, 14 }, { 200, 28 }, { 0, 28 } }) do
    height = case[1]
    ns = Load(EUIMock())
    ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].size[1] == case[2], "corner size on height " .. height)
end
height = 30
-- 0.1.0's untouched defaults move; a chosen value, or one saved since, stays
ns = Load(EUIMock(), { portraitSize = 58, portraitX = 9 })
ok(ns.db.portraitSize == 50 and ns.db.portraitX == 9, "old defaults move")
ns = Load(EUIMock(), { version = 2, portraitSize = 83, crest = true })
ok(ns.db.crest == false and ns.db.portraitSize == 83 and ns.db.version == 3, "the crest a preset left goes")
ns = Load(EUIMock(), { version = 3, portraitSize = 58, crest = true })
ok(ns.db.crest and ns.db.portraitSize == 58, "a later choice stays")

-- A reload in the middle of a fight
fightAtLogin = true
ns = Load(EUIMock())
ok(Count(ns.ornaments) == 0 and Count(ns.medallions) == 0, "nothing is made in the fight")
combat = false
Fire("PLAYER_REGEN_ENABLED")
ok(Count(ns.ornaments, true) == 17 and Count(ns.medallions, true) == 2, "and all of it after")

print(("%d checks, %d failed"):format(checks, fails))
return fails
