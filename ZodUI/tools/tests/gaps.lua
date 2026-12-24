-- The gaps of docs/process-analysis, one block each (REQ-nn there): what went wrong without a word, and must not again.
local LINK = "|cff0070dd|Hitem:905::::::::30:::::|h[Shiny Blade]|h|r"
local ITEM = "|c%s|Hitem:%d::::::::30:::::|h[Thing %d]|h|r"

local function said(text)
    local n = 0
    for _, line in ipairs(W.printed) do if plain(line):find(text, 1, true) then n = n + 1 end end
    return n
end
local function loot(id, colour) fire("CHAT_MSG_LOOT", "You receive loot: " .. ITEM:format(colour, id, id) .. ".", "", "", "", "Zod") end
local function at(y, m, d) return os.time({ year = y, month = m, day = d, hour = 12 }) end

---------------------------------------------------------------------------
-- REQ-05: only what was listed is sold
do
    login().modules.vendor.db.sellJunk = true -- off on a new install, until chosen on the Welcome page
    W.bags[0], W.repairCost = {}, 0
    for i = 1, 12 do W.bags[0][i] = { id = 200 + i, quality = 0, count = 1, price = 10 } end
    W.merchant = true
    fire("MERCHANT_SHOW")
    W.bags[0][3] = { id = 777, quality = 4, count = 1, price = 99999 } -- moved into a slot still waiting its turn
    pump(3)
    check(W.bags[0][3] and W.bags[0][3].id == 777, "vendor: an epic moved into a queued slot is not sold")
    check(printed("sold 11 grey items"), "vendor: and the count is of what was sold")
    fire("MERCHANT_CLOSED")
end

---------------------------------------------------------------------------
-- REQ-06: "the guild bank repaired" only when it did
do
    local vendor = login().modules.vendor.db
    vendor.repair, vendor.guildRepair = true, true
    local real = RepairAllItems
    RepairAllItems = function(guild) if not guild then real(guild) end end -- an empty bank
    W.bags[0], W.guild, W.guildRepair, W.guildLimit, W.guildMoney = {}, true, true, -1, 0
    W.canRepair, W.repairCost, W.merchant = true, 5000, true
    local gold = W.money
    fire("MERCHANT_SHOW")
    pump(5)
    check(not printed("the guild bank repaired"), "repair: an empty guild bank did not repair")
    check(W.repairCost == 0 and W.money == gold - 5000, "repair: your own gold did")
    fire("MERCHANT_CLOSED")
    RepairAllItems = real
    quiet()
    W.repairCost, W.guildMoney, gold = 5000, 90000, W.money
    fire("MERCHANT_SHOW")
    pump(5)
    check(printed("the guild bank repaired your gear for 50s") and W.money == gold, "repair: a guild bank with gold pays, and it is said")
    fire("MERCHANT_CLOSED")
    W.merchant, W.canRepair, W.repairCost = false, false, 0
end

---------------------------------------------------------------------------
-- REQ-07: Take all says what it took and what is left
do
    local ns = login()
    W.bags[0] = {}
    W.inbox, W.bagRoom = { { items = 5 } }, 1
    fire("MAIL_SHOW")
    ns.modules.mail:TakeAll()
    pump(4)
    check(printed("took 1 item from the mail. 4 items are left"), "mail: one item of five fits, four are left")
    W.inbox, W.bagRoom, W.inboxTotal = { { money = 5 } }, nil, 120
    quiet()
    ns.modules.mail:TakeAll()
    pump(4)
    check(printed("119 more letters wait"), "mail: letters the mailbox does not show yet are told of")
    W.inboxTotal = nil
    W.inbox = { { items = 1 }, { items = 1 }, { items = 1 } }
    quiet()
    ns.modules.mail:TakeAll()
    fire("MAIL_CLOSED")
    pump(4)
    check(printed("took") == false or printed("took 1 item"), "mail: closed halfway, no more is claimed than was seen to leave")
    W.inbox = nil
end

---------------------------------------------------------------------------
-- REQ-08: a weekly to-do stays ticked over New Year, and an old tick is understood
do
    local ns = login()
    local N, real = ns.modules.notes, W.clock
    W.clock = at(2026, 12, 31)
    N:Add("raid consumables", "char", false, true)
    N:Tick(ns.chardb.notes[1], true)
    for _, d in ipairs({ { 2027, 1, 1 }, { 2027, 1, 3 } }) do
        W.clock = at(d[1], d[2], d[3])
        N:Lists()
        check(ns.chardb.notes[1].done, "notes: ticked on Thursday 31 December, still so on " .. d[3] .. " January")
    end
    W.clock = at(2027, 1, 4)
    N:Lists()
    check(not ns.chardb.notes[1].done, "notes: open again on Monday 4 January")
    W.clock = at(2026, 12, 31)
    ns.chardb.notes[1].done, ns.chardb.notes[1].week = true, "2026-52" -- as 0.95 wrote it
    W.clock = at(2027, 1, 2)
    N:Lists()
    check(ns.chardb.notes[1].done, "notes: a tick from 0.95 of this week holds")
    ns.chardb.notes[1].week = "2026-51"
    N:Lists()
    check(not ns.chardb.notes[1].done, "notes: and one of last week does not")
    W.clock = real
    -- With TZ=Europe/Stockholm these are the weeks the clocks change in.
    for _, d in ipairs({ { 2026, 10, 25, "2026-10-19" }, { 2026, 3, 29, "2026-03-23" }, { 2027, 1, 1, "2026-12-28" } }) do
        same(os.date("%Y-%m-%d %H:%M", ns.WeekStart(at(d[1], d[2], d[3]))), d[4] .. " 00:00", "the week starts on Monday at midnight")
    end
end

---------------------------------------------------------------------------
-- REQ-09: the notice for a raid just after midnight, also over the end of a month
do
    login()
    W.monthDays = { [0] = 30, [1] = 31 }
    W.calendarNow = { year = 2026, month = 11, monthDay = 30, hour = 23, minute = 50 }
    W.calendar = { [1] = { [1] = { { eventID = 1, title = "Late raid", calendarType = "GUILD_EVENT", inviteStatus = 3,
        startTime = { year = 2026, month = 12, monthDay = 1, hour = 0, minute = 0 } } } } }
    pump(65, 1)
    same(said("Late raid starts in 10 minutes"), 1, "raids: a notice before midnight, once")
    W.calendar, W.calendarNow, W.monthDays = nil, nil, nil
end

---------------------------------------------------------------------------
-- REQ-11: green finds never push out purple ones; made, bought and mailed things are no finds
do
    local ns = login({ chardb = { finds = {} } })
    for i = 1, 3 do loot(9000 + i, "ffa335ee") end
    for i = 1, 60 do loot(8000 + i, "ff1eff00") end
    local purple, green = 0, 0
    for _, f in ipairs(ns.chardb.finds) do if f.q >= 4 then purple = purple + 1 else green = green + 1 end end
    same(purple, 3, "finds: purple ones after 60 green ones")
    same(green, 50, "finds: green ones kept")
    for i = 1, 210 do loot(20000 + i, "ffa335ee") end
    purple = 0
    for _, f in ipairs(ns.chardb.finds) do if f.q >= 4 then purple = purple + 1 end end
    same(purple, 200, "finds: purple ones have a limit too")
    same(ns.chardb.finds[1].id, 20210, "finds: the newest is first")
    ns.chardb.finds = {}
    local function line(format, id) fire("CHAT_MSG_LOOT", format:format(ITEM:format("ffa335ee", id, id)), "", "", "", "Zod") end
    line("You create: %s.", 1)
    same(#ns.chardb.finds, 0, "finds: something you made is none")
    fire("MAIL_SHOW")
    line("You receive item: %s.", 2)
    fire("MAIL_CLOSED")
    line("You receive item: %s.", 3)
    same(#ns.chardb.finds, 0, "finds: nor is what came by mail")
    pump(5)
    line("You receive item: %s.", 4)
    same(#ns.chardb.finds, 1, "finds: a quest reward is")
end

---------------------------------------------------------------------------
-- REQ-12: a raid whose rolls are gone says so, and keeps what was stored with it
do
    local rolls = {}
    for i = 1, 100 do rolls[i] = { name = "New", winner = "Bob", at = W.clock - i, choice = 1 } end
    local function raid(ago, kept) return { name = "Molten Core", kind = "raid", at = W.clock - ago, took = 7200, with = {}, loot = kept } end
    local ns = login({ db = { rolls = rolls }, chardb = { runs = { list = { raid(90000), raid(190000, { "Old Sword (Ann)" }) } } } })
    local h = ns.modules.raids:History()
    check(h[1].gone and #h[1].loot == 0, "raids: rolls older than the ones kept are said to be gone")
    check(not h[2].gone and h[2].loot[1] == "Old Sword (Ann)", "raids: loot stored with the raid stays")
    slash("raids")
end

---------------------------------------------------------------------------
-- REQ-14, 15: agreed loot rules hold over a /reload in the same group
do
    local info = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(l) return "Blade", l, 4, 30, 25, "Weapon", "Sword", 1, "INVTYPE_WEAPON", 1, 100, 2, 7, 2 end
    local ns = login()
    ns.modules.lootrules.db.boe = "greed"
    W.party, W.units = { Ann = true }, { party1 = "Ann" }
    slash("rules")
    ns = login({ db = ns.db, chardb = ns.chardb })
    W.units = { party1 = "Ann" }
    fire("GROUP_ROSTER_UPDATE")
    ns.modules.rolls:Line(LOOT_ROLL_NEED:format("Ann", LINK))
    same(#(ns.db.lootBreaks or {}), 1, "loot rules: a Need after a /reload is still against them")
    ns.modules.rolls:Disable()
    quiet()
    slash("rules")
    check(printed("a Need against them will not be noticed"), "loot rules: with Loot rolls off, they say that nobody watches")
    ns.modules.rolls:Enable()
    ns = login({ db = ns.db, chardb = ns.chardb })
    W.party, W.units = { Eve = true }, { party1 = "Eve" }
    fire("GROUP_ROSTER_UPDATE")
    ns.modules.rolls:Line(LOOT_ROLL_NEED:format("Eve", LINK))
    same(#ns.db.lootBreaks, 1, "loot rules: another group agreed to nothing")
    W.party = {}
    C_Item.GetItemInfo = info
end

---------------------------------------------------------------------------
-- Two of one first name: only the one who broke the rules is named
do
    local info = C_Item.GetItemInfo
    C_Item.GetItemInfo = function(l) return "Blade", l, 4, 30, 25, "Weapon", "Sword", 1, "INVTYPE_WEAPON", 1, 100, 2, 7, 2 end
    local ns = login()
    ns.char.surname = "Shock"
    ns.modules.lootrules.db.boe = "greed"
    W.party, W.units = { ["Ann Moss"] = true }, { party1 = "Ann Moss" }
    slash("rules")
    ns.modules.rolls:Line(LOOT_ROLL_NEED:format("Ann", LINK))
    same(ns.db.lootBreaks[1].key, "Ann-Moss", "loot rules: kept with the surname, which the loot line left out")
    W.units = { party1 = "Ann Reed" }
    check(next(ns.modules.lootrules:Known()) == nil, "loot rules: another Ann is not blamed")
    W.units = { party1 = "Ann Moss" }
    check(ns.modules.lootrules:Known()["Ann Moss"], "loot rules: the same Ann is remembered")
    W.party = {}
    C_Item.GetItemInfo = info
end

---------------------------------------------------------------------------
-- REQ-16: a listing can be taken down after a /reload
do
    local ns = login()
    slash("lfg sfk tank")
    check(ns.chardb.listing, "listings: yours is kept")
    ns = login({ db = ns.db, chardb = ns.chardb })
    slash("lfg stop")
    check(printed("your listing is taken down.") and not ns.chardb.listing, "listings: and taken down after a /reload")
    ns.modules.board:Disable()
    quiet()
    slash("lfg")
    check(printed("The Chat board module is off"), "listings: with the Chat board off, that is what is said")
    ns.chardb.listing = { key = "sfk", at = W.clock - 86400 }
    quiet()
    slash("lfg stop")
    check(printed("you have nothing listed."), "listings: one others no longer see is not yours to stop")
end

---------------------------------------------------------------------------
-- REQ-17: two of the same item up at once
do
    local ns = login()
    local R = ns.modules.rolls
    local function up(id) return { link = LINK, name = "Shiny Blade", quality = 3, canNeed = true, canGreed = true, count = 1, left = 60000 } end
    W.rolls, W.party = { [2] = up(), [3] = up() }, { Ann = true }
    fire("START_LOOT_ROLL", 2, 60000)
    fire("START_LOOT_ROLL", 3, 60000)
    R:Line(LOOT_ROLL_NEED:format("Ann", LINK))
    R:Line(LOOT_ROLL_GREED:format("Ann", LINK))
    R:Line(LOOT_ROLL_WON:format("Ann", LINK))
    R:Line(LOOT_ROLL_WON:format("Ann", LINK))
    local a, b = ns.db.rolls[2], ns.db.rolls[1]
    check(a and b and a.choice == R.NEED and b.choice == R.GREED, "rolls: each of two equal items keeps its own pick")
    W.rolls, W.party = {}, {}
end

---------------------------------------------------------------------------
-- REQ-18: a forgotten character is gone everywhere
do
    local ns = login({ db = {
        chars = { ["Alt-Forever"] = { name = "Alt", realm = "Forever", class = "MAGE", level = 31 } },
        recipeBook = { ["Alt-Forever"] = { name = "Alt", guild = "Guild", known = { [555] = true } } },
        handouts = { { id = 905, link = LINK, to = "Alt", at = W.clock }, { id = 906, link = LINK, to = "Zod", at = W.clock } },
    } })
    ns.ForgetChar(ns.charKey)
    check(ns.db.chars[ns.charKey], "characters: the one you play is not forgotten")
    ns.ForgetChar("Alt-Forever")
    check(not ns.db.chars["Alt-Forever"] and not ns.db.recipeBook["Alt-Forever"], "characters: a forgotten one's recipes go too")
    check(#ns.db.handouts == 1 and ns.db.handouts[1].to == "Zod", "characters: and what was to be mailed to it, no more than that")
end

---------------------------------------------------------------------------
-- REQ-19: an import can be undone
do
    local ns = login()
    local undo, real = nil, ns.Undo
    ns.Undo = function(_, fn) undo = fn end
    local before = ns.Export()
    local on = ns.modules.goals.enabled
    local box = ns.ShareBox("import") or _G.ZodUIShareBox
    box.take("not a settings text")
    check(undo == nil and ns.Export() == before, "import: a text that is none changes nothing")
    box.take("ZOD1;goals.enabled=b" .. (on and 0 or 1) .. ";vendor.sellJunk=b" .. (ns.modules.vendor.db.sellJunk and 0 or 1))
    check(ns.Export() ~= before and undo, "import: settings are taken over, with a way back")
    if undo then undo() end
    check(ns.Export() == before and ns.modules.goals.enabled == on, "import: the way back leads to the settings from before")
    ns.Undo = real
end

---------------------------------------------------------------------------
-- IMP-05: a set that did not go on is not said to be on
do
    local ns = login()
    local real = C_EquipmentSet.UseEquipmentSet
    W.sets = { { name = "Heal" }, { name = "Tank", equipped = true } }
    C_EquipmentSet.UseEquipmentSet = function() return false end
    ns.modules.healer:Wear("Heal")
    pump(5)
    check(printed("Heal is not on, or not all of it."), "healer: a set that stays off is told of")
    C_EquipmentSet.UseEquipmentSet = real
    quiet()
    ns.modules.healer:Wear("Heal")
    pump(5)
    same(#W.printed, 0, "healer: one that goes on needs no word")
    W.sets = nil
end

done("gaps")
