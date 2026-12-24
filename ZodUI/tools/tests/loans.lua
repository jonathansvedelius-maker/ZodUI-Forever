-- Guild loans between two players: messages that get lost, cross or come twice, answers that come late, and names.
local ns, list
local function start(saved, roster)
    ns = login(saved)
    W.guild, W.roster = true, roster or { { "Bob-Forever", true } }
    fire("GUILD_ROSTER_UPDATE")
    list = function() return ns.chardb.loans and ns.chardb.loans.list or {} end
end
local function hear(text, from) fire("CHAT_MSG_ADDON", "ZodUILoans", text, "WHISPER", from or "Bob-Forever", "Zod", 0, 0, "", 0) end
local function sent(text, to)
    local n = 0
    for _, c in ipairs(W.calls) do
        if c[1] == "SendAddonMessage" and c[2]:sub(1, #text) == text and (not to or c[4] == to) then n = n + 1 end
    end
    return n
end
local function back() -- Bob goes and comes again
    W.roster[1][2] = false
    fire("GUILD_ROSTER_UPDATE")
    quiet()
    W.roster[1][2] = true
    fire("GUILD_ROSTER_UPDATE")
end

-- REQ-01: a loan written down when it could not be said is said later
start(nil, { { "Ann-Forever", true } })
slash("loans lend Bob 1g")
same(sent("1~A"), 0, "Bob is no member yet: nothing is said")
W.roster = { { "Bob-Forever", true } }
fire("GUILD_ROSTER_UPDATE")
same(sent("1~A~Zod:1~L~10000", "Bob-Forever"), 1, "said when he is")
ns.modules.loans.db.share = false
slash("loans lend Bob 2g")
same(sent("1~A~Zod:2"), 0, "nor with sharing off")
ns.modules.loans.db.share = true
ns.modules.loans:OnOption("share", true)
same(sent("1~A~Zod:2"), 1, "but once it is on again")

-- REQ-02: the borrower's "paid" is asked until it is answered, over a login too
start()
slash("loans borrow Bob 3g")
hear("1~Y~Zod:1~A")
slash("loans paid 1")
same(sent("1~P~Zod:1"), 1, "Bob is asked")
start({ db = ns.db, chardb = ns.chardb })
same(sent("1~P~Zod:1"), 1, "and asked again after a login without an answer")
hear("1~Y~Zod:1~A")
check(list()[1].asked == "paid" and not list()[1].paid, "REQ-03: a late yes to the loan is no yes to it being paid")
hear("1~Y~Zod:1~P")
check(list()[1].paid, "a yes to the payback is")
back()
same(sent("1~"), 0, "and then there is nothing left to say")

-- REQ-04: the lender closes a loan before Bob answered, or after
start()
slash("loans lend Bob 4g")
slash("loans paid 1")
same(sent("1~P~Zod:1"), 1, "Bob is told a loan he never answered is settled")
for _ = 1, 5 do back() end
hear("1~P~Zod:1")
check(sent("1~Y~Zod:1~P") == 1, "asked whether it is paid, the lender who closed it says yes")
quiet()
hear("1~Y~Zod:1~P")
back()
same(sent("1~P"), 0, "once Bob knows, he is not told again")
hear("1~A~Bob:7~L~30000~" .. W.clock .. "~")
hear("1~P~Bob:7")
check(list()[2].paid and not list()[2].claim, "a claim the lender settles is closed on your list too")
same(sent("1~Y~Bob:7~P"), 1, "and he hears that you know")

-- An older version does not confirm: it is told three times, no more
start()
slash("loans lend Bob 1g")
hear("1~Y~Zod:1")
check(list()[1].agreed, "a yes from 0.95 agrees to the loan")
quiet()
slash("loans paid 1")
local told = sent("1~P")
for _ = 1, 6 do back() told = told + sent("1~P") end
same(told, 3, "times an older version is told it is paid")

-- Forgetting
start()
slash("loans lend Bob 5g")
quiet()
slash("loans forget 1")
same(sent("1~F~Zod:1"), 1, "a loan Bob never answered is taken back")
quiet()
hear("1~Y~Zod:1~A")
same(sent("1~F~Zod:1"), 1, "and his late yes hears that it is gone")
hear("1~A~Bob:8~L~10000~" .. W.clock .. "~")
hear("1~F~Bob:8")
check(#list() == 0 and printed("Bob took back what they wrote down"), "what Bob takes back leaves your list, and you are told")
hear("1~A~Bob:9~L~10000~" .. W.clock .. "~")
slash("loans ok " .. list()[1].n)
hear("1~F~Bob:9")
check(#list() == 1 and not list()[1].paid, "but not once you agreed")
quiet()
hear("1~A~Bob:10~B~20000~" .. W.clock .. "~")
slash("loans forget " .. list()[2].n)
same(sent("1~N~Bob:10~A"), 1, "forgetting what Bob asks is a no")

-- Both wrote it down
start()
hear("1~A~Bob:3~L~50000~" .. W.clock .. "~")
slash("loans borrow bob 5g")
check(#list() == 1 and list()[1].agreed and sent("1~Y~Bob:3~A") == 1, "writing down what Bob wrote already agrees to it")
start()
slash("loans borrow bob 5g")
hear("1~A~Bob:3~L~50000~" .. W.clock .. "~")
check(#list() == 1 and list()[1].agreed and list()[1].alias == "Bob:3", "two notes that crossed are one loan")
hear("1~P~Bob:3")
check(list()[1].paid, "known by either number")
start()
slash("loans borrow bob 5g")
hear("1~A~Bob:3~L~60000~" .. W.clock .. "~")
hear("1~A~Bob:4~B~50000~" .. W.clock .. "~")
same(#list(), 3, "another amount or the other way round is another loan")

-- A number that comes again after Bob lost his saved data
start()
hear("1~A~Bob:1~L~10000~" .. (W.clock - 30 * 86400) .. "~")
slash("loans ok 1")
hear("1~A~Bob:1~L~990000~" .. W.clock .. "~")
check(#list() == 2 and list()[2].claim == "add", "a new loan under an old number is asked about, not agreed to")

-- Names
start(nil, { { "Bob Smith", true }, { "Bob Stone", true }, { "Eve Lund", true } })
ns.char.surname = "Shock"
slash("loans lend Bob 1g")
check(#list() == 0 and printed("More than one in your guild is called Bob"), "a first name two members share is not enough")
slash("loans lend bob smith 1g for the mount")
same(sent("1~A~Zod:1~L~10000", "Bob Smith"), 1, "the surname says which, and the whisper goes to the name as the roster has it")
same(list()[1].note, "for the mount", "the note does not keep the surname")
hear("1~Y~Zod:1~A", "Bob-Stone")
check(not list()[1].agreed, "the other Bob cannot answer")
hear("1~Y~Zod:1~A", "Bob-Smith")
check(list()[1].agreed and printed("Bob Smith agrees"), "Bob Smith can, however the game writes the sender")
slash("loans lend eve 2g")
same(list()[2].who, "Eve-Lund", "a first name only one has finds them")
hear("1~A~Zod:9~L~10000~" .. W.clock .. "~", "Zod-Moo")
same(#list(), 2, "your first name with another surname and no member: not read")

-- Loans from 0.95
start({ chardb = { loans = { next = 4, list = {
    { n = 1, id = "Zod:1", who = "Eve", lent = true, amount = 10000, note = "", at = 1000, mine = true },
    { n = 2, id = "Zod:2", who = "Eve", lent = false, amount = 20000, note = "", at = 1000, mine = true, agreed = true, asked = "paid" },
    { n = 3, id = "Eve:3", who = "Eve", lent = true, amount = 30000, note = "", at = 1000, agreed = true, paid = true, paidAt = 2000 },
} } } }, { { "Eve Lund", true } })
same(#list(), 3, "loans from 0.95 are all there")
check(sent("1~A~Zod:1~L~10000~1000", "Eve Lund") == 1 and sent("1~P~Zod:2", "Eve Lund") == 1, "what Eve never answered is asked again")
hear("1~Y~Zod:1", "Eve-Lund")
check(list()[1].agreed and list()[1].who == "Eve-Lund", "her answer is taken, and the loan learns her surname")
slash("loans")
slash("loans list")

done("loans")
