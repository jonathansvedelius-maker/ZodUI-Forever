local ADDON, ns = ...
local T = ns.T

-- Buff back: when another player gives you a class buff, a button offers to give them yours. One click casts it.
-- Who cast a buff is only told while the game can name them: in your group, targeted, under the mouse, or with
-- friendly nameplates on. Casting goes through a secure button, whose spell can only be set out of combat.

local M = ns:NewModule("buffback", {
    title = "Buff back",
    desc = "When another player buffs you, a button offers to give them your own buff: one click, or a key. "
        .. "Paladins, priests, mages and druids. /zod unlock moves it; /zod buffback test shows it.",
    defaults = { enabled = true, blessing = "auto", group = true },
    options = {
        { type = "cycle", key = "blessing", label = "Paladin blessing", choices = { { "auto", "Kings, else Wisdom for casters and Might for the rest" },
            { "kings", "Kings" }, { "wisdom", "Wisdom" }, { "might", "Might" } } },
        { type = "check", key = "group", label = "Also for players in my group" },
        { type = "button", label = "The button", text = "Show it", click = function(m) m:Test() end },
        { type = "note", text = "Strangers are only named with friendly nameplates on. Right-click the button to dismiss it.", lines = 2 },
    },
})

local SHOWN_FOR, AGAIN_AFTER, MOST_AURAS = 60, 600, 40
local BINDING = "CLICK ZodUIBuffBack:LeftButton"
_G["BINDING_NAME_" .. BINDING] = "Buff back the player who buffed you"

-- The buff each class gives, every rank. The name to cast comes from the game, so it is in your language.
local GIVES = {
    PRIEST = { fort = { name = "Power Word: Fortitude", ids = { 1243, 1244, 1245, 2791, 10937, 10938 } } },
    MAGE = { int = { name = "Arcane Intellect", ids = { 1459, 1460, 1461, 10156, 10157 }, mana = true } },
    DRUID = { wild = { name = "Mark of the Wild", ids = { 1126, 5232, 6756, 5234, 8907, 9884, 9885 } } },
    PALADIN = {
        kings = { name = "Blessing of Kings", ids = { 20217 } },
        wisdom = { name = "Blessing of Wisdom", ids = { 19742, 19850, 19852, 19853, 19854, 25290 } },
        might = { name = "Blessing of Might", ids = { 19740, 19834, 19835, 19836, 19837, 19838, 25291 } },
    },
}

-- What counts as being buffed: the class buffs players hand out, by name.
local RECEIVED = { "^Blessing of ", "^Greater Blessing of ", "Fortitude$", "^Arcane Intellect$", "^Arcane Brilliance$",
    "of the Wild$", "^Divine Spirit$", "^Prayer of Spirit$", "Shadow Protection$", "^Thorns$", "^Amplify Magic$", "^Dampen Magic$" }

local button, offer, until_
local done = {} -- name -> when you last buffed them back

local function Is(fn, ...)
    return fn ~= nil and ns.Plain(fn(...)) == true
end

local function Known(id)
    local known
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        known = C_SpellBook.IsSpellKnown(id)
    elseif IsPlayerSpell then
        known = IsPlayerSpell(id)
    end
    return ns.Plain(known) == true
end

local function Knows(buff)
    for _, id in ipairs(buff.ids) do
        if Known(id) then return true end
    end
    return false
end

local function NameOf(buff)
    local name = C_Spell and C_Spell.GetSpellName and ns.Plain(C_Spell.GetSpellName(buff.ids[1]))
    return type(name) == "string" and name ~= "" and name or buff.name
end

local function UsesMana(unit)
    return UnitPowerType ~= nil and ns.Plain(UnitPowerType(unit)) == 0
end

-- The buff you would give `unit` (nil: none fits), and its name.
function M:Pick(unit)
    local _, class = ns.MyClass()
    local gives = GIVES[class or ""]
    if not gives then return nil end
    local buff
    if class == "PALADIN" then
        local want = gives[self.db.blessing]
        if want and Knows(want) then
            buff = want
        elseif Knows(gives.kings) then
            buff = gives.kings
        else
            buff = unit and UsesMana(unit) and Knows(gives.wisdom) and gives.wisdom or gives.might
        end
    else
        buff = select(2, next(gives))
    end
    if not Knows(buff) then return nil end
    if buff.mana and unit and not UsesMana(unit) then return nil end
    return buff, NameOf(buff)
end

-- Whether `unit` already has `name` (or its Greater or Prayer form) from someone.
local function Has(unit, name)
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not get then return false end
    local short = name:gsub("^Blessing of ", "")
    for i = 1, MOST_AURAS do
        local aura = get(unit, i, "HELPFUL")
        if not aura then return false end
        local n = ns.Plain(aura.name)
        if n == nil then return false end
        if n == name or n == "Greater " .. name or (short ~= name and n == "Greater Blessing of " .. short) then return true end
    end
    return false
end

local function Received(name)
    if type(name) ~= "string" then return false end
    for _, p in ipairs(RECEIVED) do
        if name:find(p) then return true end
    end
    return false
end

---------------------------------------------------------------------------
-- The button
---------------------------------------------------------------------------

local function Place()
    if button then T.Place(button, ns.MoverStore("buffback"), "CENTER", 0, -170) end
end
ns.AddMover({ key = "buffback", title = "Buff back", width = 230, height = 40, point = "CENTER", x = 0, y = -170, Apply = Place,
    Shown = function()
        local _, class = ns.MyClass()
        return M.enabled and GIVES[class or ""] ~= nil
    end })

local function Build()
    if button then return end
    button = CreateFrame("Button", "ZodUIBuffBack", UIParent, "SecureActionButtonTemplate")
    button:SetSize(230, 40)
    button:SetFrameStrata("HIGH")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local bg = T.Panel(button, T.WINDOW, 0.9)
    bg:SetAllPoints()
    bg:EnableMouse(false)
    -- A child frame draws over its parent's own text, so the text sits on a layer above the panel.
    local top = CreateFrame("Frame", nil, button)
    top:SetAllPoints()
    top:SetFrameLevel(bg:GetFrameLevel() + 2)
    top:EnableMouse(false)
    button.icon = top:CreateTexture(nil, "ARTWORK")
    button.icon:SetSize(30, 30)
    button.icon:SetPoint("LEFT", 5, 0)
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.text = T.Text(top, "GameFontHighlight", T.GOLD)
    button.text:SetPoint("TOPLEFT", 42, -6)
    button.sub = T.Text(top, "GameFontHighlightSmall")
    button.sub:SetPoint("BOTTOMLEFT", 42, 6)
    -- The secure click casts first; this runs after it. Right-click only dismisses.
    button:HookScript("OnClick", function(_, which)
        if which == "RightButton" then M:Dismiss() end
    end)
    button:SetScript("OnEnter", function(self)
        T.ShowTip(self, "Buff back", "Click to cast. Right-click: not now. A key for it is under Key Bindings, ZodUI.")
    end)
    button:SetScript("OnLeave", T.HideTip)
    button:Hide()
    M.button = button
    Place()
end

-- The ways the game may take a name: "Bob-Smith" and, where names have surnames, "Bob Smith". A form it does not know
-- finds no one and changes nothing, so both can be tried.
local function Forms(name)
    local text = ns.NameText(name)
    return text ~= name and { name, text } or { name }
end

-- The macro for a name: a group member can be cast on by name; anyone else is targeted for the cast.
local function Macro(spell, name, grouped)
    local forms = Forms(name)
    if grouped then
        if #forms == 1 then return ("/cast [@%s] %s"):format(name, spell) end
        return ("/cast [@%s,exists][@%s,exists] %s"):format(forms[1], forms[2], spell)
    end
    return ("/target %s\n/cast %s\n/targetlasttarget"):format(table.concat(forms, "\n/target "), spell)
end

function M:Offer(name, spell, gotName, grouped, icon)
    if InCombatLockdown() then return false end
    Build()
    offer = { name = name, spell = spell }
    button:SetAttribute("type1", "macro")
    button:SetAttribute("macrotext1", Macro(spell, name, grouped))
    button.icon:SetTexture(icon or "Interface\\Icons\\Spell_Holy_WordFortitude")
    local short = ns.ShortName(name)
    button.text:SetText(("Give %s %s"):format(short, spell))
    button.sub:SetText(gotName and ("for their " .. gotName) or "")
    until_ = GetTime() + SHOWN_FOR
    button:Show()
    return true
end

-- Hides it; out of combat only, as the button is secure. A hide asked for in combat waits for it to end.
function M:Dismiss()
    offer, until_ = nil, nil
    if not button or not button:IsShown() then return end
    if InCombatLockdown() then
        until_ = 0
        return
    end
    button:Hide()
    button:SetAttribute("macrotext1", nil)
end

---------------------------------------------------------------------------
-- Being buffed
---------------------------------------------------------------------------

function M:Buffed(aura)
    local unit, gotName = ns.Plain(aura.sourceUnit), ns.Plain(aura.name)
    if type(unit) ~= "string" or not Received(gotName) then return end
    if Is(UnitIsUnit, unit, "player") or not Is(UnitIsPlayer, unit) then return end
    local grouped = Is(UnitInParty, unit) or Is(UnitInRaid, unit)
    if grouped and not self.db.group then return end
    local name = ns.UnitKey(unit)
    if not name then return end
    if done[name] and GetTime() - done[name] < AGAIN_AFTER then return end
    local buff, spell = self:Pick(unit)
    if not buff or Has(unit, spell) then return end
    local icon = C_Spell and C_Spell.GetSpellTexture and ns.Plain(C_Spell.GetSpellTexture(buff.ids[1]))
    self:Offer(name, spell, gotName, grouped, icon)
end

M:On("UNIT_AURA", function(self, _, unit, info)
    if unit ~= "player" or type(info) ~= "table" or type(info.addedAuras) ~= "table" then return end
    if InCombatLockdown() or Is(UnitAffectingCombat, "player") then return end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and ns.Plain(C_Secrets.ShouldAurasBeSecret()) ~= false then return end
    for _, aura in ipairs(info.addedAuras) do
        if ns.Plain(aura.isHelpful) ~= false then self:Buffed(aura) end
    end
end)

-- Your buff landed: the offer is done.
M:On("UNIT_SPELLCAST_SUCCEEDED", function(self, _, unit, _, id)
    if unit ~= "player" or not offer then return end
    id = ns.Plain(id)
    local _, class = ns.MyClass()
    for _, buff in pairs(GIVES[class or ""] or {}) do
        for _, rank in ipairs(buff.ids) do
            if rank == id then
                done[offer.name] = GetTime()
                self:Dismiss()
                return
            end
        end
    end
end)

M:On("PLAYER_REGEN_ENABLED", function(self)
    if until_ and GetTime() >= until_ then self:Dismiss() end
end)

ns.Every(1, function()
    if until_ and GetTime() >= until_ and not InCombatLockdown() then M:Dismiss() end
end, M)

function M:Test()
    if not ns.NeedsOn(self) then return end
    local buff, spell = self:Pick(nil)
    if not buff then -- a sample shows even before the buff is learnt
        local _, class = ns.MyClass()
        local gives = GIVES[class or ""]
        if not gives then ns.Print("Buff back is for paladins, priests, mages and druids.") return end
        buff = gives.might or select(2, next(gives))
        spell = NameOf(buff)
    end
    local icon = C_Spell and C_Spell.GetSpellTexture and ns.Plain(C_Spell.GetSpellTexture(buff.ids[1]))
    if not self:Offer(ns.MyName() or "you", spell, "Power Word: Fortitude", true, icon) then
        ns.Print("Buff back can show its button after the fight.")
    end
end

function M:Slash(arg)
    if (arg or ""):lower():find("test", 1, true) then
        self:Test()
    else
        ns.Print("Buff back offers your buff to a player who buffed you. /zod buffback test shows it; /zod unlock moves it.")
    end
end

function M:OnDisable()
    self:Dismiss()
end
