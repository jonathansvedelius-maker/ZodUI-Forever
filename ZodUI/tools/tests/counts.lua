-- The numbers ZodUI works out: XP over a level-up, rested XP, weeks, milestones, totals.

local function XP(xp, max)
    W.xp, W.xpMax = xp, max or W.xpMax
    fire("PLAYER_XP_UPDATE")
end

---------------------------------------------------------------------------
-- One gain that ends a level is the rest of the old level and the start of the new, wherever it is counted
do
    local ns = login()
    W.instance = { "Shadowfang Keep", "party" }
    fire("ZONE_CHANGED_NEW_AREA")
    XP(19500)
    XP(700, 21000) -- 500 to the end of 24, 700 into 25
    local want = 15500 + 1200
    same(ns.chardb.session.xp, want, "session: XP over a level-up")
    same(ns.chardb.history.days[day(0)].xp, want, "history: XP over a level-up")
    same(ns.chardb.runs.current.xp, want, "dungeon run: XP over a level-up")
    same(ns.chardb.coach.zones[W.zone].xp, want, "coach: XP over a level-up")
end

---------------------------------------------------------------------------
-- Rested XP of a character left behind: 5 % of a level in eight hours at an inn, a quarter of that outside
do
    local seen = W.clock - 16 * 3600
    local ns = login({ db = { chars = {
        ["Inn-Forever"] = { name = "Inn", class = "MAGE", level = 30, xpMax = 10000, rested = 0, resting = true, seen = seen },
        ["Road-Forever"] = { name = "Road", class = "MAGE", level = 30, xpMax = 10000, rested = 0, resting = false, seen = seen },
    } } })
    local A, C = ns.modules.alts, ns.modules.coach
    local function near(a, b) return a and math.abs(a - b) < 0.0005 end
    local inn, road = ns.db.chars["Inn-Forever"], ns.db.chars["Road-Forever"]
    check(near(A:Rested(inn), 0.1), "characters: 16 hours at an inn is 10 %: " .. tostring(A:Rested(inn)))
    check(near(A:Rested(road), 0.025), "characters: 16 hours outside is 2.5 %: " .. tostring(A:Rested(road)))
    check(math.abs(A:FullIn(inn) / 3600 - 224) < 0.1, "characters: full after 224 hours more at the inn: " .. A:FullIn(inn) / 3600)
    check(math.abs(A:FullIn(road) / 3600 - 944) < 0.1, "characters: full after 944 hours more outside: " .. A:FullIn(road) / 3600)
    for _, r in ipairs(C:Rested()) do
        if r.name == "Inn" then check(near(r.levels, 0.1), "coach: the same at the inn: " .. r.levels) end
        if r.name == "Road" then check(near(r.levels, 0.025), "coach: the same outside: " .. r.levels) end
    end
end

---------------------------------------------------------------------------
-- A session goes on after ten minutes away at most
do
    local function after(minutes)
        local ns = login({ chardb = { session = { start = W.clock - 7200, last = W.clock - minutes * 60, xp = 777, gains = 1, quests = 0,
            questXP = 0, deaths = 0, levels = 0, kills = 0, money = 0 } } })
        return ns.chardb.session.xp
    end
    login() -- W.clock back at the start
    W.clock = W.clock - 15
    same(after(9), 777, "session: nine minutes away goes on")
    login()
    W.clock = W.clock - 15
    same(after(12), 0, "session: twelve minutes away starts a new one")
end

-- Time played counts the ticks, not a computer that slept
do
    local ns = login()
    pump(60, 5)
    local before = ns.chardb.played
    W.clock = W.clock + 8 * 3600
    pump(30, 5)
    check(ns.chardb.played - before < 60, "session: eight hours asleep are not played: " .. ns.chardb.played - before)
end

---------------------------------------------------------------------------
-- Gold: money is a quest's only right after the quest
do
    local ns = login()
    local function earned(source) return ns.db.gold.days[day(0)] and ns.db.gold.days[day(0)].from[source] or 0 end
    fire("QUEST_TURNED_IN", 1, 100, 0)
    pump(1)
    W.money = W.money + 500
    fire("PLAYER_MONEY")
    same(earned("quests"), 500, "gold: money right after a quest is the quest's")
    pump(5)
    W.money = W.money + 300
    fire("PLAYER_MONEY")
    check(earned("quests") == 500 and earned("other") == 300, "gold: money five seconds later is not")
end

---------------------------------------------------------------------------
-- Milestones
do
    local ns = login({ chardb = { deathsFrom = 1, deaths = { { at = 1, level = 23, zone = "" }, { at = 1, level = 5, zone = "" } },
        finds = { { at = 1, id = 1, name = "Green", q = 2 } }, milestones = { level10 = 1, level20 = 2 } } })
    local by = {}
    for _, m in ipairs(ns.modules.milestones.LIST) do by[m.key] = m end
    same(by.alive10.value(), 1, "milestones: levels without dying count from the last death")
    ns.chardb.deaths = {}
    same(by.alive20.value(), 23, "milestones: all levels, when every death is known and there is none")
    ns.modules.deaths:Disable()
    same(by.alive10.value(), 0, "milestones: none while Deaths is off")
    ns.modules.deaths:Enable()
    same(by.alive10.value(), 0, "milestones: and from the level it is switched on again")
    ns = login({ db = { modules = { deaths = { enabled = false } } }, chardb = { levels = { [12] = { at = 1 } } } })
    ns.modules.deaths:Enable()
    same(ns.chardb.deathsFrom, 24, "deaths: off at login, then on: known from now, not from the first level timed")
    same(login().chardb.deathsFrom, 24, "deaths: a character new to ZodUI at 24 is known from there")
    same(login({ chardb = { levels = { [12] = { at = 1 }, [13] = { at = 2 } } } }).chardb.deathsFrom, 11, "deaths: one ZodUI timed from 12, from 11")
    ns = login({ chardb = { finds = { { at = 1, id = 1, name = "Green", q = 2 } }, milestones = { level10 = 1, level20 = 2 } } })
    for _, m in ipairs(ns.modules.milestones.LIST) do by[m.key] = m end
    same(by.blue.value(), 0, "milestones: a green find is not a blue one")
    ns.Show("milestones")
    pump(1)
    local n = 0
    for _ in pairs(ns.chardb.milestones) do n = n + 1 end
    check(n >= 2 and has(n .. " of " .. #ns.modules.milestones.LIST .. " milestones reached"), "milestones: the page counts those reached")
end

---------------------------------------------------------------------------
-- The week: what happened outside it does not count
do
    local function Run(at) return { name = "Deadmines", kind = "party", at = at, took = 1200, xp = 0, gold = 0, deaths = 0, level = 20 } end
    local ns = login()
    local R = ns.modules.recap
    local monday = R.WeekStart()
    same(date("%w %H:%M", monday), "1 00:00", "recap: a week starts on Monday at midnight")
    ns.chardb.runs.list = { Run(monday + 8 * 86400), Run(monday + 100), Run(monday - 100) }
    ns.chardb.finds = { { at = monday + 50, q = 4, name = "A" }, { at = monday + 60, q = 4, name = "B" }, { at = monday + 70, q = 3, name = "C" },
        { at = monday - 50, q = 4, name = "D" } }
    same(R:Stats(monday, monday + 7 * 86400).runs, 1, "recap: dungeons of the week only")
    local mine = ns.modules.leaderboard:Mine()
    check(mine.purple == 2 and mine.runs == 1, "leaderboard: this week's purple finds and dungeons: " .. mine.purple .. ", " .. mine.runs)
    -- With TZ=Europe/Stockholm the week of 19 October 2026 has 169 hours, that of 23 March 167.
    for _, d in ipairs({ { 10, 19 }, { 3, 23 } }) do
        local first = time({ year = 2026, month = d[1], day = d[2], hour = 0 })
        W.clock = time({ year = 2026, month = d[1], day = d[2] + 9, hour = 12 })
        ns.chardb.runs.list = { Run(first + 60), Run(first - 60), Run(R.WeekStart() - 60), Run(R.WeekStart() + 60) }
        check(R:LastWeek():find(" 2 dungeons", 1, true), "recap: last week from its Monday to its Sunday: " .. R:LastWeek())
        check(R:ThisWeek():find(" 1 dungeon", 1, true), "recap: this week from its Monday")
    end
end

---------------------------------------------------------------------------
-- Kills, quests and the average of a dungeon
do
    local ns = login({ chardb = { runs = { list = {
        { name = "Deadmines", kind = "party", at = W.clock - 9000, took = 1200, xp = 3000, gold = 0, deaths = 1, level = 20 },
        { name = "Deadmines", kind = "party", at = W.clock - 20000, took = 2400, xp = 5000, gold = 0, deaths = 2, level = 20 },
    } } } })
    for _ = 1, 3 do fire("CHAT_MSG_COMBAT_XP_GAIN", "Kobold Miner dies, you gain 45 experience.") end
    check(ns.chardb.kills.today == 3 and ns.chardb.kills.total == 3 and ns.chardb.kills.by["Kobold Miner"].n == 3, "kills: today and in all")
    fire("QUEST_TURNED_IN", 1, 1200, 0)
    fire("QUEST_TURNED_IN", 2, 800, 0)
    slash("questlog")
    check(has("2 quests, 2,000 XP in all. Today: 2, 2,000 XP."), "quests done: the sum over the list")
    ns.modules.runs.db.byDungeon = nil
    slash("runs")
    for _, b in ipairs(W.kinds.Button) do
        if rawget(b, "label") and b:IsVisible() and plain(b.label.text or "") == "By dungeon" then b.scripts.OnClick(b, "LeftButton") break end
    end
    pump(1)
    check(has(ns.Duration(1800)) and has("4,000"), "dungeons: the average time and XP of two runs")
end

done("counts")
