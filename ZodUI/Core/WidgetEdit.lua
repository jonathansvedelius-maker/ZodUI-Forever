local ADDON, ns = ...
local T = ns.T

-- Edit mode for the widgets (Core\Widgets.lua). Each widget has its own: right-click it and it gets a gold
-- frame to drag it by and a panel beside it with everything about that one widget: size, width, lines, text
-- size, background, what it does in a fight, and the settings only it has. /zod edit does the same for all of
-- them at once, with a list to put widgets on the screen or take them off.
--
-- While a widget is edited it shows even with nothing in it, so it can be placed before it has anything to say.

local edit = ns.widgetEdit
local EW, PADX = 268, 10 -- the panel's inner width and its margin
local overlays, panels = {}, {}
local editor, tray, trayList
local selected
local unlockedMovers = false

local function W(key) return ns.widgets[key] end

local function Percent(v) return v .. "%" end
local function Signed(v) return v == 0 and "normal" or ((v > 0 and "+" or "") .. v) end

-- The settings every widget has; its own come after them.
local COMMON = {
    { type = "header", label = "Look" },
    { type = "step", key = "scale", label = "Size", step = 5, format = Percent },
    { type = "step", key = "width", label = "Width", step = 10 },
    { type = "step", key = "rows", label = "Lines at most", step = 1 },
    { type = "step", key = "text", label = "Text size", step = 1, format = Signed },
    { type = "step", key = "alpha", label = "Background", step = 5, format = Percent },
    { type = "check", key = "title", label = "Title bar" },
    { type = "check", key = "border", label = "Border" },
    { type = "check", key = "accent", label = "Accent line along the top" },
    { type = "header", label = "Behaviour" },
    { type = "cycle", key = "combat", label = "In a fight", choices = { { "show", "Stays" }, { "fade", "Fades" }, { "hide", "Hides" } } },
    { type = "cycle", key = "grow", label = "Grows", choices = { { "down", "Downwards" }, { "up", "Upwards" } } },
    { type = "check", key = "hideEmpty", label = "Hide while it has nothing to show" },
    { type = "check", key = "lock", label = "Let the mouse through (/zod edit to change it)" },
}

---------------------------------------------------------------------------
-- The gold frame over a widget that is being edited
---------------------------------------------------------------------------

local Select -- below

local function Tint(o, on)
    o:SetBackdropColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], on and 0.22 or 0.08)
end

local function Overlay(w)
    local o = overlays[w.key]
    if o then return o end
    local f = w.frame
    o = CreateFrame("Button", nil, f, "BackdropTemplate")
    overlays[w.key] = o
    o:SetAllPoints(f)
    o:SetFrameLevel(f:GetFrameLevel() + 20)
    o:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 })
    o:SetBackdropBorderColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    Tint(o, false)
    o:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    o:RegisterForDrag("LeftButton")
    o:EnableMouseWheel(true)
    o:SetScript("OnDragStart", function()
        w.moving = true
        f:StartMoving()
    end)
    o:SetScript("OnDragStop", function()
        if not w.moving then return end
        f:StopMovingOrSizing()
        w.moving = nil
        ns.WidgetDropped(w.key)
        Select(w.key)
    end)
    o:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then ns.ResetWidgetPlace(w.key) end -- back into the stack
        Select(w.key)
    end)
    o:SetScript("OnMouseWheel", function(_, delta)
        local db = ns.WidgetDB(w.key)
        ns.WidgetOption(w.key, "scale", db.scale + (delta > 0 and 5 or -5)) -- kept inside its range there
        Select(w.key)
    end)
    o:SetScript("OnEnter", function(self)
        T.ShowTip(self, w.title, "Drag: move it\nClick: its settings\nMouse wheel: bigger or smaller\nRight-click: back into the stack on the left")
    end)
    o:SetScript("OnLeave", T.HideTip)
    return o
end

-- Shows the gold frames on the widgets being edited and takes them off the others.
local function Overlays()
    for _, w in ipairs(ns.WidgetList()) do
        local on = (edit.all or edit.key == w.key) and w.frame and w.frame:IsShown()
        if on then
            local o = Overlay(w)
            Tint(o, selected == w.key)
            o:Show()
        elseif overlays[w.key] then
            overlays[w.key]:Hide()
        end
    end
end

ns.WidgetOverlays = Overlays

---------------------------------------------------------------------------
-- The panel beside it
---------------------------------------------------------------------------

local function Changed(w, opt, value)
    ns.WidgetOption(w.key, opt.key, value)
    Overlays()
end

-- One widget's controls, built once: the common ones, its own, its place and the buttons.
local function Panel(w)
    if panels[w.key] then return panels[w.key] end
    local holder = CreateFrame("Frame", nil, editor)
    panels[w.key] = holder
    holder:SetPoint("TOPLEFT", PADX, -46)
    holder.sync = {}
    local db = ns.WidgetDB(w.key)
    local y = 0
    local function Sync(fn) holder.sync[#holder.sync + 1] = fn end
    local function Label(text, dy, color)
        local fs = T.Text(holder, "GameFontHighlightSmall", color)
        fs:SetPoint("TOPLEFT", 0, -y - (dy or 5))
        fs:SetWidth(EW - 150)
        fs:SetWordWrap(false)
        fs:SetText(text)
        return fs
    end
    local function Add(opt)
        if opt.type == "header" then
            y = y + (y > 0 and 8 or 0)
            Label(opt.label, 0, T.GOLD):SetWidth(EW)
            y = y + 18
        elseif opt.type == "check" then
            local c = T.Check(holder, opt.label, EW, function(v) Changed(w, opt, v) end)
            c:SetPoint("TOPLEFT", 0, -y)
            c.label:SetWidth(EW - 24)
            c.label:SetWordWrap(false)
            Sync(function() c:SetChecked(db[opt.key]) end)
            y = y + 22
        elseif opt.type == "step" then
            Label(opt.label)
            local value = T.Text(holder, "GameFontHighlightSmall")
            value:SetPoint("TOPLEFT", EW - 112, -y - 5)
            value:SetWidth(84)
            value:SetJustifyH("CENTER")
            local function Show()
                local v = db[opt.key]
                value:SetText(opt.format and opt.format(v) or tostring(v))
            end
            local range = ns.WIDGET_RANGE[opt.key] or { opt.min or 0, opt.max or 100 }
            local function Step(dir)
                local step = (opt.step or 1) * ((IsShiftKeyDown and IsShiftKeyDown()) and 5 or 1)
                Changed(w, opt, math.min(range[2], math.max(range[1], (db[opt.key] or range[1]) + dir * step)))
                Show()
            end
            local minus = T.Button(holder, "-", 24, function() Step(-1) end)
            minus:SetPoint("TOPLEFT", EW - 140, -y)
            minus.tip = "Shift: five steps"
            local plus = T.Button(holder, "+", 24, function() Step(1) end)
            plus:SetPoint("TOPLEFT", EW - 24, -y)
            plus.tip = "Shift: five steps"
            Sync(Show)
            y = y + 26
        elseif opt.type == "cycle" then
            Label(opt.label)
            local b
            local function Index()
                for i, choice in ipairs(opt.choices) do
                    if choice[1] == db[opt.key] then return i end
                end
                return 1
            end
            local function Show() b.label:SetText(opt.choices[Index()][2]) end
            b = T.Button(holder, "", 140, function(self)
                if #opt.choices <= 2 then
                    Changed(w, opt, opt.choices[Index() % #opt.choices + 1][1])
                    Show()
                    return
                end
                T.Menu(self, opt.choices, db[opt.key], function(value)
                    Changed(w, opt, value)
                    Show()
                end)
            end)
            b:SetPoint("TOPLEFT", EW - 140, -y)
            b.tip = #opt.choices > 2 and "Click to choose" or "Click to change"
            Sync(Show)
            y = y + 26
        end
    end
    for _, opt in ipairs(COMMON) do Add(opt) end
    if w.options and #w.options > 0 then
        Add({ type = "header", label = w.title })
        for _, opt in ipairs(w.options) do Add(opt) end
    end

    -- Its place: a pixel at a time, the middle of the screen, or back into the stack.
    Add({ type = "header", label = "Place" })
    local function Nudge(dx, dy)
        local by = (IsShiftKeyDown and IsShiftKeyDown()) and 10 or 1
        ns.NudgeWidget(w.key, dx * by, dy * by)
    end
    local x = 0
    for _, arrow in ipairs({ { "<", -1, 0, "Left" }, { ">", 1, 0, "Right" }, { "^", 0, 1, "Up" }, { "v", 0, -1, "Down" } }) do
        local b = T.Button(holder, arrow[1], 26, function() Nudge(arrow[2], arrow[3]) end)
        b:SetPoint("TOPLEFT", x, -y)
        b.tip = arrow[4] .. " one pixel; with Shift, ten"
        x = x + 30
    end
    local stack = T.Button(holder, "Back to the stack", EW - x - 4, function()
        ns.ResetWidgetPlace(w.key)
        Select(w.key)
    end)
    stack:SetPoint("TOPLEFT", x + 4, -y)
    stack.tip = "Widgets you have not moved sit one under the other on the left"
    y = y + 34

    local half = (EW - 6) / 2
    local reset = T.Button(holder, "Reset its look", half, function()
        ns.ResetWidgetLook(w.key)
        Select(w.key)
    end)
    reset:SetPoint("TOPLEFT", 0, -y)
    reset.confirm = "Sure? Click again"
    local off = T.Button(holder, "Take it off the screen", half, function()
        ns.SetWidget(w.key, false)
        if edit.all then
            Select(nil)
            ns.SyncWidgetTray()
        else
            ns.StopEditWidgets()
        end
    end)
    off:SetPoint("TOPLEFT", half + 6, -y)
    off.tip = "/zod widgets brings it back"
    y = y + 30
    local all = T.Button(holder, "All widgets", half, function() ns.EditWidgets() end)
    all:SetPoint("TOPLEFT", 0, -y)
    all.tip = "Edit every widget at once, and choose which are on the screen"
    holder.all = all
    local done = T.Button(holder, "Done", half, function() ns.StopEditWidgets() end)
    done:SetPoint("TOPLEFT", half + 6, -y)
    y = y + 24
    holder:SetSize(EW, y)
    holder.height = y
    return holder
end

local function Editor()
    if editor then return editor end
    editor = T.Panel(UIParent, T.WINDOW, 0.97)
    editor:SetFrameStrata("DIALOG")
    T.Shadow(editor, 12, 0, 0.5)
    editor:SetBackdropBorderColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    editor:SetClampedToScreen(true)
    editor:EnableMouse(true) -- a click on the panel does not fall through to the world
    editor.title = T.Text(editor, "GameFontNormal", T.GOLD)
    editor.title:SetPoint("TOPLEFT", PADX, -9)
    editor.sub = T.Text(editor, "GameFontHighlightSmall", T.MUTED)
    editor.sub:SetPoint("TOPLEFT", PADX, -27)
    editor.sub:SetWidth(EW)
    editor.sub:SetWordWrap(false)
    editor.sub:SetText("Drag the widget; the mouse wheel sizes it.")
    editor:Hide()
    return editor
end

-- The panel sits beside the widget, on the side with more room.
local function Dock(w)
    local f = w.frame
    editor:ClearAllPoints()
    local cx = f and f:GetCenter()
    local screen = UIParent:GetWidth() or 0
    local s = f and f:GetScale() or 1
    if f and f:IsShown() and cx and screen > 0 and cx * s > screen / 2 then
        editor:SetPoint("TOPRIGHT", f, "TOPLEFT", -10, 0)
    elseif f and f:IsShown() then
        editor:SetPoint("TOPLEFT", f, "TOPRIGHT", 10, 0)
    else
        editor:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

function Select(key)
    selected = key
    local w = key and W(key)
    Overlays()
    if not w then
        if editor then editor:Hide() end
        return
    end
    Editor()
    for other, holder in pairs(panels) do holder:SetShown(other == key) end
    local holder = Panel(w)
    holder:Show()
    holder.all:SetShown(not edit.all)
    for _, fn in ipairs(holder.sync) do fn() end
    editor.title:SetText(w.title)
    editor:SetSize(EW + PADX * 2, holder.height + 46 + PADX)
    Dock(w)
    editor:Show()
end

---------------------------------------------------------------------------
-- The bar across the top while every widget is edited, and the list of widgets
---------------------------------------------------------------------------

local function SnapLabel()
    return "Snap: " .. (ns.db.widgetSnap ~= false and "on" or "off")
end

local function TrayList()
    if trayList then return trayList end
    trayList = T.Panel(UIParent, T.WINDOW, 0.97)
    trayList:SetFrameStrata("DIALOG")
    T.Shadow(trayList, 12, 0, 0.5)
    trayList:EnableMouse(true)
    trayList:SetPoint("TOPRIGHT", tray, "BOTTOMRIGHT", 0, -4) -- on the right: the widgets start down the left
    trayList.scroll, trayList.child = T.Scroll(trayList)
    trayList.scroll:SetPoint("TOPLEFT", 8, -8)
    trayList.child:SetWidth(240)
    trayList.checks = {}
    return trayList
end

local function SyncTray()
    if not (tray and tray:IsShown()) then return end
    tray.snap.label:SetText(SnapLabel())
    local tl = TrayList()
    local widgets = ns.WidgetList()
    for i, w in ipairs(widgets) do
        local c = tl.checks[i]
        if not c then
            c = T.Check(tl.child, "", 236, function(v)
                local key = c.key
                ns.SetWidget(key, v)
                Select(v and ns.WidgetAvailable(key) and key or nil)
                SyncTray()
            end)
            c:SetPoint("TOPLEFT", 0, -(i - 1) * 22)
            c.label:SetWidth(212)
            c.label:SetWordWrap(false)
            tl.checks[i] = c
        end
        c.key = w.key
        local off = not ns.WidgetAvailable(w.key)
        c.label:SetText(w.title .. (off and "  |cff808080module off|r" or ""))
        c.tip = off and "Its module is switched off, so it has nothing to show. Settings switches it on." or nil
        c:SetChecked(ns.WidgetOn(w.key))
        c:Show()
    end
    for i = #widgets + 1, #tl.checks do tl.checks[i]:Hide() end
    local height = #widgets * 22
    tl.child:SetHeight(math.max(1, height))
    local view = math.min(height, 330)
    tl.scroll:SetSize(244, view)
    tl:SetSize(260, view + 16)
    tl.scroll:Sync()
end

ns.SyncWidgetTray = SyncTray

local function Tray()
    if tray then return tray end
    tray = T.Panel(UIParent, T.WINDOW, 0.97)
    tray:SetFrameStrata("DIALOG")
    T.Shadow(tray, 12, 0, 0.5)
    tray:EnableMouse(true)
    tray:SetSize(700, 34)
    tray:SetPoint("TOP", UIParent, "TOP", 0, -110)
    tray:SetBackdropBorderColor(T.GOLD[1], T.GOLD[2], T.GOLD[3], 1)
    tray.text = T.Text(tray, "GameFontHighlightSmall")
    tray.text:SetPoint("LEFT", 12, 0)
    tray.text:SetText("Edit mode: drag a widget, click it for its settings.")
    tray.done = T.Button(tray, "Done", 64, function() ns.StopEditWidgets() end)
    tray.done:SetPoint("RIGHT", -6, 0)
    tray.movers = T.Button(tray, "Notices and bars", 124, function()
        if ns.IsUnlocked() then
            ns.Lock()
            unlockedMovers = false
        else
            ns.Unlock()
            unlockedMovers = true
        end
    end)
    tray.movers:SetPoint("RIGHT", tray.done, "LEFT", -6, 0)
    tray.movers.tip = "Also move the notices, the info bar, the loot rolls and the away box"
    tray.snap = T.Button(tray, "", 84, function(self)
        ns.db.widgetSnap = ns.db.widgetSnap == false -- nil counts as on
        self.label:SetText(SnapLabel())
    end)
    tray.snap:SetPoint("RIGHT", tray.movers, "LEFT", -6, 0)
    tray.snap.tip = "A dropped widget lands on a grid of 8 pixels, so edges line up"
    tray.list = T.Button(tray, "Widgets", 84, function()
        local tl = TrayList()
        tl:SetShown(not tl:IsShown())
        SyncTray()
    end)
    tray.list:SetPoint("RIGHT", tray.snap, "LEFT", -6, 0)
    tray.list.tip = "Which widgets are on the screen"
    return tray
end

---------------------------------------------------------------------------
-- In and out
---------------------------------------------------------------------------

local function Fighting()
    return InCombatLockdown and InCombatLockdown()
end

-- Every widget at once.
function ns.EditWidgets()
    if not ns.ready then return end
    if Fighting() then
        ns.Print("the widgets can be edited when the fight is over.")
        return
    end
    edit.all, edit.key = true, nil
    ns.RenderWidgets()
    Tray():Show()
    TrayList():Show()
    SyncTray()
    Select(selected and W(selected) and ns.WidgetOn(selected) and selected or nil)
end

-- One widget's own edit mode. One that is off is put on the screen first.
function ns.EditWidget(key)
    local w = W(key)
    if not (w and ns.ready) then return false end
    if Fighting() then
        ns.Print("the widgets can be edited when the fight is over.")
        return false
    end
    if not ns.WidgetAvailable(key) then
        ns.Print(w.title .. " has nothing to show while its module is off. Settings switches it on.")
        return false
    end
    ns.WidgetDB(key).on = true
    if not edit.all then edit.key = key end
    ns.RenderWidgets()
    Select(key)
    SyncTray()
    return true
end

function ns.StopEditWidgets()
    if not (edit.all or edit.key) then return end
    edit.all, edit.key = false, nil
    selected = nil
    for _, o in pairs(overlays) do o:Hide() end
    if editor then editor:Hide() end
    if tray then tray:Hide() end
    if trayList then trayList:Hide() end
    if unlockedMovers then
        unlockedMovers = false
        ns.Lock()
    end
    for _, w in ipairs(ns.WidgetList()) do -- a drag cut short by a fight
        if w.moving and w.frame then
            w.frame:StopMovingOrSizing()
            w.moving = nil
        end
    end
    ns.RenderWidgets()
    ns.Refresh()
end

function ns.EditingWidgets()
    return edit.all or edit.key ~= nil
end

-- Gold frames and a panel are in the way of a fight.
ns.On("PLAYER_REGEN_DISABLED", function()
    if ns.EditingWidgets() then ns.StopEditWidgets() end
end)

---------------------------------------------------------------------------
-- /zod edit, /zod widgets, the key binding
---------------------------------------------------------------------------

-- A widget from what was typed: its key, or its title or the start of it ("to do", "remind", "bags").
local function Find(text)
    text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if text == "" then return nil end
    local alias = { todo = "notes", ["to-do"] = "notes", reminders = "remind", xp = "session", bags = "vitals", gear = "vitals", next = "nextup" }
    if alias[text] then text = alias[text] end
    local list = ns.WidgetList()
    for _, w in ipairs(list) do
        if w.key == text or w.title:lower() == text then return w end
    end
    for _, w in ipairs(list) do
        if w.title:lower():sub(1, #text) == text then return w end
    end
end

ns.pluginCommands.edit = function(rest)
    rest = (rest or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if rest == "" then
        if ns.EditingWidgets() then ns.StopEditWidgets() else ns.EditWidgets() end
        return
    end
    if rest:lower() == "off" or rest:lower() == "done" then
        ns.StopEditWidgets()
        return
    end
    local w = Find(rest)
    if not w then
        ns.Print("no widget called '" .. rest .. "'. /zod widgets lists them.")
        return
    end
    ns.EditWidget(w.key)
end

local function Listing()
    ns.Print("widgets (|cffffd100/zod widgets <name> on|off|r, |cffffd100/zod edit <name>|r):")
    for _, w in ipairs(ns.WidgetList()) do
        print("  " .. (ns.WidgetOn(w.key) and "|cff59d973on|r   " or "|cff999999off|r  ") .. w.title .. "  |cff999999" .. w.key
            .. (ns.WidgetAvailable(w.key) and "" or ", module off") .. "|r")
    end
end

ns.pluginCommands.widgets = function(rest)
    rest = (rest or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if rest == "" then
        ns.Show("widgets")
        return
    end
    if rest:lower() == "list" then
        Listing()
        return
    end
    local name, state = rest:match("^(.-)%s+([Oo][NnFf][Ff]?)$")
    local w = Find(name or rest)
    if not w then
        ns.Print("no widget called '" .. (name or rest) .. "'. /zod widgets list names them.")
        return
    end
    local on = not ns.WidgetOn(w.key)
    if state then on = state:lower() == "on" end
    ns.SetWidget(w.key, on)
    ns.Refresh()
    ns.Print(w.title .. " is " .. (on and "on the screen" .. (ns.WidgetAvailable(w.key) and "." or ", once its module is switched on.")
        or "off the screen."))
end
ns.pluginCommands.widget = ns.pluginCommands.widgets

if ns.COMMANDS then
    ns.COMMANDS[#ns.COMMANDS + 1] = { "/zod todo buy arrows", "A line on your to-do list; /zod todo daily ... and /zod todo weekly ... come back unticked" }
    ns.COMMANDS[#ns.COMMANDS + 1] = { "/zod edit", "Edit the widgets on the screen: move, size and tune each one; /zod edit to do for one" }
    ns.COMMANDS[#ns.COMMANDS + 1] = { "/zod widgets", "Choose which widgets are on the screen; /zod widgets goals on, /zod widgets list" }
end
if ns.ACTIONS and ns.ACTIONS[1] then
    local rows = ns.ACTIONS[1].rows
    rows[#rows + 1] = { "Widgets on the screen", buttons = { { "Edit", "edit" }, { "Choose", "widgets" }, { "List", "widgets list" } } }
    rows[#rows + 1] = { "One widget", field = "to do, goals, session", need = true, buttons = { { "Edit", "edit" }, { "On or off", "widgets" } } }
end

BINDING_NAME_ZODUI_EDIT = "Edit the widgets on the screen"
function ZodUI_EditWidgets()
    if ns.EditingWidgets() then ns.StopEditWidgets() else ns.EditWidgets() end
end

---------------------------------------------------------------------------
-- The Widgets page: which are on, and a way into each one's edit mode
---------------------------------------------------------------------------

local ROW_H = 24

ns.AddPage({
    key = "widgets", title = "Widgets", order = 97, group = "ZodUI",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.intro = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.intro:SetPoint("TOPLEFT", 0, -2)
        page.intro:SetWidth(w - 300)
        page.intro:SetWordWrap(true)
        page.intro:SetSpacing(2)
        page.intro:SetText("Put what a module knows on the screen itself. Tick a widget to show it; right-click it on the screen, or press Edit here, to move it and tune its look.")
        page.editAll = T.Button(f, "Edit mode", 130, function()
            ns.Close()
            ns.EditWidgets()
        end)
        page.editAll:SetPoint("TOPRIGHT", 0, 0)
        page.editAll.tip = "Every widget gets a gold frame to drag it by; a click on one opens its settings"
        page.allOff = T.Button(f, "All off", 130, function()
            for _, widget in ipairs(ns.WidgetList()) do
                if ns.WidgetOn(widget.key) then ns.WidgetDB(widget.key).on = false end
            end
            ns.RenderWidgets()
            page:Refresh()
        end)
        page.allOff:SetPoint("TOPRIGHT", -136, 0)
        page.allOff.confirm = "Sure? Click again"
        local panel = T.Panel(f, T.PANEL)
        panel:SetPoint("TOPLEFT", 0, -44)
        panel:SetSize(w, ns.PAGE_H - 44)
        page.scroll, page.child = T.Scroll(panel)
        page.scroll:SetPoint("TOPLEFT", 1, -4)
        page.scroll:SetSize(w - 2, ns.PAGE_H - 52)
        page.child:SetWidth(w - 2)
        page.rows = {}
    end,
    Row = function(page, i)
        local w = ns.PAGE_W
        local row = CreateFrame("Frame", nil, page.child)
        row:SetSize(w - 2, ROW_H)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_H)
        row.check = T.Check(row, "", w - 320, function(v)
            ns.SetWidget(row.key, v)
            page:Refresh()
        end)
        row.check:SetPoint("LEFT", 10, 0)
        row.check.label:SetWidth(w - 350)
        row.check.label:SetWordWrap(false)
        row.state = T.Text(row, "GameFontHighlightSmall", T.MUTED)
        row.state:SetPoint("RIGHT", -110, 0)
        row.state:SetJustifyH("RIGHT")
        row.edit = T.Button(row, "Edit", 90, function()
            if ns.EditWidget(row.key) then ns.Close() end
        end)
        row.edit:SetSize(90, 20)
        row.edit:SetPoint("RIGHT", -10, 0)
        return row
    end,
    Refresh = function(page)
        local widgets = ns.WidgetList()
        for i, widget in ipairs(widgets) do
            local row = page.rows[i] or page:Row(i)
            page.rows[i] = row
            row.key = widget.key
            local on = ns.WidgetOn(widget.key)
            local available = ns.WidgetAvailable(widget.key)
            row.check.label:SetText(widget.title)
            row.check:SetChecked(on)
            local shown = widget.frame and widget.frame:IsShown()
            row.state:SetText(not available and "module off" or (on and (shown and T.Paint("on the screen", T.GREEN) or "on, nothing to show") or ""))
            T.Off(row.edit, not available, "Its module is switched off. Settings switches it on.")
            row:Show()
        end
        for i = #widgets + 1, #page.rows do page.rows[i]:Hide() end
        page.child:SetHeight(math.max(1, #widgets * ROW_H))
        page.scroll:Sync()
    end,
})
