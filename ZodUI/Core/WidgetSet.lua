local ADDON, ns = ...
local T = ns.T

-- The widgets made by hand (see Core\Widgets.lua): the ones worth more on the screen than a Home card's four
-- lines. A widget with a module's key takes the place of that module's card widget; every other module with
-- a card gets a widget of its lines without anything written here.

local function Mod(key)
    local m = ns.modules[key]
    return m and m.enabled and m or nil
end

---------------------------------------------------------------------------
-- To do: tick a line off where it stands.
---------------------------------------------------------------------------

ns.AddWidget({
    key = "notes", title = "To do", module = "notes", page = "notes", empty = "Nothing left to do.",
    defaults = { on = true, lists = "both", done = false },
    options = {
        { type = "cycle", key = "lists", label = "Lists", choices = { { "both", "Both" }, { "char", "This character" }, { "account", "All characters" } } },
        { type = "check", key = "done", label = "Keep the ticked ones, greyed" },
    },
    Rows = function(_, db)
        local m = Mod("notes")
        if not (m and m.Lists) then return {} end
        local char, account = m:Lists()
        local rows, open = {}, 0
        local function Add(note)
            if note.done and not db.done then return end
            if not note.done then open = open + 1 end
            local kind = note.daily and "daily" or (note.weekly and "weekly") or nil
            rows[#rows + 1] = { left = note.text, right = kind and ("|cff808080" .. kind .. "|r") or nil, check = note.done and true or false,
                dim = note.done and true or nil, click = function() m:Tick(note, not note.done) end }
        end
        if db.lists ~= "account" then for _, note in ipairs(char) do Add(note) end end
        if db.lists ~= "char" then for _, note in ipairs(account) do Add(note) end end
        -- The open ones first, in the order of the list; the ticked ones after them.
        local sorted = {}
        for _, row in ipairs(rows) do if not row.check then sorted[#sorted + 1] = row end end
        for _, row in ipairs(rows) do if row.check then sorted[#sorted + 1] = row end end
        return sorted, open > 0 and (open .. " open") or nil
    end,
})

---------------------------------------------------------------------------
-- Reminders: counting down, with a bar for how far along the wait is.
---------------------------------------------------------------------------

local function Clock(seconds)
    seconds = math.max(0, math.floor(seconds + 0.5))
    if seconds < 3600 then return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60) end
    return ns.Duration(seconds)
end

ns.AddWidget({
    key = "remind", title = "Reminders", module = "remind", page = "remind", empty = "No reminders set.",
    defaults = { on = true, bars = true },
    options = {
        { type = "check", key = "bars", label = "A bar for how far along each one is" },
    },
    Rows = function(_, db)
        local m = Mod("remind")
        if not m then return {} end
        local rows, rang, now = {}, 0, time()
        for _, entry in ipairs(ns.db.reminders or {}) do
            local row = { left = entry.text }
            if entry.due then
                rang = rang + 1
                row.right = T.Paint("now", T.GOLD)
                row.bar, row.barColor = db.bars and 1 or nil, T.GOLD
                row.tip = "It rang. Click to remove it."
                row.click = function() m:Remove(entry) end
            elseif entry.login and entry.at > now then
                row.right = "next login"
                row.page = "remind"
            else
                local left = entry.at - now
                row.right = Clock(left)
                if db.bars and entry.from and entry.at > entry.from then
                    row.bar = (now - entry.from) / (entry.at - entry.from)
                    row.barColor = left <= 60 and T.GOLD or T.BLUE
                end
                if entry.every then row.tip = "Rings every " .. ns.Duration(entry.every * 60) .. "." end
                row.page = "remind"
            end
            rows[#rows + 1] = row
        end
        return rows, rang > 0 and T.Paint(rang .. " rang", T.GOLD) or nil
    end,
})

---------------------------------------------------------------------------
-- Goals: a bar each.
---------------------------------------------------------------------------

ns.AddWidget({
    key = "goals", title = "Goals", module = "goals", page = "goals", empty = "No goals set.",
    defaults = { on = true, bars = true, reached = true },
    options = {
        { type = "check", key = "bars", label = "A bar for each goal" },
        { type = "check", key = "reached", label = "Keep the ones you have reached" },
    },
    Rows = function(_, db)
        local m = Mod("goals")
        if not (m and m.Progress) then return {} end
        local rows, done, all = {}, 0, 0
        for _, goal in ipairs(m:Progress()) do
            local reached = (goal.have or 0) >= (goal.want or 0)
            all = all + 1
            if reached then done = done + 1 end
            if db.reached or not reached then
                rows[#rows + 1] = { left = goal.name, right = goal.text, page = "goals",
                    bar = db.bars and ((goal.want or 0) > 0 and (goal.have or 0) / goal.want or 0) or nil,
                    barColor = reached and T.GREEN or T.GOLD }
            end
        end
        return rows, all > 0 and (done .. " / " .. all) or nil
    end,
})

---------------------------------------------------------------------------
-- Session: the level as a bar, and the pace.
---------------------------------------------------------------------------

ns.AddWidget({
    key = "session", title = "Session", module = "session", page = "session",
    defaults = { xpbar = true },
    options = {
        { type = "check", key = "xpbar", label = "This level as a bar" },
    },
    Rows = function(_, db)
        local m = Mod("session")
        if not (m and m.Rate and m.Card) then return {} end
        local rows = {}
        local xp, max = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
        if db.xpbar and max > 0 then
            rows[1] = { left = "Level " .. (ns.Level() or "?"), right = math.floor(xp / max * 100) .. "%", bar = xp / max }
        end
        local card = m:Card()
        for i = 1, 4 do
            local line = card and card.lines and card.lines[i]
            if line then rows[#rows + 1] = { left = line[1], right = line[2] } end
        end
        local perHour = m:Rate()
        return rows, (perHour and perHour > 0) and (ns.Comma(perHour) .. " XP/h") or nil
    end,
})

---------------------------------------------------------------------------
-- Next up: what wants doing now, most pressing first (the Home card of that name).
---------------------------------------------------------------------------

ns.AddWidget({
    key = "nextup", title = "Next up", empty = "Nothing wants doing right now.", every = 5, -- it asks every module
    Rows = function()
        local rows = {}
        for _, hint in ipairs(ns.Hints and ns.Hints() or {}) do
            rows[#rows + 1] = { left = hint.text, page = hint.page }
        end
        return rows
    end,
})

---------------------------------------------------------------------------
-- Undead Route, when it is installed: the stage and the next thing to walk to.
---------------------------------------------------------------------------

ns.AddWidget({
    -- (not "route": that key is a route plugin's own module, see Core\API.lua)
    key = "undeadroute", title = "Undead Route", empty = "Undead Route is not installed, or has no stage for you yet.", every = 5, -- it walks the quest log
    Rows = function(w)
        local route = UndeadRoute
        w.titleClick = nil
        if type(route) ~= "table" or not route.Status then return {} end
        local status = route.Status()
        if type(status) ~= "table" then return {} end
        if route.Toggle then w.titleClick = function() route.Toggle() end end
        local rows = {
            { left = "Stage", right = tostring(status.stage) .. "  |cff999999" .. tostring(status.range) .. "|r" },
            { left = status.next or "Nothing on this stage has a place to walk to yet." },
            { left = "Steps open", right = tostring(status.left or 0) },
        }
        if (tonumber(status.ready) or 0) > 0 then rows[#rows + 1] = { left = "Ready to hand in", right = T.Paint(tostring(status.ready), T.GREEN) } end
        return rows
    end,
})

---------------------------------------------------------------------------
-- Bags and gear: how full, how worn.
---------------------------------------------------------------------------

ns.AddWidget({
    key = "vitals", title = "Bags and gear",
    defaults = { bars = true },
    options = {
        { type = "check", key = "bars", label = "Bars" },
    },
    Rows = function(_, db)
        local rows = {}
        local free, total = ns.BagSlots()
        if total > 0 then
            local used = (total - free) / total
            rows[#rows + 1] = { left = "Bags", right = free .. " free", bar = db.bars and used or nil,
                barColor = used >= 0.9 and T.RED or (used >= 0.75 and T.GOLD or T.GREEN) }
        end
        local worn = ns.Durability()
        if worn then
            rows[#rows + 1] = { left = "Most worn piece", right = math.floor(worn * 100 + 0.5) .. "%", bar = db.bars and worn or nil,
                barColor = worn <= 0.2 and T.RED or (worn <= 0.5 and T.GOLD or T.GREEN) }
        end
        return rows
    end,
})
