local ADDON, ns = ...
local T = ns.T

-- Dungeon quests: which dungeons are worth running at your level for the quests you have not done, and
-- where to pick those quests up before you go. /zod dungeons ranks the dungeons in your range (the ones
-- with blue rewards left first); /zod dungeons sfk lists one dungeon's quests and where each starts.
-- The widget shows the same on the screen. Standing in a zone where one starts, it says so, once a session for each quest.
--
-- The quests are ForeverDungeonJournal's, read where it keeps them (nothing of it ships here):
--   FDJ.DB[name] = { level = "22-30", quests = { { id, name, faction, level, requires, pickup, classOnly,
--       rewardItems = { { itemId, name, quality } }, startMap = { mapID, x, y, label }, ... } } }
--   FDJ.QUEST_START_MAPS[id] = { mapID, x, y, label }     where a quest is picked up
--   FDJ.QUEST_PREREQ_CHAINS[id] = { { id, name }, ... }   the quests before it, first one first
-- It is another addon's data, so every field is checked before it is used: a shape this does not know is
-- a quest left out, never an error.

local M = ns:NewModule("dungeons", {
    title = "Dungeon quests",
    desc = "Which dungeons are worth running at your level for the quests you have not done, and where to pick those quests up first. It says so when you stand in a zone where one starts. /zod dungeons.",
    needs = { "ForeverDungeonJournal" },
    defaults = { enabled = true, here = true },
    options = {
        { type = "check", key = "here", label = "Say when a dungeon quest starts in the zone I am in" },
    },
})

local EARLY = 2    -- a dungeon counts this many levels before it opens: its quests can be picked up on the way
local BLUE = 3     -- item quality
local SHOWN = 5    -- dungeons /zod dungeons lists
local TOLD = 3     -- quests named in one zone
local WAIT = 3     -- seconds after a zone change, so the map has settled

local list         -- the dungeons as read, or false when the journal is not there
local told = {}    -- quest id -> true: named in its zone this session

local function Str(v) return type(v) == "string" and v ~= "" and v or nil end
local function Num(v) return type(v) == "number" and v == v and v or nil end

local function Journal()
    local FDJ = _G.ForeverDungeonJournal_NS
    return type(FDJ) == "table" and type(rawget(FDJ, "DB")) == "table" and FDJ or nil
end

-- Where a quest is picked up: { map, x, y, label }, or nil when the journal has no spot for it.
local function Spot(t)
    if type(t) ~= "table" or not Num(t.mapID) then return nil end
    return { map = t.mapID, x = Num(t.x), y = Num(t.y), label = Str(t.label) }
end

local function Classes(v)
    if type(v) == "string" then return { [v] = true } end
    if type(v) ~= "table" then return nil end
    local set = {}
    for _, c in ipairs(v) do
        if type(c) == "string" then set[c] = true end
    end
    return next(set) and set or nil
end

-- Every dungeon of the journal with a level range, and its quests that anyone can still take.
local function Read()
    local FDJ = Journal()
    if not FDJ then return false end
    local starts = type(rawget(FDJ, "QUEST_START_MAPS")) == "table" and FDJ.QUEST_START_MAPS or {}
    local chains = type(rawget(FDJ, "QUEST_PREREQ_CHAINS")) == "table" and FDJ.QUEST_PREREQ_CHAINS or {}
    local out = {}
    for name, d in pairs(FDJ.DB) do
        local min, max
        if type(d) == "table" and Str(d.level) then min, max = d.level:match("^(%d+)%-(%d+)$") end
        if Str(name) and min and type(d.quests) == "table" then
            local quests = {}
            for _, q in ipairs(d.quests) do
                -- Left out: an introduction the journal hides, a quest the realm does not have, one done over
                -- and over, and one a profession opens (which professions you have is not asked here).
                if type(q) == "table" and Num(q.id) and Str(q.name) and not q.hideFromMainList and not q.unavailable
                    and not q.repeatable and not q.profession then
                    local blues = {}
                    for _, it in ipairs(type(q.rewardItems) == "table" and q.rewardItems or {}) do
                        if type(it) == "table" and Str(it[2]) and (Num(it[3]) or 0) >= BLUE then blues[#blues + 1] = it[2] end
                    end
                    local before = {}
                    for _, p in ipairs(type(chains[q.id]) == "table" and chains[q.id] or {}) do
                        if type(p) == "table" and Num(p.id) and Str(p.name) then
                            before[#before + 1] = { id = p.id, name = p.name, spot = Spot(starts[p.id]) }
                        end
                    end
                    quests[#quests + 1] = {
                        id = q.id, name = q.name, level = Num(q.level), requires = Num(q.requires) or 1,
                        faction = Str(q.faction), classes = Classes(q.classOnly), pickup = Str(q.pickup),
                        inside = q.startsInDungeon and true or false, blues = blues, before = before,
                        spot = Spot(q.startMap) or Spot(starts[q.id]),
                    }
                end
            end
            if #quests > 0 then out[#out + 1] = { name = name, min = tonumber(min), max = tonumber(max), quests = quests } end
        end
    end
    table.sort(out, function(a, b)
        if a.min ~= b.min then return a.min < b.min end
        return a.name < b.name
    end)
    return out
end

local function All()
    if list == nil then list = Read() end
    return list or nil
end

-- Reads the journal again, and forgets what was said this session.
function M.Forget() list, told = nil, {} end

local function Done(id)
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id) and true or false
end

local function InLog(id)
    return C_QuestLog and C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(id) ~= nil or false
end

local function Mine(q)
    if q.faction and q.faction ~= "Both" then
        local side = UnitFactionGroup and ns.Plain(UnitFactionGroup("player"))
        if side and side ~= q.faction then return false end
    end
    if q.classes then
        local _, class = UnitClass("player")
        if not q.classes[ns.Plain(class) or ""] then return false end
    end
    return true
end

-- What to pick up next for a quest you have not done: the first quest before it you still lack, else the
-- quest itself. Returns { id, name, spot, leads (the quest it leads to) }, or nil when it is in your log.
local function Step(q)
    for _, p in ipairs(q.before) do
        if not Done(p.id) then
            if InLog(p.id) then return nil end
            return { id = p.id, name = p.name, spot = p.spot, leads = q.name }
        end
    end
    if InLog(q.id) then return nil end
    return { id = q.id, name = q.name, spot = q.spot, inside = q.inside, pickup = q.pickup }
end

-- A dungeon's quests you may take and have not done: { quest, step (nil: in your log), ready (old enough) }.
function M.Left(d, level)
    level = level or ns.Level()
    local out = {}
    for _, q in ipairs(d.quests) do
        if Mine(q) and not Done(q.id) then
            out[#out + 1] = { quest = q, step = Step(q), ready = q.requires <= level }
        end
    end
    return out
end

-- The dungeons in your range with quests left, best first: those open now before those about to open,
-- then the most blue rewards, then the most quests. Each: { dungeon, left, blues (names), inLog, soon }.
function M:Rank(level)
    level = level or ns.Level()
    local out = {}
    for _, d in ipairs(All() or {}) do
        if level >= d.min - EARLY and level <= d.max then
            local left, blues, inLog = M.Left(d, level), {}, 0
            for _, e in ipairs(left) do
                if not e.step then inLog = inLog + 1 end
                for _, name in ipairs(e.quest.blues) do blues[#blues + 1] = name end
            end
            if #left > 0 then out[#out + 1] = { dungeon = d, left = left, blues = blues, inLog = inLog, soon = level < d.min } end
        end
    end
    table.sort(out, function(a, b)
        if a.soon ~= b.soon then return b.soon end
        if #a.blues ~= #b.blues then return #a.blues > #b.blues end
        if #a.left ~= #b.left then return #a.left > #b.left end
        return a.dungeon.name < b.dungeon.name
    end)
    return out
end

local function Plural(n, word) return n .. " " .. word .. (n == 1 and "" or "s") end

local function Names(names, most)
    local shown = {}
    for i = 1, math.min(most, #names) do shown[i] = names[i] end
    return table.concat(shown, ", ") .. (#names > most and (" and " .. (#names - most) .. " more") or "")
end

local function RankLine(r)
    local d = r.dungeon
    return ("%s (%d-%d)%s: %s to do%s.%s"):format(d.name, d.min, d.max, r.soon and (", opens at " .. d.min) or "",
        Plural(#r.left, "quest"), r.inLog > 0 and (", " .. r.inLog .. " in your log") or "",
        #r.blues > 0 and (" Blue: " .. Names(r.blues, 3) .. ".") or "")
end

-- The dungeon a word names: the journal's own name (or the start of it), else ZodUI's short names.
function M.Named(word)
    local lower = (word or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if lower == "" then return nil end
    local function Bare(s) return (s:lower():gsub("^the ", "")) end
    local all = All() or {}
    for _, d in ipairs(all) do
        if d.name:lower() == lower or Bare(d.name) == Bare(lower) then return d end
    end
    for _, known in ipairs(ns.Ads and ns.Ads.DUNGEONS or {}) do
        for _, w in ipairs(known.words) do
            if w == lower then
                for _, d in ipairs(all) do
                    if Bare(d.name):find(Bare(known.name), 1, true) == 1 then return d end
                end
            end
        end
    end
    for _, d in ipairs(all) do
        if Bare(d.name):find(Bare(lower), 1, true) == 1 then return d end
    end
    return nil
end

local function QuestLine(e)
    local q, step = e.quest, e.step
    local where
    if not step then
        where = "in your log"
    elseif step.leads then
        where = "first " .. step.name .. (step.spot and step.spot.label and (": " .. step.spot.label) or "")
    else
        where = step.pickup or (step.spot and step.spot.label) or (step.inside and "starts inside the dungeon") or "no pickup spot known"
    end
    return ("%s%s: %s%s%s"):format(q.name, q.level and (" (" .. q.level .. ")") or "", where,
        e.ready and "" or (", from level " .. q.requires), #q.blues > 0 and ("  |cff3399ff" .. Names(q.blues, 2) .. "|r") or "")
end

---------------------------------------------------------------------------
-- While you are here
---------------------------------------------------------------------------

local function Travelling()
    return (IsFlying and IsFlying()) or (UnitOnTaxi and UnitOnTaxi("player")) or false
end

-- The quests to pick up on a map now, for the dungeons in range: { step, dungeon }, each quest once.
function M:Here(map, level)
    level = level or ns.Level()
    local out, seen = {}, {}
    for _, r in ipairs(self:Rank(level)) do
        for _, e in ipairs(r.left) do
            local step = e.step
            if step and e.ready and step.spot and step.spot.map == map and not seen[step.id] then
                seen[step.id] = true
                out[#out + 1] = { step = step, dungeon = r.dungeon, blues = e.quest.blues }
            end
        end
    end
    return out
end

local function Remind(self)
    if not (self.enabled and self.db.here) or Travelling() then return end
    if IsInInstance and IsInInstance() then return end
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if not Num(map) then return end
    local new = {}
    for _, h in ipairs(self:Here(map)) do
        if not told[h.step.id] then
            told[h.step.id] = true
            new[#new + 1] = h
        end
    end
    if #new == 0 then return end
    ns.Alert(("%s to pick up here."):format(Plural(#new, "dungeon quest")), { page = "dungeons" })
    for i = 1, math.min(TOLD, #new) do
        local h = new[i]
        local where = h.step.pickup or h.step.spot.label -- the journal's own words say the place too
        print(("  %s%s for %s%s%s"):format(h.step.name, h.step.leads and (" (leads to " .. h.step.leads .. ")") or "", h.dungeon.name,
            where and (": " .. where) or "", #h.blues > 0 and ("  |cff3399ff" .. Names(h.blues, 2) .. "|r") or ""))
    end
    if #new > TOLD then print("  and " .. (#new - TOLD) .. " more.") end
end

local function Soon(self)
    ns.After(WAIT, function() ns.Guard("dungeon quests here", Remind, self) end)
end

M:On("PLAYER_ENTERING_WORLD", Soon)
M:On("ZONE_CHANGED_NEW_AREA", Soon)
M:On("PLAYER_CONTROL_GAINED", Soon) -- landing from a flight path

---------------------------------------------------------------------------
-- The widget: the dungeons, best first; a click on one opens or closes its quests
---------------------------------------------------------------------------

local open = {} -- dungeon name -> whether its quests show, once clicked; until then only the first one's do

-- A waypoint to where a quest is picked up, or where that is in chat.
function M:Pin(e)
    local step = e.step
    local s = step and step.spot
    if s and s.x and s.y and ns.Waypoint(s.map, s.x, s.y) then
        ns.Print("waypoint to " .. step.name .. (s.label and (": " .. s.label) or "") .. ".")
        return true
    end
    ns.Print(QuestLine(e))
    return false
end

local function QuestRow(e)
    local q, step = e.quest, e.step
    local right
    if not step then
        right = T.Paint("in log", T.GREEN)
    elseif not e.ready then
        right = "|cff999999from " .. q.requires .. "|r"
    elseif step.inside then
        right = "|cff999999inside|r"
    else
        right = T.Paint("pick up", T.GOLD)
    end
    return { left = "    " .. (#q.blues > 0 and T.Paint(q.name, T.BLUE) or q.name), right = right,
        tip = QuestLine(e), click = step and function() M:Pin(e) end or nil }
end

function M:Rows(most)
    local rank, rows = self:Rank(), {}
    for i, r in ipairs(rank) do
        local d = r.dungeon
        local shown = open[d.name]
        if shown == nil then shown = i == 1 end
        rows[#rows + 1] = {
            left = d.name .. "  |cff999999" .. d.min .. "-" .. d.max .. (r.soon and ", soon" or "") .. "|r",
            right = Plural(#r.left, "quest") .. (#r.blues > 0 and ("  " .. T.Paint(#r.blues .. " blue", T.BLUE)) or ""),
            tip = RankLine(r) .. "\n|cff999999Click " .. (shown and "hides" or "shows") .. " its quests.|r",
            click = function() open[d.name] = not shown end,
        }
        if shown then
            for _, e in ipairs(r.left) do rows[#rows + 1] = QuestRow(e) end
        end
    end
    if #rows > most then
        local more = #rows - most + 1
        for i = #rows, most, -1 do rows[i] = nil end
        rows[#rows + 1] = { left = Plural(more, "more line"), dim = true, tip = "Right-click to give it more lines." }
    end
    return rows, #rank > 0 and ("level " .. ns.Level()) or nil
end

ns.AddWidget({
    key = "dungeons", title = "Dungeon quests", module = "dungeons", every = 5,
    empty = "No dungeon quests at your level.",
    defaults = { on = true, width = 270, rows = 10, combat = "fade" },
    Rows = function(_, _, most) return M:Rows(most) end,
})

---------------------------------------------------------------------------
-- /zod dungeons and Home
---------------------------------------------------------------------------

function M:Slash(arg)
    if (arg or ""):lower():match("^%s*(.-)%s*$") == "panel" then
        local on = not ns.WidgetOn("dungeons")
        ns.SetWidget("dungeons", on)
        ns.Print("the dungeons are " .. (on and "on the screen." or "off the screen. /zod dungeons panel brings them back."))
        if not on or All() then return end
    end
    if not All() then
        ns.Print("Dungeon quests needs the ForeverDungeonJournal addon: the quests are read from it.")
        return
    end
    local word = (arg or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if word ~= "" and word:lower() ~= "list" and word:lower() ~= "panel" then
        local d = M.Named(word)
        if not d then ns.Print("no dungeon called '" .. word .. "'. Try sfk, bfd, wc or a full name.") return end
        local left = M.Left(d)
        if #left == 0 then ns.Print(("no quests left for you in %s (%d-%d)."):format(d.name, d.min, d.max)) return end
        ns.Print(("%s (%d-%d), %s to do:"):format(d.name, d.min, d.max, Plural(#left, "quest")))
        for _, e in ipairs(left) do print("  " .. QuestLine(e)) end
        return
    end
    local rank = self:Rank()
    if #rank == 0 then ns.Print("no dungeon in your level range has quests left for you.") return end
    ns.Print("dungeons worth running at level " .. ns.Level() .. ", best first:")
    for i = 1, math.min(SHOWN, #rank) do print("  " .. RankLine(rank[i])) end
    if #rank > SHOWN then print("  and " .. (#rank - SHOWN) .. " more. /zod dungeons <name> lists one dungeon's quests.") end
end

function M:Card()
    local top = self:Rank()[1]
    if not top then return nil end
    local d = top.dungeon
    local lines = {
        { d.name, "|cff999999" .. d.min .. "-" .. d.max .. (top.soon and " soon" or "") .. "|r" },
        { "Quests to do", #top.left .. (top.inLog > 0 and ("  |cff999999" .. top.inLog .. " in log|r") or "") },
    }
    if #top.blues > 0 then lines[#lines + 1] = { "Blue rewards", tostring(#top.blues) } end
    return { title = "Dungeon quests", lines = lines, button = { "All", function() ns.Show("dungeons") end } }
end

ns.AddPage({
    key = "dungeons", title = "Dungeon quests", order = 17.1, group = "This character", module = "dungeons", under = "runs",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.off:SetPoint("TOPLEFT", 0, -4)
        page.off:SetWidth(w)
        page.sum = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.sum:SetPoint("TOPLEFT", 0, -4)
        page.sum:SetWidth(w)
        page.list = T.Table(f, { { "Dungeon and quest", 210 }, { "Where to pick it up", w - 210 - 150 - 80 }, { "Blue rewards", 150 },
            { "", 80, "RIGHT" } }, w, ns.PAGE_H - 26, nil, true)
        page.list:SetPoint("TOPLEFT", 0, -26)
        page.list.onClick = function(e) if e.quest then M:Pin(e) end end
    end,
    Refresh = function(page)
        local on = M.enabled and All() ~= nil
        page.off:SetShown(not on)
        page.off:SetText(not M.enabled and ns.OffText(M) or "This page reads the quests from the ForeverDungeonJournal addon, which is not installed.")
        page.sum:SetShown(on)
        page.list:SetShown(on)
        if not on then return end
        page.sum:SetText("At level " .. (ns.Level() or "?") .. ", the dungeon most worth running first. Click a quest for a waypoint to where you pick it up.")
        local rows = {}
        for _, r in ipairs(M:Rank()) do
            local d = r.dungeon
            rows[#rows + 1] = { T.Paint(d.name, T.GOLD) .. "  |cff999999" .. d.min .. "-" .. d.max .. (r.soon and ", soon" or "") .. "|r", "",
                #r.blues > 0 and T.Paint(Plural(#r.blues, "blue reward"), T.BLUE) or "", Plural(#r.left, "quest"), data = {} }
            for _, e in ipairs(r.left) do
                local step = e.step
                local where = not step and "" or (step.leads and ("First " .. step.name .. (step.spot and step.spot.label and (": " .. step.spot.label) or "")))
                    or step.pickup or (step.spot and step.spot.label) or (step.inside and "Inside the dungeon") or "Not known"
                rows[#rows + 1] = { "    " .. e.quest.name, where, #e.quest.blues > 0 and Names(e.quest.blues, 1) or "",
                    not step and T.Paint("in log", T.GREEN) or (not e.ready and ("|cff999999from " .. e.quest.requires .. "|r")) or "", data = e }
            end
        end
        page.list:SetRows(rows, "No dungeon in your level range has quests left for you.")
    end,
})
