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

local height, tall = 35, {}
local READS = { GetHeight = true, GetFrameLevel = true, IsForbidden = true, Castbar = true, GetAttribute = true }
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
    function api:SetDesaturated(v) self.grey = v end
    function api:SetTexCoord(...) self.coord = { ... } end
    function api:SetVertexColor(r, g, b) self.color = { r, g, b } end
    function api:CreateTexture() return Widget(self) end
    function api:CreateMaskTexture() return Widget(self) end
    function api:CreateFontString() return Widget(self) end
    function api:RegisterEvent(e) self.events[e] = true end
    function api:RegisterUnitEvent(e, ...)
        self.events[e] = {}
        for _, u in ipairs({ ... }) do self.events[e][u] = true end
    end
    function api:UnregisterEvent(e) self.events[e] = nil end
    function api:UnregisterAllEvents() self.events = {} end
    function api:SetScript(s, fn) self.scripts[s] = fn end
    for _, m in ipairs({ "EnableMouse", "SetAllPoints", "AddMaskTexture", "SetColorTexture", "SetText", "SetTextColor", "SetFrameStrata", "SetClipsChildren", "SetBlendMode", "SetTextureSliceMargins", "SetJustifyH" }) do
        api[m] = noop
    end
    return setmetatable(w, { __index = api })
end

-- One of EUI's frames: may be asked the methods in READS. Any other field or a write is an error.
local function Guarded(cast, attr)
    local real = { GetHeight = function(f) return tall[f] or height end, GetFrameLevel = function() return 5 end, IsForbidden = function() return false end,
        Castbar = cast and { GetParent = function() return cast end }, GetAttribute = function() return attr end }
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
    for _, f in ipairs(frames) do if f.events[event] == true or f.events[event] and f.events[event][...] then list[#list + 1] = f end end
    for _, f in ipairs(list) do f.scripts.OnEvent(f, event, ...) end
end

local function EUIMock()
    local e = { PLUGIN_API_VERSION = 7, refreshed = 0 }
    function e.RegisterPlugin(id, cfg) e.plugin = { id = id, cfg = cfg } end
    function e.OpenPlugin(id) e.opened = id return true end
    function e.GetPluginModuleKey(id, k) return id .. ":" .. k end
    function e.IsSearchPrebuild() return e.prebuild end
    function e:SetContentHeader(fn) e.header = fn fn(Widget(), 800) end
    function e:RefreshPage() e.refreshed = e.refreshed + 1 end
    function e:InvalidatePageCache() e.invalidated = (e.invalidated or 0) + 1 end
    function e:RegisterOnHide(fn) e.onHide = fn end
    function e.GetActiveProfileName() return e.profileName or "Mine" end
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
    -- Two halves side by side: each half is kept under its own text, as a row of kind "half"
    local function DualRow(_, parent, y, left, right)
        ok(parent ~= nil and type(y) == "number" and type(left) == "table" and type(right) == "table", "DualRow arguments")
        for _, c in ipairs({ left, right }) do
            ok(type(c.type) == "string" and type(c.text) == "string", "a half has a type and a text")
            if c.text ~= "" then e.rows[c.text] = { kind = "half", cfg = c } end
        end
        return {}, 50
    end
    e.Widgets = setmetatable({ DualRow = DualRow }, { __index = function(_, m)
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
    for _, n in ipairs(UNITFRAMES) do _G["EllesmereUIUnitFrames_" .. n] = not noFrames and Guarded(not n:find("^%a+Target$") and Guarded() or nil) or nil end
    ERB_CastBarFrame = not noFrames and Guarded() or nil
    for i = 1, 5 do _G["ERFPartyHeaderUnitButton" .. i] = not noFrames and Guarded(nil, i == 1 and "player" or i < 4 and "party" .. (i - 1) or nil) or nil end
    ERFPartySelfButton = not noFrames and Guarded() or nil
    EllesmereUI, ZodUIEllesmereDB = eui, saved
    UIParent = Widget()
    function CreateFrame(_, name, parent)
        local w = Widget(parent)
        frames[#frames + 1] = w
        if name then _G[name] = w end
        return w
    end
    function InCombatLockdown() return combat end
    instance = instance or "none"
    function IsInInstance() return instance ~= "none", instance end
    date, time = os.date, os.time
    class = "DRUID"
    function UnitClass() return "Name", class end
    RAID_CLASS_COLORS = { DRUID = { r = 1, g = 0.5, b = 0.04 } }
    function UnitExists(u) return u == "player" or u == "party1" or u == "party2" or u == "target" and _G.hasTarget end
    function SetPortraitTexture(t, u) portraits[u] = (portraits[u] or 0) + 1 end
    life, mana, dead, foe, threat, kind, group, fighting, rested = 1, 1, {}, true, 0, "normal", false, false, false
    Enum = { PowerType = { Mana = 0 } }
    function CreateColor(r, g, b) return { r = r, g = g, b = b, GetRGB = function(c) return c.r, c.g, c.b end } end
    C_CurveUtil = { CreateColorCurve = function() return { AddPoint = function(c, x, y) c[#c + 1] = { x, y } end } end }
    local function Eval(v, c)
        local a = c[1]
        for _, b in ipairs(c) do
            if b[1] >= v then
                local k = b[1] == a[1] and 0 or (v - a[1]) / (b[1] - a[1])
                return CreateColor(a[2].r + (b[2].r - a[2].r) * k, a[2].g + (b[2].g - a[2].g) * k, a[2].b + (b[2].b - a[2].b) * k)
            end
            a = b
        end
    end
    function UnitHealthPercent(_, _, c) return Eval(life, c) end
    function UnitPowerPercent(_, _, _, c) return Eval(mana, c) end
    function UnitIsDeadOrGhost(u) return dead[u] or false end
    function UnitCanAttack() return foe end
    function UnitThreatSituation() return threat end
    friend, offline = false, {}
    function UnitIsPlayer() return friend end
    function UnitIsConnected(u) return not offline[u] end
    function UnitClassification() return kind end
    function UnitAffectingCombat() return fighting end
    function IsInGroup() return group end
    function IsResting() return rested end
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
ok(ns.db.slim == true, "slim from the start")
ns.db.slim = false
ns.Apply()
ok(Count(ns.ornaments, true) == 17, "an ornament on each of the 17 frames")
ok(Count(ns.medallions, true) == 2, "two portraits")
ok(portraits.player and portraits.target, "portraits are drawn")
ok(ns.ornaments.EllesmereUIUnitFrames_Player.parent == EllesmereUIUnitFrames_Player, "the ornament is the unit frame's child")
ok(ns.ornaments.EllesmereUIUnitFrames_Player.level > 15, "over EUI's border")
ok(ns.media["statusbar:Ashen Glass"] and ns.media["border:Ashen Light Slim"], "SharedMedia")
for name, file in pairs(ns.media) do ok(MEDIA[file:match("([^\\]+)%.tga$")], name .. " has its file, with its extension: " .. file) end
ok(ns.MediaStatus() == "has all 30 textures", "every texture is taken")
local glass = ns.media["statusbar:Ashen Glass"]
ns.media["statusbar:Ashen Glass"] = nil
ok(ns.MediaStatus() == "refused Ashen Glass", "a texture turned away is named")
ns.media["statusbar:Ashen Glass"] = glass
for _, theme in pairs(ns.themes) do
    local border = theme.profile.border:match("sm:(.*)")
    ok(ns.media["statusbar:" .. theme.profile.bar:match("sm:(.*)")] and (border and ns.media["border:" .. border] or ({ solid = true, glow = true, shadow = true })[theme.profile.border]),
        "profile textures exist, or EUI's own border")
    for _, key in ipairs(theme.styleOrder) do
        local style = theme.styles[key]
        ok(MEDIA[style.file:match("([^\\]+)$")], "style file " .. key)
        if style.slim then
            ok(MEDIA[style.slim.file:match("([^\\]+)$")] and MEDIA[style.slim.ring:match("([^\\]+)$")] and style.slim.ringHole and style.slim.ringScale, "slim " .. key)
        end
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

-- The small frames are thin
ns.db.style, ns.db.size, ns.db.outset = "royal", 16, 8
ns.Apply()
local tot = ns.ornaments.EllesmereUIUnitFrames_TargetTarget
ok(tot.corners[1].size[1] == 9 and tot.points[1][5] == 3 and uo.corners[1].size[1] == 16, "a thin frame on the target of target")
ok(tot.corners[1].texture:find("SlimEdgeRoyal$") and po.corners[1].texture:find("SlimEdgeRoyal$") and uo.corners[1].texture:find("\\EdgeRoyal$"), "and the slim art")
ns.db.slim = true
ns.Apply()
ok(uo.corners[1].texture:find("SlimEdgeRoyal$") and uo.corners[1].size[1] == 12 and uo.points[1][5] == 4 and med.ring.texture:find("SlimRingRoyal$"), "slim frames")
ok(ns.fx.player.bar.points[1][5] == 18, "the glow follows the slim frame")
ns.db.style = "corners"
ns.Apply()
ok(uo.corners[1].texture:find("Corner$"), "a style with no slim edition stays")
ns.db.slim, ns.db.style = false, "royal"
ns.db.smallSize = 14
ns.Apply()
ok(tot.corners[1].size[1] == 14 and tot.points[1][5] == 5, "the small frames' own size")
ns.db.smallSize, ns.db.style, ns.db.size, ns.db.outset = 9, "corners", 28, 6
ns.Apply()

-- The effects. In combat: no frame may be made, placed or hidden for them.
local me, it = ns.fx.player, ns.fx.target
ok(me.bar.parent == EllesmereUIUnitFrames_Player and me.ring.parent == ns.medallions.player and me.bar.level == 18 and me.ring.level == 21, "the lights' places, under EUI's text")
local function Lit(t) return t.shown and t.color[1] + t.color[2] + t.color[3] > 0.01 end
combat = true
Fire("PLAYER_REGEN_DISABLED")
ok(not Lit(me.bar.danger) and not Lit(me.ring.face) and not Lit(me.bar.mana) and not me.ring.halo.shown, "all is well, all is dark")
local last = 0
for _, v in ipairs({ 0.35, 0.3, 0.25, 0.2, 0.05 }) do
    life = v
    Fire("UNIT_HEALTH", "player")
    ok(Lit(me.bar.danger) and Lit(me.ring.blood) and me.ring.face.color[1] >= last and me.bar.danger.pulse.playing, "low health " .. v)
    last = me.ring.face.color[1]
end
life = 0.36
Fire("UNIT_HEALTH", "player")
ok(not Lit(me.bar.danger), "36% is not low")
life = 0.15
Fire("UNIT_HEALTH", "target")
ok(Lit(it.bar.danger) and it.bar.danger.color[2] > 0.5 and not it.ring.blood.shown, "an enemy nearly dead is gold")
foe = false
Fire("PLAYER_TARGET_CHANGED")
ok(Lit(it.bar.danger) and it.bar.danger.color[2] < 0.1, "a friend is red")
life, foe = 0, true
Fire("UNIT_HEALTH", "target")
ok(not Lit(it.bar.danger), "no health, no light")
hasTarget = false
Fire("PLAYER_TARGET_CHANGED")
ok(not it.bar.danger.shown and not it.ring.halo.shown, "no target, no light")
hasTarget, life, mana = true, 1, 0.1
Fire("UNIT_POWER_UPDATE", "player", "MANA")
ok(Lit(me.bar.mana) and Lit(me.ring.mana) and not Lit(me.bar.danger), "low mana")
class = "WARRIOR"
Fire("UNIT_POWER_UPDATE", "player", "RAGE")
ok(not me.bar.mana.shown, "a warrior has none")
class, mana, threat, fighting, rested = "DRUID", 1, 3, true, false
Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
local function Dark() return not (me.ring.fire.shown or me.ring.halo.shown or me.ring.spark.shown or me.bar.warn.shown) end
ok(ns.db.calm and Dark(), "alone, a fight has no light")
local exists = UnitExists
UnitExists = function(u) return u == "pet" or exists(u) end
Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
ok(Dark(), "a pet is not a group")
ns.db.calm = false
Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
ok(me.ring.spark.shown, "not calm: aggro with a pet")
UnitExists, rested = exists, true
Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
ok(me.ring.fire.shown and not me.ring.halo.shown and not me.ring.spark.shown, "not calm: alone, aggro is only combat")
ns.db.calm = true
group = true
Fire("GROUP_ROSTER_UPDATE")
ok(me.ring.spark.shown and me.ring.spark.spin.playing and me.bar.warn.shown and not me.ring.fire.shown, "aggro in a group")
issecretvalue = function(v) return v == threat and v == 3 end
Fire("UNIT_THREAT_SITUATION_UPDATE", "player")
ok(not me.ring.spark.shown and me.ring.fire.shown, "a secret threat is none")
issecretvalue, threat, fighting = nil, 0, false
Fire("PLAYER_REGEN_ENABLED")
ok(not me.ring.fire.shown and me.ring.halo.color[3] == 0.65 and me.ring.halo.steps[1].Duration[1] == 2, "resting")
for k, r in pairs({ elite = 0.8, rare = 0.6, worldboss = 1 }) do
    kind = k
    Fire("PLAYER_TARGET_CHANGED")
    ok(it.ring.halo.shown and it.ring.halo.color[1] == r, "target " .. k)
end
kind = "normal"
Fire("PLAYER_TARGET_CHANGED")
ok(not it.ring.halo.shown, "a normal target")
dead.player, mana, life = true, 0, 0.2
Fire("UNIT_HEALTH", "player")
ok(med.face.grey and med.ring.grey and uo.corners[1].grey and not me.bar.danger.shown and not me.bar.mana.shown and not me.ring.halo.shown, "death is grey")
dead.player, mana, life = nil, 1, 1
Fire("PLAYER_ALIVE")
ok(not med.face.grey and not uo.corners[1].grey and me.ring.heal.flash.playing and not me.ring.burst.flash.playing, "back to life")
Fire("PLAYER_LEVEL_UP", 12)
ok(me.ring.burst.flash.playing and me.bar.burst.flash.playing, "a new level")
me.bar.danger.pulse.playing = false

life = 0.1
Fire("UNIT_HEALTH", "player")
me.bar.danger.pulse.playing = false
me.bar.scripts.OnShow(me.bar)
ok(me.bar.danger.pulse.playing, "the pulse starts again when the frame shows")
combat = false

-- Each can be turned off; a dead one's grey goes with its setting
dead.player, kind, threat = true, "elite", 3
for k in pairs(ns.db.effects) do ns.db.effects[k] = false end
ns.Apply()
ok(not me.bar.shown and not me.ring.shown and not med.face.grey and not it.ring.halo.shown, "all effects off")
Fire("PLAYER_LEVEL_UP", 13)
dead.player, kind, threat, life = nil, "normal", 0, 1
for k in pairs(ns.db.effects) do ns.db.effects[k] = true end
ns.Apply()
ok(me.bar.shown and me.ring.shown, "and on")
-- The show
timers = {}
Slash("effects")
local steps = 0
while #timers > 0 do
    local fn = table.remove(timers)
    steps = steps + 1
    local p = print
    print = function() end
    fn()
    print = p
end
ok(steps == #ns.SHOW, "every effect is shown")
Slash("effects")
ok(Lit(me.bar.danger), "the show begins with low health")
Fire("UNIT_HEALTH", "player")
ok(Lit(me.bar.danger), "and is not disturbed")
Fire("PLAYER_REGEN_DISABLED")
ok(not Lit(me.bar.danger), "a fight ends it")
timers, group, rested = {}, false, false

-- Cast bars
ok(Count(ns.casts, true) == 10, "player twice, target, focus, pet and five bosses: " .. Count(ns.casts, true))
local pc = ns.casts[ERB_CastBarFrame]
ok(pc and pc.parent == ERB_CastBarFrame and pc.level == 13 and pc.corners[1].size[1] <= 9 and pc.points[1][5] == 3, "the player's cast bar")
local tc = ns.casts[EllesmereUIUnitFrames_Target.Castbar.GetParent()]
ok(tc and tc.level == 15 and tc.unit == "target", "the target's")
ns.db.units.boss = false
ns.Apply()
ok(Count(ns.casts, true) == 5, "no boss, no cast bar of theirs")
ns.db.units.boss, ns.db.castbars = true, false
ns.Apply()
ok(Count(ns.casts, true) == 0, "cast bars off")
ns.db.castbars = true
local paint = ns.PaintOrnament
ns.PaintOrnament = function(o, frame, ...)
    if frame == ERB_CastBarFrame then error("no anchor") end
    return paint(o, frame, ...)
end
ns.Apply()
ok(not pc.shown and tc.shown, "a cast bar the game keeps from us goes without")
ns.PaintOrnament = paint
ns.Apply()

-- Fitting: the frames and the portraits follow the frame
timers = {}
uo.scripts.OnSizeChanged(uo, 200 + 2 * uo.outset, 35 + 2 * uo.outset)
uo.scripts.OnSizeChanged(uo, 210 + 2 * uo.outset, 70 + 2 * uo.outset)
ok(#timers == 1, "one fitting for many changes")
height = 70
combat = true
table.remove(timers)()
ok(med.across == ns.db.portraitSize, "not in a fight")
combat = false
Fire("PLAYER_REGEN_ENABLED")
ok(med.across == 2 * ns.db.portraitSize and med.points[1][4] == 2 * ns.db.portraitX, "a portrait twice as large")
ok(#timers == 1, "after a fight: a look whether EUI switched its profile")
timers = {}
uo.scripts.OnSizeChanged(uo, 210 + 2 * uo.outset, 70 + 2 * uo.outset)
ok(#timers == 0, "the same size is no change")
issecretvalue = function() return true end
uo.scripts.OnSizeChanged(uo, 1, 1)
issecretvalue = nil
ok(#timers == 0, "nor is a secret one")
ns.db.portraitFit = false
ns.Apply()
ok(med.across == ns.db.portraitSize, "as it was set")
ns.db.portraitFit, height = true, 1000
ns.Apply()
ok(med.across == 2.5 * ns.db.portraitSize, "within reason")
height, ns.db.portraits.focus = 35, true
ns.Apply()
local fm = ns.medallions.focus
ok(fm.shown and fm.points[1][1] == "LEFT" and fm.parent == EllesmereUIUnitFrames_Focus, "a focus portrait")
ns.db.portraits.focus = false
ns.Apply()
ok(not fm.shown, "and off")

-- A taller target frame: its portrait is still as large as the player's
tall[EllesmereUIUnitFrames_Target] = 41
ns.Apply()
ok(ns.medallions.target.across == med.across, "the two portraits are the same size")
tall[EllesmereUIUnitFrames_Player] = 70
ns.Apply()
ok(ns.medallions.target.across == med.across and med.across == 2 * ns.db.portraitSize, "both follow the player's frame")
tall = {}
ns.Apply()

-- Each portrait moves by itself, the same way on both sides
local function At(m) return m.points[1][4], m.points[1][5] end
local px, py = At(med)
local tx, ty = At(ns.medallions.target)
ns.db.portraitMove.player.x, ns.db.portraitMove.target.x, ns.db.portraitMove.target.y = 30, 30, -20
ns.Apply()
local px2, py2 = At(med)
local tx2, ty2 = At(ns.medallions.target)
ok(px2 == px + 30 and py2 == py and tx2 == tx + 30 and ty2 == ty - 20, "a portrait moves right and up")
for _, m in pairs(ns.db.portraitMove) do m.x, m.y = 0, 0 end
ns.Apply()

-- A style for each frame
local to, tm, wasStyle = ns.ornaments.EllesmereUIUnitFrames_Target, ns.medallions.target, ns.db.style
ns.db.slim, ns.db.style, ns.db.styles.target, ns.db.styles.party = true, "frozen", "ember", "none"
ns.Apply()
ok(uo.corners[1].texture:find("SlimEdgeFrozen$") and med.ring.texture:find("SlimRingFrozen$"), "mine")
ok(to.corners[1].texture:find("SlimEdgeEmber$") and tm.ring.texture:find("SlimRingEmber$") and tc.corners[1].texture:find("SlimEdgeEmber$"), "the target's own")
ok(not po.shown, "and none on the party")
ns.db.styles.target, ns.db.styles.party = "who", "same"
ns.Apply()
combat, foe = true, true
Fire("PLAYER_TARGET_CHANGED")
ok(to.corners[1].texture:find("SlimEdgeCrimson$") and tm.ring.texture:find("SlimRingCrimson$") and tc.edges[1].texture:find("SlimEdgeCrimson$"), "an enemy is red, in a fight too")
foe = false
Fire("PLAYER_TARGET_CHANGED")
ok(to.corners[1].texture:find("SlimEdgeRoyal$"), "a friendly one is gold")
friend, class = true, "MAGE"
Fire("PLAYER_TARGET_CHANGED")
ok(to.corners[1].texture:find("SlimEdgeMage$") and uo.corners[1].texture:find("SlimEdgeFrozen$"), "a player has their class, and mine stays")
issecretvalue = function(v) return v == "MAGE" end
Fire("PLAYER_TARGET_CHANGED")
issecretvalue = nil
ok(to.corners[1].texture:find("SlimEdgePrism$"), "a secret class is Prism")
combat, friend, class, foe = false, false, "DRUID", true
ns.db.styles.target, ns.db.style, ns.db.slim = "same", wasStyle, false
ns.Apply()

-- Low health in the party
local p2, p5 = ns.partyLights.ERFPartyHeaderUnitButton2, ns.partyLights.ERFPartyHeaderUnitButton5
ok(p2.unit == "party1" and p2.events.UNIT_HEALTH and p2.level == 16 and not p5.unit and not next(p5.events), "each button listens for its own")
combat, life = true, 0.2
Fire("UNIT_HEALTH", "party1")
ok(Lit(p2.danger) and p2.danger.pulse.playing, "a member in danger")
dead.party1 = true
Fire("UNIT_HEALTH", "party1")
ok(not p2.danger.shown, "the dead are not")
dead.party1, offline.party1 = nil, true
Fire("UNIT_HEALTH", "party1")
ok(not p2.danger.shown, "nor who is offline")
offline.party1, life = nil, 0.2
issecretvalue = function(v) return type(v) == "number" end
Fire("UNIT_HEALTH", "party1")
ok(p2.danger.shown, "secret health still lights")
issecretvalue, life = nil, 1
Fire("UNIT_HEALTH", "party1")
ok(not p2.danger.shown and not p2.danger.pulse.playing, "a light that is dark rests")
timers, p2.button = {}, Guarded(nil, "raid7")
Fire("GROUP_ROSTER_UPDATE")
ok(p2.unit == "raid7" and #timers == 1, "another member on the button, in a fight too")
timers[1]()
combat, timers = false, {}
ns.db.effects.party = false
ns.Apply()
ok(not p2.shown and not next(p2.events) and me.bar.shown, "party lights off")
ns.db.effects.party = true
ns.Apply()
ok(p2.shown and p2.unit == "party1", "and on")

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
    "prism", "frozen", "ember", "void", "moonwell", "dragon", "horde", "alliance", "legendary", "scarlet", "myclass" }) do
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
ok(eui.plugin.id == "ZodUI_Ellesmere" and #cfg.label <= 32 and not cfg.label:find("^E[lU]"), "plugin id and label")
ns = Load(eui)
cfg = eui.plugin.cfg
ok(#cfg.modules == 7 and cfg.modules[1].key == "Look" and cfg.modules[5].key == "Plates" and cfg.modules[7].key == "Snapshots",
    "seven modules, Look first, Nameplates, Situations, Snapshots last")
local function Back() -- some lists end on a look or a metal the next rows can't use: back to where the rest begins
    ns.UseTheme("ashen")
    ns.db.suite.metal = "scarlet"
    ns.db.enabled, ns.db.suite.on = true, true
    ns.Apply()
end
for _, look in ipairs({ "ashen", "halo", "enamel", "tww" }) do
    for _, module in ipairs(cfg.modules) do
        ok(#module.title <= 48 and module.description and module.onReset, "module " .. module.key)
        for _, page in ipairs(module.pages) do
            Back()
            ns.UseTheme(look)
            ns.Apply()
            eui.rows, eui.header = {}, nil
            ok(module.buildPage(page, Widget(), -6) > 50, look .. " page " .. page)
            ok(eui.header == module.getHeaderBuilder(page), "the preview shows the first time too: " .. page)
            for text, row in pairs(eui.rows) do
                local c = row.cfg
                if row.kind == "half" then
                    if c.disabled then
                        ok(type(c.disabled()) == "boolean", text .. ": disabled is a boolean")
                        local tip = c.disabledTooltip
                        if type(tip) == "function" then tip = tip() end
                        ok(type(tip) == "string" and tip:find("^This option"), text .. ": says why it is greyed")
                    end
                    if c.type == "toggle" then
                        local was = c.getValue()
                        ok(type(was) == "boolean", text .. " reads a boolean")
                        c.setValue(not was)
                        ok(c.getValue() == not was, text .. " toggles")
                        c.setValue(was)
                    elseif c.type == "slider" then
                        local v = c.getValue()
                        ok(v >= c.min and v <= c.max, text .. " default is in range")
                        c.setValue(c.max)
                        ok(c.getValue() == c.max, text .. " slides")
                        c.setValue(v)
                    elseif c.type == "dropdown" then
                        for _, key in ipairs(c.order) do
                            ok(c.values[key], "dropdown name " .. key)
                            c.setValue(key)
                            ok(c.getValue() == key or key == "pick", "dropdown " .. text .. " " .. key)
                        end
                        Back()
                        ns.UseTheme(look)
                        ns.Apply()
                    elseif c.type == "colorpicker" then
                        c.setValue(0.1, 0.2, 0.3)
                        local r, g, b = c.getValue()
                        ok(r == 0.1 and g == 0.2 and b == 0.3, "tint")
                        ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].color[1] == 0.1 or look ~= "ashen", "tint shows")
                    elseif c.type == "labeledButton" or c.type == "button" then
                        ok(type(c.onClick) == "function", text .. " has a click")
                    end
                else
                    ok(row.kind == "SectionHeader", "only headers and halves: " .. text .. " is " .. row.kind)
                end
            end
        end
    end
end
Back()
-- What is greyed, and when
local function Row(module, page, text)
    eui.rows = {}
    cfg.modules[module].buildPage(page, Widget(), -6)
    return eui.rows[text].cfg
end
ok(not Row(2, "Frames", "Slim frames").disabled(), "slim frames in Ashen Light")
ns.UseTheme("halo")
ns.Apply()
ok(Row(2, "Frames", "Slim frames").disabled(), "no slim frames in Halo")
ok(Row(3, "Suite", "Gems").disabled() and Row(3, "Suite", "Metal").disabled(), "Halo's lines: no gems, its own metal")
ok(not Row(2, "Portraits", "Player portrait").disabled(), "portraits in Halo")
ns.UseTheme("enamel")
ns.Apply()
ok(Row(2, "Portraits", "Player portrait").disabled(), "no portraits in Enamel")
Back()
ns.db.enabled = false
ok(Row(2, "Frames", "Player").disabled() and Row(4, "Effects", "Low health").disabled(), "ornaments off: their rows greyed")
ns.db.enabled = true
ns.db.suite.on = false
ok(Row(3, "Sizes", "Corners").disabled() and not Row(3, "Suite", "Show the suite").disabled(), "suite off: its rows greyed")
Back()
-- A look's card switches to it
eui.invalidated = 0
local before, first = made, #frames
cfg.modules[1].buildPage("Look", Widget(), -6)
ok(made > before, "the look cards are drawn")
local card
for i = first + 1, #frames do
    if frames[i].scripts.OnClick then card = frames[i] break end
end
ok(card ~= nil, "a look not in use can be clicked")
card.scripts.OnClick(card)
ok(ns.db.theme ~= "ashen" and eui.invalidated > 0, "the card switches the look and every page is built again")
Back()
-- The search's pass: no preview and no cards
eui.prebuild, eui.header = true, nil
before = made
cfg.modules[1].buildPage("Look", Widget(), -6)
ok(eui.header == nil and made == before + 1, "no preview and no cards for the search")
ok(cfg.modules[1].getHeaderBuilder("Look") == nil, "no preview for the search")
eui.prebuild = false
ok(cfg.modules[1].getHeaderBuilder("Look") == cfg.modules[2].getHeaderBuilder("Frames"), "one header builder")
ok(cfg.modules[1].getHeaderBuilder("Look")(Widget(), 800) > 100, "the preview")
cfg.modules[1].onPageCacheRestore()
-- The presets: in Ashen Light, from four lists
local pick = Row(1, "Presets", "Class")
pick.setValue(pick.order[2])
ok(pick.getValue() == pick.order[2] and ns.db.style ~= "none", "a class preset")
ns.UseTheme("halo")
ns.Apply()
eui.rows = {}
cfg.modules[1].buildPage("Presets", Widget(), -6)
ok(eui.rows.Class == nil and eui.rows["One line on every frame"], "Halo's presets are its lines")
ns.db.style = "glow"
eui.rows["Halo's defaults"].cfg.onClick()
ok(ns.db.theme == "halo" and ns.db.style == "none", "Halo's defaults")
Back()
-- The quick choices
for text, want in pairs({ ["My class, enemies red"] = "who", ["One style everywhere"] = "same" }) do
    Row(2, "Frames", text).onClick()
    ok(ns.db.styles.target == want and ns.db.styles.pet == "same", text)
end
for k in pairs(ns.db.styles) do ns.db.styles[k] = "same" end
local module = cfg.modules[1]
ns.Apply()
combat = false
ok(#ns.HEROES == 20, "twenty heroes")
for _, h in ipairs(ns.HEROES) do
    ns.db.style = h[1]
    ns.Apply()
    local s, n, o = ns.Theme().styles[h[1]], 0, 0
    for _, key in ipairs(ns.Theme().styleOrder) do if key == h[1] then n = n + 1 end end
    for _, p in ipairs(ns.PRESETS) do if p[1] == h[2] and p[2].style == h[1] then o = o + 1 end end
    ok(s.name == h[2] and n == 1 and o == 1, "hero " .. h[1] .. ": one style, one preset")
    ok(ns.medallions.player.ring.texture == s.ring and s.ring:lower():find("ring" .. h[1], 1, true) and s.slim.ring == s.ring, "hero " .. h[1] .. " has its ring")
end
for i = 1, #ns.PRESETS do
    ns.UsePreset(i)
    ok(ns.Style() or ns.db.style == "none" and (ns.db.theme == "halo"), "preset " .. i)
end
ns.db.portraits.player = false
for i, p in ipairs(ns.PRESETS) do if p[1] == "Grand" then ns.UsePreset(i) end end
ok(ns.db.portraits.player == true, "a preset is not changed by its use")

module.onReset()
ok(ns.db.slim and ns.db.size == 28 and eui.refreshed > 0, "reset")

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

-- A profile for each look: made once under a free name, then switched to; none written over
do
    local e = EUIMock()
    e.profiles = { Mine = {}, ["Ashen Light"] = { theirs = true } }
    function e.GetProfileList() return {}, e.profiles end
    function e.SwitchProfile(n) if e.profiles[n] then e.profileName = n end end
    function e.RefreshAllAddons(budgeted) e.refreshedAll = budgeted end
    function e.ProfileChangesFont(d) return d and d.font end
    function e.DecodeImportString()
        return { data = { addons = {
            EllesmereUIUnitFrames = { player = { borderTexture = "pixels", auraBorderTexture = "pixels", auraBorderR = 0.22, auraBorderG = 0.22, auraBorderB = 0.22,
                highlightColor = { r = 0.863, g = 0.655, b = 0.498 } },
                target = { auraBorderTexture = "glow" } },
            EllesmereUINameplates = { cornerRadius = 0, wrapBorderCastbar = true, targetBorderColor = { r = 0.863, g = 0.655, b = 0.498 },
                hoverBorderColor = { r = 0.863, g = 0.655, b = 0.498 }, customBorderColor = { r = 0.22, g = 0.22, b = 0.22 }, questMobColor = { r = 1, g = 0.5, b = 0.05 } },
            EllesmereUIAuraBuffReminders = { display = { borderR = 0.863, borderG = 0.655, borderB = 0.498 } },
            EllesmereUIRaidFrames = { borderTexture = "pixels", cornerRadius = 0, party_cornerRadius = 2, party_borderColor = { r = 1, g = 0, b = 0 },
                party_healthBarTexture = "sm:Solid", _styleSlots = { eui = { healthBarTexture = "sm:Solid" } } },
            EllesmereUIActionBars = { bars = { XPBar = { barTexture = "atrocity" }, RepBar = {}, MainBar = { keep = 1,
                borderColor = { r = 0.22, g = 0.22, b = 0.22 }, shapeBorderColor = { r = 0.22, g = 0.22, b = 0.22 } },
                Bar2 = { borderColor = { r = 1, g = 0, b = 0 } } } },
            EllesmereUICooldownManager = { cdmBars = { bars = { { borderR = 0.22, borderG = 0.22, borderB = 0.22, borderA = 1 } } },
                tbbStylePresets = { { style = { borderR = 0.22, borderG = 0.22, borderB = 0.22 } } } },
            EllesmereUIDataBars = { bars = { { barTexture = "atrocity" }, { barTexture = "sm:Solid" } } },
            EllesmereUIDamageMeters = { dm = { barTexture = "atrocity", _styleSlots = { eui = { barTexture = "atrocity" } } } },
            EllesmereUIResourceBars = { general = { barTexture = "sm:Solid" }, health = {}, primary = { barTexture = "none" }, castBar = { texture = "blizzard",
                gradientEnabled = true, fillR = 0.41, fillG = 0, fillB = 1, spellTextY = 10, timerY = 10, spellTextSize = 15, borderR = 0.22, borderG = 0.22, borderB = 0.22 },
                gcdBar = {}, swingTimer = { texture = "none" }, _styleSlots = { eui = { ["general.barTexture"] = "none" } } } } } }
    end
    ns = Load(e)
    ns.UseLookProfile("ashen")
    ok(e.import.profileName == "Ashen Light 2", "a name no profile has: EUI would write over theirs")
    ok(e.encoded.data.addons.EllesmereUIUnitFrames.player.cornerRadius == nil and e.encoded.data.addons.EllesmereUINameplates.cornerRadius == 0,
        "Ashen Light: its bars and borders, nothing soft")
    do -- its bar on every bar too, the same everywhere; the nameplates' and raid frames' shape is left as it was
        local a, A = e.encoded.data.addons, "sm:Ashen Glass"
        ok(e.exportArgs[2].EllesmereUIResourceBars and a.EllesmereUIResourceBars.castBar.texture == A and a.EllesmereUIResourceBars.general.barTexture == A
            and a.EllesmereUIDataBars.bars[1].barTexture == A and a.EllesmereUIDamageMeters.dm.barTexture == A and a.EllesmereUIActionBars.bars.XPBar.barTexture == A,
            "Ashen Light: Ashen Glass on every bar")
        ok(a.EllesmereUIActionBars.bars.MainBar.borderColor.r == 0.22 and a.EllesmereUIResourceBars.castBar.gradientEnabled == true, "Ashen Light: no outline, its cast bar as it was")
        ok(a.EllesmereUINameplates.healthBarTexture == A and a.EllesmereUINameplates.wrapBorderCastbar == true and a.EllesmereUIRaidFrames.borderTexture == "pixels"
            and a.EllesmereUIRaidFrames.party_healthBarTexture == A, "the plates' and raid's bars, not their borders or corners")
    end
    e.profiles["Ashen Light 2"] = {}
    e.import.callback(true)
    ok(ns.db.made.ashen == "Ashen Light 2" and e.profiles["Ashen Light"].theirs, "made, and theirs is as it was")
    e.import = nil
    Quiet(function() ns.UseLookProfile("ashen") end)
    ok(e.import == nil and e.profileName == "Ashen Light 2" and e.refreshedAll == true, "the second click switches to it")
    ok(printed[#printed]:find("Ashen Light 2", 1, true), "and says so")

    ns.UseLookProfile("halo")
    local x = e.exportArgs[2]
    ok(x.EllesmereUIUnitFrames and x.EllesmereUINameplates and x.EllesmereUIRaidFrames, "Halo: the nameplates and raid frames too")
    local d = e.encoded.data.addons
    local pl, tg = d.EllesmereUIUnitFrames.player, d.EllesmereUIUnitFrames.target
    ok(pl.healthBarTexture == "sm:Halo Smooth" and pl.borderTexture == "solid" and pl.borderClassColored == false and pl.cornerRadius == 8,
        "soft unit frames: a solid border, round corners")
    ok(pl.borderColor.r < 0.1 and pl.borderAlpha == 0.9 and pl.borderSize == 2 and pl.borderColor ~= tg.borderColor, "a dark outline, a table each")
    ok(pl.auraBorderCornerRadius == 4 and pl.auraBorderTexture == "solid" and tg.auraBorderTexture == "glow", "round auras, on a border EUI rounds")
    local np, rf = d.EllesmereUINameplates, d.EllesmereUIRaidFrames
    ok(np.cornerRadius == 4 and np.cornerRadiusAuras == true and np.wrapBorderCastbar == false and np.healthBarTexture == "sm:Halo Smooth", "soft nameplates and their auras")
    ok(rf.cornerRadius == 8 and rf.party_cornerRadius == 8 and rf.borderTexture == "solid" and rf.party_borderTexture == nil, "soft raid frames, the party's own too")
    ok(rf.borderColor.r < 0.1 and rf.party_borderColor.r < 0.1 and rf.party_borderColor ~= rf.borderColor and rf.borderSize == 2, "with the dark outline")
    -- the look's bar on every bar, the same everywhere; EUI's stored styles and what the profile has not are left as they are
    local H, ab, db, dm, rb = "sm:Halo Smooth", d.EllesmereUIActionBars, d.EllesmereUIDataBars, d.EllesmereUIDamageMeters, d.EllesmereUIResourceBars
    ok(x.EllesmereUIActionBars and x.EllesmereUIDataBars and x.EllesmereUIDamageMeters and x.EllesmereUIResourceBars, "Halo: every module with bars")
    ok(ab.bars.XPBar.barTexture == H and ab.bars.RepBar.barTexture == H and ab.bars.MainBar.barTexture == nil, "the XP and reputation bars, not the action bars")
    ok(db.bars[1].barTexture == H and db.bars[2].barTexture == H and dm.dm.barTexture == H, "the data bars and the meters")
    ok(np.castBarTexture == H and rf.party_healthBarTexture == H, "the nameplates' cast bar, the party's health")
    ok(rb.general.barTexture == H and rb.health.barTexture == H and rb.primary.barTexture == H, "the resource bars")
    ok(rb.castBar.texture == H and rb.gcdBar.texture == H and rb.swingTimer.texture == H, "the cast, GCD and swing bars")
    ok(rb._styleSlots.eui["general.barTexture"] == "none" and dm.dm._styleSlots.eui.barTexture == "atrocity" and rf._styleSlots.eui.healthBarTexture == "sm:Solid",
        "EUI's stored styles untouched")
    ok(rb.secondary == nil, "no bar made that the profile has not")
    -- the dark outline round the buttons, the cooldown icons, the auras and the cast bar; a border with a colour of its own keeps it
    local cdm, mb = d.EllesmereUICooldownManager, ab.bars.MainBar
    ok(x.EllesmereUICooldownManager and mb.borderColor.r < 0.1 and mb.shapeBorderColor.r < 0.1 and ab.bars.Bar2.borderColor.r == 1, "Halo: dark action buttons, a red one kept")
    ok(cdm.cdmBars.bars[1].borderR < 0.1 and cdm.cdmBars.bars[1].borderA == 1 and cdm.tbbStylePresets[1].style.borderR == 0.22, "dark cooldown icons, presets kept")
    ok(pl.auraBorderR < 0.1 and pl.auraBorderB < 0.1 and pl.borderColor.r < 0.1, "dark auras")
    local cb = rb.castBar
    ok(cb.gradientEnabled == true and cb.fillB == 1 and cb.gradientR == 1 and cb.gradientB == 0 and cb.gradientDir == "HORIZONTAL" and cb.classColored == false,
        "the cast bar: violet to amber")
    ok(np.targetBorderColor.r > 0.9 and np.targetBorderColor.b > 0.9 and np.hoverBorderColor.b > 0.9 and pl.highlightColor.b > 0.9, "no gold round the target or a hovered frame")
    ok(np.customBorderColor.r < 0.1 and np.questMobColor.r == 1 and d.EllesmereUIAuraBuffReminders.display.borderR < 0.1, "dark plates and buff reminders; quest colour kept")
    ok(cb.spellTextY == 0 and cb.timerY == 0 and cb.spellTextSize == 12 and cb.borderR < 0.1 and cb.texture == H, "its text on the bar, the dark outline")
    ok(e.import.profileName == "Halo", "under its own name")
    -- the player names it otherwise in EUI's import page: EUI goes into that one
    e.profiles["Soft"], e.profileName = { font = true }, "Soft"
    e.import.callback(true)
    ok(ns.db.made.halo == "Soft", "the name it got")
    ns.Apply()
    ok(ns.db.theme == "halo" and ns.db.profile == "Soft", "in it, the first time: its look")
    e.profileName = "Ashen Light 2"
    ns.Apply()
    ok(ns.db.theme == "ashen", "and back in Ashen Light's: that look")
    -- 0.93.0's bug: a look picked while in another look's profile was kept with that profile, and choosing the first look again
    -- brought that one back. A look's own profile now always comes with its look.
    e.profileName = "Soft"
    ns.Apply()
    ns.UseTheme("enamel") -- picked in Halo's profile, Enamel having none
    ns.Apply()
    e.profileName = "Ashen Light 2"
    ns.Apply()
    Quiet(function() ns.ChooseLook("halo") end)
    ok(e.profileName == "Soft" and ns.db.theme == "halo", "Halo chosen: its profile, and Halo, not the look last picked in it")
    ns.UseTheme("tww")
    ns.Apply()
    Quiet(function() ns.ChooseLook("halo") end)
    ok(e.profileName == "Soft" and ns.db.theme == "halo", "in its profile under another look: Halo again, the profile stays")
    Quiet(function() ns.ChooseLook("enamel") end)
    ok(e.profileName == "Soft" and ns.db.theme == "enamel", "a look with no profile: the look alone, in the profile in use")
    e.profileName = "Ashen Light 2"
    ns.Apply()
    ok(ns.db.theme == "ashen", "and Ashen Light's profile still Ashen Light")
    combat = true
    Quiet(function() ns.UseLookProfile("halo") end)
    ok(e.profileName == "Ashen Light 2", "no switch in a fight")
    combat, popup = false, nil
    Quiet(function() ns.UseLookProfile("halo") end)
    ok(e.profileName == "Soft" and popup == "ZODUI_ELLESMERE_SWITCHED", "a profile with its own font: a reload is offered")
    -- Updated from itself, under its own name; from another profile, it is switched to first
    e.import, e.profileName = nil, "Ashen Light 2"
    Quiet(function() ns.UpdateLookProfile("halo") end)
    ok(e.profileName == "Soft" and e.exportArgs[1] == "Soft" and e.import.profileName == "Soft", "an update: its own profile, from itself")
    e.import.callback(true)
    ok(ns.db.made.halo == "Soft" and popup == "ZODUI_ELLESMERE_RELOAD", "still ours, a reload offered")
    e.SwitchProfile = function() end
    e.profileName, e.import = "Ashen Light 2", nil
    Quiet(function() ns.UpdateLookProfile("halo") end)
    ok(e.import == nil, "no update over another profile when EUI does not switch")
    e.SwitchProfile = function(n) if e.profiles[n] then e.profileName = n end end
    e.profiles.Soft = nil
    e.import = nil
    ns.UseLookProfile("halo")
    ok(e.import and e.import.profileName == "Halo", "one deleted in EUI is made again")
    do -- EUI takes one import at a time: one left open holds the next, and is named
        local real = e.ImportProfileInteractive
        e.ImportProfileInteractive = function() return false, "an interactive import is already pending" end
        Quiet(function() ns.UseLookProfile("halo") end)
        ok(printed[#printed]:find("import open already", 1, true), "an import still open in EUI: says what to do")
        e.ImportProfileInteractive = real
    end
    e.profiles["ZodUI Suite"] = {}
    ok(ns.FreeName("ZodUI Suite") == "ZodUI Suite 2", "the suite's too")
    ns.db.made.suite = "ZodUI Suite"
    ok(ns.OurProfile("suite") == "ZodUI Suite", "and one already made is found")
    do -- the Look page's button: a switch draws the page again, so the cards show that profile's look; a first import does not,
        -- for EUI's window is on its import page then
        local page = e.plugin.cfg.modules[1].buildPage
        e.profiles.Soft, ns.db.made.halo, e.profileName = {}, "Soft", "Ashen Light 2"
        ns.Apply()
        ns.UseTheme("halo")
        e.rows = {}
        page("Look", Widget(), -6)
        local row = e.rows['Profile "Soft"']
        ok(row and row.cfg.buttonText == "Switch to it", "a look with its profile: switch to it")
        local n = e.invalidated or 0
        Quiet(row.cfg.onClick)
        ok(e.profileName == "Soft" and (e.invalidated or 0) > n, "switched, and the page drawn again")
        ns.db.made.tww, e.import = nil, nil
        ns.UseTheme("tww")
        e.rows = {}
        page("Look", Widget(), -6)
        row = e.rows["No TWW profile yet"]
        n = e.invalidated or 0
        Quiet(row.cfg.onClick)
        ok(e.import and e.import.profileName == "TWW" and (e.invalidated or 0) == n, "an import: the page left alone")
        e.import = nil
    end
    ns.Reset()
    ok(ns.db.made.halo == "Soft", "a reset forgets no profile")
end

-- EUI without its newer functions, or not there at all; broken saved settings
for _, e in ipairs({ {}, false }) do
    ns = Load(e or nil, nil, not e)
    Slash("")
    Slash("status")
    Quiet(ns.ImportProfile)
    ns.Apply()
    ok(Count(ns.ornaments) == (e and 17 or 0), "works with less EUI")
end
ns = Load(EUIMock(), { size = "x", units = 5, tint = { r = 0.5 }, outset = 9, theme = "gone" })
ok(ns.db.size == 28 and ns.db.units.player and ns.db.tint.r == 0.5 and ns.db.tint.g == 1 and ns.db.outset == 9, "saved settings are mended")
-- The corners fit the frame, whatever its height
for _, case in ipairs({ { 30, 18 }, { 21, 14 }, { 200, 28 }, { 0, 28 } }) do
    height = case[1]
    ns = Load(EUIMock())
    ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].size[1] == case[2], "corner size on height " .. height)
end
height = 35
-- 0.1.0's untouched defaults move; a chosen value, or one saved since, stays
ns = Load(EUIMock(), { portraitSize = 58, portraitX = 9 })
ok(ns.db.portraitSize == 50 and ns.db.portraitX == 9, "old defaults move")
ns = Load(EUIMock(), { version = 3, portraitSize = 58, slim = false, crest = true, crestPos = {} })
ok(ns.db.slim == true and ns.db.portraitSize == 58 and ns.db.version == 4 and ns.db.crest == nil and ns.db.crestPos == nil, "slim for all, and no crest")
ns = Load(EUIMock(), { version = 4, portraitSize = 58, slim = false, portraitMove = { target = { x = "far" } } })
ok(ns.db.portraitMove.target.x == 0 and ns.db.portraitMove.player.y == 0, "a broken move is mended")
ok(ns.db.slim == false and ns.db.portraitSize == 58, "a later choice stays")

-- A reload in the middle of a fight
fightAtLogin = true
ns = Load(EUIMock())
ok(Count(ns.ornaments) == 0 and Count(ns.medallions) == 0, "nothing is made in the fight")
combat = false
Fire("PLAYER_REGEN_ENABLED")
ok(Count(ns.ornaments, true) == 17 and Count(ns.medallions, true) == 2, "and all of it after")

-- Halo: the clean look
do
    hasTarget, foe, fightAtLogin = true, true, nil
    ns = Load(EUIMock())
    for i, p in ipairs(ns.PRESETS) do if p[2].theme == "halo" then ns.UsePreset(i) end end
    ok(ns.db.theme == "halo" and ns.Theme().name == "Halo" and ns.db.style == "none" and ns.db.suite.metal == "halo", "the Halo preset brings its look and its metal")
    ok(ns.db.size == 12 and ns.db.outset == 4, "and thin lines")
    local pm, tm = ns.medallions.player, ns.medallions.target
    ok(pm.shown and tm.shown and ns.medallions.center == nil, "a portrait each, as in Ashen Light")
    ok(pm.ring.texture:find("HaloRing$") and math.abs(pm.ring.size[1] - pm.across * 1.5) < 0.01, "in a thin ring")
    ok(pm.ring.color[1] < 0.1 and pm.ring.color[3] < 0.1, "a dark one, as the frames' outline")
    local po = ns.ornaments.EllesmereUIUnitFrames_Player
    ok(not po.shown, "the frames: no line of ours over EllesmereUI's dark round outline")
    ns.db.style, ns.db.styles.target = "glow", "who"
    ns.Apply()
    ok(po.shown and po.corners[1].texture:find("HaloEdge$") and po.corners[1].color[2] == 0.5, "a glow chosen: a line in your class colour")
    ok(pm.ring.color[2] == 0.5 and tm.ring.color[1] == 1 and tm.ring.color[2] == 0.16, "and the rings: yours, an enemy's in red")
    foe = false
    Fire("PLAYER_TARGET_CHANGED")
    ok(tm.ring.color[1] == 1 and tm.ring.color[2] == 0.78, "a friendly one: gold")
    ns.UseTheme("ashen")
    ns.Apply()
    ok(ns.db.style == "corners" and ns.db.suite.metal == "ashen" and ns.db.styles.target == "same" and ns.db.size == 28,
        "back to Ashen Light: as it was left")
    ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].texture:find("Corner$") and not pm.ring.texture:find("Halo"), "and its frames and rings")
    hasTarget, foe = true, true
end
-- A save from the day there was one portrait in the middle
do
    ns = Load(EUIMock(), { version = 4, portraitCenter = true, portraitMove = { player = { x = 3, y = 0 }, center = { x = 1, y = 1 } } })
    ok(ns.db.portraitCenter == nil and ns.db.portraitMove.center == nil and ns.db.portraitMove.player.x == 3, "it is gone; the rest stays")
end

-- A save from 0.11.0: Halo's glow goes once, in the look in use, the one kept and the other profiles'; not again
do
    ns = Load(EUIMock(), { version = 4, theme = "halo", style = "myclass", profile = "Mine", looks = { ashen = { style = "ember", styles = { target = "who" } } },
        styles = { target = "who", focus = "who", party = "same", boss = "crimson" },
        byProfile = { Other = { theme = "ashen", style = "corners", looks = { halo = { style = "glow", styles = { target = "who" } } } },
            Third = { theme = "halo", style = "sapphire" } } })
    local o = ns.db.byProfile
    ok(ns.db.style == "none" and o.Other.looks.halo.style == "none", "the class glow goes, now and in another profile's Halo")
    ok(ns.db.styles.target == "same" and ns.db.styles.focus == "same" and o.Other.looks.halo.styles.target == "same", "and By who it is on the target and focus")
    ok(not ns.ornaments.EllesmereUIUnitFrames_Target.shown, "so the target has no line either")
    ok(ns.db.styles.boss == "crimson" and ns.db.looks.ashen.styles.target == "who", "a colour, and Ashen Light's, stay")
    ok(ns.db.looks.ashen.style == "ember" and o.Other.style == "corners" and o.Third.style == "sapphire", "Ashen Light and a colour chosen stay")
    ns.db.style = "glow"
    local saved = ZodUIEllesmereDB
    ns = Load(EUIMock(), saved)
    ok(ns.db.style == "glow" and ns.db.haloOutline == 2, "a glow chosen after it stays")
    ns = Load(EUIMock(), { version = 4, theme = "halo", style = "none", haloOutline = true, styles = { target = "who" } })
    ok(ns.db.styles.target == "same" and ns.db.haloOutline == 2, "a save from 0.11.1 has the target's taken too")
    ns = Load(EUIMock())
    ok(ns.db.haloOutline == 2, "a new save has nothing to change")
end

-- Swapping: each look keeps its settings, and each EllesmereUI profile its own
do
    local e = EUIMock()
    ns = Load(e)
    ok(ns.db.profile == "Mine", "the settings belong to the profile in use")
    ns.db.size, ns.db.style = 20, "ember" -- Ashen Light's only
    ns.UseTheme("halo")
    ns.Apply()
    ok(ns.db.size == 12 and ns.db.style == "none" and ns.db.suite.metal == "halo", "Halo the first time: its own")
    ns.db.size, ns.db.styles.target = 14, "crimson"
    ns.UseTheme("ashen")
    ns.Apply()
    ok(ns.db.size == 20 and ns.db.style == "ember" and ns.db.suite.metal == "ashen" and ns.db.styles.target == "same",
        "Ashen Light comes back as it was left")
    ok(ns.ornaments.EllesmereUIUnitFrames_Player.corners[1].texture:find("EdgeEmber$"), "and shows so")
    ns.UseTheme("halo")
    ns.Apply()
    ok(ns.db.size == 14 and ns.db.styles.target == "crimson" and ns.medallions.target.ring.texture:find("HaloRing$"), "and Halo as it was left")

    e.profileName = "Raid"
    ns.Apply()
    ok(ns.db.profile == "Raid" and ns.db.theme == "halo" and ns.db.size == 14, "a new EllesmereUI profile starts with the look in use")
    ns.UseTheme("ashen")
    ns.db.alpha = 60
    ns.Apply()
    e.profileName = "Mine"
    ns.Apply()
    ok(ns.db.profile == "Mine" and ns.db.theme == "halo" and ns.db.alpha == 100 and ns.medallions.player.ring.texture:find("HaloRing$"), "back in the first: its look")
    ok(ns.db.byProfile.Raid.theme == "ashen" and ns.db.byProfile.Raid.byProfile == nil, "the other's is kept, once")
    do -- ZodUI hears the look of the profile EUI is in now, in the same draw: not the one left behind, then the new one at some later
        -- draw (a hearthstone, a quest), with a reload asked for out of nowhere
        local said = {}
        ZodUI = { api = { FollowLook = function(k) said[#said + 1] = k end } }
        e.profileName = "Raid"
        ns.Apply()
        e.profileName = "Mine"
        ns.Apply()
        ok(said[1] == "ashen" and said[2] == "halo" and #said == 2, "ZodUI follows the profile switched to at once: " .. table.concat(said, ", "))
        combat, said = true, {}
        e.profileName = "Raid"
        ns.Apply()
        ok(#said == 0, "not told in a fight, before the profile is taken up")
        combat = false
        Fire("PLAYER_REGEN_ENABLED")
        ok(said[1] == "ashen" and #said == 1, "but after it, the new profile's look")
        e.profileName = "Mine"
        ns.Apply()
        ZodUI = nil
    end
    -- EUI switches by itself: for a spec, after a fight
    e.profileName = "Raid"
    timers = {}
    Fire("PLAYER_SPECIALIZATION_CHANGED")
    for _, fn in ipairs(timers) do fn() end
    ok(ns.db.profile == "Raid" and ns.db.theme == "ashen" and ns.db.alpha == 60 and not ns.medallions.player.ring.texture:find("Halo"), "a spec's profile: its look follows")
    e.profileName, combat, timers = "Mine", true, {}
    local before = made
    ns.FollowProfile()
    ok(ns.db.profile == "Raid" and made == before, "not in a fight")
    combat = false
    Fire("PLAYER_REGEN_ENABLED")
    for _, fn in ipairs(timers) do fn() end
    ok(ns.db.profile == "Mine" and ns.db.theme == "halo", "but when it ends")
    ns.db.size = 30
    ns.Reset()
    ok(ns.db.size == 28 and ns.db.theme == "ashen" and ns.db.profile == "Mine" and ns.db.byProfile.Raid.theme == "ashen", "a reset is this profile's only")
    -- Quick swaps
    Slash("look")
    ok(ns.db.theme == "halo" and printed[#printed]:find("Halo", 1, true), "/zodeui look: the other look")
    Slash("look")
    ok(ns.db.theme == "enamel" and printed[#printed]:find("Enamel", 1, true), "/zodeui look: the next, Enamel")
    ok(ns.db.portraits.player == false and ns.db.suite.metal == "enamel", "Enamel the first time: no portraits, its graphite lines")
    Slash("look")
    ok(ns.db.theme == "tww" and printed[#printed]:find("TWW", 1, true), "/zodeui look: the next, TWW")
    ok(ns.db.portraits.player == false and ns.db.suite.metal == "signal", "TWW the first time: no portraits, its square lines")
    Slash("look")
    ok(ns.db.theme == "ashen", "and back round")
    Slash("halo")
    ok(ns.db.theme == "halo", "/zodeui halo")
    Slash("look nonsense")
    ok(ns.db.theme == "halo" and printed[#printed]:find("ashen, halo", 1, true), "an unknown look is named")
    Slash("ashen")
    ok(ns.db.theme == "ashen" and next(ns.suiteErrors) == nil, "/zodeui ashen")
end

-- The suite: a screen 2000 x 1000, its frames where `at` says, in screen pixels from the bottom left
local at, level = {}, {}
local function Place(name, l, b, r, t, hidden, scale)
    local f, s = {}, scale or 1
    local api = { GetLeft = function() return at[f][1] / s end, GetBottom = function() return at[f][2] / s end, GetRight = function() return at[f][3] / s end,
        GetTop = function() return at[f][4] / s end, GetHeight = function() return (at[f][4] - at[f][2]) / s end, GetEffectiveScale = function() return s end,
        GetFrameLevel = function() return level[f] or 10 end, IsVisible = function() return not hidden end, IsForbidden = function() return false end }
    at[f] = { l, b, r, t }
    setmetatable(f, { __index = function(_, k) return api[k] or error("reads " .. name .. "." .. tostring(k), 2) end,
        __newindex = function(_, k) error("writes " .. name .. "." .. k, 2) end })
    _G[name] = f
    return f
end
hasTarget, fightAtLogin = true, nil
ns = Load(EUIMock())
for name in pairs(MEDIA) do MEDIA[name] = true end
for metal, kinds in pairs(ns.ART) do
    for kind, a in pairs(kinds) do ok(type(a) ~= "table" or kind == "color" or MEDIA[a.file] and MEDIA[a.file .. "Gem"] and a.w <= a.W and a.h <= a.H and a.gem[4], "art " .. metal .. " " .. kind) end
    for kind in pairs((metal == "halo" or metal == "signal" or metal == "enamel") and { corner = true, small = true } or ns.ART.ashen) do ok(kinds[kind], metal .. " has a " .. kind) end -- Halo and Signal are lines only
end
for _, m in ipairs(ns.METALS) do ok(ns.ART[m[1]], "metal " .. m[1]) end
do -- Halo's lines are dark, as the profile's outline; the painted metals take your tint as it is
    local p = ns.NewPiece(UIParent, "corner")
    ns.db.suite.metal, ns.db.tint = "halo", { r = 1, g = 1, b = 1 }
    ns.PaintPiece(p, 60)
    ok(p.art.color[1] == 0.04 and p.art.color[3] == 0.05, "Halo's suite lines: dark")
    ok(not p.gem.shown, "Halo's corners: no gem, one even dark")
    ns.db.suite.metal = "ashen"
    ns.PaintPiece(p, 60)
    ok(p.art.color[1] == 1, "Ashen Light's: your tint")
    ok(p.gem.shown, "Ashen Light's corners: their gem back")
    -- ZodUI's own panels, through its API, in the same dark; nothing of theirs with another metal, the suite off or no ZodUI
    local got, calls = "none", 0
    ZodUI = { api = { PanelLines = function(c) got, calls = c, calls + 1 end } }
    ns.db.suite.metal = "halo"
    ns.Apply()
    ok(type(got) == "table" and got[1] == 0.04 and got[3] == 0.05, "ZodUI's panels: Halo's dark lines")
    ns.db.suite.metal = "ashen"
    ns.Apply()
    ok(got == nil, "with Ashen Light's metal: ZodUI's own")
    ns.db.suite.metal, ns.db.suite.on = "halo", false
    ns.Apply()
    ok(got == nil, "nor with the suite off")
    ns.db.suite.on = true
    ZodUI = { api = {} }
    ns.Apply()
    ZodUI = nil
    ns.Apply()
    ok(calls == 3, "and an older ZodUI, or none, is left alone")
    ns.db.suite.metal = "ashen"
    ns.Apply()
    -- ZodUI's own look follows ours: told each time we draw, the look's key only
    local said = {}
    ZodUI = { api = { FollowLook = function(k) said[#said + 1] = k end } }
    local theme = ns.db.theme
    ns.db.theme = "halo"
    ns.Apply()
    ns.db.theme = "ashen"
    ns.Apply()
    ok(said[1] == "halo" and said[2] == "ashen" and #said == 2, "ZodUI is told our look: " .. table.concat(said, ", "))
    ns.db.theme = theme
    ZodUI = nil
end
for _, s in ipairs(ns.SUITE) do ok(ns.db.suite[s[1]] == true, "part " .. s[1] .. " has its setting") end
local function Shown(part) return Count(ns.suite[part] or {}, true) end
ok(Shown("bars") == 0 and Shown("chat") == 0 and Shown("raid") == 0 and next(ns.suiteErrors) == nil, "nothing to draw on, nothing drawn, no error")

Place("UIParent", 0, 0, 2000, 1000)
local main = Place("EABBar_MainBar", 600, 64, 1000, 94)
Place("EABBar_Bar2", 600, 32, 1000, 62)
Place("EABBar_Bar3", 600, 0, 1000, 30)
Place("EABBar_Bar4", 1002, 64, 1402, 94)
Place("EABBar_Bar5", 1002, 32, 1402, 62)
Place("EABBar_Bar6", 1002, 0, 1402, 30)
Place("EABBar_Bar7", 0, 900, 900, 1000, true)
Place("EABBar_PetBar", 900, 96, 1100, 126)
ns.Apply()
local block = ns.suite.bars[main]
ok(Shown("bars") == 1 and block and block.shown, "six bars are one block")
ok(block.points[1][4] == 0 and block.points[1][5] == 0 and block.points[2][4] == 402 and block.points[2][5] == -64, "which lies over them all")
local wing, gem = block.wings[1], block.wings[1].gem
ok(block.parent == main and block.level == 10 and wing.shown and block.wings[2].shown, "two wings, under the buttons")
ok(wing.points[1][5] - wing.size[2] >= -94.01, "the wing stays on the screen")
ok(wing.art.coord[1] == 0 and block.wings[2].art.coord[2] == 0 and gem.points[1][1] == "TOPLEFT" and block.wings[2].gem.points[1][1] == "TOPRIGHT" and gem.points[1][2] == -block.wings[2].gem.points[1][2], "the right one is mirrored, its gem too")
ok(gem.color[2] == 0.5, "the gem in the class colour")
ok(not block.crests[1].shown and block.crests[2].shown and block.crests[3].shown, "the pet bar stands in the middle: an ornament on each side")
EABBar_PetBar = nil
ns.Apply()
ok(block.crests[1].shown and not block.crests[2].shown, "the middle is free")
ns.db.suite.gem, ns.db.suite.metal = "ruby", "sunforged"
ns.Apply()
ok(gem.color[1] == 1 and gem.color[2] == 0.12 and wing.art.texture:find("SuiteSunforgedWing$"), "another metal, another gem")
for i, p in ipairs(ns.PRESETS) do if p[1] == "Scarlet Hex" then ns.UsePreset(i) end end
ok(ns.db.style == "scarlet" and wing.art.texture:find("SuiteScarletWing$") and ns.db.suite.on == true and ns.db.suite.chat == true, "Scarlet Hex brings its metal; the suite's other settings stay")
ok(ns.Theme().styles.scarlet.ring:find("[^m]RingScarlet$") and ns.Style(true).ring:find("SlimRingScarlet$") and MEDIA.RingScarlet and MEDIA.SlimRingScarlet, "and its rings")
ns.db.suite.metal = "nonsense"
ns.Apply()
ok(wing.art.texture:find("SuiteAshenWing$") and next(ns.suiteErrors) == nil, "an unknown metal is the first")
ns.db.suite.metal, ns.db.suite.gem = "ashen", "class"
-- Slim: a thin frame instead of the wings
do
    local f = block.frame
    ok(ns.DEFAULTS.suite.slimBars == false and not f.shown, "slim action bars are off from the start")
    level[EABBar_Bar6] = 15
    ns.db.suite.slimBars = true
    ns.Apply()
    ok(block.shown and f.shown and not wing.shown and not block.wings[2].shown and not block.rail.shown and not block.below.shown, "slim: no wings, a frame")
    ok(f.level == 45 and f.corners[1].level == 45 and block.crests[1].level == 45 and f.corners[1].shown and f.corners[1].size[1] == 84, "over the buttons of every bar, its corners as large as the chat's")
    ok(f.rails[1].shown and f.rails[3].shown and not f.rails[2].shown and f.corners[3].alpha == 0, "no line below at the screen's edge")
    ok(block.crests[1].shown and next(ns.suiteErrors) == nil, "the ornament stays")
    ns.db.suite.slimBars = false
    ns.Apply()
    ok(wing.level == 10 and block.crests[1].level == 10 and not f.shown and wing.shown and block.wings[2].shown and block.rail.shown, "and the wings come back")
end
-- Halo's lines: a thin frame round the bars, and no wings, ornaments or caps
do
    local f = block.frame
    ns.db.suite.metal = "halo"
    ns.Apply()
    ok(block.shown and f.shown and not wing.shown and not block.crests[1].shown, "Halo: a thin frame round the bars, no wings or ornaments")
    ok(f.corners[1].art.texture:find("SuiteHaloCorner$") and f.corners[1].gem.color[2] == 0.5 and next(ns.suiteErrors) == nil, "its corners, with a dot of light in the class colour")
    ns.db.suite.metal = "ashen"
    ns.Apply()
    ok(wing.shown and not f.shown, "the wings come back with a metal that has them")
end
-- The suite's profile: the player's own layout with room for the metal
do
    Place("EABBar_PetBar", 900, 96, 1100, 126)
    Place("EABBar_Bar8", 1500, 500, 1900, 530)
    Place("Minimap", 1740, 736, 1990, 986)
    Place("ChatFrame1", 44, 27, 616, 310)
    Place("EllesmereUIDMFrame1", 1700, 85, 2000, 229)
    Place("EllesmereUIDMFrame2", 1700, 8, 2000, 75, false, 0.5)
    ns.Apply()
    ok(not block.below.shown, "no line under bars at the screen's edge")
    local function Pos(x, y, point) return { x = x, y = y, point = point, relPoint = point } end
    local eui, data = ns.EUI
    eui.DecodeImportString = function()
        data = {
            EllesmereUIActionBars = { bars = { MainBar = { keybindFontSize = 16 }, Bar2 = { keybindFontSize = 11 }, Bar3 = {}, x = 1 },
                barPositions = { MainBar = Pos(-200, -421, "CENTER"), Bar2 = Pos(0, 0), PetBar = Pos(0, -389, "CENTER"), Bar8 = Pos(700, 15, "CENTER") } },
            EllesmereUIMinimap = { minimap = { position = Pos(865, 361, "CENTER"), clockOffsetY = 10, clockScale = 2, locationOffsetY = -12, locationScale = 2 } },
            EllesmereUIChat = { chat = { chatPosition = Pos(44, 27, "BOTTOMLEFT"), chatFontSize = 15 } },
            EllesmereUIDamageMeters = { dm = { windows = { { width = 300, position = { x = 1700, y = 229 } }, { width = 600, position = { x = 3400, y = 150 } } } } } }
        return { data = { addons = data } }
    end
    ns.ImportSuiteProfile()
    local x, n = eui.exportArgs, 0
    for folder in pairs(x[2]) do n = n + 1 ok(ns.FIT[folder], folder) end
    ok(x[1] == "Mine" and n == 4 and x[3] == false and x[4] == false and x[6] == false and x[7] == false and x[8] == false, "four modules, no layout, spells, globals, overrides or skins")
    ok(eui.import.profileName == "ZodUI Suite" and eui.import.profileName ~= "Mine" and eui.encoded.data.addons == data, "under a name of its own")
    local ab, m, d = data.EllesmereUIActionBars, data.EllesmereUIMinimap.minimap, data.EllesmereUIDamageMeters.dm.windows
    ok(ab.barPositions.MainBar.y == -403 and ab.barPositions.MainBar.x == -200 and ab.barPositions.PetBar.y == -371, "the bars go up, with the one that stands on them")
    ok(ab.barPositions.Bar8.y == 15 and ab.barPositions.Bar2.y == 0 and ab.bars.MainBar.keybindFontSize == 13 and ab.bars.Bar2.keybindFontSize == 11, "a bar elsewhere stays; large key names shrink")
    ok(m.position.x == 857 and m.position.y == 357, "the minimap comes in")
    ok(m.clockOffsetY == -1 and m.clockScale == 1.6 and m.locationPosition == "belowMap" and m.locationScale == 1.2, "its texts leave the border")
    local c = data.EllesmereUIChat.chat
    ok(c.chatPosition.x == 58 and c.chatPosition.y == 44 and c.chatFontSize == 15, "the chat's panel, not its window, comes in")
    ok(d[1].width == 282 and d[1].position.x == 1700 and d[1].position.y == 239, "the meters get narrower from the right, and go up")
    ok(d[2].width == 564 and d[2].position.x == 3400 and d[2].position.y == 170, "in their own scale")
    -- With room enough nothing is moved
    Place("EABBar_MainBar", 600, 84, 1000, 114) Place("EABBar_Bar4", 1002, 84, 1402, 114)
    Place("EABBar_Bar2", 600, 52, 1000, 82) Place("EABBar_Bar5", 1002, 52, 1402, 82)
    Place("EABBar_Bar3", 600, 20, 1000, 50) Place("EABBar_Bar6", 1002, 20, 1402, 50)
    Place("Minimap", 1700, 700, 1950, 950) Place("ChatFrame1", 80, 60, 600, 300)
    Place("EllesmereUIDMFrame1", 1500, 100, 1700, 250) EllesmereUIDMFrame2 = nil
    ns.Apply()
    for _, p in pairs(ns.suite.bars) do if p.shown then ok(p.below.shown, "with room, a line below the bars") end end
    ns.db.suite.slimBars = true
    ns.Apply()
    for _, p in pairs(ns.suite.bars) do if p.shown then ok(p.frame.rails[2].shown and p.frame.corners[3].alpha ~= 0 and not p.frame.rails[3].shown, "slim, with room: all four sides, the corners' arms the short ones") end end
    ns.db.suite.size = 40
    ns.Apply()
    for _, p in pairs(ns.suite.bars) do if p.shown then ok(p.frame.corners[1].size[1] == 40 and p.frame.rails[3].shown, "smaller corners: lines between them") end end
    ns.db.suite.size = 84
    ns.db.suite.slimBars = false
    ns.Apply()
    ns.ImportSuiteProfile()
    ok(data.EllesmereUIActionBars.barPositions.MainBar.y == -421 and data.EllesmereUIMinimap.minimap.position.x == 865 and data.EllesmereUIChat.chat.chatPosition.x == 44
        and data.EllesmereUIDamageMeters.dm.windows[1].width == 300, "with room enough nothing moves")
    -- Empty modules, broken ones, nothing to measure
    local say, said = ns.Print, nil
    ns.Print = function(t) said = t end
    for _, t in ipairs({ {}, { minimap = 1, chat = 1, dm = 1, bars = 1, barPositions = 1 }, { minimap = {}, chat = {}, dm = { windows = {} }, barPositions = {} } }) do
        eui.import = nil
        eui.DecodeImportString = function()
            local a = {}
            for folder in pairs(ns.FIT) do a[folder] = t end
            return { data = { addons = a } }
        end
        ns.ImportSuiteProfile()
        ok(eui.import, "an odd profile goes through as it is")
    end
    eui.import = nil
    eui.DecodeImportString = function() return { data = { addons = {} } } end
    ns.ImportSuiteProfile()
    ok(not eui.import and said:find("no profile made"), "no modules, no profile")
    -- In its own profile
    eui.GetActiveProfileName = function() return "ZodUI Suite" end
    ns.ImportSuiteProfile()
    ok(not eui.import and said:find("switch to your own"), "never over itself")
    ns.Print = say
    ns.db.suite.only = true
    ns.Apply()
    ok(Shown("bars") == 1, "only in its profile: there")
    eui.GetActiveProfileName = function() return "Mine" end
    ns.Apply()
    ok(Shown("bars") == 0 and Shown("minimap") == 0 and Shown("chat") == 0, "and in no other")
    ns.db.suite.only = false
    for _, name in ipairs({ "Minimap", "ChatFrame1", "EllesmereUIDMFrame1", "EABBar_PetBar", "EABBar_Bar8" }) do _G[name] = nil end
end
-- Frames that don't make a rectangle stay apart; a scaled bar is where it is seen
ok(#ns.Blocks({ { l = 0, r = 10, b = 0, t = 10 }, { l = 0, r = 12.9, b = 11, t = 20 }, { l = 0, r = 30, b = 21, t = 30 } }, 5) == 2, "blocks")
for i = 2, 7 do _G["EABBar_Bar" .. i] = nil end
main = Place("EABBar_MainBar", 600, 400, 1000, 440, false, 0.5)
ns.Apply()
block = ns.suite.bars[main]
ok(Shown("bars") == 1 and block.shown and block.wings[1].size[2] >= 110 and block.points[2][4] == 0, "a bar of its own scale; the old block is gone")
main = Place("EABBar_MainBar", 600, 400, 640, 800)
ns.Apply()
ok(Shown("bars") == 0, "no wings on a column")

-- The panels
local map = Place("Minimap", 1790, 740, 1990, 990)
GetMinimapShape = function() return "SQUARE" end
local chat = Place("ChatFrame1", 44, 27, 616, 310)
local dm = Place("EllesmereUIDMFrame1", 1700, 100, 2000, 250)
level[Place("EllesmereUIDMFrame2", 1700, 8, 2000, 92)] = 15
local tip = Place("GameTooltip", 0, 0, 0, 0)
ns.Apply()
local mp, cp, dp = ns.suite.minimap[map], ns.suite.chat[UIParent], ns.suite.meters[dm]
ok(mp.shown and mp.level == 10 and mp.parent == map and mp.corners[1].alpha == 1 and mp.rails[4].shown, "the minimap")
ok(cp.parent == UIParent and cp.points[1][2] == UIParent and cp.points[1][5] == 310 + 3 + 18 - 1000 and cp.points[2][4] == 626 - 2000, "the chat's place is set on the screen, never on the chat window")
ok(not cp.rails[3].shown and not cp.rails[2].shown and cp.rails[1].shown and cp.rails[4].shown, "no line at the screen's edge")
ok(cp.corners[1].alpha == 0 and cp.corners[2].alpha == 1 and cp.corners[3].alpha == 0 and cp.corners[4].alpha == 0, "nor a corner")
ok(cp.rails[1].points[1][3] == "TOPLEFT" and cp.rails[1].points[2][3] == "BOTTOMLEFT", "the line runs to the edge, and from the corner")
ok(Shown("meters") == 1 and dp.shown and not dp.rails[4].shown and dp.corners[1].kind == "corner", "two meters, one frame")
ok(dp.level == 55 and dp.corners[1].level == 55, "over both meters")
ok(ns.suite.tooltips[tip].corners[1].kind == "small" and ns.suite.tooltips[tip].corners[1].size[1] == 30 and not ns.suite.tooltips[tip].scripts.OnSizeChanged, "a tooltip has the small corners, and no script")
at[map] = { 1795, 740, 1995, 990 }
ns.Apply()
ok(mp.rails[4].shown and mp.corners[2].alpha == 1 and mp.corners[4].alpha == 1, "close to the screen's edge the minimap has all its sides")
at[map] = { 1798, 740, 1998, 990 }
ns.Apply()
ok(not mp.rails[4].shown and mp.corners[2].alpha == 0, "but not at the edge itself")
at[map] = { 1790, 740, 1990, 990 }
GetMinimapShape = function() return "ROUND" end
ns.Apply()
ok(not mp.shown and ns.suite.round[map].crest.shown, "a round minimap")
GetMinimapShape = nil

-- The raid
local box = Place("EllesmereUIRaidFrameContainer", 100, 400, 101, 401)
box = Place("EllesmereUIRaidFrameContainer", 100, 400, 600, 800)
for g = 1, 3 do Place("ERFGroupHeader" .. g, 100 + (g - 1) * 112, 470, 210 + (g - 1) * 112, 800) end
ns.Apply()
ok(Shown("raid") == 0, "not in a party")
IsInRaid = function() return true end
timers = {}
Fire("GROUP_ROSTER_UPDATE")
ok(#timers >= 1 and Shown("raid") == 0, "a raid: in a moment")
for _, fn in ipairs(timers) do fn() end
timers = {}
local rp = ns.suite.raid[box]
ok(rp and rp.shown and rp.crest.shown and rp.points[1][5] == 16 and rp.points[2][4] == 434 - 600 and rp.points[2][5] == 70, "one frame round three groups")
combat = true
made = 0
Fire("GROUP_ROSTER_UPDATE")
for _, fn in ipairs(timers) do fn() end
ok(made == 0, "nothing is made or placed in a fight")
combat = false
Fire("PLAYER_REGEN_ENABLED")
timers = {}

-- Caps on the cast bars
ok(Shown("castbars") == 8, "player twice, target, five bosses: " .. Shown("castbars"))
do
    local o = ns.casts[ERB_CastBarFrame]
    local l, r = ns.suite.castbars[o].caps[1], ns.suite.castbars[o].caps[2]
    local high = o.bar:GetHeight() + 2 * o.outset
    ok(l.size[2] >= high and l.size[2] <= high * 1.1 or l.size[1] == 90, "a cap is as high as the frame")
    ok(l.points[1][4] == 4 and r.points[1][4] == -4 and l.level == o.level + 1, "in over the frame's end")
end
ns.db.castbars = false
ns.Apply()
ok(Shown("castbars") == 0, "no frames on them, no caps")
ns.db.castbars = true

-- Places the game keeps to itself; a part that fails; off
issecretvalue = function(v) return v == 1790 end
ns.Apply()
ok(not mp.shown and not ns.suite.round[map].shown and cp.shown and next(ns.suiteErrors) == nil, "a secret place is none")
issecretvalue = nil
GetMinimapShape = function() error("broken") end
ns.Apply()
ok(ns.suiteErrors.minimap and cp.shown and rp.shown, "one part fails, the rest is drawn")
printed = {}
Slash("status")
ok(table.concat(printed, " "):find("minimap could not be drawn"), "and the status says so")
GetMinimapShape = nil
for _, s in ipairs(ns.SUITE) do ns.db.suite[s[1]] = false end
ns.Apply()
for part in pairs(ns.suite) do ok(Shown(part) == 0, part .. " off") end
for _, s in ipairs(ns.SUITE) do ns.db.suite[s[1]] = true end
ns.Apply()
ok(cp.shown and next(ns.suiteErrors) == nil, "and on")
ns.db.suite.on = false
ns.Apply()
for part in pairs(ns.suite) do ok(Shown(part) == 0, part .. " off with the suite") end
ns.db.suite.on = true
Slash("off")
for part in pairs(ns.suite) do ok(Shown(part) == 0, part .. " off with the addon") end
IsInRaid = nil
for _, n in ipairs({ "EABBar_MainBar", "Minimap", "ChatFrame1", "EllesmereUIDMFrame1", "EllesmereUIDMFrame2", "GameTooltip", "EllesmereUIRaidFrameContainer",
    "ERFGroupHeader1", "ERFGroupHeader2", "ERFGroupHeader3" }) do _G[n] = nil end

-- Enamel's shadows (Shadow.lua) and its profile
ns = Load(EUIMock())
ok(not next(ns.shadows), "no shadows in Ashen Light")
Slash("enamel")
do
    local sp, s2 = ns.shadows.EllesmereUIUnitFrames_Player, ns.shadows.ERFPartyHeaderUnitButton2
    ok(ns.db.theme == "enamel" and ns.db.suite.metal == "enamel" and ns.db.portraits.player == false, "/zodeui enamel: no portraits, its graphite lines")
    ok(sp and sp.shown and s2 and s2.shown and sp.level == 4 and sp.tex.texture:find("EnamelShadow", 1, true), "a shadow under the player and each party member, a level below")
    local tl, br = sp.points[1], sp.points[2]
    ok(tl and br and tl[4] < 0 and br[4] > 0 and br[5] < 0 and tl[4] + br[4] > 0 and tl[5] + br[5] < 0, "the shadow reaches out all round and falls right and down")
    ns.db.shadows = false
    ns.Apply()
    ok(not sp.shown and not s2.shown, "off with the setting")
    ns.db.shadows = true
    Slash("halo")
    ok(not sp.shown and not s2.shown, "only in Enamel")
    Slash("enamel")
    ok(sp.shown, "and back")
    local e = ns.EUI
    function e.DecodeImportString()
        return { data = { addons = {
            EllesmereUIUnitFrames = { player = { healthBarTexture = "x", healthHeight = 46, powerHeight = 6 }, target = {} },
            EllesmereUIRaidFrames = { cornerRadius = 0, borderTexture = "pixels" },
            EllesmereUINameplates = { cornerRadius = 0, targetBorderColor = { r = 0.863, g = 0.655, b = 0.498 }, hoverBorderColor = { r = 0.863, g = 0.655, b = 0.498 } },
            EllesmereUIResourceBars = { castBar = { fillR = 1, fillG = 1, fillB = 1 } } } } }
    end
    Quiet(function() Slash("profile enamel") end)
    local sd = e.encoded and e.encoded.data.addons
    local up = sd and sd.EllesmereUIUnitFrames.player
    local sr = sd and sd.EllesmereUIRaidFrames
    ok(up and up.healthBarTexture == "sm:Enamel Bevel" and up.cornerRadius == 3 and up.borderColor.r < 0.05, "Enamel: lit bars, small round corners, a near-black edge")
    ok(up and up.healthClassColored == false and up.customFillColor.r > 0.8 and up.customFillColor.b < up.customFillColor.r and up.healthHeight == 26,
        "own frames: an ivory bar, thinner")
    ok(sr and sr.bgDarkness == 100 and sr.customBgColor.r < 0.05 and sr.dynamicColor100.r > 0.55 and sr.dynamicColor0.r > 0.95, "raid: sand turning red on an opaque near-black ground")
    ok(sd and sd.EllesmereUINameplates.targetBorderColor.b > 0.95 and sd.EllesmereUINameplates.targetBorderColor.r < 0.3, "an electric blue highlight")
    ok(e.import and e.import.profileName == "Enamel", "under its own name")
end

-- TWW's profile: the player's old "Zodshock v2"
ns = Load(EUIMock())
Slash("tww")
do
    ok(ns.db.theme == "tww" and ns.db.portraits.player == false, "/zodeui tww: no portraits")
    local e = ns.EUI
    function e.DecodeImportString()
        return { data = { addons = {
            EllesmereUIUnitFrames = { player = { healthBarTexture = "x", healthHeight = 46, powerHeight = 6, leftTextSize = 12 }, target = {}, focus = {} },
            EllesmereUIRaidFrames = { cornerRadius = 0, borderTexture = "pixels", party_customFillColor = { r = 1, g = 1, b = 1 } },
            EllesmereUINameplates = { cornerRadius = 0, targetBorderColor = { r = 0.863, g = 0.655, b = 0.498 }, hoverBorderColor = { r = 0.863, g = 0.655, b = 0.498 } },
            EllesmereUIResourceBars = { castBar = { fillR = 1, fillG = 1, fillB = 1 } } } } }
    end
    Quiet(function() Slash("profile tww") end)
    local sd = e.encoded and e.encoded.data.addons
    local up, ut, uf = sd and sd.EllesmereUIUnitFrames.player, sd and sd.EllesmereUIUnitFrames.target, sd and sd.EllesmereUIUnitFrames.focus
    local sr, np = sd and sd.EllesmereUIRaidFrames, sd and sd.EllesmereUINameplates
    ok(up and up.healthBarTexture == "sm:TWW Flat" and up.cornerRadius == 0 and up.borderColor.r == 0 and up.borderSize == 1, "TWW: flat bars, square, a 1 px black outline")
    ok(up and up.healthClassColored == false and up.customFillColor.g > 0.5 and up.customFillColor.r < 0.01 and up.customBgColor.r > up.customBgColor.b
        and up.customBgAlpha == 60, "own frames: green on a dark warm grey")
    ok(up and up.frameWidth == 245 and up.healthHeight == 41 and up.powerHeight == 0 and up.leftTextSize == 15 and ut.frameWidth == 245, "the old sizes, no power bar")
    ok(up and up.castbarClassColored == true and ut.castbarFillColor.r < 0.5 and ut.castbarFillColor.b > 0.99 and uf.frameWidth == 112, "the player's cast bar in class colour, the target's its own; a small focus")
    ok(up and up.leftTextClassColor == false and up.leftTextColorR == 1 and uf.healthClassColored == true, "white names on the own frames; the focus in class colour")
    ok(up and up.leftTextContent == "name" and up.rightTextContent == "both" and up.leftTextY == 0 and up.rightTextY == 0 and ut.leftTextY == 0
        and up.bottomTextBarHeight == 0, "the name and the health inside the bar, not above or below it")
    ok(uf and uf.centerTextContent == "name" and uf.leftTextContent == "none" and uf.centerTextY == 0, "the focus: its name centred inside")
    ok(up and up.highlightColor.r == 1 and up.highlightColor.g > 0.6 and up.highlightColor.b == 0, "a gold highlight on the unit frames")
    ok(sr and sr.customFillColor.g > 0.5 and sr.party_customFillColor.g > 0.5 and sr.party_customFillColor.r < 0.01 and sr.bgDarkness == 70
        and sr.party_bgDarkness == 70 and sr.nameColorMode == "class" and sr.party_nameColorMode == "class", "raid and party: green tiles, class names")
    ok(sr and sr.frameWidth == 100 and sr.frameHeight == 48 and sr.partyFrameWidth == 170 and sr.partyFrameHeight == 66, "raid and party in the old sizes")
    ok(sr.powerShowForDPS == true and sr.powerShowForHealer == true and sr.powerHeight == 4 and sr.party_powerShowForDPS == false and sr.party_powerShowForTank == false,
        "a thin power bar on every raid member, none in the party")
    ok(sr.party_namePosition == "top" and sr.party_healthTextMode == "percent" and sr.party_healthTextPosition == "center"
        and sr.party_healthTextCustomColor.r == 1 and sr.party_healthTextCustomColor.b < 0.2 and sr.healthTextMode == "percent" and sr.healthTextPosition == "center" and sr.healthTextCustomColor.b < 0.2 and sr.customText1Position == "top" and sr.party_customText1Position == "none" and sr.namePosition == "none",
        "party: the name at the top, the health percent orange in the middle, no \"1-\" text; raid \"1-Name\" at the top and the orange percent in the middle")
    ok(sr.customText1Size == 14 and sr.healthTextSize == 14 and sr.party_nameSize == 14 and sr.party_healthTextSize == 14, "raid and party names and health percent at 14")
    local np = sd.EllesmereUINameplates
    ok(np and np.textSlotTopLeft == "levelName" and np.textSlotTopLeftLevelDiffOn == true and np.textSlotLeft == "none" and np.textSlotRight == "healthPercentNoSign",
        "nameplates: level and name above the bar as in the other looks, the health percent in it")
    ok(np and np.caster.b > 0.99 and np.caster.r < 0.01 and np.questMobColorEnabled and np.questMobColor.r > 0.8 and np.castBar.g > 0.9, "nameplates by the kind of mob")
    ok(np and np.targetBorderColor.r == 0 and np.hoverBorderColor.r == 0 and np.targetGlowBorderColor == false and np.hoverGlowBorderColor == false,
        "no gold on the nameplates' shadow border: it glowed orange round the target's plate")
    ok(sr and sr.hoverBorderEnabled and sr.hoverBorderColor.g > 0.6 and sr.hoverBorderColor.b == 0 and sr.party_hoverBorderColor.b == 0, "raid and party: gold on hover")
    ok(sr and sr.statusColorDead.r > 0.7 and sr.statusColorDead.g < 0.2, "a dead member red")
    ok(sr and sr.absorbStyle == "striped" and sr.party_absorbStyle == "striped", "absorbs striped, raid and party")
    ok(sr and sr.namePosition == "none" and sr.customText1Format == "[group]-[name]" and sr.customText1ColorMode == "class"
        and sr.party_customText1Position == "none", "the raid's names as 1-Lamb; not in the party")
    ok(sd and sd.EllesmereUIResourceBars.castBar.classColored == true, "the player's own cast bar in class colour")
    ok(e.import and e.import.profileName == "TWW", "under its own name")
end

-- The nameplate gallery (Plates.lua): a style apart from the look, the level and the elite marks on every one
ns = Load(EUIMock())
do
    for i, key in ipairs(ns.PLATE_ORDER) do
        local s = ns.PLATES[key]
        ok(s and type(s.name) == "string" and type(s.from) == "string" and type(s.blurb) == "string" and type(s.preview) == "table", "plate style " .. key)
        ok(key == "look" or type(s.set) == "table" and next(s.set), "plate style " .. key .. " has settings")
        for k in pairs(s.set or {}) do ok(type(k) == "string" and not ns.PlateOwn(k), key .. ": " .. tostring(k) .. " is the nameplates' look, not the player's own") end
    end
    local n = 0
    for _ in pairs(ns.PLATES) do n = n + 1 end
    ok(n == #ns.PLATE_ORDER and ns.PLATE_ORDER[1] == "look", "every style in the gallery, the look's own first")
    ok(ns.PLATES.jundies.set.healthBarWidth == 52 and ns.PLATES.jundies.set.healthBarHeight == 23 and ns.PLATES.jundies.set.textSlotLeftSize == 13 and ns.PLATES.jundies.set.textSlotLeft == "enemyName" and ns.PLATES.jundies.set.textSlotTop == "none"
        and ns.PLATES.jundies.set.targetArrowStyle == "double" and ns.PLATES.jundies.set.castTargetSide == "right", "Jundies in EUI's terms")
    ok(ns.PLATES.zodshock.set.textSlotTopLeft == "levelName" and ns.PLATES.zodshock.set.classificationSlot == "left"
        and ns.PLATES.zodshock.set.textSlotLeft == "none", "Zodshock: the retail profile's level and name above, its elite mark")
    ok(ns.db.plates.style == "look" and ns.db.plates.level == true and ns.db.plates.elite == true, "the gallery's defaults")

    -- A style: the nameplates back to EUI's defaults, the player's own kept, the style on, the level in front of the name
    local t = { healthBarHeight = 30, cornerRadius = 4, friendlyNameOnly = false, stackingEnabled = false, _styleSlots = { x = 1 },
        textSlotTop = "enemyName", classificationHideRare = true }
    ns.ApplyPlates(t, "jundies")
    ok(t.cornerRadius == nil and t.healthBarHeight == 24 and t.healthBarWidth == 87 and t.castBarHeight == 14 and t.friendlyNameOnly == false and t.stackingEnabled == false and t._styleSlots.x == 1,
        "a style starts from EUI's defaults; friendly plates, stacking and EUI's own keys stay")
    ok(t.textSlotLeft == "levelName" and t.textSlotLeftLevelDiffOn == true and t.textSlotTop == "none", "the level in front of the name, in the bar")
    ok(t.classificationHideRare == false and t.classificationSlot == nil and t.foreverRareSeeded and t.foreverLevelSlotSeeded,
        "the elite marks on, in EUI's corner; EUI's seeds don't take them off")
    ns.db.plates.level, ns.db.plates.elite = false, false
    t = ns.ApplyPlates({ classificationHideRare = true }, "jundies")
    ok(t.textSlotLeft == "enemyName" and t.classificationHideRare == nil, "both off: the style as it came")
    t = ns.ApplyPlates({ textSlotTop = "enemyName", cornerRadius = 4 }, "look")
    ok(t.textSlotTop == "enemyName" and t.cornerRadius == 4, "the look's own: nothing changed")
    ns.db.plates.level, ns.db.plates.elite = true, true
    t = ns.ApplyPlates({ cornerRadius = 4 }, "look")
    ok(t.textSlotTop == nil, "EUI's own: the level on the left already")
    t = ns.ApplyPlates({ cornerRadius = 4, textSlotLeft = "none" }, "look")
    ok(t.textSlotTop == "levelName" and t.cornerRadius == 4 and t.classificationHideRare == false, "the look's own, with the level and the marks")
    t = ns.ApplyPlates({ textSlotTopLeft = "levelName", textSlotLeft = "none" }, "look")
    ok(t.textSlotTop == nil and t.textSlotTopLeft == "levelName", "a level already shown is not shown twice")
    t = ns.ApplyPlates({}, "kwertty")
    ok(t.textSlotBottomRight == "level" and t.textSlotLeft == "enemyName", "KwerTTY has its own level")
    t = ns.ApplyPlates({}, "platynator")
    ok(t.textSlotTop == "levelName" and t.textSlotCenter == "healthNumber", "the name above gets its level")
    t = ns.ApplyPlates({ classificationSlot = "none" }, "jaywi")
    ok(t.classificationSlot == "none" or t.classificationSlot == "topleft", "Jaywi's mark")
    t = ns.ApplyPlates({ cornerRadius = 8 }, "halo")
    ok(ns.PLATE_ORDER[3] == "halo" and t.healthBarWidth == 135 and t.healthBarHeight == 32 and t.castBarHeight == 26 and t.cornerRadius == 4
        and t.healthBarTexture == "sm:Halo Smooth" and t.targetArrowStyle == "bracket" and t.zodScale == nil,
        "Halo (saved): the plates as they were in game, not made wider again")
    t = ns.ApplyPlates({}, "halooriginal")
    ok(t.healthBarTexture == "sm:Halo Smooth" and t.castBarTexture == "sm:Halo Smooth" and t.cornerRadius == 4 and t.healthBarWidth == 10
        and t.healthBarHeight == 20 and t.customBorderEnabled == true and t.customBorderColor.r < 0.1 and t.targetBorderColor.r > 0.9
        and t.hoverBorderColor.b > 0.9 and t.wrapBorderCastbar == false, "Halo (original): the looks' own plates with Halo's bar, corners, outline and light")
    -- The size: every enemy plate's sizes times it, once only, the friendly plates left alone
    ns.db.plates.scale = 80
    t = ns.ApplyPlates({ friendlyHealthBarHeight = 17 }, "jundies")
    ok(t.healthBarHeight == 19 and t.healthBarWidth == math.floor((150 + 87) * 0.8 + 0.5) - 150 and t.castBarHeight == 11 and t.zodScale == 0.8,
        "80%: the bar and the cast bar four fifths")
    ok(t.textSlotLeftSize == 10 and t.castNameSize == 10 and t.targetArrowScale == 0.8 and t.debuffIconSize == nil and t.friendlyHealthBarHeight == 17,
        "the texts and arrows too; a size the style leaves to EUI stays EUI's; friendly plates not")
    local h = t.healthBarHeight
    ns.ApplyPlates(t, "look")
    ok(t.healthBarHeight == h and t.zodScale == 0.8, "put on again: not twice")
    ns.db.plates.scale = 100
    ns.ApplyPlates(t, "look")
    ok(t.healthBarHeight == 24 and t.zodScale == nil, "back to 100: the sizes as they were")
    t = ns.ApplyPlates({}, "jundies")
    ok(t.healthBarHeight == 24 and t.zodScale == nil and t.debuffIconSize == nil, "at 100 nothing is added")

    -- Put on the profile in use: only the nameplates, under its own name; its own nameplates kept the first time
    local e = ns.EUI
    local np = { healthBarHeight = 30, textSlotTop = "enemyName", textSlotLeft = "none", friendlyNameOnly = false }
    function e.DecodeImportString() return { data = { addons = { EllesmereUINameplates = ns.Copy(np) } } } end
    ns.UsePlates("jundies")
    local x = e.exportArgs
    ok(x[1] == "Mine" and x[2].EllesmereUINameplates and x[2].EllesmereUIUnitFrames == nil, "only the nameplates")
    local got = e.encoded.data.addons.EllesmereUINameplates
    ok(e.import.profileName == "Mine" and got.textSlotLeft == "levelName" and got.healthBarHeight == 24 and got.healthBarWidth == 87 and got.friendlyNameOnly == false,
        "Jundies on the profile in use, the friendly plates as they were")
    ok(ns.db.plates.style == "jundies" and ns.db.platesBackup.Mine.healthBarHeight == 30, "chosen; the profile's own nameplates kept")
    function e.DecodeImportString() return { data = { addons = { EllesmereUINameplates = ns.Copy(got) } } } end
    ns.UsePlates("look")
    got = e.encoded.data.addons.EllesmereUINameplates
    ok(got.healthBarHeight == 30 and got.textSlotTop == "levelName" and ns.db.platesBackup.Mine.healthBarHeight == 30, "the look's own: the profile's own back")
    ns.UsePlates("nothing")
    ok(ns.db.plates.style == "look", "an unknown style changes nothing")
    function e.DecodeImportString() return { data = { addons = {} } } end
    printed = {}
    Quiet(function() ns.UsePlates("n8") end)
    ok(printed[1] and printed[1]:find("Nameplates module is off"), "no nameplates module: says so")

    -- A look's profile wears the chosen nameplates too, whatever the look gives them
    ns.db.plates.style = "pixel"
    Slash("tww")
    function e.DecodeImportString()
        return { data = { addons = { EllesmereUIUnitFrames = { player = {}, target = {} }, EllesmereUIRaidFrames = {},
            EllesmereUINameplates = { cornerRadius = 0, targetBorderColor = { r = 1, g = 1, b = 1 }, hoverBorderColor = { r = 1, g = 1, b = 1 } } } } }
    end
    Quiet(function() Slash("profile tww") end)
    got = e.encoded.data.addons.EllesmereUINameplates
    ok(e.exportArgs[2].EllesmereUINameplates and got.healthBarHeight == 26 and got.bgColor.r < 0.05 and got.caster == nil
        and got.textSlotTopLeft == "levelName", "TWW's profile with Better Pixel Perfect's nameplates")
    ns.db.plates.style = "look"
    Slash("ashen")
    function e.DecodeImportString()
        return { data = { addons = { EllesmereUIUnitFrames = { player = {}, target = {} }, EllesmereUINameplates = { textSlotTop = "enemyName", textSlotLeft = "none" } } } }
    end
    Quiet(function() Slash("profile ashen") end)
    got = e.encoded.data.addons.EllesmereUINameplates
    ok(got.textSlotTop == "levelName" and got.classificationHideRare == false, "every look: the level and the marks")

    -- Kept apart from the profiles: a reset and a profile switch leave them
    ns.db.plates.style = "n8"
    ns.Reset()
    ok(ns.db.plates.style == "n8" and ns.db.platesBackup.Mine, "a reset keeps the gallery")
    e.profileName = "Other"
    ns.CheckProfile()
    ok(ns.db.plates.style == "n8", "the same nameplates in another profile")
    e.profileName = nil

    -- The page: two choices, a button and a card for each style
    local cfg = e.plugin.cfg
    e.rows = {}
    for _, m in ipairs(cfg.modules) do
        if m.key == "Plates" then m.buildPage(m.pages[1], Widget(), 0) end
    end
    ok(e.rows["Show the level"] and e.rows["Elite and rare marks"], "the two choices")
    e.rows["Show the level"].cfg.setValue(false)
    ok(ns.db.plates.level == false and e.rows["Show the level"].cfg.getValue() == false, "the level off")
    e.rows["Show the level"].cfg.setValue(true)
end

-- 0.18.0: Signal and Linear are gone; saves on them move to Halo, in every profile
do
    local saved = { version = 4, theme = "signal", haloOutline = 2, looks = { halo = { style = "line", size = 13, suite = { metal = "halo" } }, linear = { size = 9 } },
        suite = { metal = "signal" }, styles = {}, statusRing = true, profile = "Mine", made = { signal = "Signal", linear = "Linear", halo = "Halo" },
        byProfile = { Linear = { theme = "linear", looks = {}, styles = {}, suite = { metal = "linear" } }, Old = { theme = "linear" } } }
    ns = Load(EUIMock(), saved)
    local db = ns.db
    ok(db.theme == "halo" and db.style == "line" and db.size == 13 and db.suite.metal == "halo", "Signal in use: Halo, as Halo was left")
    ok(db.looks.signal == nil and db.looks.linear == nil and db.statusRing == nil, "nothing kept for the looks that are gone")
    ok(db.made.signal == nil and db.made.linear == nil and db.made.halo == "Halo", "their profiles forgotten, Halo's kept")
    ok(db.byProfile.Linear.theme == "halo" and db.byProfile.Linear.suite.metal == "halo" and db.byProfile.Old.theme == "halo", "another profile on Linear: Halo too")
    ok(ns.themes.signal == nil and ns.themes.linear == nil and ns.Theme().name == "Halo", "no Signal or Linear to choose")
end

-- Live (Live.lua): the change put on the profile's own tables through EUI's ApplyProfileData, drawn again, on trial until kept
do
    local e = EUIMock()
    local DEF = { healthBarTexture = "eui", healthBarHeight = 17 } -- what EUI fills in where a copy leaves a setting out
    local store = { addons = {
        EllesmereUINameplates = { healthBarTexture = "mine", healthBarHeight = 30, textSlotTop = "enemyName", textSlotLeft = "none",
            friendlyNameOnly = true, useBlizzardStyle = true, borderColor = { r = 0.3, g = 0.3, b = 0.3, a = 0.5 } },
        EllesmereUIUnitFrames = { player = { healthBarTexture = "beautiful", borderColor = { r = 0.3, g = 0.3, b = 0.3, a = 0.4 } }, target = {} } } }
    e.profiles = { Mine = store, Halo = {} }
    function e.GetProfileList() return {}, e.profiles end
    function e.SwitchProfile(n) if e.profiles[n] then e.profileName = n end end
    function e.GetActiveProfileData() return store end
    function e.ExportProfile(name, folders) e.exportArgs = { name, folders } return "str" end
    function e.DecodeImportString()
        local a = {}
        for folder in pairs(e.exportArgs[2]) do a[folder] = ns.Copy(store.addons[folder]) end
        return { data = { addons = a } }
    end
    e.applied, e.refreshes = 0, 0
    function e.ApplyProfileData(d)
        e.applied = e.applied + 1
        ok(d.fonts == nil and d.unlockLayout == nil, "live: only module settings, no font or layout")
        for folder, t in pairs(d.addons) do
            local live = store.addons[folder]
            ok(live ~= t, "live: a copy is handed over, never the profile's own table")
            wipe(live)
            for k, v in pairs(t) do live[k] = ns.Copy(v) end
            if folder == "EllesmereUINameplates" then for k, v in pairs(DEF) do if live[k] == nil then live[k] = v end end end
        end
    end
    function e.RefreshAllAddons(b) e.refreshes = e.refreshes + 1 ok(b == true, "live: refreshed in slices") end
    ns = Load(e)
    local np = store.addons.EllesmereUINameplates
    ok(ns.CanLive(), "this EUI takes changes live")

    Quiet(function() ns.UsePlates("jundies") end)
    ok(e.import == nil and e.applied == 1 and e.refreshes == 1, "a style: on at once, no import, no reload")
    ok(np.textSlotLeft == "levelName" and np.healthBarTexture == "eui" and np.friendlyNameOnly == true and np.useBlizzardStyle == true,
        "Jundies on, what it leaves out back to EUI's, the player's own and the style flag as they were")
    ok(ns.db.preview and ns.db.preview.profile == "Mine" and ns.db.preview.before.EllesmereUINameplates.healthBarHeight == 30
        and ns.db.preview.plates.style == "look", "on trial: the settings and the choice from before kept")
    local bar
    for _, f in ipairs(frames) do if f.keep and f.undo then bar = f end end
    ok(bar and bar.shown and ns.db.preview.label:find("Jundies", 1, true), "the bar shows what is on trial")

    Quiet(function() ns.UsePlates("n8") end)
    ok(ns.db.preview.before.EllesmereUINameplates.healthBarHeight == 30 and ns.db.preview.plates.style == "look", "a second change: still the first's before")
    Quiet(function() ns.LiveUndo() end)
    ok(ns.db.preview == nil and np.healthBarHeight == 30 and np.healthBarTexture == "mine" and ns.db.plates.style == "look" and not bar.shown,
        "undone: the profile's own nameplates and the choice back, the bar gone")

    -- The size: the one from before goes in the preview before it changes
    local page
    for _, m in ipairs(e.plugin.cfg.modules) do if m.key == "Plates" then page = m end end
    e.rows = {}
    page.buildPage(page.pages[1], Widget(), 0)
    ok(e.rows["Size (%)"] and e.rows["Put them on"] == nil and e.rows["These on \"Mine\""] == nil, "live: no Put them on button")
    timers = {}
    e.rows["Size (%)"].cfg.setValue(80)
    e.rows["Size (%)"].cfg.setValue(70)
    ok(#timers == 1 and ns.db.preview.plates.scale == 100 and ns.db.plates.scale == 70, "the slider: one draw a moment later, the size from before kept")
    Quiet(timers[1])
    ok(np.zodScale == 0.7 and e.applied == 4, "the size on")
    ns.LiveKeep()
    ok(ns.db.preview == nil and ns.db.plates.scale == 70 and np.zodScale == 0.7, "kept: stays")
    Quiet(function() e.rows["Show the level"].cfg.setValue(false) end)
    ok(ns.db.plates.level == false and ns.db.preview.plates.level == true, "a toggle: live, the old value in the preview")
    Quiet(function() ns.LiveUndo() end)
    ok(ns.db.plates.level == true and ns.db.plates.scale == 70, "undone to the kept state")

    -- In a fight nothing changes; a failed build leaves no preview
    combat = true
    Quiet(function() ns.UsePlates("n8") end)
    ok(ns.db.preview == nil and ns.db.plates.style == "look", "not in combat")
    combat = false
    local real = e.DecodeImportString
    e.DecodeImportString = function() return { data = { addons = {} } } end
    Quiet(function() ns.UsePlates("n8") end)
    ok(ns.db.preview == nil and ns.db.plates.style == "look", "nothing could be made: the choice as it was, no preview")
    e.DecodeImportString = real

    -- Spec overrides win: said
    local apply = e.ApplyProfileData
    e.ApplyProfileData = function(d) apply(d) np.healthBarWidth = 999 end
    printed = {}
    Quiet(function() ns.UsePlates("jundies") end)
    ok(printed[#printed] and printed[#printed]:find("spec overrides", 1, true), "a setting EUI's overrides hold: said")
    e.ApplyProfileData = apply
    Quiet(function() ns.LiveUndo() end)

    -- A look's colours again, live, in its own profile; colours changed in place keep their alpha
    ns.db.made.halo, e.profileName = "Mine", "Mine"
    ns.db.theme = "halo"
    Quiet(function() ns.UpdateLookProfile("halo") end)
    ok(e.import == nil and ns.db.preview and ns.db.preview.label:find("Halo", 1, true), "Reapply look: live, on trial")
    ok(np.borderColor.a == 0.5 and np.borderColor.r < 0.1, "an outline's colour changed in place: its alpha stays")
    Quiet(function() ns.LiveUndo() end)
    ok(store.addons.EllesmereUIUnitFrames.player.healthBarTexture == "beautiful", "Reapply look undone")

    -- A preview left at a reload: undone at the next login
    Quiet(function() ns.UsePlates("n8") end)
    local saved = ZodUIEllesmereDB
    ok(saved.preview, "the preview is saved")
    ns = Load(e, saved)
    ok(ns.db.preview == nil and np.healthBarHeight == 21 and np.textSlotLeft ~= "levelName" and ns.db.plates.style == "look", "not kept before the reload: undone at login (to the kept 70%)")
    -- Switching profile keeps a change on trial with the profile it was made in
    Quiet(function() ns.UsePlates("n8") end)
    Quiet(function() ns.SwitchTo("Halo") end)
    ok(ns.db.preview == nil and e.profileName == "Halo", "a profile switch keeps it")
end

-- The five tools on the live path: your own nameplates, tuning, a new look profile, situations, snapshots
do
    local e = EUIMock()
    local function Store()
        return { addons = {
            EllesmereUINameplates = { healthBarHeight = 30, healthBarWidth = 60, textSlotTop = "none", textSlotLeft = "enemyName", textSlotRight = "healthPercent",
                bgColor = { r = 0.2, g = 0.1, b = 0.1 }, friendlyNameOnly = true, useForeverStyle = true, zodScale = 0.9, _x = 1,
                borderColor = { r = 0.3, g = 0.3, b = 0.3, a = 0.5 } },
            EllesmereUIUnitFrames = { player = { cornerRadius = 8, borderColor = { r = 0, g = 0, b = 0, a = 0.7 } }, target = {} },
            EllesmereUIRaidFrames = { cornerRadius = 8, party_cornerRadius = 8, borderColor = { r = 0, g = 0, b = 0 } } } }
    end
    e.profiles = { Mine = Store(), Other = Store() }
    local function Active() return e.profiles[e.GetActiveProfileName()] end
    function e.GetProfileList() return {}, e.profiles end
    function e.SwitchProfile(n) if e.profiles[n] then e.profileName = n end end
    function e.GetActiveProfileData() return Active() end
    function e.ExportProfile(name, folders) e.exportArgs = { name, folders } return "str" end
    function e.DecodeImportString()
        local a = {}
        for folder in pairs(e.exportArgs[2]) do a[folder] = ns.Copy(e.profiles[e.exportArgs[1]].addons[folder]) end
        return { data = { addons = a } }
    end
    function e.ApplyProfileData(d)
        for folder, t in pairs(d.addons) do
            local live = Active().addons[folder]
            wipe(live)
            for k, v in pairs(t) do live[k] = ns.Copy(v) end
        end
    end
    function e.RefreshAllAddons() end
    function e.SaveCurrentAsProfile(n) e.profiles[n] = ns.Copy(Active()) e.profileName = n end
    function e.DeleteProfile(n) e.profiles[n] = nil end
    ns = Load(e)

    -- 1. Your own nameplates: saved as a card, only the style's settings, at the size they are now
    local key = ns.SaveMyPlates("  Mine plates ")
    local mine = ns.PLATES[key]
    ok(key and mine and mine.name == "Mine plates" and mine.mine and mine.set.healthBarHeight == 30 and mine.set.friendlyNameOnly == nil
        and mine.set.useForeverStyle == nil and mine.set._x == nil and mine.set.zodScale == 0.9, "your plates saved: the style's own settings only")
    local keys = ns.PlateKeys()
    ok(keys[#keys] == key and ns.db.plates.style == key and ns.db.plates.scale == 90, "its card last, in use, at its own size")
    ok(mine.preview.name == "left" and mine.preview.health == "right" and math.abs(mine.preview.bg.r - 0.2) < 0.001, "its card drawn as it is")
    ok(ns.SaveMyPlates("   ") == nil, "no name, nothing saved")
    local t = ns.ApplyPlates({ friendlyNameOnly = false }, key)
    ok(t.healthBarHeight == 30 and t.friendlyNameOnly == false and t.zodScale == 0.9, "put on again: as saved, the player's own kept")
    local saved = ZodUIEllesmereDB
    ns = Load(e, saved)
    ok(ns.PLATES[key] and ns.PLATES[key].name == "Mine plates", "your styles come back at login")
    ns.db.situations.rules.raid.plates = key
    ns.DeleteMyPlates(key)
    ok(ns.PLATES[key] == nil and ns.db.myPlates[key] == nil and ns.db.plates.style == "look" and ns.db.situations.rules.raid.plates == "keep",
        "deleted: gone from the gallery and the rules")

    -- 2. Tuning: on the chosen kinds of frame, live and on trial; undone with the rest
    local A = Active().addons
    ns.LiveStart({ EllesmereUIUnitFrames = true, EllesmereUINameplates = true }) -- as the page does: the settings from before first
    ns.db.tune.corner, ns.db.tune.border, ns.db.tune.color, ns.db.tune.bar = 3, 2, "gold", "sm:TWW Flat"
    ns.db.tune.where.raid = false
    Quiet(function() ns.UseTune("tuned") end)
    ok(A.EllesmereUIUnitFrames.player.cornerRadius == 3 and A.EllesmereUIUnitFrames.player.borderSize == 2
        and A.EllesmereUIUnitFrames.player.borderColor.a == 0.7 and A.EllesmereUIUnitFrames.player.borderColor.r > 0.8
        and A.EllesmereUIUnitFrames.player.healthBarTexture == "sm:TWW Flat", "the unit frames tuned, the outline's alpha kept")
    ok(A.EllesmereUINameplates.cornerRadius == 3 and A.EllesmereUINameplates.castBarTexture == "sm:TWW Flat" and A.EllesmereUIRaidFrames.cornerRadius == 8,
        "the nameplates too; the raid frames left out")
    ok(ns.db.preview and ns.db.preview.label == "tuned", "on trial")
    Quiet(function() ns.LiveUndo() end)
    ok(A.EllesmereUIUnitFrames.player.cornerRadius == 8 and ns.db.tune.corner == nil and ns.db.tune.where.raid == true, "undone: the frames and the tuning as they were")
    ns.db.tune.corner = 5
    t = ns.ApplyPlates({}, "jundies")
    local payload = ns.BuildPlatesPayload()
    ok(payload.data.addons.EllesmereUINameplates.cornerRadius == 5, "the tuning stays on a gallery style")
    ns.db.tune.corner = nil
    ok(ns.Tuned({ bar = "x" }) and not ns.Tuned({ where = {} }), "tuned or not")

    -- 3. A look's new profile, live: a copy of the profile in use, the look on it, on trial; undone, gone again
    ns.db.made.enamel = nil
    ok(ns.CanMakeLive(), "this EUI makes a profile live")
    Quiet(function() ns.UseLookProfile("enamel") end)
    ok(e.import == nil and e.profileName == "Enamel" and ns.db.made.enamel == "Enamel" and ns.db.theme == "enamel", "made live and switched to, with its look")
    ok(ns.db.preview and ns.db.preview.made and ns.db.preview.made.from == "Mine", "on trial, knowing where it came from")
    ok(e.profiles.Mine.addons.EllesmereUIUnitFrames.player.cornerRadius == 8 and e.profiles.Enamel.addons.EllesmereUIUnitFrames.player.cornerRadius == 3,
        "the look on the copy, the profile it came from as it was")
    Quiet(function() ns.LiveUndo() end)
    ok(e.profileName == "Mine" and e.profiles.Enamel == nil and ns.db.made.enamel == nil and ns.db.preview == nil, "undone: back, the copy deleted")
    Quiet(function() ns.UseLookProfile("enamel") end)
    Quiet(function() ns.LiveKeep() end)
    ok(e.profiles.Enamel and ns.db.made.enamel == "Enamel" and ns.OurProfile("enamel") == "Enamel", "kept: the look's own profile")
    e.SwitchProfile("Mine")
    ns.Apply()

    -- 4. Situations: at a change of place, its profile and nameplates; never in a fight; by hand stays until you leave
    local s = ns.db.situations
    s.on, s.rules.party = true, nil
    s.rules.dungeon.profile, s.rules.dungeon.plates = "Other", "n8"
    instance = "party"
    Quiet(function() ns.CheckSituation() end)
    ok(e.profileName == "Other" and ns.db.plates.style == "n8" and ns.db.preview == nil, "a dungeon: its profile and its nameplates, for good")
    ok(Active().addons.EllesmereUINameplates.textSlotLeft == "levelName" and Active().addons.EllesmereUINameplates.healthBarHeight == 29,
        "the nameplates on the profile (N8's 32 at the 90% left from your style)")
    e.SwitchProfile("Mine")
    ns.Apply()
    Quiet(function() ns.CheckSituation() end)
    ok(e.profileName == "Mine", "a profile chosen by hand in the same place stays")
    instance = "none"
    combat = true
    Quiet(function() ns.CheckSituation() end)
    instance = "raid"
    s.rules.raid.profile = "Other"
    Quiet(function() ns.CheckSituation() end)
    ok(e.profileName == "Mine", "not in a fight")
    combat = false
    Quiet(function() Fire("PLAYER_REGEN_ENABLED") end)
    ok(e.profileName == "Other", "once it is over")
    s.rules.world.profile = "Gone"
    instance = "none"
    printed = {}
    Quiet(function() ns.CheckSituation() end)
    ok(e.profileName == "Other" and printed[1] and printed[1]:find("is gone", 1, true), "a profile that is gone: left out, said")
    s.on = false
    instance = "party"
    Quiet(function() ns.CheckSituation() end)
    ok(e.profileName == "Other", "off: nothing switches")
    instance = "none"

    -- 5. Snapshots: the chosen modules saved, put back on trial, the rest left alone
    e.SwitchProfile("Mine")
    ns.Apply()
    A = Active().addons
    ns.db.snapWhich.uf, ns.db.snapWhich.raid, ns.db.snapWhich.plates = false, true, false
    ok(ns.SaveSnapshot("raid before"), "a snapshot saved")
    local snap = ns.db.snapshots[1]
    ok(snap.addons.EllesmereUIRaidFrames and snap.addons.EllesmereUINameplates == nil and snap.profile == "Mine", "only the raid frames")
    A.EllesmereUIRaidFrames.cornerRadius = 1
    A.EllesmereUINameplates.healthBarHeight = 11
    Quiet(function() ns.RestoreSnapshot(1) end)
    ok(A.EllesmereUIRaidFrames.cornerRadius == 8 and A.EllesmereUINameplates.healthBarHeight == 11 and ns.db.preview, "put back on trial; the nameplates left alone")
    Quiet(function() ns.LiveUndo() end)
    ok(A.EllesmereUIRaidFrames.cornerRadius == 1, "undone")
    ns.db.snapWhich.raid = false
    ok(not ns.SaveSnapshot("none"), "no module: no snapshot")
    ns.DeleteSnapshot(1)
    ok(#ns.db.snapshots == 0, "deleted")
    ns.Reset()
    ok(type(ns.db.situations) == "table" and type(ns.db.myPlates) == "table", "a reset keeps them")
end

print(("%d checks, %d failed"):format(checks, fails))
return fails

