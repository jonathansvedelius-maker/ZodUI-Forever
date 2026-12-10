local ADDON, ns = ...
local T = ns.T

-- Group quests: questing together. Everyone in your group who runs ZodUI tells the others which quests they have
-- (quest numbers and whether each is done, nothing else), so this lists the quests you share and how far each
-- of you is, the quests you can share to the ones who lack them, and the quests the others have that you lack,
-- to ask for. Dungeon prep does the same for one dungeon; this is the whole log, out in the world.
-- It travels over the guild network's group channel (Core\Bus.lua); the Guild network module must be on.

local M = ns:NewModule("groupquests", {
    title = "Group quests",
    desc = "With others in your group who run ZodUI: the quests you share and how far each of you is, the ones you "
        .. "can share with those who lack them, and the ones they have that you could get. /zod groupquests.",
    defaults = { enabled = true },
    options = {
        { type = "note", text = "Needs the Guild network module on; only quest numbers and done or not travel, to your group alone. "
            .. "/zod groupquests share offers your quests to the ones who lack them.", lines = 3 },
    },
})

local Bus = ns.Bus
local PER = 7          -- quests in one message (the rest of its ten fields: part, parts, level)
local PARTS = 4        -- messages for one log at most: 28 quests
local QUIET = 5        -- seconds between two tellings of your log
local theirs = {}      -- short name -> { level, quests = { [id] = done }, at }
local lastSig, telling, lastTold

local function Num(s, lo, hi)
    local n = s ~= nil and tonumber(s) or nil
    if not n or n ~= n or n < lo or n > hi or n % 1 ~= 0 then return nil end
    return n
end

-- Your quests: { { id, title, done, zone, pushable } ... } in log order.
function M.Mine()
    local out = {}
    local log = C_QuestLog
    if not (log and log.GetNumQuestLogEntries and log.GetInfo) then return out end
    local zone
    for i = 1, log.GetNumQuestLogEntries() or 0 do
        local info = log.GetInfo(i)
        if info then
            local title = ns.Plain(info.title)
            if info.isHeader then
                zone = type(title) == "string" and title or zone
            else
                local id = ns.Plain(info.questID)
                if type(id) == "number" then
                    out[#out + 1] = { id = id, title = type(title) == "string" and title or ("Quest " .. id), zone = zone or "",
                        done = log.IsComplete and log.IsComplete(id) and true or false,
                        pushable = log.IsPushableQuest and log.IsPushableQuest(id) and true or false }
                end
            end
        end
    end
    return out
end

-- A quest's name when it is not in your log: the game's, else QuestieDB's, else its number.
local function Title(id)
    local get = C_QuestLog and C_QuestLog.GetTitleForQuestID
    local title = get and ns.Plain(get(id))
    if type(title) == "string" and title ~= "" then return title end
    local db = rawget(_G, "LibQuestieDB")
    local name = type(db) == "table" and type(db.Quest) == "table" and db.Quest.name
    if type(name) == "function" then
        local ok, v = pcall(name, id)
        if ok and type(v) == "string" and v ~= "" then return v end
    end
    return "Quest " .. id
end

---------------------------------------------------------------------------
-- Telling and hearing
---------------------------------------------------------------------------

local function Signature(mine)
    local parts = {}
    for i, q in ipairs(mine) do parts[i] = q.id .. (q.done and "d" or "") end
    return table.concat(parts, ",")
end

-- Sends your log to the group, in up to PARTS messages. Returns how many went out.
function M.Tell(force)
    if not (Bus and Bus.PartyOn and Bus.PartyOn()) then return 0 end
    local mine = M.Mine()
    local sig = Signature(mine)
    if not force and sig == lastSig then return 0 end
    lastSig, lastTold = sig, GetTime and GetTime() or 0
    local parts = math.max(1, math.min(PARTS, math.ceil(#mine / PER)))
    local sent = 0
    for p = 1, parts do
        local fields = { p, parts, ns.Level() or 0 }
        for i = (p - 1) * PER + 1, math.min(#mine, p * PER) do fields[#fields + 1] = mine[i].id .. (mine[i].done and "d" or "") end
        if Bus.Send("L", fields, "PARTY") then sent = sent + 1 end
    end
    return sent
end

-- Tells your log soon, once, however many changes come in a row.
local function TellSoon(force)
    if telling then return end
    telling = true
    local wait = QUIET
    local now = GetTime and GetTime() or 0
    if lastTold and now - lastTold < QUIET then wait = QUIET - (now - lastTold) + 0.1 end
    ns.After(force and 1 or wait, function()
        telling = false
        if M.enabled then M.Tell(force) end
    end)
end

if Bus then
    Bus.Listen("L", function(name, f, channel)
        if channel ~= "PARTY" and channel ~= "RAID" then return end
        local part, parts, level = Num(f[1], 1, PARTS), Num(f[2], 1, PARTS), Num(f[3], 0, 100)
        if not (part and parts and level and part <= parts) then return end
        local t = theirs[name]
        if not t or part == 1 then
            t = { quests = {} }
            theirs[name] = t
        end
        t.level, t.at = level, time()
        for i = 4, math.min(#f, 3 + PER) do
            local id, done = tostring(f[i] or ""):match("^(%d+)(d?)$")
            id = Num(id, 1, 10000000)
            if id then t.quests[id] = done == "d" end
        end
        ns.Refresh()
    end, M)
    -- Someone asks for everyone's log: tell yours.
    Bus.Listen("l", function(name, f, channel)
        if channel ~= "PARTY" and channel ~= "RAID" then return end
        TellSoon(true)
    end, M)
end

-- Asks the group for their logs and tells yours.
function M.Ask()
    if not (Bus and Bus.PartyOn and Bus.PartyOn()) then return false end
    Bus.Send("l", {}, "PARTY")
    M.Tell(true)
    return true
end

local members = 0
M:On("GROUP_ROSTER_UPDATE", function(self)
    if not (IsInGroup and IsInGroup()) then
        theirs, lastSig, members = {}, nil, 0
        ns.Refresh()
        return
    end
    for name in pairs(theirs) do
        if UnitInParty and not UnitInParty(name) and not (UnitInRaid and UnitInRaid(name)) then theirs[name] = nil end
    end
    local n = GetNumGroupMembers and GetNumGroupMembers() or 0
    if n > members then -- someone joined: they know nothing yet
        Bus.Send("l", {}, "PARTY")
        TellSoon(true)
    end
    members = n
    ns.Refresh()
end)

for _, event in ipairs({ "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_LOG_UPDATE" }) do
    M:On(event, function() if IsInGroup and IsInGroup() then TellSoon(false) end end)
end

---------------------------------------------------------------------------
-- The plan
---------------------------------------------------------------------------

-- What there is to do together: { together, share, ask, others } where
--   together  your quests someone else has too: { id, title, zone, done, with = { { name, done } } }
--   share     your quests that someone lacks and you can share: { id, title, lack = { names } }
--   ask       quests others have that you lack: { id, title, by = { names }, done = whether all of them are done }
function M.Plan()
    local mine = M.Mine()
    local names = {}
    for name in pairs(theirs) do names[#names + 1] = name end
    table.sort(names)
    local have, together, share = {}, {}, {}
    for _, q in ipairs(mine) do
        have[q.id] = true
        local with, lack = {}, {}
        for _, name in ipairs(names) do
            local done = theirs[name].quests[q.id]
            if done ~= nil then with[#with + 1] = { name = name, done = done } else lack[#lack + 1] = name end
        end
        if #with > 0 then
            together[#together + 1] = { id = q.id, title = q.title, zone = q.zone, done = q.done, with = with }
        end
        if #lack > 0 and q.pushable then share[#share + 1] = { id = q.id, title = q.title, lack = lack } end
    end
    table.sort(together, function(a, b)
        if #a.with ~= #b.with then return #a.with > #b.with end
        if a.zone ~= b.zone then return a.zone < b.zone end
        return a.title < b.title
    end)
    local ask, byId = {}, {}
    for _, name in ipairs(names) do
        for id, done in pairs(theirs[name].quests) do
            if not have[id] then
                local a = byId[id]
                if not a then
                    a = { id = id, by = {}, done = true }
                    byId[id] = a
                    ask[#ask + 1] = a
                end
                a.by[#a.by + 1] = name
                a.done = a.done and done
            end
        end
    end
    for _, a in ipairs(ask) do a.title = Title(a.id) end
    table.sort(ask, function(x, y)
        if #x.by ~= #y.by then return #x.by > #y.by end
        return x.title < y.title
    end)
    return { together = together, share = share, ask = ask, others = names }
end

-- Offers your quests to the group, the ones someone lacks. Returns how many.
function M.Share()
    local log = C_QuestLog
    if not (IsInGroup and IsInGroup() and log and log.SetSelectedQuest and QuestLogPushQuest) then return 0 end
    local n = 0
    for _, s in ipairs(M.Plan().share) do
        log.SetSelectedQuest(s.id)
        QuestLogPushQuest()
        n = n + 1
    end
    return n
end

local function Names(list)
    local out = {}
    for _, w in ipairs(list) do out[#out + 1] = type(w) == "table" and (w.name .. (w.done and " (done)" or "")) or w end
    return table.concat(out, ", ")
end

function M:Slash(arg)
    local word = (arg or ""):lower():match("^%s*(%S*)")
    if word == "share" then
        local n = M.Share()
        ns.Print(n > 0 and ("offered " .. n .. (n == 1 and " quest" or " quests") .. " to the ones in your group who lack them.")
            or "no quest of yours to share: the others have them, cannot take them, or have not told theirs yet.")
        return
    end
    if word == "ask" then
        ns.Print(M.Ask() and "asked your group for their quests." or "you are not in a group, or the Guild network module is off.")
        return
    end
    if word ~= "" then ns.Print("use /zod groupquests, /zod groupquests ask or /zod groupquests share.") return end
    ns.Show("groupquests")
end

function M:Card()
    if not (IsInGroup and IsInGroup()) then return nil end
    local plan = M.Plan()
    if #plan.others == 0 then return nil end
    return { title = "Group quests", lines = {
        { "Together", #plan.together },
        { "You can share", #plan.share },
        { "They have, you lack", #plan.ask },
    }, button = { "Plan", function() ns.Show("groupquests") end } }
end

ns.AddPage({
    key = "groupquests", title = "Group quests", order = 43.5, group = "Planning", module = "groupquests",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.Text(f, "GameFontHighlightSmall", T.MUTED)
        page.off:SetPoint("TOPLEFT", 0, -4)
        page.off:SetText("The Group quests module is off. Switch it on under Settings.")
        page.sum = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.sum:SetPoint("TOPLEFT", 0, -4)
        page.sum:SetWidth(w)
        page.list = T.Table(f, { { "Quest", 250 }, { "You", 70 }, { "Who", w - 250 - 70 - 170 }, { "Zone", 170 } }, w,
            ns.PAGE_H - 26 - 34, nil, true)
        page.list:SetPoint("TOPLEFT", 0, -26)
        page.ask = T.Button(f, "Ask the group", 130, function()
            ns.Print(M.Ask() and "asked your group for their quests." or "you are not in a group, or the Guild network module is off.")
        end)
        page.ask:SetPoint("BOTTOMLEFT", 0, 0)
        page.ask.tip = "Asks the others in your group who run ZodUI for their quests, and tells them yours."
        page.share = T.Button(f, "Share mine", 130, function() SlashCmdList["ZODUI"]("groupquests share") end)
        page.share:SetPoint("LEFT", page.ask, "RIGHT", 6, 0)
        page.share.tip = "Offers your quests to the ones in your group who lack them."
    end,
    Refresh = function(page)
        local on = M.enabled
        page.off:SetShown(not on)
        for _, k in ipairs({ "sum", "list", "ask", "share" }) do page[k]:SetShown(on) end
        if not on then return end
        local plan = M.Plan()
        local rows = {}
        local function Head(text) rows[#rows + 1] = { T.Paint(text, T.GOLD), "", "", "" } end
        if #plan.together > 0 then
            Head("Together")
            for _, q in ipairs(plan.together) do
                rows[#rows + 1] = { "  " .. q.title, q.done and T.Paint("done", T.GREEN) or "doing", Names(q.with), q.zone }
            end
        end
        if #plan.share > 0 then
            Head("You can share")
            for _, q in ipairs(plan.share) do rows[#rows + 1] = { "  " .. q.title, "have", "lack it: " .. Names(q.lack), "" } end
        end
        if #plan.ask > 0 then
            Head("They have, you lack")
            for _, q in ipairs(plan.ask) do
                rows[#rows + 1] = { "  " .. q.title, "-", Names(q.by) .. (q.done and "  |cff999999(done)|r" or ""), "" }
            end
        end
        local grouped = IsInGroup and IsInGroup()
        if not grouped then
            page.sum:SetText("Join a group: the others in it who run ZodUI tell their quests, and they show here.")
        elseif #plan.others == 0 then
            page.sum:SetText("No one in your group has told their quests yet. They need ZodUI with the Guild network on.")
        else
            page.sum:SetText("Quests told by " .. table.concat(plan.others, ", ") .. ". " .. #plan.together .. " together, "
                .. #plan.share .. " you can share, " .. #plan.ask .. " they have that you lack.")
        end
        page.list:SetRows(rows, grouped and "Nothing to plan yet." or "")
    end,
})

-- For tests.
function M.Forget() theirs, lastSig, telling, lastTold, members = {}, nil, false, nil, 0 end
