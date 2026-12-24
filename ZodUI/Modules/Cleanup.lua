local ADDON, ns = ...
local T = ns.T

-- Quest cleanup: one page with what can go from the quest log and the bags.
--   * Quests: grey ones (worth little XP now) and failed ones. When the log is nearly full
--     a notice says how many could go. A click on one gives it up, after a question.
--   * Items: quest items no quest in your log asks for, that start no quest you still can
--     take. A click destroys one, after a question. ZodUI never gives up a quest or destroys an item without that click.

local M = ns:NewModule("cleanup", {
    title = "Quest cleanup",
    desc = "Lists the grey and failed quests in your log and the quest items no quest needs any more; a click gives one up or destroys it, after a question. Says when the log is nearly full.",
    defaults = { enabled = true, full = true, fullAt = 3 },
    options = {
        { type = "check", key = "full", label = "Say when the quest log is nearly full" },
        { type = "step", key = "fullAt", label = "Nearly full means", min = 1, max = 10, step = 1,
            format = function(v) return v == 1 and "1 free place" or (v .. " free places") end },
    },
})

---------------------------------------------------------------------------
-- Quests
---------------------------------------------------------------------------

-- The highest quest level that is grey (trivial) for a character of `level`.
function M.GreyAt(level)
    if GetQuestGreenRange then
        local ok, range = pcall(GetQuestGreenRange)
        if ok and type(range) == "number" then return level - range - 1 end
    end
    -- the game's own steps for creatures, which quests follow closely
    if level <= 5 then return 0 end
    if level <= 39 then return level - math.floor(level / 10) - 5 end
    return level - math.floor(level / 5) - 1
end

local function Failed(id)
    return C_QuestLog and C_QuestLog.IsFailed and C_QuestLog.IsFailed(id) and true or false
end

-- The quests in the log: { count, most, list = { { id, title, level, why } ... } } with the ones that can go.
function M.Quests()
    local log = C_QuestLog
    local out = { count = 0, list = {} }
    out.most = log and log.GetMaxNumQuestsCanAccept and log.GetMaxNumQuestsCanAccept() or 25
    if not (log and log.GetNumQuestLogEntries and log.GetInfo) then return out end
    local grey = M.GreyAt(ns.Level())
    for i = 1, log.GetNumQuestLogEntries() or 0 do
        local info = log.GetInfo(i)
        if info and not info.isHeader and info.questID and not info.isHidden then
            out.count = out.count + 1
            local done = log.IsComplete and log.IsComplete(info.questID)
            local why = Failed(info.questID) and "failed"
                or (not done and type(info.level) == "number" and info.level > 0 and info.level <= grey and "grey") or nil
            if why then
                out.list[#out.list + 1] = { id = info.questID, title = info.title or ("Quest " .. info.questID), level = info.level, why = why }
            end
        end
    end
    table.sort(out.list, function(a, b) return (a.level or 0) < (b.level or 0) end)
    return out
end

local function Abandon(id)
    local log = C_QuestLog
    if not (log and log.SetSelectedQuest and log.SetAbandonQuest and log.AbandonQuest) then return end
    local previous = log.GetSelectedQuest and log.GetSelectedQuest()
    log.SetSelectedQuest(id)
    log.SetAbandonQuest()
    log.AbandonQuest()
    if previous and previous ~= id then log.SetSelectedQuest(previous) end
end

---------------------------------------------------------------------------
-- Items
---------------------------------------------------------------------------

local QUEST_CLASS = 12 -- Enum.ItemClass.Questitem

local function Done(questID)
    return C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(questID) or false
end

-- Quest items in the bags that nothing needs: { { bag, slot, id, name, count } ... }
function M.Items()
    local out = {}
    local c = C_Container
    if not (c and c.GetContainerNumSlots and c.GetContainerItemInfo and C_Item and C_Item.GetItemInfoInstant) then return out end
    local wants = ns.modules.questitems
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, c.GetContainerNumSlots(bag) or 0 do
            local info = c.GetContainerItemInfo(bag, slot)
            local id = info and info.itemID
            if id then
                local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(id)
                if classID == QUEST_CLASS then
                    local name = ns.ItemInfo(id)
                    local starts
                    if c.GetContainerItemQuestInfo then
                        local q = c.GetContainerItemQuestInfo(bag, slot)
                        -- an item that starts a quest you can still take is no leftover
                        starts = type(q) == "table" and q.questID and not q.isActive and not Done(q.questID)
                    end
                    local needed = type(name) == "string" and wants and wants.For and wants:For(name)
                    -- with the Quest items module off, nothing tells which quest wants an item: list nothing
                    if type(name) == "string" and wants and wants.enabled and not needed and not starts then
                        out[#out + 1] = { bag = bag, slot = slot, id = id, name = name, count = info.stackCount or 1 }
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

local function Destroy(item)
    local c = C_Container
    if InCombatLockdown and InCombatLockdown() then
        ns.Print("not in a fight: try again after it.")
        return
    end
    if not (c and c.PickupContainerItem and DeleteCursorItem) then return end
    local now = c.GetContainerItemInfo(item.bag, item.slot)
    if not now or now.itemID ~= item.id then
        ns.Print(item.name .. " has moved: look at the list again.")
        return
    end
    if ClearCursor then ClearCursor() end
    c.PickupContainerItem(item.bag, item.slot)
    DeleteCursorItem()
    ns.Print(item.name .. " destroyed.")
end

---------------------------------------------------------------------------
-- The question
---------------------------------------------------------------------------

local function Ask(text, yes)
    if not (StaticPopupDialogs and StaticPopup_Show) then return end
    StaticPopupDialogs.ZODUI_CLEANUP = StaticPopupDialogs.ZODUI_CLEANUP or {
        button1 = YES or "Yes", button2 = NO or "No", timeout = 0, whileDead = true, hideOnEscape = true,
        OnAccept = function(_, asked)
            local fn = M.pending
            if not fn or (asked and asked ~= fn) then return end
            M.pending = nil
            fn()
        end,
        -- A second question takes the place of the first, and the game then cancels the first: that is not a No to the second.
        OnCancel = function(_, asked) if not asked or asked == M.pending then M.pending = nil end end,
    }
    StaticPopupDialogs.ZODUI_CLEANUP.text = text
    M.pending = yes
    StaticPopup_Show("ZODUI_CLEANUP", nil, nil, yes)
end

function M:Pick(row)
    if type(row) ~= "table" then return end
    if row.quest then
        Ask("Give up " .. row.quest.title .. "?", function() Abandon(row.quest.id) ns.Refresh() end)
    elseif row.item then
        Ask("Destroy " .. row.item.name .. (row.item.count > 1 and (" x" .. row.item.count) or "") .. "? It can't be undone.",
            function() Destroy(row.item) ns.Refresh() end)
    end
end

---------------------------------------------------------------------------
-- The log nearly full
---------------------------------------------------------------------------

local warnedFull

local function CheckFull()
    if not M.db.full then return end
    local q = M.Quests()
    local free = q.most - q.count
    local near = free <= M.db.fullAt
    if near and not warnedFull then
        local spare = #q.list > 0 and (" " .. #q.list .. (#q.list == 1 and " quest" or " quests") .. " could go: /zod cleanup.") or ""
        ns.Alert("Quest log " .. q.count .. " of " .. q.most .. "." .. spare,
            #q.list > 0 and { hint = "Click: show them.", click = function() ns.Show("cleanup") end } or nil)
    end
    if near then warnedFull = true elseif free >= M.db.fullAt + 2 then warnedFull = false end
end

function M:OnEnable()
    local q = M.Quests()
    warnedFull = q.most - q.count <= self.db.fullAt -- full at login is not news
end

M:On("QUEST_ACCEPTED", function() ns.After(0.5, CheckFull) end)
M:On("QUEST_REMOVED", function() ns.After(0.5, CheckFull) end)

function M:Hints(add)
    local items = M.Items()
    if #items > 0 then add(#items .. (#items == 1 and " quest item no quest needs" or " quest items no quest needs"), 30, "cleanup") end
end

function M:Slash() ns.Show("cleanup") end

ns.AddPage({
    key = "cleanup", title = "Quest cleanup", order = 13.5, group = "This character", module = "cleanup",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.OffNote(f, M)
        page.sum = T.Text(f, "GameFontHighlightSmall", T.DIM)
        page.sum:SetPoint("TOPLEFT", 0, -4)
        local h = math.floor((ns.PAGE_H - 60) / 2)
        page.quests = T.Table(f, { { "Quest", w - 200 }, { "Level", 60, "RIGHT" }, { "Why", 140, "RIGHT" } }, w, h)
        page.quests:SetPoint("TOPLEFT", 0, -26)
        page.quests.onClick = function(row) M:Pick(row) end
        page.items = T.Table(f, { { "Quest item", w - 80 }, { "Count", 80, "RIGHT" } }, w, h)
        page.items:SetPoint("TOPLEFT", 0, -26 - h - 12)
        page.items.onClick = function(row) M:Pick(row) end
    end,
    Refresh = function(page)
        local on = M.enabled
        page.off:SetShown(not on)
        page.sum:SetShown(on)
        page.quests:SetShown(on)
        page.items:SetShown(on)
        if not on then return end
        local q, items = M.Quests(), M.Items()
        local rows = {}
        for _, e in ipairs(q.list) do
            rows[#rows + 1] = { e.title, e.level or "?", e.why == "failed" and "Failed" or "Grey: little XP", data = { quest = e } }
        end
        page.quests:SetRows(rows, "No grey or failed quests in your log.")
        local irows = {}
        for _, e in ipairs(items) do irows[#irows + 1] = { e.name, e.count, data = { item = e } } end
        page.items:SetRows(irows, "No quest items left over.")
        page.sum:SetText("Quest log " .. q.count .. " of " .. q.most .. ". Click a quest to give it up, an item to destroy it; each asks first.")
    end,
})
