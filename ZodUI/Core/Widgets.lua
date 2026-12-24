local ADDON, ns = ...
local T = ns.T

-- Widgets: what a module knows, on the screen itself instead of inside the window.
--
-- Every module that has a Home card can be put on the screen as a widget; a few have one made for them
-- (Core\WidgetSet.lua: the to-do list you tick off, reminders counting down, goals as bars). A widget is a
-- small panel of lines. Each one keeps its own look and place in ns.db.widgets[key], changed in its own
-- edit mode (Core\WidgetEdit.lua): right-click the widget, or /zod edit for all of them.
--
--   ns.AddWidget({ key, title, module = "notes", page = "notes", empty = "Nothing left to do.",
--       defaults = { on = true, lists = "both" },          -- on top of LOOK below
--       options = { { type = "check", key = ..., label = ... }, ... },  -- its own part of the edit panel
--       Rows = function(w, db, most) return rows, summary end })
--
-- A row: { left, right, bar = 0..1, barColor, check = true | false, click = function(mouse), page = "notes",
--          tip, dim = true }. `every = 5` asks for the rows only that often (a widget whose rows cost something
-- to work out; a change in the window still shows at once). `summary` is a short text beside the title ("3 open"). No rows: the widget has
-- nothing to show, and hides itself unless it was told to stay.
--
-- A widget without a place of its own sits in a stack down the left of the screen, so the first ones switched
-- on never land on top of each other; one that was dragged leaves the stack.

local PAD, HEAD, BAR_H, GAP = 8, 20, 3, 8
local STACK_X, STACK_Y, STACK_FOOT = 20, -240, 160 -- the stack's top-left corner, and the room left under it
local FADED = 0.35

-- What every widget can be told, and how it starts.
local LOOK = { on = false, scale = 100, width = 220, rows = 6, alpha = 85, text = 0, title = true, border = true, accent = true,
    combat = "show", hideEmpty = true, lock = false, grow = "down" }
-- What the numbers may be; the edit panel steps inside the same ranges, and a saved value outside them is pulled in.
local RANGE = { scale = { 50, 200 }, width = { 140, 480 }, rows = { 1, 20 }, text = { -2, 6 }, alpha = { 0, 100 } }
ns.WIDGET_RANGE = RANGE

local list, byKey = {}, {}
ns.widgets = byKey
-- Which widgets are being edited: all of them, or the one named. Core\WidgetEdit.lua changes it.
local edit = { all = false, key = nil }
ns.widgetEdit = edit
local inCombat = false

local function Editing(key)
    return edit.all or edit.key == key
end

function ns.AddWidget(info)
    assert(type(info) == "table" and type(info.key) == "string" and info.title and info.Rows, "a widget needs a key, a title and Rows")
    assert(not byKey[info.key], "a widget key must be new: " .. info.key)
    byKey[info.key] = info
    list[#list + 1] = info
    return info
end

-- A module's Home card as a widget: its lines, and its button on the title.
local function CardRows(w)
    local m = ns.modules[w.module]
    local card = m and m.Card and m:Card()
    w.titleClick = nil
    if not card then return {} end
    local rows = {}
    for i = 1, 8 do -- a card's lines can have holes
        local line = card.lines and card.lines[i]
        if line and (line[1] or "") ~= "" then rows[#rows + 1] = { left = line[1], right = line[2], page = line.page } end
    end
    w.titleClick = card.button and card.button[2] or nil
    return rows
end

-- Every widget there is, the made ones first, then one for each module with a card that has none of its own.
-- A plugin's module can arrive at any time, so this looks again each time it is asked.
function ns.WidgetList()
    for _, m in ipairs(ns.order) do
        if m.Card and not byKey[m.key] then
            ns.AddWidget({ key = m.key, title = m.title, module = m.key, card = true, every = 2, Rows = CardRows })
        end
    end
    return list
end

-- The widget's saved settings, with what it starts with filled in.
local function DB(w)
    if w.db then return w.db end
    ns.db.widgets = ns.db.widgets or {}
    local db = ns.db.widgets[w.key]
    if type(db) ~= "table" then
        db = {}
        ns.db.widgets[w.key] = db
    end
    for k, v in pairs(LOOK) do
        if db[k] == nil then db[k] = v end
    end
    for k, v in pairs(w.defaults or {}) do
        if db[k] == nil or (LOOK[k] ~= nil and not db.seen) then db[k] = v end
    end
    db.seen = true -- from here on its own defaults no longer win over what was chosen
    -- A saved value of the wrong kind (a hand-edited file, an import) would break the layout sums.
    for k, v in pairs(LOOK) do
        if type(db[k]) ~= type(v) then db[k] = v end
    end
    for k, range in pairs(RANGE) do db[k] = math.min(range[2], math.max(range[1], db[k])) end
    if type(db.pos) ~= "table" or type(db.pos.x) ~= "number" or type(db.pos.y) ~= "number" then db.pos = nil end
    w.db = db
    return db
end
ns.WidgetDB = function(key) return byKey[key] and DB(byKey[key]) or nil end

-- Whether it is switched on, without giving one that was never touched any settings to save.
function ns.WidgetOn(key)
    local w = byKey[key]
    if not w then return false end
    local saved = w.db or (ns.db.widgets and ns.db.widgets[key])
    if type(saved) == "table" and saved.on ~= nil then return saved.on == true end
    return (w.defaults and w.defaults.on) == true
end

local function Available(w)
    if not w.module then return true end
    local m = ns.modules[w.module]
    return m ~= nil and m.enabled
end
ns.WidgetAvailable = function(key) return byKey[key] ~= nil and Available(byKey[key]) end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------

local function Font(fs, delta)
    local path, _, flags = fs:GetFont()
    local base = T.FontSize(fs)
    if path and base then fs:SetFont(path, math.max(6, base + delta), flags) end
end

local function Tip(owner, w, row)
    local lines = {}
    if row then
        if row.cut then lines[#lines + 1] = row.cut end
        if row.spec and row.spec.tip then lines[#lines + 1] = row.spec.tip end
        if row.spec and (row.spec.click or row.spec.page) then
            lines[#lines + 1] = "|cff999999" .. (row.spec.check ~= nil and "Click: tick it off" or "Click: open it") .. "|r"
        end
    elseif w.titleClick or w.page then
        lines[#lines + 1] = "|cff999999Click: open " .. w.title .. "|r"
    end
    lines[#lines + 1] = "|cff999999Right-click: change this widget|r"
    if not row then lines[#lines + 1] = "|cff999999Shift-drag: move it|r" end
    T.ShowTip(owner, not row and w.title or nil, table.concat(lines, "\n"))
end

local function Row(w, i)
    local f = w.frame
    local r = CreateFrame("Button", nil, f)
    r.hover = r:CreateTexture(nil, "BACKGROUND")
    r.hover:SetTexture(T.WHITE)
    r.hover:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.10)
    r.hover:SetAllPoints(r)
    r.hover:Hide()
    r.box = CreateFrame("Frame", nil, r, "BackdropTemplate")
    r.box:SetSize(12, 12)
    T.Flat(r.box, T.SURFACE, 1, nil, "box")
    r.tick = r.box:CreateTexture(nil, "OVERLAY")
    r.tick:SetTexture(T.TICK)
    r.tick:SetAllPoints(r.box)
    r.left = T.Text(r, "GameFontHighlightSmall")
    r.left:SetWordWrap(false)
    r.right = T.Text(r, "GameFontHighlightSmall")
    r.right:SetJustifyH("RIGHT")
    r.right:SetWordWrap(false)
    r.track = r:CreateTexture(nil, "BORDER")
    r.track:SetTexture(T.WHITE)
    r.track:SetVertexColor(T.SURFACE[1], T.SURFACE[2], T.SURFACE[3], 1)
    r.fill = r:CreateTexture(nil, "ARTWORK")
    r.fill:SetTexture(T.FILL)
    Font(r.left, w.db.text)
    Font(r.right, w.db.text)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    r:SetScript("OnClick", function(self, mouse)
        local spec = self.spec
        if mouse == "RightButton" then
            if ns.EditWidget then ns.EditWidget(w.key) end
        elseif spec and spec.click then
            ns.Guard(w.key .. " widget click", spec.click, mouse)
            ns.RenderWidget(w.key)
        elseif spec and spec.page then
            ns.Show(spec.page)
        end
    end)
    r:SetScript("OnEnter", function(self)
        self.hover:Show()
        Tip(self, w, self)
    end)
    r:SetScript("OnLeave", function(self)
        self.hover:Hide()
        T.HideTip()
    end)
    f.rows[i] = r
    return r
end

local function Build(w)
    local f = CreateFrame("Frame", "ZodUIWidget_" .. w.key, UIParent, "BackdropTemplate")
    w.frame = f
    f:SetFrameStrata("LOW")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    if f.SetDontSavePosition then f:SetDontSavePosition(true) end -- its place is kept here, not in the game's layout file
    f:Hide()
    f.rows = {}
    f.accent = f:CreateTexture(nil, "ARTWORK")
    f.accent:SetTexture(T.WHITE)
    f.accent:SetVertexColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 0.9)
    f.accent:SetHeight(2)
    local in_ = 6 -- clear of the cut corners
    f.accent:SetPoint("TOPLEFT", in_, -1)
    f.accent:SetPoint("TOPRIGHT", -in_, -1)
    f.glow = T.Glow(f, T.GOLD, 0.16, "BORDER")
    f.glow:SetPoint("TOPLEFT", 3, -3)
    f.glow:SetPoint("TOPRIGHT", -3, -3)
    f.glow:SetHeight(HEAD - 3)
    f.head = CreateFrame("Button", nil, f)
    f.head:SetPoint("TOPLEFT", 0, 0)
    f.head:SetPoint("TOPRIGHT", 0, 0)
    f.head:SetHeight(HEAD)
    f.title = T.Text(f.head, "GameFontNormalSmall", T.GOLD)
    f.title:SetPoint("LEFT", PAD, -1)
    f.title:SetWordWrap(false)
    f.count = T.Text(f.head, "GameFontHighlightSmall", T.MUTED)
    f.count:SetPoint("RIGHT", -PAD, -1)
    f.count:SetJustifyH("RIGHT")
    f.empty = T.Text(f, "GameFontHighlightSmall", T.MUTED)
    f.empty:SetWordWrap(false)

    f.head:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    f.head:RegisterForDrag("LeftButton")
    f.head:SetScript("OnDragStart", function()
        if not (IsShiftKeyDown and IsShiftKeyDown()) then return end
        w.moving = true
        f:StartMoving()
    end)
    f.head:SetScript("OnDragStop", function()
        if not w.moving then return end
        f:StopMovingOrSizing()
        w.moving = nil
        w.dropped = GetTime()
        ns.WidgetDropped(w.key)
    end)
    f.head:SetScript("OnClick", function(_, mouse)
        if w.dropped and GetTime() - w.dropped < 0.3 then return end -- the end of a drag is not a click
        if mouse == "RightButton" then
            if ns.EditWidget then ns.EditWidget(w.key) end
        elseif w.titleClick then
            ns.Guard(w.key .. " widget title", w.titleClick)
        elseif w.page then
            ns.Show(w.page)
        end
    end)
    f.head:SetScript("OnEnter", function(self) Tip(self, w) end)
    f.head:SetScript("OnLeave", T.HideTip)
    -- Without its title bar the panel itself takes the right-click.
    f:SetScript("OnMouseUp", function(_, mouse)
        if mouse == "RightButton" and ns.EditWidget then ns.EditWidget(w.key) end
    end)
    return f
end

-- The colour of the panels' lines (edge, accent line, the glow under the title) when another addon's look asks for one
-- (api.PanelLines: ZodUI_Ellesmere's Halo, dark), or nil: ZodUI's own, the border and the accent.
local lines

-- The look: background, border, accent line, text size, and whether it takes the mouse.
local function Style(w)
    local f, db = w.frame, w.db
    if not f then return end
    T.Flat(f, T.WINDOW, db.alpha / 100, lines, "panel")
    if not db.border then f:SetBackdropBorderColor(0, 0, 0, 0) end
    local c = lines or T.LINES or T.GOLD -- T.LINES: the look's own (Halo's dark)
    f.accent:SetVertexColor(c[1], c[2], c[3], 0.9)
    f.glow:SetVertexColor(c[1], c[2], c[3], 0.16)
    f.accent:SetShown(db.accent)
    Font(f.title, db.text)
    Font(f.count, db.text)
    Font(f.empty, db.text)
    for _, r in ipairs(f.rows) do
        Font(r.left, db.text)
        Font(r.right, db.text)
    end
    local mouse = not db.lock
    f:EnableMouse(mouse)
    f.head:EnableMouse(mouse)
    for _, r in ipairs(f.rows) do r:EnableMouse(mouse) end
end

-- Anchors the frame, unless it is anchored just so already: this runs for every widget every second.
local function Anchor(w, point, rel, x, y, s)
    local a = w.anchor
    if a and a[1] == point and a[2] == rel and a[3] == x and a[4] == y and a[5] == s then return end
    w.anchor = { point, rel, x, y, s }
    local f = w.frame
    f:SetScale(s)
    f:ClearAllPoints()
    f:SetPoint(point, UIParent, rel, x / s, y / s)
end

local function Place(w)
    local db = w.db
    if w.moving then return true end
    if not db.pos then return false end
    Anchor(w, db.grow == "up" and "BOTTOMLEFT" or "TOPLEFT", "BOTTOMLEFT", db.pos.x, db.pos.y, db.scale / 100)
    return true
end

-- The ones without a place of their own, one under the other; at the foot of the screen a new column starts.
local function Stack()
    local screen = UIParent:GetHeight() or 0
    local x, down, wide = STACK_X, 0, 0
    for _, w in ipairs(list) do
        local f = w.frame
        if f and f:IsShown() and not Place(w) then
            local s = w.db.scale / 100
            local h, width = (f:GetHeight() or 0) * s, (f:GetWidth() or 0) * s
            if screen > 0 and down > 0 and -STACK_Y + down + h > screen - STACK_FOOT then
                x, down, wide = x + wide + GAP, 0, 0
            end
            Anchor(w, "TOPLEFT", "TOPLEFT", x, STACK_Y - down, s)
            down = down + h + GAP
            if width > wide then wide = width end
        end
    end
end

local function Fill(w, rows, summary)
    local f, db = w.frame, w.db
    local width = db.width
    local fontSize = (T.FontSize(f.empty) or 10) + db.text
    local rowH = math.max(12, fontSize + 7)
    local head = db.title or Editing(w.key)
    f.head:SetShown(head)
    f.glow:SetShown(head)
    f.title:SetText(w.title)
    f.count:SetText(summary or "")
    local countW = (summary and summary ~= "") and (math.ceil(T.TextWidth(f.count)) + 6) or 0
    f.title:SetWidth(math.max(20, width - PAD * 2 - countW))

    local y = head and (HEAD + 2) or 6
    local most = math.min(#rows, db.rows)
    for i = 1, most do
        local spec = rows[i]
        local r = f.rows[i] or Row(w, i)
        r.spec = spec
        local h = rowH + (spec.bar and (BAR_H + 3) or 0)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -y)
        r:SetSize(width - 8, h)
        local inner = width - 8 - 8
        local x = 4
        r.box:SetShown(spec.check ~= nil)
        if spec.check ~= nil then
            r.box:ClearAllPoints()
            r.box:SetPoint("TOPLEFT", 4, -math.floor((rowH - 12) / 2))
            r.tick:SetShown(spec.check == true)
            x, inner = x + 18, inner - 18
        end
        r.right:SetText(spec.right or "")
        local rightW = (spec.right or "") ~= "" and math.min(math.floor(inner * 0.6), math.ceil(T.TextWidth(r.right)) + 1) or 0
        r.right:ClearAllPoints()
        r.right:SetPoint("TOPRIGHT", -4, -3)
        r.right:SetWidth(math.max(1, rightW))
        r.left:SetText(spec.dim and ("|cff808080" .. tostring(spec.left or "") .. "|r") or (spec.left or ""))
        local leftW = math.max(10, inner - (rightW > 0 and rightW + 6 or 0))
        local full = T.TextWidth(r.left)
        r.cut = full > leftW + 1 and (spec.left or "") or nil -- shown in full on hover
        r.left:ClearAllPoints()
        r.left:SetPoint("TOPLEFT", x, -3)
        r.left:SetWidth(leftW)
        r.track:SetShown(spec.bar ~= nil)
        r.fill:SetShown(spec.bar ~= nil)
        if spec.bar then
            local frac = math.min(1, math.max(0, spec.bar))
            local barW = width - 8 - 8
            r.track:ClearAllPoints()
            r.track:SetPoint("BOTTOMLEFT", 4, 2)
            r.track:SetSize(barW, BAR_H)
            local c = spec.barColor or T.GOLD
            r.fill:SetVertexColor(c[1], c[2], c[3], 0.9)
            r.fill:ClearAllPoints()
            r.fill:SetPoint("BOTTOMLEFT", 4, 2)
            r.fill:SetSize(math.max(1, barW * frac), BAR_H)
            r.fill:SetShown(frac > 0)
        end
        r:EnableMouse(not db.lock)
        r:Show()
        y = y + h
    end
    for i = most + 1, #f.rows do f.rows[i]:Hide() end
    local none = most == 0
    f.empty:SetShown(none)
    if none then
        f.empty:ClearAllPoints()
        f.empty:SetPoint("TOPLEFT", PAD, -y - 3)
        f.empty:SetWidth(width - PAD * 2)
        f.empty:SetText(w.empty or "Nothing to show right now.")
        y = y + rowH
    end
    f:SetSize(width, y + 5)
end

-- Takes it off the screen. One that was being dragged is let go, and one that was being edited by itself is
-- no longer: its panel would hang on a frame that is not there.
local function Away(w)
    local f = w.frame
    if w.moving and f then
        f:StopMovingOrSizing()
        w.moving = nil
    end
    if f and f:IsShown() then f:Hide() end
    if edit.key == w.key and ns.StopEditWidgets then ns.StopEditWidgets() end
end

-- fresh: ask the widget for its lines now, even one that is asked only every few seconds (w.every).
local function Render(w, fresh)
    if not (ns.ready and ns.db) then return end
    -- One that starts off and was never switched on has no settings yet, and needs none.
    if not w.db and not (ns.db.widgets and ns.db.widgets[w.key]) and not (w.defaults and w.defaults.on) then return end
    local db = DB(w)
    local f = w.frame
    local on = db.on and Available(w)
    if not on then
        Away(w)
        return
    end
    local now = GetTime()
    if fresh or not w.every or not w.askedAt or now - w.askedAt >= w.every then
        w.label = w.label or (w.key .. " widget")
        w.ask = w.ask or function() w.got, w.summary = w.Rows(w, w.db, w.db.rows) end
        w.got, w.summary = nil, nil
        ns.Run(w.label, w.ask) -- one that fails shows as empty, and /zod errors says why
        w.askedAt = now
    end
    local rows, summary = w.got, w.summary
    if type(rows) ~= "table" then rows = {} end
    local editing = Editing(w.key)
    local show = editing or not ((db.hideEmpty and #rows == 0) or (db.combat == "hide" and inCombat))
    if not show then
        Away(w)
        return
    end
    if not f then
        f = Build(w)
        Style(w)
    end
    Fill(w, rows, summary)
    local alpha = (db.combat == "fade" and inCombat and not editing) and FADED or 1
    if not f:IsShown() then
        w.anchor = nil
        Place(w)
        T.FadeIn(f, 0.2, alpha)
    elseif w.alpha ~= alpha then
        T.Fade(f, alpha, 0.2)
    end
    w.alpha = alpha
end

function ns.RenderWidget(key)
    local w = byKey[key]
    if not w then return end
    Render(w, true)
    Stack()
    if ns.WidgetOverlays and (edit.all or edit.key) then ns.WidgetOverlays() end
end

function ns.RenderWidgets(fresh)
    if not (ns.ready and ns.db) then return end
    for _, w in ipairs(ns.WidgetList()) do Render(w, fresh) end
    Stack()
    if ns.WidgetOverlays and (edit.all or edit.key) then ns.WidgetOverlays() end -- one that just appeared gets its gold frame
end

---------------------------------------------------------------------------
-- Changing one
---------------------------------------------------------------------------

function ns.SetWidget(key, on)
    local w = byKey[key]
    if not w then return false end
    DB(w).on = on and true or false
    ns.RenderWidget(key)
    return true
end

-- One of its settings changed: its look and layout follow at once.
function ns.WidgetOption(key, option, value)
    local w = byKey[key]
    if not w then return end
    local db = DB(w)
    local f = w.frame
    if option == "grow" and db.pos and f and value ~= db.grow then -- the other corner now holds still
        local h = (f:GetHeight() or 0) * db.scale / 100
        db.pos.y = db.pos.y + (value == "up" and -h or h)
    end
    local range = RANGE[option]
    if range and type(value) == "number" then value = math.min(range[2], math.max(range[1], value)) end
    db[option] = value
    Style(w)
    ns.RenderWidget(key)
end

-- Where it was let go is where it stays.
function ns.WidgetDropped(key)
    local w = byKey[key]
    local f = w and w.frame
    if not f then return end
    local s = f:GetScale() or 1
    local left, top = f:GetLeft(), f:GetTop()
    if not (left and top) then return end
    local x, y = left * s, top * s
    if w.db.grow == "up" then y = y - (f:GetHeight() or 0) * s end
    if ns.db.widgetSnap ~= false then x, y = math.floor(x / 8 + 0.5) * 8, math.floor(y / 8 + 0.5) * 8 end
    w.db.pos = { x = x, y = y }
    w.anchor = nil -- the drag left it anchored the game's way
    Place(w)
    Stack()
end

-- Moves it by so many pixels; one still in the stack leaves it first.
function ns.NudgeWidget(key, dx, dy)
    local w = byKey[key]
    local f = w and w.frame
    if not f then return end
    if not w.db.pos then
        local snap = ns.db.widgetSnap
        ns.db.widgetSnap = false
        ns.WidgetDropped(key)
        ns.db.widgetSnap = snap
    end
    local pos = w.db.pos
    if not pos then return end
    pos.x, pos.y = pos.x + dx, pos.y + dy
    -- The game keeps the frame on the screen; the saved place must not walk on past the edge without it.
    local sw, sh = UIParent:GetWidth() or 0, UIParent:GetHeight() or 0
    local s = w.db.scale / 100
    local fw, fh = (f:GetWidth() or 0) * s, (f:GetHeight() or 0) * s
    if sw > 0 and sh > 0 then
        pos.x = math.min(math.max(0, sw - fw), math.max(0, pos.x))
        if w.db.grow == "up" then
            pos.y = math.min(math.max(0, sh - fh), math.max(0, pos.y))
        else
            pos.y = math.min(sh, math.max(fh, pos.y))
        end
    end
    Place(w)
    Stack()
end

-- Back into the stack on the left.
function ns.ResetWidgetPlace(key)
    local w = byKey[key]
    if not w then return end
    DB(w).pos = nil
    ns.RenderWidget(key)
end

-- Its look as it started; where it sits and whether it is on stay.
function ns.ResetWidgetLook(key)
    local w = byKey[key]
    if not w then return end
    local db = DB(w)
    for k in pairs(db) do
        -- grow stays: its place is kept, and which corner that place names goes with it
        if k ~= "on" and k ~= "pos" and k ~= "seen" and k ~= "grow" then db[k] = nil end
    end
    for k, v in pairs(LOOK) do
        if db[k] == nil then db[k] = v end
    end
    for k, v in pairs(w.defaults or {}) do
        if k ~= "on" and k ~= "grow" then db[k] = v end
    end
    Style(w)
    ns.RenderWidget(key)
end

---------------------------------------------------------------------------
-- Keeping them current
---------------------------------------------------------------------------

ns.On("PLAYER_LOGIN", function()
    inCombat = InCombatLockdown and InCombatLockdown() and true or false
    ns.RenderWidgets()
end)
ns.On("PLAYER_REGEN_DISABLED", function()
    inCombat = true
    ns.RenderWidgets()
end)
-- A screen of another size: the stack and the anchors are worked out again.
ns.On("PLAYER_ENTERING_WORLD", function()
    for _, w in ipairs(list) do w.anchor = nil end
    ns.RenderWidgets(true)
end)
ns.On("PLAYER_REGEN_ENABLED", function()
    inCombat = false
    ns.RenderWidgets()
end)
ns.Every(1, function() ns.RenderWidgets() end)

-- Whatever changes a page changes a widget: a to-do added in the window shows on the screen at once.
local pending = false
local Refresh = ns.Refresh
function ns.Refresh(...)
    Refresh(...)
    -- What the game changes waits for the look every second, above, where one that asked for a slower pace (w.every) keeps
    -- it: chat ads alone would else have the quests worked out anew five times a second.
    if ns.Auto() or pending or not ns.ready then return end
    pending = true
    ns.After(0.2, function() -- as often as the window redraws itself
        pending = false
        ns.RenderWidgets(true)
    end)
end

-- color: { r, g, b } for the panels' lines, or nil for ZodUI's own. Restyles only on a change: it is asked whenever the
-- other addon draws.
function ns.SetPanelLines(color)
    local new = type(color) == "table" and tonumber(color[1]) and tonumber(color[2]) and tonumber(color[3])
        and { color[1], color[2], color[3] } or nil
    if new == nil and lines == nil then return end
    if new and lines and new[1] == lines[1] and new[2] == lines[2] and new[3] == lines[3] then return end
    lines = new
    for _, w in ipairs(list) do
        if w.frame then Style(w) end
    end
end

-- A new text size (Settings > General) reaches the widgets too.
ns.fontListeners = ns.fontListeners or {}
table.insert(ns.fontListeners, function()
    for _, w in ipairs(list) do
        if w.frame then Style(w) end
    end
    ns.RenderWidgets()
end)
