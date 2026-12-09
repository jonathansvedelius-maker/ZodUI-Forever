local ADDON, ns = ...

-- The look every ZodUI frame shares (Ashen Light: dark slate in gold frames; its surfaces and parts are in Core\Skin.lua)
-- and the widgets the pages are built from.

local T = {}
ns.T = T

T.WHITE = "Interface\\Buttons\\WHITE8x8"
T.MEDAL = "Interface\\AddOns\\ZodUI\\Media\\Medal" -- a milestone reached; MedalGrey is one that is not
T.ICONS = "Interface\\AddOns\\ZodUI\\Media\\Icons\\" -- white 32x32 icons to tint, made by tools/icons.py

T.GOLD = { 0.86, 0.72, 0.45 } -- #C5A66A, a little lighter: it is mostly small text
T.WINDOW = { 0.075, 0.088, 0.112 }
T.PANEL = { 0.098, 0.115, 0.145 }
T.SURFACE = { 0.145, 0.172, 0.212 }
T.HOVER = { 0.30, 0.25, 0.16 }
T.BORDER = { 0.46, 0.38, 0.25 }
T.TEXT = { 0.937, 0.886, 0.769 }
T.DIM = { 0.70, 0.67, 0.60 }
T.MUTED = { 0.60, 0.58, 0.53 }
T.GREEN = { 0.45, 0.80, 0.50 }
T.RED = { 0.93, 0.42, 0.36 }
T.BLUE = { 0.45, 0.66, 0.86 }

-- The accent every frame uses. T.GOLD is changed in place at login, before
-- any frame is built, so a new accent shows after /reload.
T.ACCENTS = {
    { "gold", "Gold", { 0.86, 0.72, 0.45 } },
    { "class", "Your class colour" },
    { "ice", "Ice blue", { 0.40, 0.78, 1 } },
    { "fel", "Fel green", { 0.45, 0.90, 0.35 } },
    { "rose", "Rose", { 1, 0.45, 0.60 } },
    { "violet", "Violet", { 0.72, 0.52, 1 } },
    { "ember", "Ember", { 1, 0.50, 0.20 } },
}

function T.ApplyAccent(key, classFile)
    local color
    for _, accent in ipairs(T.ACCENTS) do
        if accent[1] == key then color = accent[3] end
    end
    if key == "class" then
        local hex = ns.ClassHex(classFile)
        color = { tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255, tonumber(hex:sub(7, 8), 16) / 255 }
    end
    color = color or T.ACCENTS[1][3]
    T.GOLD[1], T.GOLD[2], T.GOLD[3] = color[1], color[2], color[3]
    T.inkGold = "|c" .. T.Hex(T.GOLD) -- gold words in a text (T.StyleText)
end

function T.Hex(color)
    return string.format("ff%02x%02x%02x", math.floor(color[1] * 255 + 0.5), math.floor(color[2] * 255 + 0.5),
        math.floor(color[3] * 255 + 0.5))
end

function T.Paint(text, color)
    return "|c" .. T.Hex(color) .. text .. "|r"
end

-- A surface: its background, its edge. `kind` (see Core\Skin.lua) says what it is for; none is a plain 1 px edge.
function T.Flat(frame, color, alpha, border, kind)
    frame:SetBackdrop(T.Backdrop(kind))
    frame:SetBackdropColor(color[1], color[2], color[3], alpha or 1)
    local b = border or T.BORDER
    frame:SetBackdropBorderColor(b[1], b[2], b[3], 1)
end

-- The colour of a page in the list on the left, and of the open one.
T.NAV_OPEN = { 1, 0.95, 0.82 } -- Halo's is white (Core\Skin.lua)
function T.NavColor(on)
    return on and T.NAV_OPEN or T.TEXT
end

-- A window's close button.
function T.Close(parent, onClick)
    local b = T.Button(parent, "X", 24, onClick)
    b.states = T.CLOSE_STATES
    T.ButtonState(b, "normal")
    return b
end

-- After a setting that shows only after /reload (the accent colour): ask, so it is not missed.
function T.AskReload(what)
    ns.Print(what .. " shows after /reload.")
    if not (StaticPopupDialogs and StaticPopup_Show) then return false end
    StaticPopupDialogs.ZODUI_RELOAD = StaticPopupDialogs.ZODUI_RELOAD or {
        button1 = "Reload now", button2 = "Later", timeout = 0, whileDead = true, hideOnEscape = true,
        OnAccept = function() if ReloadUI then ReloadUI() end end,
    }
    StaticPopupDialogs.ZODUI_RELOAD.text = "ZodUI: " .. what .. " shows after a reload of the interface. Reload now?"
    StaticPopup_Show("ZODUI_RELOAD")
    return true
end

-- A big window's background and its gold frame. Returns false: the frame has no title band of its own.
function T.Window(frame, color, alpha)
    T.Ornate(frame, color, alpha)
    return false
end

ns.pluginCommands = ns.pluginCommands or {}

-- Every text is made here, so one setting (Settings > General > Text size) enlarges all of it.
-- Every text made here, with the size its font came with: a new Text size setting re-sizes them all at
-- once (T.ApplyFont), no /reload needed. Weak keys: a text that is gone is not kept alive by this list.
local texts = setmetatable({}, { __mode = "k" })

local function Bump()
    return ns.db and ns.db.general and ns.db.general.font or 1
end

function T.Text(parent, font, color)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetJustifyV("TOP")
    local path, size, flags = fs:GetFont()
    if path and size then
        size = T.StyleText(fs, font, size, flags)
        path = fs:GetFont()
    end
    if path and size then
        texts[fs] = size
        if Bump() ~= 0 then fs:SetFont(path, size + Bump(), flags) end
    end
    if color then fs:SetTextColor(color[1], color[2], color[3]) end
    return fs
end

-- How wide a text's words are, whatever width it was given before (a pooled toast, a card cell): a set
-- width would clamp GetStringWidth, so it is let go first.
function T.TextWidth(fs)
    if fs.GetUnboundedStringWidth then return fs:GetUnboundedStringWidth() or 0 end
    fs:SetWidth(0)
    return fs:GetStringWidth() or 0
end

-- The size a text made by T.Text has with the Text size setting, before anything of its own (nil: not ours).
function T.FontSize(fs)
    return texts[fs] and (texts[fs] + Bump()) or nil
end

-- Puts the Text size setting on every text there is, and tells whoever listens (ns.fontListeners).
function T.ApplyFont()
    for fs, base in pairs(texts) do
        local path, _, flags = fs:GetFont()
        if path then fs:SetFont(path, base + Bump(), flags) end
    end
    for _, fn in ipairs(ns.fontListeners or {}) do ns.Guard("text size", fn) end
end

function T.Panel(parent, color, alpha, kind)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    T.Flat(f, color or T.PANEL, alpha, nil, kind or "panel")
    return f
end

function T.Button(parent, label, width, onClick)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, 24)
    T.Flat(b, T.SURFACE, 1, nil, "button")
    b.label = T.Text(b, "GameFontHighlightSmall")
    b.label:SetPoint("CENTER")
    b.label:SetText(label)
    b.label:SetTextColor(T.TEXT[1], T.TEXT[2], T.TEXT[3])
    b:SetScript("OnEnter", function(self)
        if not self.off then T.ButtonState(self, "hover") end
        if self.tip then T.ShowTip(self, self.tipTitle, self.tip) end
    end)
    b:SetScript("OnLeave", function(self)
        T.ButtonState(self, self.off and "off" or "normal")
        if self.tip then T.HideTip() end
        if self.armed then T.Disarm(self) end -- moving away calls the click off
        if self.onLeave then self.onLeave(self) end -- a plugin's buttons
    end)
    T.ButtonState(b, "normal")
    b:SetScript("OnMouseDown", function(self) if not self.off then T.ButtonState(self, "pressed") end end)
    b:SetScript("OnMouseUp", function(self)
        if not self.off then T.ButtonState(self, self:IsMouseOver() and "hover" or "normal") end
    end)
    -- b.confirm = "Sure?": a button that throws something away asks first. The first click
    -- changes its label to that question; only a second click within a few seconds goes through.
    b:SetScript("OnClick", function(self, ...)
        if self.off then return end -- T.Off: greyed, it says in its tip why
        if self.confirm then
            if not (self.armed and GetTime() - self.armed < 4) then
                self.armed, self.plain = GetTime(), self.label:GetText()
                self.label:SetText(self.confirm)
                self.label:SetTextColor(T.RED[1], T.RED[2], T.RED[3])
                return
            end
            T.Disarm(self)
        end
        if onClick then return onClick(self, ...) end
    end)
    return b
end

-- Puts an item's link in the open chat line. link is a full link or "item:123", whose link the game
-- knows once it has seen the item. Returns true when it was put there.
function T.InsertLink(link)
    if type(link) ~= "string" or not ChatEdit_InsertLink then return false end
    if not link:find("|H", 1, true) then
        local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        local _, full = nil, nil
        if info then _, full = info(link) end
        if not full then return false end
        link = full
    end
    return ChatEdit_InsertLink(link) and true or false
end

-- Greys a button out while it has nothing to act on (off = true), with why in its tooltip, or brings it back.
function T.Off(b, off, why)
    local was = b.off
    b.off = off or nil
    if was ~= b.off then T.ButtonState(b, off and "off" or "normal") end
    if off then
        b.label:SetTextColor(T.MUTED[1], T.MUTED[2], T.MUTED[3])
        b.tip = why
    elseif not b.armed then
        b.label:SetTextColor(T.TEXT[1], T.TEXT[2], T.TEXT[3])
        b.tip = nil
    end
end

function T.Disarm(b)
    if not b.armed then return end
    b.armed = nil
    b.label:SetText(b.plain or "")
    local c = T.TEXT
    b.label:SetTextColor(c[1], c[2], c[3])
end

function T.ShowTip(owner, title, text)
    if not (GameTooltip and GameTooltip.SetOwner) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if title then GameTooltip:AddLine(title, 1, 0.82, 0) end
    if text then GameTooltip:AddLine(text, 0.9, 0.9, 0.9, true) end
    GameTooltip:Show()
end

function T.HideTip()
    if GameTooltip and GameTooltip.Hide then GameTooltip:Hide() end
end

-- A tick box with its label; onChange(checked) runs when the player clicks it.
function T.Check(parent, label, width, onChange)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width or 300, 20)
    b.box = CreateFrame("Frame", nil, b, "BackdropTemplate")
    b.box:SetSize(14, 14)
    b.box:SetPoint("LEFT", 0, 0)
    T.Flat(b.box, T.SURFACE, 1, nil, "box")
    b.tick = b.box:CreateTexture(nil, "OVERLAY")
    b.tick:SetTexture(T.TICK)
    b.tick:SetAllPoints(b.box)
    b.label = T.Text(b)
    b.label:SetPoint("LEFT", b.box, "RIGHT", 8, 0)
    b.label:SetText(label)
    function b:SetChecked(v)
        self.checked = v and true or false
        self.tick:SetShown(self.checked)
    end
    b:SetChecked(false)
    b:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
        if onChange then onChange(self.checked) end
    end)
    b:SetScript("OnEnter", function(self)
        self.box:SetBackdropBorderColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
        if self.tip then T.ShowTip(self, nil, self.tip) end
    end)
    b:SetScript("OnLeave", function(self)
        self.box:SetBackdropBorderColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
        if self.tip then T.HideTip() end
    end)
    return b
end

-- Fades `frame` to alpha `to` over `secs`, from wherever it is now, so a fade that turns round midway
-- never jumps (ns.Motion runs it). `done` runs when it ends; a fade cut short by a newer one drops its `done`
-- (a fade-out that hides is cancelled by a fade-in).
function T.Fade(frame, to, secs, done)
    ns.Motion.Fade(frame, to, { dur = math.max(0.01, secs), done = done })
end

-- Shows `frame` fading in to `to` (default 1); a frame already on screen just fades from where it is.
function T.FadeIn(frame, secs, to)
    if not frame:IsShown() then frame:SetAlpha(0) end
    frame:Show()
    T.Fade(frame, to or 1, secs or 0.15)
end

-- Fades `frame` out, then hides it and puts its alpha back to `rest` (default 1) for the next show.
function T.FadeOut(frame, secs, rest)
    if not frame:IsShown() then return end
    T.Fade(frame, 0, secs or 0.12, function()
        frame:Hide()
        frame:SetAlpha(rest or 1)
    end)
end

-- A mouse-wheel scroll area; returns the frame and the child to fill. A thin gold thumb on the right edge
-- shows there is more below and how far down you are; it hides when everything fits.
function T.Scroll(parent)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    local child = CreateFrame("Frame", nil, sf)
    child:SetSize(10, 10)
    sf:SetScrollChild(child)
    sf.thumb = sf:CreateTexture(nil, "OVERLAY")
    sf.thumb:SetTexture(T.WHITE)
    sf.thumb:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.9)
    sf.track = sf:CreateTexture(nil, "ARTWORK") -- the groove the thumb runs in
    sf.track:SetTexture(T.WHITE)
    sf.track:SetVertexColor(0, 0, 0, 0.45)
    sf.track:SetPoint("TOPRIGHT", 0, 0)
    sf.track:SetPoint("BOTTOMRIGHT", 0, 0)
    sf.track:SetWidth(3)
    sf.track:Hide()
    sf.thumb:SetWidth(3)
    sf.thumb:Hide()
    -- Keeps the scroll inside the content and places the thumb; call after the child's height changes.
    function sf:Sync()
        local view, full = self:GetHeight() or 0, child:GetHeight() or 0
        local range = math.max(0, full - view)
        if self:GetVerticalScroll() > range then self:SetVerticalScroll(range) end
        local show = range > 1 and view > 0
        self.thumb:SetShown(show)
        self.track:SetShown(show)
        if show then
            local h = math.max(20, view * view / full)
            self.thumb:SetHeight(h)
            self.thumb:ClearAllPoints()
            self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -(view - h) * self:GetVerticalScroll() / range)
        end
    end
    sf:EnableMouseWheel(true)
    sf:SetScript("OnMouseWheel", function(self, delta)
        local range = math.max(0, child:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(range, math.max(0, self:GetVerticalScroll() - delta * 48)))
        self:Sync()
    end)
    sf:SetScript("OnScrollRangeChanged", function(self) self:Sync() end)
    sf:SetScript("OnShow", function(self) self:Sync() end)
    return sf, child
end

-- A one-line text field in a flat box; the EditBox is .edit.
function T.Edit(parent, width, height)
    local holder = T.Panel(parent, T.WINDOW, 1, "box")
    holder:SetSize(width, height or 24)
    local e = CreateFrame("EditBox", nil, holder)
    e:SetPoint("TOPLEFT", 6, -4)
    e:SetPoint("BOTTOMRIGHT", -6, 4)
    e:SetAutoFocus(false)
    e:SetFontObject("ChatFontNormal")
    -- A search box (holder.clearOnEscape) empties on the first Escape, and lets go on the next.
    e:SetScript("OnEscapePressed", function(self)
        if holder.clearOnEscape and (self:GetText() or "") ~= "" then
            self:SetText("")
            local changed = self:GetScript("OnTextChanged")
            if changed then changed(self, true) end
        else
            self:ClearFocus()
        end
    end)
    e:SetScript("OnEditFocusGained", function()
        holder:SetBackdropBorderColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    end)
    e:SetScript("OnEditFocusLost", function()
        holder:SetBackdropBorderColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
    end)
    holder.edit = e
    return holder
end

-- A grey word in an empty box saying what goes there; it goes away as soon as there is text.
function T.Placeholder(holder, text)
    local hint = T.Text(holder, "GameFontHighlightSmall", T.MUTED)
    hint:SetPoint("LEFT", 8, 0)
    hint:SetText(text)
    holder.placeholder = hint
    local function Sync(self) hint:SetShown((self:GetText() or "") == "") end
    holder.edit:HookScript("OnTextChanged", Sync)
    Sync(holder.edit)
end

-- Tab moves on to the next box of a form, Shift-Tab back, round to the first again.
function T.TabOrder(...)
    local boxes = { ... }
    for i, holder in ipairs(boxes) do
        holder.edit:SetScript("OnTabPressed", function()
            local back = IsShiftKeyDown and IsShiftKeyDown()
            boxes[(i - 1 + (back and -1 or 1)) % #boxes + 1].edit:SetFocus()
        end)
    end
end

-- A progress bar; :Set(fraction) fills it, .text is centred on it.
function T.Bar(parent, width, height, color)
    local bar = T.Panel(parent, T.WINDOW, 1, "plain")
    bar:SetSize(width, height)
    bar.width = width
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetTexture(T.FILL)
    bar.fill:SetVertexColor(color[1], color[2], color[3], 0.85)
    bar.fill:SetPoint("TOPLEFT", 1, -1)
    bar.fill:SetHeight(height - 2)
    bar.extra = bar:CreateTexture(nil, "BORDER") -- a second, fainter fill behind the first (rested XP)
    bar.extra:SetTexture(T.FILL)
    bar.extra:SetVertexColor(T.BLUE[1], T.BLUE[2], T.BLUE[3], 0.45)
    bar.extra:SetPoint("TOPLEFT", 1, -1)
    bar.extra:SetHeight(height - 2)
    bar.extra:Hide()
    bar.text = T.Text(bar, "GameFontHighlightSmall")
    bar.text:SetPoint("CENTER")
    function bar:Set(fraction, extra)
        local inner = self.width - 2
        fraction = math.min(1, math.max(0, fraction or 0))
        self.fill:SetWidth(math.max(1, inner * fraction))
        self.fill:SetShown(fraction > 0)
        if extra and extra > fraction then
            self.extra:SetWidth(math.max(1, inner * math.min(1, extra)))
            self.extra:Show()
        else
            self.extra:Hide()
        end
    end
    -- A soft light runs once along the bar (a level gained, say).
    function bar:Sweep()
        if not self.light then
            self.light = self:CreateTexture(nil, "OVERLAY")
            self.light:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark") -- soft-edged, so it needs no mask
            self.light:SetBlendMode("ADD")
            self.light:SetSize(36, height * 2)
            self.light:Hide()
        end
        ns.Motion.Sweep(self.light, self, { alpha = 0.9, inset = 4, dur = 0.6 })
    end
    bar:Set(0)
    return bar
end

-- A table with a header row and scrolling rows.
--   columns: { { title, width, justify } ... }
--   :SetRows({ { cell, cell, ..., data = any } ... })
--   .onClick(data) makes the rows clickable; .selected (a data value) is highlighted.
T.tables = {}
function T.Table(parent, columns, width, height, rowHeight, noSort)
    local ROW = rowHeight or 20
    -- The columns must end inside the table, clear of the scroll thumb: 8 px in from the left, 6 px between
    -- cells, 3 px thumb and 2 px air on the right. A page that gave them the table's whole width gets its
    -- last column narrowed, so a right-aligned number does not run under the thumb or past the border.
    local sum = 0
    for _, col in ipairs(columns) do sum = sum + col[2] end
    if sum > width - 9 and #columns > 0 then
        local copy = {}
        for i, col in ipairs(columns) do copy[i] = { col[1], col[2], col[3] } end
        copy[#copy][2] = copy[#copy][2] - (sum - (width - 9))
        columns = copy
    end
    local tbl = T.Panel(parent, T.PANEL)
    tbl:SetSize(width, height)
    tbl.rows = {}
    T.tables[#T.tables + 1] = tbl -- for the window, whose rows lift in when their page opens
    tbl.columns = columns -- as laid out (the last one maybe narrowed)

    local function Cells(owner, font, color)
        local cells, x = {}, 8
        for i, col in ipairs(columns) do
            local fs = T.Text(owner, font, color)
            fs:SetPoint("LEFT", x, 0)
            fs:SetWidth(col[2] - 6)
            fs:SetHeight(ROW - 4)
            fs:SetJustifyH(col[3] or "LEFT")
            fs:SetJustifyV("MIDDLE")
            fs:SetWordWrap(false)
            cells[i] = fs
            x = x + col[2]
        end
        return cells
    end

    local head = CreateFrame("Frame", nil, tbl)
    head:SetPoint("TOPLEFT", 1, -1)
    head:SetSize(width - 2, ROW + 2)
    local headGlow = T.Glow(head, T.GOLD, 0.14)
    headGlow:SetAllPoints(head)
    local headCells = Cells(head, "GameFontHighlightSmall", T.GOLD)
    -- A click on a heading sorts by that column, a second click the other way, a third goes back to the
    -- page's own order. Numbers, money and percentages sort as numbers, the rest as text.
    -- The chosen column is kept across /reload, by the table's headings (the same list on two pages
    -- sorts the same way).
    local names = {}
    for i, col in ipairs(columns) do names[i] = col[1] end
    local sortKey = table.concat(names, "|")
    local function Sorts()
        local general = ns.db and ns.db.general
        if not general then return nil end
        general.sorts = general.sorts or {}
        return general.sorts
    end
    local saved = not noSort and Sorts() and Sorts()[sortKey]
    if saved and columns[saved[1]] and columns[saved[1]][1] ~= "" then tbl.sortCol, tbl.sortDesc = saved[1], saved[2] or nil end
    local function Heads()
        for i, col in ipairs(columns) do
            local mark = tbl.sortCol == i and (tbl.sortDesc and " v" or " ^") or ""
            headCells[i]:SetText(col[1] .. mark)
        end
    end
    local x = 8
    tbl.headButtons = {}
    for i, col in ipairs(columns) do
        if col[1] ~= "" and not noSort then -- noSort: a list whose order is its meaning (a diary)
            local hb = CreateFrame("Button", nil, head)
            tbl.headButtons[i] = hb
            hb:SetPoint("LEFT", x - 4, 0)
            hb:SetSize(col[2], ROW)
            hb:SetScript("OnClick", function()
                if tbl.sortCol ~= i then
                    tbl.sortCol, tbl.sortDesc = i, false
                elseif not tbl.sortDesc then
                    tbl.sortDesc = true
                else
                    tbl.sortCol, tbl.sortDesc = nil, nil
                end
                local sorts = Sorts()
                if sorts then sorts[sortKey] = tbl.sortCol and { tbl.sortCol, tbl.sortDesc or nil } or nil end
                Heads()
                if tbl.lastRows then tbl:SetRows(tbl.lastRows, tbl.lastEmpty) end
            end)
            hb:SetScript("OnEnter", function(self)
                headCells[i]:SetTextColor(1, 1, 1)
                T.ShowTip(self, nil, "Click to sort by " .. col[1]:lower() .. ".")
            end)
            hb:SetScript("OnLeave", function()
                headCells[i]:SetTextColor(T.GOLD[1], T.GOLD[2], T.GOLD[3])
                T.HideTip()
            end)
        end
        x = x + col[2]
    end
    Heads()
    tbl.heads = headCells
    local rule = tbl:CreateTexture(nil, "ARTWORK")
    rule:SetTexture(T.WHITE)
    rule:SetVertexColor(T.BORDER[1], T.BORDER[2], T.BORDER[3], 1)
    rule:SetPoint("TOPLEFT", 1, -(ROW + 3))
    rule:SetSize(width - 2, 1)

    local scroll, child = T.Scroll(tbl)
    scroll:SetPoint("TOPLEFT", 1, -(ROW + 5))
    scroll:SetSize(width - 2, height - ROW - 7)
    child:SetWidth(width - 2)
    tbl.scroll = scroll

    tbl.empty = T.Text(tbl, "GameFontHighlightSmall", T.MUTED)
    tbl.empty:SetPoint("TOPLEFT", 9, -(ROW + 12))
    tbl.empty:SetWidth(width - 18)
    tbl.empty:Hide()

    local function Row(i)
        local row = CreateFrame("Button", nil, child)
        row:SetSize(width - 2, ROW)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
        -- Every other row a shade lighter, so a long list reads along its lines.
        if i % 2 == 0 then
            row.stripe = row:CreateTexture(nil, "BACKGROUND", nil, -1)
            row.stripe:SetAllPoints(row)
            row.stripe:SetTexture(T.WHITE)
            row.stripe:SetVertexColor(1, 1, 1, 0.035)
        end
        row.bg = row:CreateTexture(nil, "BACKGROUND")
        row.bg:SetAllPoints(row)
        row.bg:SetTexture(T.WHITE)
        row.bg:SetVertexColor(T.HOVER[1], T.HOVER[2], T.HOVER[3], 0)
        row.cells = Cells(row, "GameFontHighlightSmall")
        row:SetScript("OnEnter", function(self)
            if tbl.onClick and self.data ~= tbl.selected then self.bg:SetVertexColor(T.HOVER[1], T.HOVER[2], T.HOVER[3], 0.6) end
            -- An item's row (tbl.linkOf(data) gives "item:123" or a link) shows the item's own tooltip.
            local link = tbl.linkOf and self.data and tbl.linkOf(self.data)
            if link and GameTooltip and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                pcall(GameTooltip.SetHyperlink, GameTooltip, link)
                GameTooltip:Show()
                self.tipShown = true
                return
            end
            -- A cell cut short by its column shows in full in a tooltip.
            local cut
            for c, fs in ipairs(self.cells) do
                if fs.IsTruncated and fs:IsTruncated() then
                    cut = cut or {}
                    cut[#cut + 1] = (columns[c][1] ~= "" and (columns[c][1] .. ": ") or "") .. (fs:GetText() or "")
                end
            end
            if cut then
                T.ShowTip(self, nil, table.concat(cut, "\n"))
                self.tipShown = true
            end
        end)
        row:SetScript("OnLeave", function(self)
            if self.data ~= tbl.selected then self.bg:SetVertexColor(T.HOVER[1], T.HOVER[2], T.HOVER[3], 0) end
            if self.tipShown then
                self.tipShown = nil
                T.HideTip()
            end
        end)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        row:SetScript("OnClick", function(self, mouse)
            -- .onRightClick(data): a right-click acts on the row at once (removes it, on the pages that say so).
            if mouse == "RightButton" then
                if tbl.onRightClick and self.data then tbl.onRightClick(self.data) end
                return
            end
            -- .itemOf(data) names the row's item: Alt-click opens it in Codex Forever when that is installed.
            if tbl.itemOf and self.data and ns.Codex and ns.Codex.Click(tbl.itemOf(self.data)) then return end
            -- Shift-click puts the item's link in the chat line, as in the bags.
            if tbl.linkOf and self.data and IsShiftKeyDown and IsShiftKeyDown() and T.InsertLink(tbl.linkOf(self.data)) then return end
            if tbl.onClick then tbl.onClick(self.data) end
        end)
        return row
    end

    function tbl:SetRows(rows, emptyText)
        self.lastRows, self.lastEmpty = rows, emptyText
        if self.sortCol then rows = T.SortRows(rows, self.sortCol, self.sortDesc) end
        for i, cells in ipairs(rows) do
            local row = self.rows[i] or Row(i)
            self.rows[i] = row
            row.data = cells.data
            for c = 1, #columns do
                local v = cells[c]
                if type(v) == "table" then v = v[1] end -- { text, sort key }, as ns.WhenCell gives
                row.cells[c]:SetText(v ~= nil and tostring(v) or "")
            end
            local on = self.selected ~= nil and cells.data == self.selected
            row.bg:SetVertexColor(T.HOVER[1], T.HOVER[2], T.HOVER[3], on and 1 or 0)
            row:Show()
        end
        for i = #rows + 1, #self.rows do self.rows[i]:Hide() end
        child:SetHeight(math.max(1, #rows * ROW))
        local range = math.max(0, #rows * ROW - scroll:GetHeight())
        if scroll:GetVerticalScroll() > range then scroll:SetVerticalScroll(range) end
        self.empty:SetText(emptyText or "")
        self.empty:SetShown(#rows == 0 and emptyText ~= nil)
    end

    return tbl
end

-- What a cell sorts by: a number when it reads as one (1,234 / 45% / 2g 30s 5c), its plain text otherwise.
local function SortKey(v)
    if type(v) == "table" then return v[2] end -- { text, sort key }
    if type(v) == "number" then return v end
    local text = tostring(v or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("^%s+", ""):gsub("%s+$", "")
    local n = tonumber((text:gsub(",", ""):gsub("%%$", "")))
    if n then return n end
    local money = text:gsub(",", "")
    if money:find("^%-?%d+[gsc]") then -- ns.Money: "-1,234g 5s 3c"
        local copper = 0
        for amount, unit in money:gmatch("(%d+)([gsc])") do
            copper = copper + tonumber(amount) * (unit == "g" and 10000 or unit == "s" and 100 or 1)
        end
        return money:sub(1, 1) == "-" and -copper or copper
    end
    return text:lower()
end

-- A copy of rows sorted on column c; rows that tie keep their order. Numbers come before text.
function T.SortRows(rows, c, desc)
    local list = {}
    for i, row in ipairs(rows) do list[i] = { row = row, key = SortKey(row[c]), i = i } end
    table.sort(list, function(a, b)
        local ka, kb = a.key, b.key
        if ka == kb then return a.i < b.i end
        if type(ka) ~= type(kb) then return type(ka) == "number" end
        if desc then return ka > kb end
        return ka < kb
    end)
    local out = {}
    for i, e in ipairs(list) do out[i] = e.row end
    return out
end

-- Lets the player drag `frame` and remembers where it was left in `store`.
function T.Movable(frame, store, handle, needShift)
    handle = handle or frame
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    handle:EnableMouse(true)
    handle:RegisterForDrag("LeftButton")
    handle:SetScript("OnDragStart", function()
        if needShift and not (IsShiftKeyDown and IsShiftKeyDown()) then return end
        ns.Motion.Settle(frame) -- a rise still running would pull it back from under the mouse
        frame:StartMoving()
    end)
    handle:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        local point, _, rel, x, y = frame:GetPoint(1)
        store.point, store.rel, store.x, store.y = point, rel, x, y
    end)
end

-- Anchors a frame by its top-left corner, right where it is, so a change of size keeps the title bar in
-- place instead of growing out of the middle. Returns the new anchor, to be saved like T.Movable's.
function T.PinTop(frame)
    local left, top = frame:GetLeft(), frame:GetTop()
    if not (left and top) then return end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    return "TOPLEFT", "BOTTOMLEFT", left, top
end

-- A grip in the bottom-right corner: drag it to make the window bigger or smaller, a double-click puts it
-- back to its normal size. It changes the window's scale, so every page keeps its layout, and the top-left
-- corner stays where it is. The frame's parent is UIParent.
-- opts = { min, max, size, set = function(scale, point, rel, x, y) end }: set saves the new scale and place;
-- size (default 16) keeps a small grip clear of what sits in the corner.
local GRIP = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-"
function T.ScaleGrip(frame, opts)
    local g = CreateFrame("Button", nil, frame)
    local size = opts.size or 16
    g:SetSize(size, size)
    g:SetPoint("BOTTOMRIGHT", -1, 1)
    g:SetFrameLevel(frame:GetFrameLevel() + 10)
    g.tex = g:CreateTexture(nil, "OVERLAY")
    g.tex:SetAllPoints(g)
    g.tex:SetTexture(GRIP .. "Up")
    local function Apply(scale)
        local s, left, top = frame:GetScale(), frame:GetLeft(), frame:GetTop()
        if not (left and top) then return end
        left, top = left * s, top * s -- in UIParent's units, which a new scale does not change
        frame:SetScale(scale)
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / scale, top / scale)
        opts.set(scale, "TOPLEFT", "BOTTOMLEFT", left / scale, top / scale)
    end
    g.Apply = Apply
    g:SetScript("OnEnter", function(self)
        self.tex:SetTexture(GRIP .. "Highlight")
        T.ShowTip(self, "Size", "Drag to make the window bigger or smaller. A double-click puts it back to normal.")
    end)
    g:SetScript("OnLeave", function(self)
        self.tex:SetTexture(GRIP .. "Up")
        T.HideTip()
    end)
    g:SetScript("OnMouseDown", function(self, mouse)
        if mouse ~= "LeftButton" then return end
        ns.Motion.Settle(frame) -- sized from where it really is, not from midway through a rise or a resize
        local left = frame:GetLeft()
        if not left then return end
        self.tex:SetTexture(GRIP .. "Down")
        local from, width = left * frame:GetScale(), frame:GetWidth()
        self:SetScript("OnUpdate", function()
            -- The button let go somewhere else: as the window grows the grip moves away from the cursor, and a
            -- release off the grip never reaches its OnMouseUp, so without this it kept sizing for ever.
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                self.tex:SetTexture(GRIP .. "Up")
                self:SetScript("OnUpdate", nil)
                return
            end
            local cx = GetCursorPosition() / UIParent:GetEffectiveScale()
            local scale = math.min(opts.max, math.max(opts.min, (cx - from) / width))
            if math.abs(scale - frame:GetScale()) > 0.005 then Apply(scale) end
        end)
    end)
    g:SetScript("OnMouseUp", function(self)
        self.tex:SetTexture(GRIP .. "Up")
        self:SetScript("OnUpdate", nil)
    end)
    g:SetScript("OnDoubleClick", function() Apply(1) end)
    g:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end) -- closed mid-drag: stop
    return g
end

function T.Place(frame, store, point, x, y)
    frame:ClearAllPoints()
    if store and store.point then
        frame:SetPoint(store.point, UIParent, store.rel or store.point, store.x or 0, store.y or 0)
    else
        frame:SetPoint(point, UIParent, point, x or 0, y or 0)
    end
end
