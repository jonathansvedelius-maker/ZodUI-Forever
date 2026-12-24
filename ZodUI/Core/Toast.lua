local ADDON, ns = ...
local T, M = ns.T, ns.Motion

-- Notices: ZodUI's alerts as small cards near the top of the screen, newest
-- first. A card stays a few seconds and fades; a click dismisses it (and does the notice's own click, when it
-- has one: Quest done pins the hand-in). A long notice takes two lines. News that can wait is held while you fight
-- (ns.HoldNotice) and shows when the fight is over.

local HOLD, FADE, MOST = 5, 1, 4
local TOP, GAP, HEIGHT = -60, 4, 30
local stack, pool = {}, {}
ns.toasts = stack

-- Stacks the cards from the top. glide: the cards already on screen glide from where they were (one came or
-- went) instead of jumping; `new` is the card just added, which lifts in instead.
-- Where the stack starts, from the top of the screen: TOP, or under ZodUI's window while that is open and in the way of all
-- the notices there are (its title bar and search are where they would be). Without room for them there either, TOP.
local function Start()
    if not (ns.WindowBox and UIParent.GetHeight) then return TOP end
    local left, right, top, bottom = ns.WindowBox()
    local screen, middle = UIParent:GetHeight() or 0, (UIParent:GetWidth() or 0) / 2
    if not left or screen <= 0 or middle < left - 220 or middle > right + 220 then return TOP end
    local tall = -GAP
    for _, toast in ipairs(stack) do tall = tall + (toast:GetHeight() or HEIGHT) + GAP end
    if screen + TOP - tall > top or screen + TOP < bottom then return TOP end -- clear of the window
    return bottom - 8 - tall >= 0 and bottom - 8 - screen or TOP
end

local function Layout(glide, new)
    local down, start = 0, Start()
    for _, toast in ipairs(stack) do
        local _, _, _, _, wasY = toast:GetPoint(1)
        toast:ClearAllPoints()
        local store = ns.db and ns.db.movers and ns.db.movers.toasts
        if store and store.point then -- dragged in unlock mode
            toast:SetPoint(store.point, UIParent, store.rel or store.point, store.x or 0, (store.y or 0) - down)
        else
            toast:SetPoint("TOP", UIParent, "TOP", 0, start - down)
        end
        if glide and toast ~= new and wasY then
            local _, _, _, _, y = toast:GetPoint(1)
            M.Glide(toast, 0, wasY - y)
        end
        down = down + (toast:GetHeight() or HEIGHT) + GAP
    end
end

function ns.LayoutToasts() Layout() end

local function Drop(toast)
    if toast.dropped then return end -- the fade's end and the countdown can both get here
    toast.dropped = true
    for i = #stack, 1, -1 do
        if stack[i] == toast then table.remove(stack, i) end
    end
    toast:Hide()
    pool[#pool + 1] = toast
    M.Stop(toast)
    Layout(true)
end

local INSET = 3 -- inside the edge

local function New()
    local toast = T.Panel(UIParent, T.WINDOW, 0.95)
    toast.glow = T.Glow(toast, T.GOLD, 0.3, "BORDER")
    toast.glow:SetPoint("TOPLEFT", INSET, -INSET)
    toast.glow:SetPoint("BOTTOMRIGHT", -INSET, INSET)
    toast:SetFrameStrata("DIALOG")
    T.Shadow(toast, 10, 0, 0.45) -- lifts the notice off the game behind it
    toast:SetSize(300, HEIGHT)
    toast.mark = toast:CreateTexture(nil, "ARTWORK")
    toast.mark:SetTexture(T.WHITE)
    toast.mark:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    toast.mark:SetPoint("TOPLEFT", INSET, -INSET)
    toast.mark:SetSize(3, HEIGHT - 2)
    toast.icon = toast:CreateTexture(nil, "ARTWORK")
    toast.icon:SetSize(24, 24)
    toast.icon:SetPoint("LEFT", 12, 0)
    toast.text = T.Text(toast, "GameFontHighlight")
    toast.text:SetPoint("LEFT", 16, 0)
    toast.text:SetJustifyH("LEFT")
    toast.text:SetWordWrap(true)
    toast.text:SetMaxLines(2)
    toast:EnableMouse(true)
    toast:SetScript("OnMouseUp", function(self, mouse)
        local click = mouse ~= "RightButton" and self.click -- a right-click only puts it away
        Drop(self)
        if click then ns.Guard("notice click", click) end
    end)
    toast:SetScript("OnEnter", function(self)
        if not (self.hint and GameTooltip) then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(self.hint, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    toast:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    -- Only a countdown runs here; the fade itself is ns.Motion's (T.Fade), and its end drops the notice.
    toast:SetScript("OnUpdate", function(self, elapsed)
        if not self.fading and self:IsMouseOver() then return end -- held while the mouse is on it, to read it
        self.left = self.left - elapsed
        if self.left < FADE and not self.fading then
            self.fading = true
            T.Fade(self, 0, math.max(0.05, self.left), function() Drop(self) end)
        elseif self.left <= -0.5 then
            Drop(self) -- in case the fade never finished (hidden with its parent)
        end
    end)
    return toast
end

ns.AddMover({ key = "toasts", title = "ZodUI notices", width = 300, height = HEIGHT, point = "TOP", x = 0, y = TOP, Apply = Layout })

function ns.Toast(msg, opts)
    local toast = table.remove(pool) or New()
    toast.click = opts and opts.click or nil
    toast.hint = opts and opts.hint or nil
    -- opts.icon: a picture before the words. The frames are reused, so one without puts the words back.
    local c = T.KindColor(opts and opts.kind) -- what the notice tells, as a colour
    toast.mark:SetVertexColor(c[1], c[2], c[3], 1)
    toast.glow:SetVertexColor(c[1], c[2], c[3], 0.3)
    toast:SetBackdropBorderColor(c[1] * 0.85, c[2] * 0.85, c[3] * 0.85, 1)
    local icon = opts and opts.icon
    local left = icon and 42 or 16
    if icon then toast.icon:SetTexture(icon) end
    toast.icon:SetShown(icon ~= nil)
    toast.text:ClearAllPoints()
    toast.text:SetPoint("LEFT", left, 0)
    toast.text:SetText(msg)
    -- As wide as the words, up to 440 px; a longer notice wraps to a second line (past that it ends in ...,
    -- and the whole of it is in chat and /zod log).
    local width = math.min(440, math.max(220, math.ceil(T.TextWidth(toast.text)) + 1 + left + 16))
    toast:SetWidth(width)
    toast.text:SetWidth(width - left - 16)
    local height = math.max(HEIGHT, math.ceil(toast.text:GetStringHeight() or 0) + 16)
    toast:SetHeight(height)
    toast.mark:SetHeight(height - 2 * INSET)
    local general = ns.db and ns.db.general
    toast.left = math.max(opts and opts.hold or 0, general and general.toastHold or HOLD) + FADE -- opts.hold: at least this long
    if general and general.toastSound and PlaySound then
        pcall(PlaySound, SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3 or 12889)
    end
    toast.dropped, toast.fading = false, false
    M.Stop(toast)
    toast:Show()
    table.insert(stack, 1, toast)
    while #stack > MOST do Drop(stack[#stack]) end
    Layout(true, toast)
    -- Fades in and rises into its place, slowly enough to catch the eye (0.2 s went by unseen); the others glide down.
    M.Piece(toast, 0, M.SLOW, M.RISE)
end

-- In a fight only a warning or an error comes up at once, or a notice that says so (opts.now). The rest waits for the end of
-- the fight, the last MOST of them; chat has them all as they come. True when the notice was held.
local held = {}
function ns.HoldNotice(msg, opts)
    if opts and (opts.now or opts.kind == "warning" or opts.kind == "error") then return false end
    if not (ns.db.general.calmFights and InCombatLockdown and InCombatLockdown()) then return false end
    held[#held + 1] = { msg, opts }
    if #held > MOST then table.remove(held, 1) end
    return true
end
ns.On("PLAYER_REGEN_ENABLED", function()
    local list = held
    held = {}
    for _, n in ipairs(list) do ns.Guard("notice", ns.Toast, n[1], n[2]) end
end)

-- Something just went away at a click (a right-click removes a row at once): a notice says so, and a click on it
-- puts it back. undo is the function that does that (none: just the notice). Not said aloud and not kept in the
-- notice log: it is an answer to the click, not news, so it shows also with notices switched off.
local UNDO_HOLD = 6
function ns.Undo(msg, undo)
    ns.Toast(msg .. (undo and ("  " .. T.Paint("Click to undo", T.DIM)) or ""), { kind = "info", hold = UNDO_HOLD, -- long enough to change your mind
        hint = undo and "Puts it back as it was." or nil,
        click = undo and function()
            if ns.Guard("undo", undo) then ns.Toast("Back as it was.", { kind = "success" }) end
            ns.Refresh()
        end or nil })
end
