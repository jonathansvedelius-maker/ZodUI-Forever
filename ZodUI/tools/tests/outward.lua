-- What others see or can do to you: how much ZodUI says in your name, and how much it takes from someone else.

local EPIC = "|cffa335ee|Hitem:%d::::::::60:::::|h[Sword %d]|h|r"

---------------------------------------------------------------------------
-- Guild chat: a minute between lines, and at most six an hour
do
    login().modules.shout.db.quality = 4 -- off on a new install, until chosen on the Welcome page
    W.guild = true
    for i = 1, 12 do
        fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC:format(30000 + i, i) .. ".", "", "", "", "Zod")
        pump(120, 1)
    end
    same(called("SendChatMessage", 2, "GUILD"), 6, "loot shout: lines in guild chat in under an hour")
    pump(3600, 5)
    quiet()
    fire("CHAT_MSG_LOOT", "You receive loot: " .. EPIC:format(30012, 12) .. ".", "", "", "", "Zod")
    pump(5)
    same(called("SendChatMessage", 2, "GUILD"), 1, "loot shout: an item the limit stopped is said when it drops again")
end

---------------------------------------------------------------------------
-- The guild network: a sender who will not stop, and a message the game would refuse
do
    local ns = login()
    W.guild = true
    local n = 0
    ns.Bus.Listen("Z", function() n = n + 1 end)
    for i = 1, 100 do fire("CHAT_MSG_ADDON", "ZodUI", "1~Z~" .. i, "GUILD", "Bob-Forever", "Zod", 0, 0, "", 0) end
    same(n, 30, "network: messages taken from one sender in a minute")
    fire("CHAT_MSG_ADDON", "ZodUI", "1~Z~1", "GUILD", "Ann-Forever", "Zod", 0, 0, "", 0)
    same(n, 31, "network: another sender is still heard")
    local long = ("x"):rep(80)
    check(ns.Bus.Send("Z", { long, long }) == true, "network: two full fields go")
    check(ns.Bus.Send("Z", { long, long, long, long }) == false, "network: more than 255 characters are not sent")
    pump(30)
    for _, c in ipairs(W.calls) do
        if c[1] == "SendAddonMessage" then check(#c[2] <= 255, "network: a message of " .. #c[2] .. " characters") end
    end
end

---------------------------------------------------------------------------
-- Loans: what a guild member can put on your list
do
    local ns = login()
    W.guild = true
    W.roster = { { "Bob-Forever", true }, { "Ann-Forever", true } }
    fire("GUILD_ROSTER_UPDATE")
    local function hear(text, from) fire("CHAT_MSG_ADDON", "ZodUILoans", text, "WHISPER", from .. "-Forever", "Zod", 0, 0, "", 0) end
    local function list() return ns.chardb.loans and ns.chardb.loans.list or {} end
    hear("1~A~Bob:1~L~" .. (1000001 * 10000) .. "~" .. W.clock .. "~", "Bob")
    same(#list(), 0, "loans: one above the largest amount is not taken")
    hear("1~A~Bob:2~L~50000~" .. W.clock .. "~", "Bob")
    same(#list(), 1, "loans: an ordinary one is")
    for _ = 1, 30 do hear("1~N~Bob:99", "Bob") end
    hear("1~A~Bob:3~L~50000~" .. W.clock .. "~", "Bob")
    same(#list(), 1, "loans: after too many messages in a minute the rest are not read")
    hear("1~A~Ann:1~L~50000~" .. W.clock .. "~", "Ann")
    same(#list(), 2, "loans: another member's still is")
end

---------------------------------------------------------------------------
-- Invites: from friends and guild members, not from strangers
do
    local ns = login()
    ns.modules.social:Enable()
    ns.modules.social.db.invites = true
    local guild, account = IsGuildMember, C_BattleNet
    IsGuildMember = function(guid) return guid == "Player-guild" end
    fire("PARTY_INVITE_REQUEST", "Stranger", false, false, false, false, false, "Player-stranger")
    same(called("AcceptGroup"), 0, "invites: a stranger's is left for you")
    fire("PARTY_INVITE_REQUEST", "Mate", false, false, false, false, false, "Player-guild")
    same(called("AcceptGroup"), 1, "invites: a guild member's is taken")
    IsGuildMember, C_BattleNet = guild, account
end

---------------------------------------------------------------------------
-- A result that comes a few seconds after a roll's time still finds its card
do
    local ns = login()
    local item = "|cff0070dd|Hitem:2000::::::::|h[Staff of Westfall]|h|r"
    W.rolls[7] = { link = item, icon = 1, name = "Staff of Westfall", count = 1, quality = 3, canNeed = true, canGreed = true, left = 20000 }
    fire("START_LOOT_ROLL", 7, 20000)
    pump(20)
    W.rolls[7] = nil
    pump(10)
    fire("CHAT_MSG_LOOT", LOOT_ROLL_WON:format("Bob", item), "", "", "", "Zod")
    same(ns.db.rolls and ns.db.rolls[1] and ns.db.rolls[1].winner, "Bob", "loot rolls: a winner told ten seconds late")
end

done("outward")
