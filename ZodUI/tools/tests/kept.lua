-- What ZodUI keeps, and what it lets go of: the newest stays, the oldest goes, and a login never loses more.
-- A mistake here erases someone's history without a word.

---------------------------------------------------------------------------
-- Gold: the days of the ledger
do
    local days = {}
    for i = 0, 99 do days[day(i)] = { earned = 100 + i, spent = 0 } end
    local ns = login({ db = { gold = { days = days } } })
    local keep = ns.modules.gold.db.keepDays
    local kept = ns.db.gold.days
    check(kept[day(0)] and kept[day(1)] and kept[day(keep - 1)], "gold: today and every day within the days to keep stay")
    check(not kept[day(keep + 1)] and not kept[day(99)], "gold: older days go at login")
    same(kept[day(7)] and kept[day(7)].earned, 107, "gold: a kept day is as it was")
end

---------------------------------------------------------------------------
-- History: 120 days played
do
    local days = {}
    for i = 1, 150 do days[day(i)] = { xp = i, quests = 0, deaths = 0, levels = 0, gold = 0, played = 60 } end
    local ns = login({ chardb = { history = { days = days } } })
    local kept, n = ns.chardb.history.days, 0
    for key in pairs(kept) do if key ~= day(0) then n = n + 1 end end
    same(n, 120, "history: days kept at login")
    check(kept[day(1)] and kept[day(120)] and not kept[day(121)] and not kept[day(150)], "history: the newest stay, the oldest go")
end

---------------------------------------------------------------------------
-- Lists that let go of their oldest entry when they are full
local function Full(n, make)
    local list = {}
    for i = 1, n do list[i] = make(i) end
    return list
end

do
    local allies = {}
    for i = 1, 1000 do allies["Friend" .. i] = { n = 1, dungeon = "Deadmines", at = 1000 + i } end
    allies.Friend1.note = "good tank"
    local ns = login({ db = { allies = allies }, chardb = { runs = { list = Full(200, function(i)
        return { name = "Run " .. i, kind = "party", at = W.clock - i * 5000, took = 600, xp = 0, gold = 0, deaths = 0, level = 20 }
    end) } } })
    W.units = { party1 = "Newcomer" }
    W.instance = { "Shadowfang Keep", "party" }
    fire("ZONE_CHANGED_NEW_AREA")
    pump(120, 5)
    W.instance = nil
    fire("ZONE_CHANGED_NEW_AREA")
    pump(400, 5)
    local list = ns.chardb.runs.list
    same(#list, 200, "dungeon runs: how many are kept")
    same(list[1].name, "Shadowfang Keep", "dungeon runs: the new run is first")
    check(list[2].name == "Run 1" and list[200].name == "Run 199", "dungeon runs: the oldest went")
    check(ns.db.allies.Newcomer, "companions: the new one is remembered")
    check(ns.db.allies.Friend1 and ns.db.allies.Friend1.note == "good tank", "companions: one with your note is never let go")
    check(not ns.db.allies.Friend2 and ns.db.allies.Friend3, "companions: the one you ran with longest ago went")
end

do
    local ns = login({
        db = { rolls = Full(100, function(i) return { at = W.clock - i, link = "", name = "Old " .. i, q = 2, winner = "", wclass = "",
            roll = 0, choice = -1, mine = -1, passed = false, players = {} } end),
            hardcoreDeaths = Full(100, function(i) return { name = "Dead" .. i, at = i } end) },
        chardb = {
            questsDone = Full(500, function(i) return { at = W.clock - i * 60, id = i, name = "Quest " .. i, xp = 0, money = 0, level = 20, zone = "" } end),
            deaths = Full(200, function(i) return { at = W.clock - i * 60, level = 10, zone = "Old " .. i } end),
        },
    })
    local item = "|cff0070dd|Hitem:2000::::::::|h[Staff of Westfall]|h|r"
    fire("CHAT_MSG_LOOT", LOOT_ROLL_NEED:format("Bob", item), "", "", "", "Zod")
    fire("CHAT_MSG_LOOT", LOOT_ROLL_WON:format("Bob", item), "", "", "", "Zod")
    local rolls = ns.db.rolls
    check(#rolls == 100 and rolls[1].name == "Staff of Westfall" and rolls[100].name == "Old 99", "loot rolls: the new one stays, the oldest goes")

    fire("QUEST_TURNED_IN", 9999, 100, 0)
    local quests = ns.chardb.questsDone
    check(#quests == 500 and quests[1].id == 9999 and quests[500].id == 499, "quests done: the new one stays, the oldest goes")

    fire("PLAYER_DEAD")
    pump(2)
    local deaths = ns.chardb.deaths
    check(#deaths == 200 and deaths[1].zone ~= "Old 1" and deaths[2].zone == "Old 1", "deaths: the new one stays, the oldest goes")

    C_GameRules = C_GameRules or {}
    local before = C_GameRules.IsHardcoreActive
    C_GameRules.IsHardcoreActive = function() return true end
    fire("HARDCORE_DEATHS", "Newest")
    C_GameRules.IsHardcoreActive = before
    local hc = ns.db.hardcoreDeaths
    check(#hc == 100 and hc[1].name == "Newest" and hc[100].name == "Dead99", "Hardcore deaths: the new one stays, the oldest goes")
end

---------------------------------------------------------------------------
-- Settings: saved ones stand, new ones get their default, also inside a table
do
    local ns = login({ db = { general = { scale = 80 }, modules = { gold = { keepDays = 90 } } } })
    check(ns.db.general.scale == 80 and ns.modules.gold.db.keepDays == 90, "settings: what was chosen stands")
    check(ns.db.general.toastHold == 5 and ns.modules.gold.db.milestone == 1000000, "settings: one that is new gets its default")
end

do
    local ns = login({ db = { general = { lastVersion = "0.1.0" } } })
    local mine = ns.version
    check(ns.Import("ZOD1;general.lastVersion=s9.9.9;general.seenSetup=b0;general.scale=n90"), "import: a settings text is taken")
    check(ns.db.general.lastVersion == mine and ns.db.general.seenSetup == true, "import: what this computer has seen is not part of it")
    same(ns.db.general.scale, 90, "import: a setting is")
    ns = login({ db = { general = { seenSetup = true, hiddenCards = { Gold = true, Loans = true, ["Pet coach"] = true, Mine = true } } } })
    local hidden = ns.db.general.hiddenCards
    check(hidden.gold and hidden.loans and hidden.pet and hidden.Mine and not hidden.Gold and ns.db.version == 1, "cards hidden by title stay hidden, by key")
    local saved = ns.db
    ns = login({ db = saved, chardb = ns.chardb })
    check(ns.db.general.hiddenCards.gold and ns.db.version == 1, "and at the next login")
    ns.Import("ZOD1;general.scale=n0;general.alpha=n0;general.accent=snonsense;general.toastHold=n1e999")
    check(ns.db.general.scale == 70 and ns.db.general.alpha == 50, "import: a size or opacity stays inside its range")
    check(ns.db.general.accent == "gold" and ns.db.general.toastHold == 5, "import: a choice or number that does not exist is left out")
end

done("what is kept")
