local ADDON, ns = ...
local T = ns.T

-- Dungeon runs: times every dungeon and raid visit and keeps what it gave.
-- Leaving does not end a run at once: walking back in within five minutes
-- (a corpse run, a reload, a trip to the vendor) continues it.

local M = ns:NewModule("runs", {
    title = "Dungeon runs",
    desc = "Times every dungeon and raid visit and keeps what it gave: XP, gold and deaths. Walking back in within five minutes continues the same run. Remembers who you ran with.",
    defaults = { enabled = true, report = true, limit = true, best = true, companions = true },
    options = {
        { type = "check", key = "report", label = "Say in chat what a run gave when it ends" },
        { type = "check", key = "limit", label = "Warn when you near the game's limit of 5 dungeons an hour" },
        { type = "check", key = "best", label = "Say your fastest run when you walk into a dungeon" },
        { type = "check", key = "companions", label = "Remind me who I ran with (tooltips, invites, whispers)" },
        { type = "note", text = "/zod runs with Bob says when you last ran together; /zod runs note Bob good tank keeps a note.", lines = 2 },
    },
})

local RESUME = 300 -- seconds outside before a run counts as over
local SHORTEST = 60 -- a visit shorter than this is not a run
local KEEP = 200
local LOOT_MOST = 60
local REAL = 300 -- a shorter visit counts as a finished dungeon only when a boss fell
local lastMoney
local meter = ns.XPMeter()
local byDungeon = false -- the page lists every run, or one line per dungeon
local HOUR, LIMIT = 3600, 5

-- Whether a run did the dungeon, rather than looked in: only those are the fastest and count as finished.
function M.Real(run)
    return (run.bosses or 0) > 0 or (run.took or 0) >= REAL
end

-- When each new run started in the last hour, for all characters: the limit is per account.
local function Entries()
    ns.db.entries = ns.db.entries or {}
    local list, now = ns.db.entries, time()
    for i = #list, 1, -1 do
        if now - list[i] >= HOUR then table.remove(list, i) end
    end
    return list
end

local function Entered(name, at, quiet)
    local list = Entries()
    list[#list + 1] = at
    table.sort(list) -- one found out later belongs before those after it
    local n = #list
    if M.db.limit and n >= LIMIT - 1 then
        if n == LIMIT - 1 then
            ns.Alert(n .. "th dungeon this hour. The game lets you enter " .. LIMIT .. ".", { kind = "warning", page = "runs", now = true })
        else
            ns.Alert(n .. "th dungeon this hour: that is the limit. The oldest frees up in " .. ns.Duration(list[1] + HOUR - time()) .. ".", { kind = "error", page = "runs", now = true })
        end
    end
    if M.db.best and not quiet then
        local best, runs = nil, 0
        for _, r in ipairs(ns.chardb.runs and ns.chardb.runs.list or {}) do
            if r.name == name and M.Real(r) then
                runs = runs + 1
                if not best or r.took < best then best = r.took end
            end
        end
        if best then ns.Print(name .. ": your fastest run here took " .. ns.Duration(best) .. " (" .. runs .. (runs == 1 and " run)." or " runs).")) end
    end
    return at
end

local function Data()
    local data = ns.chardb.runs
    if not data then
        data = { list = {} }
        ns.chardb.runs = data
    end
    return data
end

-- The dungeon or raid the character stands in, or nil.
local function Where()
    if not IsInInstance then return nil end
    local inside, kind = IsInInstance()
    if not inside or (kind ~= "party" and kind ~= "raid") then return nil end
    local name = GetInstanceInfo and GetInstanceInfo()
    return name or (GetRealZoneText and GetRealZoneText()) or "Dungeon", kind
end

local function Inside()
    local run = ns.chardb and ns.chardb.runs and ns.chardb.runs.current
    return run and not run.left and run or nil
end

local function PerHour(xp, took)
    if took < SHORTEST or xp <= 0 then return nil end
    return xp / took * 3600
end

---------------------------------------------------------------------------
-- Dungeon companions: who was in the group, remembered for all characters
---------------------------------------------------------------------------

local ALLIES_MOST = 1000
local WITH_MOST = 40

local Plain = ns.Plain

-- [ns.PersonKey] = { n = runs together, dungeon, at, char, guid, note }
local function Allies()
    ns.db.allies = ns.db.allies or {}
    return ns.db.allies
end

-- What two entries for one player say together: the newer one's dungeon, both ones' runs, whichever has a note.
local function JoinAllies(a, b)
    if (b.at or 0) > (a.at or 0) then a, b = b, a end
    a.n = (a.n or b.n) and (a.n or 0) + (b.n or 0) or nil
    for k, v in pairs(b) do
        if a[k] == nil then a[k] = v end
    end
    return a
end

-- Names kept before they were all kept one way: each goes under its PersonKey.
local function TidyAllies()
    local allies, wrong = Allies(), {}
    for name in pairs(allies) do
        local key = ns.PersonKey(name)
        if key and key ~= name then wrong[name] = key end
    end
    for name, key in pairs(wrong) do
        local a = allies[name]
        allies[name] = nil
        allies[key] = allies[key] and JoinAllies(allies[key], a) or a
    end
end

-- Adds who is in the group now to the run.
local function AddGroup(run)
    run.with = run.with or {}
    local units = {}
    if IsInRaid and IsInRaid() then
        for i = 1, 40 do units[#units + 1] = "raid" .. i end
    else
        for i = 1, 4 do units[#units + 1] = "party" .. i end
    end
    local n = 0
    for _ in pairs(run.with) do n = n + 1 end
    for _, unit in ipairs(units) do
        local name = ns.UnitKey(unit)
        local guid = name and Plain(UnitGUID and UnitGUID(unit)) or nil
        if name and not ns.IsMe(name, guid) and run.with[name] == nil and n < WITH_MOST then
            run.with[name] = guid or false
            n = n + 1
        end
    end
end

local function Remember(run)
    local allies = Allies()
    local byGuid = {}
    for name, a in pairs(allies) do
        if a.guid then byGuid[a.guid] = name end
    end
    for name, guid in pairs(run.with or {}) do
        local was = guid and byGuid[guid]
        if was and was ~= name and allies[was] then -- the same player, known by another name until now
            local a = allies[was]
            allies[was] = nil
            allies[name] = allies[name] and JoinAllies(allies[name], a) or a
        end
        local a = allies[name] or {}
        allies[name] = a
        a.n, a.dungeon, a.at = (a.n or 0) + 1, run.name, run.start
        a.char = ns.char and ns.char.name or a.char
        if guid then a.guid = guid end
    end
    local count, plain = 0, {}
    for name, a in pairs(allies) do
        count = count + 1
        if not a.note then plain[#plain + 1] = { name, a.at or 0 } end
    end
    if count > ALLIES_MOST then -- the longest ago go first; one with a note stays
        table.sort(plain, function(a, b) return a[2] < b[2] end)
        for i = 1, math.min(count - ALLIES_MOST, #plain) do allies[plain[i][1]] = nil end
    end
end

-- "Deadmines, 3d ago (2 runs together)", or nil for someone you never ran with.
function M:Companion(name)
    local a = name and ns.FindPerson(Allies(), name)
    if not a or not a.dungeon then return nil, a end
    local ago = time() - (a.at or time())
    local when = ns.Ago(ago)
    return a.dungeon .. ", " .. when .. ((a.n or 1) > 1 and (" (" .. a.n .. " runs together)") or ""), a
end

local function Said(name)
    local text, a = M:Companion(name)
    local note = a and a.note
    if not text and not note then return nil end
    return (text and ("you ran " .. text) or "") .. (note and ((text and ". " or "") .. "Note: " .. note) or "")
end

function M:UnitTooltip(tip)
    if not self.db.companions or not (UnitIsPlayer and Plain(UnitIsPlayer("mouseover"))) then return end
    local name = ns.UnitKey("mouseover")
    local text, a = self:Companion(name)
    if text then tip:AddDoubleLine("Ran with you", text, 0.6, 0.6, 0.6, 1, 1, 1) end
    if a and a.note then tip:AddLine("Note: " .. a.note, 1, 0.82, 0, true) end
end

-- The name they are kept by: a first name alone becomes the whole one.
local function Known(name) return ns.NameText(select(2, ns.FindPerson(Allies(), name)) or name) end

local told = {} -- whispers: said once per person per session

M:On("PARTY_INVITE_REQUEST", function(self, _, name)
    if not self.db.companions then return end
    local short = ns.PersonKey(name)
    local said = short and Said(short)
    if said then ns.Print(Known(short) .. " invites you: " .. said .. ".") end
end)

M:On("CHAT_MSG_WHISPER", function(self, _, _, sender)
    if not self.db.companions then return end
    local short = ns.PersonKey(sender)
    if not short or told[short] then return end
    local said = Said(short)
    if said then
        told[short] = true
        ns.Print(Known(short) .. ": " .. said .. ".")
    end
end)

M:On("GROUP_ROSTER_UPDATE", function()
    local run = ns.chardb and ns.chardb.runs and ns.chardb.runs.current
    if run and not run.left then AddGroup(run) end
end)

-- A note on someone, kept in ZodUI and, where the game has Recent Allies, in its own note too.
function M:SetNote(name, note)
    note = (note or ""):gsub("[%c|]", ""):sub(1, 120)
    local allies = Allies()
    local a = allies[name] or {}
    allies[name] = a
    a.note = note ~= "" and note or nil
    if not a.note and not a.dungeon then allies[name] = nil end
    local RA = C_RecentAllies
    if a.guid and RA and RA.IsSystemEnabled and RA.IsSystemEnabled() and RA.SetRecentAllyNote
        and (not RA.CanSetRecentAllyNote or RA.CanSetRecentAllyNote(a.guid)) then
        pcall(RA.SetRecentAllyNote, a.guid, note)
    end
end

-- /zod runs with Bob, /zod runs note Bob good tank
function M:Slash(arg)
    local verb, words = arg:match("^(%S*)%s*(.-)$")
    verb = verb:lower()
    local allies = Allies()
    local name, rest = ns.ReadName(words, function(key) return allies[key] ~= nil end)
    if name and not allies[name] then name = select(2, ns.FindPerson(allies, name)) or name end -- "Bob", when only one is
    if (verb == "with" or verb == "note") and not name then
        ns.Print("use /zod runs with Bob, or /zod runs note Bob good tank.")
        return
    end
    if verb == "with" then
        ns.Print(ns.NameText(name) .. ": " .. (Said(name) or "you have not run a dungeon together yet") .. ".")
    elseif verb == "note" then
        self:SetNote(name, rest)
        ns.Print(rest ~= "" and ("note on " .. ns.NameText(name) .. " kept.") or ("note on " .. ns.NameText(name) .. " removed."))
    else
        ns.Print("use /zod runs to open the page, /zod runs with Bob, or /zod runs note Bob good tank.")
    end
end

-- What was won in a raid, kept with it: the rolls themselves go when newer ones come. nil when there was nothing.
local function Loot(run, took)
    local raids = ns.modules.raids
    if run.kind ~= "raid" or not (raids and raids.LootOf) then return nil end
    local loot = raids.LootOf(run.start, run.start + took)
    for i = #loot, LOOT_MOST + 1, -1 do loot[i] = nil end
    return #loot > 0 and loot or nil
end

local function Finish(run)
    local data = Data()
    data.current = nil
    data.last = run.uid and { name = run.name, uid = run.uid } or nil
    local took = (run.left or run.last or run.start) - run.start
    if took < SHORTEST then return end
    Remember(run)
    local with = {}
    for name in pairs(run.with or {}) do with[#with + 1] = name end
    table.sort(with)
    table.insert(data.list, 1, { name = run.name, kind = run.kind, at = run.start, took = took, xp = run.xp, gold = run.gold,
        deaths = run.deaths, level = run.level, with = #with > 0 and with or nil, bosses = run.bosses, loot = Loot(run, took) })
    while #data.list > KEEP do table.remove(data.list) end
    if M.db.report then
        local parts = { ns.Duration(took) }
        if run.xp > 0 then parts[#parts + 1] = ns.Comma(run.xp) .. " XP" end
        if run.gold ~= 0 then parts[#parts + 1] = ns.Money(run.gold, true) end
        if run.deaths > 0 then parts[#parts + 1] = run.deaths .. (run.deaths == 1 and " death" or " deaths") end
        ns.Print(run.name .. ": " .. table.concat(parts, ", ") .. ".")
    end
end

-- quiet: found out during the run, so the fastest time is not said.
local function Start(name, kind, at, quiet)
    local run = { name = name, kind = kind, start = at, xp = 0, gold = 0, deaths = 0, level = ns.Level() }
    Data().current = run
    run.entry = at
    Entered(name, at, quiet)
    return run
end

local function Check()
    local data, now = Data(), time()
    local run = data.current
    local name, kind = Where()
    if name then
        if run and (run.name ~= name or now - (run.left or run.last or now) > RESUME) then
            Finish(run)
            run = nil
        end
        if not run then
            run = Start(name, kind, now)
        elseif run.left and not run.back then -- back within five minutes: the same instance until something in it says otherwise
            run.back = { at = now, left = run.left, xp = run.xp, gold = run.gold, deaths = run.deaths, bosses = run.bosses }
        end
        run.left, run.last = nil, now
        AddGroup(run)
    elseif run then
        -- Outside. A run last seen long ago (a logout inside) ended when it was last seen.
        if not run.left then run.left = (now - (run.last or now) > 60) and run.last or now end
        if now - run.left > RESUME then Finish(run) end
    end
    ns.Refresh()
end

---------------------------------------------------------------------------
-- Which copy of the dungeon it is
---------------------------------------------------------------------------
-- The game counts instances, not visits. A creature's GUID holds the number of the copy it stands in
-- ("Creature-0-server-instance-copy-npc-spawn"): another number after coming back is a new instance, the same number
-- after a longer break is the old one. The one who resets is also told so in chat.

local function CopyOf(unit)
    local guid = UnitGUID and ns.Plain(UnitGUID(unit))
    if type(guid) ~= "string" then return nil end
    return guid:match("^Creature%-%d+%-(%d+%-%d+%-%d+)%-%d+%-%x+$")
end

function M:Look(unit)
    local run, uid = Inside(), nil
    if run then uid = CopyOf(unit) end
    if not uid then return end
    local data = Data()
    if run.back and run.uid and run.uid ~= uid then
        local back = run.back
        local xp, gold, deaths = run.xp - back.xp, run.gold - back.gold, run.deaths - back.deaths
        local bosses = (run.bosses or 0) - (back.bosses or 0)
        run.xp, run.gold, run.deaths, run.bosses, run.left = back.xp, back.gold, back.deaths, back.bosses, back.left
        Finish(run)
        run = Start(run.name, run.kind, back.at, true)
        run.xp, run.gold, run.deaths, run.last = xp, gold, deaths, time()
        run.bosses = bosses > 0 and bosses or nil
        AddGroup(run)
    elseif not run.uid and run.entry and data.last and data.last.uid == uid then -- the instance from before the break
        local list = Entries()
        for i = #list, 1, -1 do
            if list[i] == run.entry then table.remove(list, i) break end
        end
    end
    run.uid, run.back, run.entry = uid, nil, nil
    ns.Refresh()
end

-- A target and a mouseover come often; once the copy is known there is nothing more to look for.
local function LookSoon(self, unit)
    local run = Inside()
    if run and (not run.uid or run.back) then self:Look(unit) end
end
M:On("PLAYER_TARGET_CHANGED", function(self) LookSoon(self, "target") end)
M:On("UPDATE_MOUSEOVER_UNIT", function(self) LookSoon(self, "mouseover") end)

local resetLine -- the game's "%s has been reset.", as a pattern
M:On("CHAT_MSG_SYSTEM", function(_, _, text)
    text = ns.Plain(text)
    if type(text) ~= "string" or type(INSTANCE_RESET_SUCCESS) ~= "string" then return end
    resetLine = resetLine or ("^" .. INSTANCE_RESET_SUCCESS:gsub("%%%d?%$?s", "\1"):gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0"):gsub("\1", "(.+)") .. "$")
    local name, run = text:match(resetLine), Data().current
    if name and run and run.left and run.name == name then
        Finish(run)
        ns.Refresh()
    end
end)

M:On("ENCOUNTER_END", function(_, _, _, _, _, _, success)
    local run = Inside()
    if run and ns.Plain(success) == 1 then run.bosses = (run.bosses or 0) + 1 end
end)

function M:OnEnable()
    TidyAllies()
    meter.Start()
    lastMoney = GetMoney()
    Check()
end

M:On("PLAYER_ENTERING_WORLD", Check)
M:On("ZONE_CHANGED_NEW_AREA", Check)
ns.Every(10, Check, M)

M:On("PLAYER_XP_UPDATE", function()
    local gain = meter.Gain()
    local run = Inside()
    if run and gain > 0 then run.xp = run.xp + gain end
end)

M:On("PLAYER_MONEY", function()
    local money = GetMoney()
    local run = Inside()
    if run and lastMoney then run.gold = run.gold + money - lastMoney end
    lastMoney = money
end)

M:On("PLAYER_DEAD", function()
    local run = Inside()
    if run then run.deaths = run.deaths + 1 end
end)

-- One result per dungeon, with how often and the fastest visit.
function M:Find(part, add, has)
    local seen, names = {}, {}
    for _, run in ipairs(Data().list) do
        if has(run.name) then
            local s = seen[run.name]
            if not s then
                s = { n = 0 }
                seen[run.name] = s
                names[#names + 1] = run.name
            end
            s.n = s.n + 1
            if M.Real(run) and (not s.best or run.took < s.best) then s.best = run.took end
        end
    end
    for _, name in ipairs(names) do
        local s = seen[name]
        add("Dungeon", name, (s.n == 1 and "1 run" or (s.n .. " runs")) .. (s.best and ((s.n == 1 and ", " or ", fastest ") .. ns.Duration(s.best)) or ""), "runs")
    end
end

function M:Hints(add)
    local n = #Entries()
    if n >= LIMIT - 1 then add(n .. " of " .. LIMIT .. " dungeons entered this hour", 55, "runs") end
end

function M:Card()
    local run = Inside()
    if not run then return nil end -- the card is only there during a run
    local took = time() - run.start
    local rate = PerHour(run.xp, took)
    return {
        title = "Dungeon runs",
        lines = {
            { run.name, ns.Duration(took) },
            { "XP", ns.Comma(run.xp) .. (rate and ("  |cff999999" .. ns.Comma(rate) .. "/h|r") or "") },
            { "Gold", ns.Money(run.gold, true) },
        },
        button = { "All", function() ns.Show("runs") end },
    }
end

local function Row(run, took, when)
    local rate = PerHour(run.xp or 0, took)
    return { run.name, run.level or "", when, ns.Duration(took), (run.xp or 0) > 0 and ns.Comma(run.xp) or "-",
        rate and ns.Comma(rate) or "-", (run.gold or 0) ~= 0 and ns.Money(run.gold, true) or "-",
        (run.deaths or 0) > 0 and run.deaths or "" }
end

ns.AddPage({
    key = "runs", title = "Dungeon runs", order = 17, group = "This character", module = "runs",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.OffNote(f, M)
        page.summary = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.summary:SetPoint("TOPLEFT", 0, -4)
        page.list = T.Table(f, { { "Dungeon", w - 540 }, { "Lvl", 40 }, { "When", 110 }, { "Time", 70, "RIGHT" }, { "XP", 80, "RIGHT" },
            { "XP/hour", 80, "RIGHT" }, { "Gold", 90, "RIGHT" }, { "Deaths", 50, "RIGHT" } }, w, ns.PAGE_H - 56)
        page.list.onClick = function(run)
            page.list.selected = run
            page:Refresh()
        end
        page.remove = T.Button(f, "Remove this run", 150, function()
            local list, chosen = Data().list, page.list.selected
            for i = #list, 1, -1 do
                if list[i] == chosen then
                    table.remove(list, i)
                    ns.Undo("Run removed: " .. tostring(chosen.name) .. ".", function()
                        local now = Data().list
                        table.insert(now, math.min(i, #now + 1), chosen)
                    end)
                end
            end
            page.list.selected = nil
            page:Refresh()
        end)
        page.remove:SetPoint("BOTTOMLEFT", 0, 0)
        page.list:SetPoint("TOPLEFT", 0, -26)
        page.each = T.Table(f, { { "Dungeon", w - 500 }, { "Runs", 60, "RIGHT" }, { "Fastest", 80, "RIGHT" }, { "Average", 80, "RIGHT" },
            { "XP a run", 90, "RIGHT" }, { "Deaths", 60, "RIGHT" }, { "Last", 130, "RIGHT" } }, w, ns.PAGE_H - 26)
        page.each:SetPoint("TOPLEFT", 0, -26)
        byDungeon = M.db.byDungeon or false -- kept across /reload
        page.mode = T.Tabs(f, { { false, "Every run" }, { true, "By dungeon", "One line for each dungeon." } }, 90, function(v)
            byDungeon = v
            M.db.byDungeon = v or nil
            page:Refresh()
        end)
        page.mode:SetPoint("TOPRIGHT", 0, 0)
        page.summary:SetWidth(w - 194)
        page.summary:SetWordWrap(false)
    end,
    Refresh = function(page)
        local on = M.enabled
        page.off:SetShown(not on)
        page.summary:SetShown(on)
        page.list:SetShown(on and not byDungeon)
        page.remove:SetShown(on and not byDungeon and page.list.selected ~= nil)
        page.each:SetShown(on and byDungeon)
        page.mode:SetShown(on)
        if not on then return end
        page.mode:Pick(byDungeon)
        local data, now = Data(), time()
        if byDungeon then
            local seen, each = {}, {}
            for _, r in ipairs(data.list) do
                local s = seen[r.name]
                if not s then
                    s = { name = r.name, n = 0, took = 0, xp = 0, deaths = 0, last = r.at }
                    seen[r.name] = s
                    each[#each + 1] = s
                end
                s.n, s.took, s.xp, s.deaths = s.n + 1, s.took + r.took, s.xp + (r.xp or 0), s.deaths + (r.deaths or 0)
                if M.Real(r) and (not s.best or r.took < s.best) then s.best = r.took end
                if r.at > s.last then s.last = r.at end
            end
            table.sort(each, function(a, b)
                if a.n ~= b.n then return a.n > b.n end
                return a.name < b.name
            end)
            local lines = {}
            for i, s in ipairs(each) do
                lines[i] = { s.name, s.n, s.best and ns.Duration(s.best) or "-", ns.Duration(s.took / s.n), s.xp > 0 and ns.Comma(s.xp / s.n) or "-",
                    s.deaths > 0 and s.deaths or "", ns.WhenCell(s.last) }
            end
            page.each:SetRows(lines, "No runs yet on this character.")
        end
        local rows = {}
        local run = data.current
        if run then
            rows[1] = Row(run, (run.left or now) - run.start, run.left and "|cff999999left|r" or T.Paint("now", T.GREEN))
        end
        local total, xp = 0, 0
        local fastest, count = {}, {}
        for _, r in ipairs(data.list) do
            count[r.name] = (count[r.name] or 0) + 1
            if M.Real(r) and (not fastest[r.name] or r.took < fastest[r.name].took) then fastest[r.name] = r end
        end
        for _, r in ipairs(data.list) do
            local row = Row(r, r.took, ns.WhenCell(r.at))
            if fastest[r.name] == r and count[r.name] > 1 then row[4] = T.Paint(row[4], T.GOLD) end -- the fastest of several
            row.data = r
            rows[#rows + 1] = row
            total, xp = total + r.took, xp + (r.xp or 0)
        end
        local n = #data.list
        local hour = #Entries()
        local entered = hour > 0 and ("  Entered this hour: " .. hour .. " of " .. LIMIT .. ".") or ""
        if n == 0 then
            page.summary:SetText("A run is logged when you leave a dungeon or raid." .. entered)
        else
            local rate = PerHour(xp, total)
            page.summary:SetText((n >= KEEP and "The last " or "") .. n .. (n == 1 and " run, " or " runs, ") .. ns.Duration(total) .. " inside"
                .. (rate and (", " .. ns.Comma(rate) .. " XP an hour on average") or "") .. "." .. entered)
        end
        page.list:SetRows(rows, "No runs yet on this character.")
    end,
})
