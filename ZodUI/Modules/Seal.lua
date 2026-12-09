local ADDON, ns = ...
local T = ns.T

-- Seal reminder, for paladins: "No seal" on the screen while you have none up and need one.
-- Out of combat your buffs say it. In a fight the game may hide buffs from addons; Judgement cannot be used
-- without a seal, so there its being unusable (and not for want of mana) says it. When neither can be read,
-- nothing shows.

local M = ns:NewModule("seal", {
    title = "Seal reminder",
    desc = "For paladins: says on the screen that you have no seal up, in a fight or with an enemy targeted. /zod unlock moves it; /zod seal test shows it.",
    defaults = { enabled = true, when = "target" },
    options = {
        { type = "cycle", key = "when", label = "Remind me", choices = { { "target", "In a fight or with an enemy targeted" },
            { "fight", "Only in a fight" }, { "always", "Always, but in towns and mounted" } } },
        { type = "button", label = "The reminder", text = "Show it", click = function(m) m:Test() end },
        { type = "note", text = "/zod unlock shows a box to drag it where you want it.", lines = 1 },
    },
})

local JUDGEMENT = 20271
local TICK, GRACE, SAMPLE = 0.3, 0.8, 5
local MOST_AURAS = 60

-- Every rank of every seal, by spell id.
local SEALS = {}
for id in ("20154 21084 20287 20288 20289 20290 20291 20292 20293 20375 20915 20918 20919 20920 1311649 1311656 20163 20419 "
    .. "20421 20422 20423 21082 20162 20305 20306 20307 20308 20164 20165 20347 20348 20349 20166 20356 20357"):gmatch("%d+") do
    SEALS[tonumber(id)] = true
end

local frame, since, sample
local knows -- a seal is never unlearned while you play, so the answer is kept once it is yes

local function Known(id)
    local known
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        known = C_SpellBook.IsSpellKnown(id)
    elseif IsPlayerSpell then
        known = IsPlayerSpell(id)
    end
    return ns.Plain(known) == true
end

local function KnowsSeal()
    if knows then return true end
    for id in pairs(SEALS) do
        if Known(id) then
            knows = true
            return true
        end
    end
    return false
end

-- Whether one of your buffs is a seal; nil when the game hides them.
local function Buffed()
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return nil end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and ns.Plain(C_Secrets.ShouldAurasBeSecret()) ~= false then return nil end
    for i = 1, MOST_AURAS do
        local aura = get("player", i, "HELPFUL")
        if not aura then return false end
        local id, name = ns.Plain(aura.spellId), ns.Plain(aura.name)
        if id == nil then return nil end
        if SEALS[id] or (type(name) == "string" and name:find("^Seal of ")) then return true end -- by name: a seal new to Forever
    end
    return false
end

-- Whether you have a seal up; nil when it cannot be told.
function M.HasSeal()
    local buffed = Buffed()
    if buffed ~= nil then return buffed end
    if not (C_Spell and C_Spell.IsSpellUsable) or not Known(JUDGEMENT) then return nil end
    local usable, noMana = C_Spell.IsSpellUsable(JUDGEMENT)
    usable, noMana = ns.Plain(usable), ns.Plain(noMana)
    if usable == nil or noMana == nil then return nil end
    if usable then return true end
    if noMana then return nil end
    return false
end

local function Is(fn, ...)
    return fn ~= nil and ns.Plain(fn(...)) == true
end

-- Whether this is a moment to want a seal.
function M:Wanted()
    if Is(UnitIsDeadOrGhost, "player") or Is(IsMounted) or Is(UnitOnTaxi, "player") then return false end
    if Is(UnitAffectingCombat, "player") then return true end
    local when = self.db.when
    if when == "always" then return not Is(IsResting) end
    return when == "target" and Is(UnitCanAttack, "player", "target") and not Is(UnitIsDead, "target")
end

local function Place()
    if frame then T.Place(frame, ns.MoverStore("seal"), "CENTER", 0, 170) end
end
ns.AddMover({ key = "seal", title = "Seal reminder", width = 170, height = 36, point = "CENTER", x = 0, y = 170, Apply = Place,
    Shown = function()
        local _, class = ns.MyClass()
        return M.enabled and class == "PALADIN"
    end })

local function Build()
    if frame then return end
    frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(170, 36)
    frame:SetFrameStrata("HIGH")
    frame:EnableMouse(false)
    frame.icon = frame:CreateTexture(nil, "ARTWORK")
    frame.icon:SetSize(30, 30)
    frame.icon:SetPoint("LEFT", 12, 0)
    frame.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(20154) or "Interface\\Icons\\Ability_ThunderBolt")
    frame.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    frame.text = T.Text(frame, "GameFontHighlightLarge", T.GOLD)
    frame.text:SetPoint("LEFT", 52, 0)
    frame.text:SetText("No seal!")
    -- A slow pulse; runs only while it shows.
    frame:SetScript("OnUpdate", function(self)
        self:SetAlpha(ns.Motion.enabled and 0.75 + 0.25 * math.cos(GetTime() * 4) or 1)
    end)
    frame:Hide()
    M.frame = frame
    Place()
end

local function Show(on)
    if on then Build() end
    if frame then frame:SetShown(on) end
end

function M:Check()
    local now = GetTime()
    if sample and now < sample then return end
    sample = nil
    local _, class = ns.MyClass()
    local missing = class == "PALADIN" and self:Wanted() and KnowsSeal() and M.HasSeal() == false
    if not missing then
        since = nil
        Show(false)
        return
    end
    since = since or now -- judging takes the seal off: a moment to put the next one up
    Show(now - since >= GRACE)
end

ns.Every(TICK, function() M:Check() end, M)

function M:Test()
    if not self.enabled then ns.Print("the Seal reminder is off. /zod seal on switches it on.") return end
    sample = GetTime() + SAMPLE
    Show(true)
end

function M:Slash(arg)
    if (arg or ""):lower():find("test", 1, true) then
        self:Test()
    else
        ns.Print("the Seal reminder shows when you are a paladin without a seal. /zod seal test shows it; /zod unlock moves it.")
    end
end

function M:OnDisable()
    since, sample = nil, nil
    Show(false)
end
