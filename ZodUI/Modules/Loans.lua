local ADDON, ns = ...
local T = ns.T

-- Guild loans: who you lent gold to and who you owe, kept per character. When the other one is in your guild
-- and runs ZodUI too, a loan is said to them in an addon whisper and they agree to it (or not), and paying it back
-- is agreed the same way: the one who lent says when it is paid. What someone else says is only ever a claim
-- until you agree to it, so nobody can put a debt on your list. What still has to be said is kept with the loan and
-- goes out when the other one can hear it; the two questions are asked again at each login until they are answered.
-- After a trade where only gold changed hands
-- with a guild member, a line in chat offers to write it down.

local M = ns:NewModule("loans", {
    title = "Guild loans",
    desc = "Keeps who you lent gold to and who you owe. With guild members who run ZodUI the list is shared: they "
        .. "agree to a loan you write down, and to it being paid back. After a gold trade it offers to write it down.",
    defaults = { enabled = true, share = true, ask = true, trade = true },
    options = {
        { type = "check", key = "share", label = "Share loans with guild members who run ZodUI" },
        { type = "check", key = "ask", label = "A notice when someone writes down a loan with you" },
        { type = "check", key = "trade", label = "After a gold trade with a guild member, offer to write it down" },
        { type = "note", text = "/zod loans lend Bob 5g for the mount, or borrow Bob 50s. Then paid, ok, no or forget "
            .. "and the loan's number.", lines = 2 },
    },
})

local PREFIX = "ZodUILoans"
local MOST_GOLD = 1000000          -- the largest loan, in gold
local MOST_LOANS = 300             -- kept per character
local MOST_CLAIMS = 10             -- loans someone may ask you to agree to at once
local MOST_HEARD = 20              -- messages taken from one sender a minute
local MOST_SENT = 5                -- messages sent per round, under the game's throttle
local NOTE_MOST = 60
local ROSTER_EVERY = 60
local MOST_TOLD = 3                -- times a lender's "it is paid" is said to someone whose version does not confirm it
local MOST_GONE = 50               -- last words about forgotten loans, kept until they are said
local GONE_DAYS = 30
local SAME_LOAN = 86400            -- seconds between two notes of one loan, each by one of the two

if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then C_ChatInfo.RegisterAddonMessagePrefix(PREFIX) end

local function Data()
    local d = ns.chardb.loans
    if not d then
        d = { next = 1, list = {}, v = 2 }
        ns.chardb.loans = d
    end
    return d
end

local function Me() return ns.MyName() or "?" end

-- The other one's name for the screen. Names are kept and compared as ns.PersonKey; loans from 0.95 and older may hold
-- a first name alone.
local function Shown(who) return ns.HasSurnames() and ns.ShortName(who) or who end

-- Text from a note, from you or from someone else: no colour or link codes, no separators, at most NOTE_MOST.
local function CleanNote(s)
    s = tostring(s or ""):gsub("[%c|~]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return s:sub(1, NOTE_MOST)
end

-- Copper from "5g", "5g20s", "5g 20s", "50s", "75c", "2.5" (gold) or "5"; then the words after it (the note).
local function Token(word, first)
    if word:find("^%d+%.?%d*$") then return first and math.floor(tonumber(word) * 10000 + 0.5) or nil end
    local total, pos = 0, 1
    while pos <= #word do
        local num, unit, after = word:match("^(%d+%.?%d*)([gsc])()", pos)
        if not num or (unit ~= "g" and num:find("%.")) then return nil end
        total = total + math.floor(tonumber(num) * (unit == "g" and 10000 or unit == "s" and 100 or 1) + 0.5)
        pos = after
    end
    return total
end

local function ParseMoney(text)
    local words = {}
    for word in tostring(text or ""):gmatch("%S+") do words[#words + 1] = word end
    local copper, used = nil, 0
    for i, word in ipairs(words) do
        local c = Token(word:lower(), i == 1)
        if not c then break end
        copper, used = (copper or 0) + c, i
    end
    return copper, table.concat(words, " ", used + 1)
end
M.ParseMoney = ParseMoney

-- "a~b~~c" -> a, b, "", c
local function Split(text)
    local out = {}
    for field in (text .. "~"):gmatch("([^~]*)~") do out[#out + 1] = field end
    return unpack(out)
end

local function Find(n)
    for i, loan in ipairs(Data().list) do
        if loan.n == n then return loan, i end
    end
end

local roster = {} -- [ns.PersonKey] = { full = the name as the game writes it, online = bool }

local function Member(who) return ns.FindPerson(roster, who) end
local function InGuild(who) return Member(who) ~= nil end

-- Whether `loan` is with `who`, the key of a guild member. An older loan with a first name alone is with the only
-- member who has it, and takes the full name from then on.
local function With(loan, who)
    if ns.PersonKey(loan.who) == who then return true end
    if select(2, Member(loan.who)) ~= who then return false end
    loan.who = who
    return true
end

-- The newest one: a number can come again when someone's saved data was lost.
local function ById(id, who)
    local list = Data().list
    for i = #list, 1, -1 do
        local loan = list[i]
        if (loan.id == id or loan.alias == id) and With(loan, who) then return loan end
    end
end

local function Describe(loan)
    return loan.lent and (Shown(loan.who) .. " owes you " .. ns.Money(loan.amount, true))
        or ("you owe " .. Shown(loan.who) .. " " .. ns.Money(loan.amount, true))
end

---------------------------------------------------------------------------
-- The guild roster: who is a member and who is online
---------------------------------------------------------------------------

local said = {} -- [loan number .. question] = true: asked since they came online

local function ScanRoster()
    local seen = {}
    if IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo then
        for i = 1, GetNumGuildMembers() or 0 do
            local full, _, _, _, _, _, _, _, online = GetGuildRosterInfo(i)
            local key = ns.PersonKey(full)
            if key then seen[key] = { full = full, online = online and true or false } end
        end
    end
    roster = seen
    for _, loan in ipairs(Data().list) do -- asked again when they are back
        if said[loan.n .. "A"] or said[loan.n .. "P"] then
            local member = Member(loan.who)
            if not (member and member.online) then said[loan.n .. "A"], said[loan.n .. "P"] = nil, nil end
        end
    end
end

---------------------------------------------------------------------------
-- Sending: each loan keeps what is still to be said to the other one
---------------------------------------------------------------------------

-- The messages: A a loan is written down, P it is paid back, F it was taken back; Y and N answer, and say what they
-- answer ("YA", "NP"). 0.95 and older leave that out and do not know F.
local function Queue(loan, kind)
    loan.out = loan.out or {}
    for _, k in ipairs(loan.out) do
        if k == kind then return end
    end
    loan.out[#loan.out + 1] = kind
end

local function Unqueue(loan, kind)
    if not loan.out then return end
    for i = #loan.out, 1, -1 do
        if loan.out[i] == kind then table.remove(loan.out, i) end
    end
    if #loan.out == 0 then loan.out = nil end
end

local function Message(loan, kind)
    if kind == "A" then
        return table.concat({ "1", "A", loan.id, loan.lent and "L" or "B", loan.amount, loan.at, loan.note or "" }, "~")
    end
    return "1~" .. kind:sub(1, 1) .. "~" .. loan.id .. (#kind > 1 and ("~" .. kind:sub(2)) or "")
end

-- Something still to be said about a loan that is not on the list (any more), or under the other one's number.
local function LastWord(id, who, kind)
    local d = Data()
    d.gone = d.gone or {}
    for _, g in ipairs(d.gone) do
        if g.id == id and g.who == who and g.kind == kind then return end
    end
    d.gone[#d.gone + 1] = { id = id, who = who, kind = kind, at = time() }
    while #d.gone > MOST_GONE do table.remove(d.gone, 1) end
end

local function Sent(result)
    return result == nil or result == true or result == 0
end

-- A question waits for its answer and is said once while they are online; anything else is done when it is said. A
-- lender's P is no question, but it is confirmed by versions that know how.
local function SaidNow(loan, kind)
    if kind == "A" then
        said[loan.n .. "A"], loan.said = true, true
    elseif kind == "P" then
        said[loan.n .. "P"] = true
        if loan.lent then
            loan.told = (loan.told or 0) + 1
            if loan.told >= MOST_TOLD then Unqueue(loan, "P") end
        end
    else
        Unqueue(loan, kind)
    end
end

local function Flush()
    if not (M.db.share and C_ChatInfo and C_ChatInfo.SendAddonMessage) then return end
    if ns.ChatHeld() then return end
    local budget = MOST_SENT
    local function Say(what, kind, member)
        budget = budget - 1
        return Sent(C_ChatInfo.SendAddonMessage(PREFIX, Message(what, kind), "WHISPER", member.full))
    end
    for _, loan in ipairs(Data().list) do
        local member = loan.out and Member(loan.who)
        if member and member.online then
            local kinds = {}
            for i, k in ipairs(loan.out) do kinds[i] = k end
            for _, kind in ipairs(kinds) do
                if not said[loan.n .. kind] then
                    if budget <= 0 then return end
                    if Say(loan, kind, member) then SaidNow(loan, kind) end
                end
            end
        end
    end
    local gone = Data().gone
    for i = gone and #gone or 0, 1, -1 do
        local g = gone[i]
        local member = Member(g.who)
        if time() - g.at > GONE_DAYS * 86400 then
            table.remove(gone, i)
        elseif member and member.online then
            if budget <= 0 then return end
            if Say(g, g.kind, member) then table.remove(gone, i) end
        end
    end
end

---------------------------------------------------------------------------
-- What you do
---------------------------------------------------------------------------

local function Known(key) return roster[key] ~= nil end

-- How many guild members have this first name.
local function Namesakes(first)
    local n = 0
    for key in pairs(roster) do
        if key == first or key:sub(1, #first + 1) == first .. "-" then n = n + 1 end
    end
    return n
end

-- A name as typed -> how it is kept: a guild member's own, else as typed. nil and what is wrong.
local function Whom(text)
    local who, rest = ns.ReadName(text, Known)
    if who and rest ~= "" then who = ns.ReadName((text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "-")), Known) end
    if not who then return nil, "Type a character's name." end
    if ns.IsMe(who) then return nil, "That is you." end
    local _, key = Member(who)
    if key then return key end
    if Namesakes(who) > 1 then return nil, "More than one in your guild is called " .. who .. ": type the surname too." end
    return who
end

-- Writes down a loan: lent is true when you lent it. Returns the loan, or nil and what is wrong.
function M:Add(lent, who, amount, note)
    local wrong
    who, wrong = Whom(who or "")
    if not who then return nil, wrong end
    if type(amount) ~= "number" or amount < 1 then return nil, "Type an amount, for example 5g or 50s." end
    if amount > MOST_GOLD * 10000 then return nil, "A loan is at most " .. ns.Comma(MOST_GOLD) .. "g." end
    lent, amount = lent and true or false, math.floor(amount)
    local d = Data()
    -- They wrote it down first: that is the same loan, and writing it down too is a yes.
    for _, loan in ipairs(d.list) do
        if loan.claim == "add" and loan.lent == lent and loan.amount == amount and With(loan, who) then
            self:Agree(loan)
            return loan
        end
    end
    if #d.list >= MOST_LOANS then return nil, "There are " .. MOST_LOANS .. " loans already. Forget some paid ones first." end
    local loan = { n = d.next, id = Me() .. ":" .. d.next, who = who, lent = lent, amount = amount,
        note = CleanNote(note), at = time(), mine = true }
    d.next = d.next + 1
    d.list[#d.list + 1] = loan
    Queue(loan, "A")
    Flush()
    ns.Refresh()
    return loan
end

-- Agree to what the other one said: the loan, or that it is paid.
function M:Agree(loan)
    local about = loan.claim == "add" and "A" or "P"
    if loan.claim == "add" then
        loan.claim, loan.agreed = nil, true
    elseif loan.claim == "paid" then
        loan.claim, loan.paid, loan.paidAt = nil, true, time()
    else
        return false, "Loan " .. loan.n .. " has nothing to agree to."
    end
    Queue(loan, "Y" .. about)
    Flush()
    ns.Refresh()
    return true
end

function M:Refuse(loan)
    local about = loan.claim == "add" and "A" or "P"
    if loan.claim == "add" then
        loan.claim, loan.refused = nil, true
    elseif loan.claim == "paid" then
        loan.claim = nil
    else
        return false, "Loan " .. loan.n .. " has nothing to refuse."
    end
    Queue(loan, "N" .. about)
    Flush()
    ns.Refresh()
    return true
end

-- The one who lent it says when it is paid. The one who borrowed asks, once the loan is agreed to and can be shared;
-- else it is only their own list.
function M:Paid(loan)
    if loan.paid then return false, "Loan " .. loan.n .. " is paid already." end
    if loan.claim == "add" or loan.refused then return false, "Loan " .. loan.n .. " was never agreed to." end
    if not loan.lent and loan.agreed and M.db.share and InGuild(loan.who) then
        loan.asked = "paid"
        said[loan.n .. "P"] = nil
        Queue(loan, "P")
    else
        loan.paid, loan.paidAt, loan.asked, loan.claim = true, time(), nil, nil
        Unqueue(loan, "A")
        if loan.lent and (loan.agreed or loan.said) then Queue(loan, "P") end -- they may hold it as open
    end
    Flush()
    ns.Refresh()
    return true
end

-- Takes a loan off your list. The other one is told what they still wait for: an answer that did not go out yet, a no
-- to what they asked, or that a loan they never answered was taken back.
local function Drop(i)
    local loan = table.remove(Data().list, i)
    for _, kind in ipairs(loan.out or {}) do
        if kind ~= "A" and not (kind == "P" and not loan.lent) then LastWord(loan.id, loan.who, kind) end
    end
    if loan.claim == "add" then
        LastWord(loan.id, loan.who, "NA")
    elseif loan.mine and loan.said and not (loan.agreed or loan.refused or loan.paid) then
        LastWord(loan.id, loan.who, "F")
    end
end

function M:Forget(loan)
    local _, i = Find(loan.n)
    if i then Drop(i) end
    Flush()
    ns.Refresh()
end

function M:ForgetPaid()
    local list, n = Data().list, 0
    for i = #list, 1, -1 do
        if list[i].paid or list[i].refused then
            Drop(i)
            n = n + 1
        end
    end
    Flush()
    ns.Refresh()
    return n
end

-- The state of a loan in a few words.
local function State(loan)
    if loan.paid then return T.Paint("Paid back", T.MUTED) end
    if loan.refused then return T.Paint(loan.mine and (Shown(loan.who) .. " said no") or "You said no", T.MUTED) end
    if loan.claim == "add" then return T.Paint("Asks you to agree", T.GOLD) end
    if loan.claim == "paid" then return T.Paint("Says it is paid", T.GOLD) end
    if loan.asked == "paid" then return "Waiting for " .. Shown(loan.who) end
    if loan.agreed then return T.Paint("Agreed", T.GREEN) end
    if not (M.db.share and InGuild(loan.who)) then return "Only on your list" end
    if not loan.said then return "Not sent yet" end
    return "Waiting for " .. Shown(loan.who)
end

local function PlainState(loan) return (State(loan):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

local function Open(loan) return not (loan.paid or loan.refused or loan.claim == "add") end

-- Owed to you, what you owe, and how many of each.
function M:Totals()
    local owed, owe, nOwed, nOwe, ask = 0, 0, 0, 0, 0
    for _, loan in ipairs(Data().list) do
        if loan.claim then ask = ask + 1 end
        if Open(loan) then
            if loan.lent then owed, nOwed = owed + loan.amount, nOwed + 1 else owe, nOwe = owe + loan.amount, nOwe + 1 end
        end
    end
    return owed, owe, nOwed, nOwe, ask
end

---------------------------------------------------------------------------
-- What the other one says
---------------------------------------------------------------------------

local heard = {} -- [sender] = { minute, count }
local early = {}  -- messages that came before the roster did, read once it is there
local OnMessage   -- below

local function TooMuch(who)
    local minute = math.floor(time() / 60)
    local h = heard[who]
    if not h or h[1] ~= minute then
        h = { minute, 0 }
        heard[who] = h
    end
    h[2] = h[2] + 1
    return h[2] > MOST_HEARD
end

local function Ask(text)
    if M.db.ask then ns.Alert(text) else ns.Print(text) end
end

-- Whether `loan` is what they say now, and not an older one with the same number.
local function SameLoan(loan, lent, amount, at)
    return loan.lent == lent and loan.amount == amount and math.abs((loan.at or 0) - at) < SAME_LOAN
end

local function OnAdd(who, id, dir, amount, at, note)
    if id:match("^(.-):%d+$") ~= who:match("^[^-]+") then return end -- only the one who wrote a loan down can say it
    amount, at = tonumber(amount), tonumber(at)
    if dir ~= "L" and dir ~= "B" or not amount or amount < 1 or amount > MOST_GOLD * 10000 or amount % 1 ~= 0 or not at then return end
    local lent = dir == "B"
    at = math.min(at, time())
    local d, claims, own = Data(), 0, nil
    for _, l in ipairs(d.list) do
        if With(l, who) then
            if l.claim then claims = claims + 1 end
            if SameLoan(l, lent, amount, at) then
                if l.alias == id then
                    LastWord(id, who, "YA")
                    return
                elseif l.id == id and not l.mine then -- said again: answer again, they may have missed it
                    if l.agreed then
                        Queue(l, "YA")
                        if l.paid and l.lent then l.told = nil Queue(l, "P") end
                    elseif l.refused then
                        Queue(l, "NA")
                    end
                    return
                elseif l.mine and not (l.agreed or l.refused or l.paid) then
                    own = own or l
                end
            end
        end
    end
    if own then -- both wrote it down before either heard of the other's: one loan
        own.agreed, own.alias = true, id
        Unqueue(own, "A")
        LastWord(id, who, "YA")
        ns.Print(Shown(who) .. " wrote it down too, so it is agreed: " .. Describe(own) .. ".")
        ns.Refresh()
        return
    end
    if claims >= MOST_CLAIMS or #d.list >= MOST_LOANS then return end
    local loan = { n = d.next, id = id, who = who, lent = lent, amount = amount, note = CleanNote(note), at = at, claim = "add" }
    d.next = d.next + 1
    d.list[#d.list + 1] = loan
    Ask(Shown(who) .. " wrote down that " .. Describe(loan) .. (loan.note ~= "" and (" (" .. loan.note .. ")") or "")
        .. ". /zod loans ok " .. loan.n .. " agrees, /zod loans no " .. loan.n .. " refuses.")
    ns.Refresh()
end

-- They agree to the loan (`about` "A") or to it being paid ("P"); nil from an older version: to what is open.
local function OnYes(loan, about)
    if about ~= "P" and loan.mine and not loan.agreed and (about or not loan.refused) then
        loan.agreed, loan.refused = true, nil -- a yes after a no: they thought better of it
        Unqueue(loan, "A")
        if loan.paid and loan.lent then -- closed before they answered
            loan.told = nil
            Queue(loan, "P")
        elseif loan.paid then -- you closed it on your own list only: now the one who lent can say
            loan.paid, loan.paidAt, loan.asked = nil, nil, "paid"
            Queue(loan, "P")
        end
        ns.Print(Shown(loan.who) .. " agrees: " .. Describe(loan) .. ".")
    elseif about ~= "A" and loan.asked == "paid" then
        loan.asked, loan.paid, loan.paidAt = nil, true, time()
        Unqueue(loan, "P")
        ns.Print(Shown(loan.who) .. " agrees you paid back the " .. ns.Money(loan.amount, true) .. ".")
    elseif about == "P" and loan.lent and loan.paid then
        Unqueue(loan, "P") -- they know
    end
end

local function OnNo(loan, about)
    if about ~= "P" and loan.mine and not loan.agreed and not loan.refused and not loan.paid then
        loan.refused = true
        Unqueue(loan, "A")
        ns.Print(Shown(loan.who) .. " says no to the loan: " .. Describe(loan) .. ".")
    elseif about ~= "A" and loan.asked == "paid" then
        loan.asked = nil
        Unqueue(loan, "P")
        ns.Print(Shown(loan.who) .. " says the " .. ns.Money(loan.amount, true) .. " is not paid back yet.")
    end
end

local function OnPaid(loan)
    if not loan.lent then -- the one who lent says it is paid: it is, answered or not
        if not loan.paid and not loan.refused then
            loan.claim, loan.agreed, loan.asked, loan.paid, loan.paidAt = nil, true, nil, true, time()
            Unqueue(loan, "A")
            Unqueue(loan, "P")
            ns.Print(Shown(loan.who) .. " says the " .. ns.Money(loan.amount, true) .. " you owed is paid back.")
        end
        Queue(loan, "YP")
    elseif loan.paid then
        Queue(loan, "YP")
    elseif loan.claim ~= "add" and not loan.refused then
        if not loan.agreed then -- they can only pay back what they agreed to: that answer was lost
            loan.agreed = true
            Unqueue(loan, "A")
        end
        if loan.claim == "paid" then return end -- asked again: you were told
        loan.claim = "paid"
        Ask(Shown(loan.who) .. " says they paid back the " .. ns.Money(loan.amount, true) .. ". /zod loans ok " .. loan.n
            .. " agrees, /zod loans no " .. loan.n .. " says it is not.")
    end
end

-- They no longer have the loan on their list.
local function OnForgotten(loan)
    if loan.claim == "add" then
        local _, i = Find(loan.n)
        table.remove(Data().list, i)
        ns.Print(Shown(loan.who) .. " took back what they wrote down: " .. Describe(loan) .. ".")
    elseif loan.asked == "paid" then
        loan.asked, loan.paid, loan.paidAt = nil, true, time()
        Unqueue(loan, "P")
        ns.Print(Shown(loan.who) .. " no longer has the " .. ns.Money(loan.amount, true) .. " you owed on their list: paid back.")
    elseif loan.agreed and not loan.paid and not loan.alone then
        loan.alone = true
        ns.Print(Shown(loan.who) .. " no longer has it on their list, it stays on yours: " .. Describe(loan) .. ".")
    end
end

local function OnAnswer(who, kind, id, about)
    local loan = ById(id, who)
    if not loan then
        if kind == "P" or kind == "Y" and about ~= "P" then LastWord(id, who, "F") end -- you forgot it: they need not wait
        return
    end
    if kind == "Y" then OnYes(loan, about)
    elseif kind == "N" then OnNo(loan, about)
    elseif kind == "P" then OnPaid(loan)
    else OnForgotten(loan) end
    ns.Refresh()
end

function OnMessage(text, sender)
    if type(text) ~= "string" or #text > 255 then return end
    local who = ns.PersonKey(sender)
    if not who or ns.IsMe(sender) then return end
    if next(roster) == nil then -- the roster is not in yet: keep a few to read when it is
        if #early < MOST_HEARD then early[#early + 1] = { text, sender } end
        return
    end
    local _, key = Member(who)
    if not key or TooMuch(key) then return end
    who = key
    local version, kind, id, a, b, c, note = Split(text)
    if version ~= "1" or type(id) ~= "string" or #id > 64 or not id:find("^[^:~]+:%d+$") then return end
    if kind == "A" then
        OnAdd(who, id, a, b, c, note)
    elseif kind == "Y" or kind == "N" or kind == "P" or kind == "F" then
        OnAnswer(who, kind, id, (a == "A" or a == "P") and a or nil)
    end
    Flush()
end

M:On("CHAT_MSG_ADDON", function(self, _, prefix, text, channel, sender)
    if prefix ~= PREFIX or channel ~= "WHISPER" or not self.db.share then return end
    if issecretvalue and (issecretvalue(text) or issecretvalue(sender)) then return end
    OnMessage(text, sender)
end)

M:On("GUILD_ROSTER_UPDATE", function()
    ScanRoster()
    if next(roster) ~= nil and #early > 0 then
        local waiting = early
        early = {}
        for _, m in ipairs(waiting) do OnMessage(m[1], m[2]) end
    end
    Flush()
    ns.Refresh()
end)
M:On("PLAYER_REGEN_ENABLED", function() Flush() end)

local function AskRoster()
    if IsInGuild and IsInGuild() and C_GuildInfo and C_GuildInfo.GuildRoster then C_GuildInfo.GuildRoster() end
end
ns.Every(ROSTER_EVERY, AskRoster, M)

-- Loans from 0.95 and older: what was never said because the other one could not be reached then.
local function Mend()
    local d = Data()
    if d.v then return end
    d.v = 2
    for _, loan in ipairs(d.list) do
        if loan.mine and not (loan.agreed or loan.refused or loan.paid) then
            for _, k in ipairs(loan.out or {}) do
                if k == "A" then loan.said = true end
            end
            Queue(loan, "A")
        end
        if loan.asked == "paid" then Queue(loan, "P") end
        if loan.paid and loan.claim then loan.claim = nil end
    end
end

function M:OnOption(key)
    if key == "share" then Flush() end
end

function M:OnEnable()
    Mend()
    ScanRoster()
    AskRoster()
end

---------------------------------------------------------------------------
-- Trades: a gold-only trade with a guild member offers to write it down
---------------------------------------------------------------------------

local trade -- what the open trade holds once someone accepted

local function TradeHasItems()
    for i = 1, 7 do
        if (GetTradePlayerItemLink and GetTradePlayerItemLink(i)) or (GetTradeTargetItemLink and GetTradeTargetItemLink(i)) then return true end
    end
    return false
end

M:On("TRADE_SHOW", function() trade = { who = ns.UnitKey("NPC") } end)

M:On("TRADE_ACCEPT_UPDATE", function()
    if not trade then return end
    trade.gave = tonumber(GetPlayerTradeMoney and GetPlayerTradeMoney()) or 0
    trade.got = tonumber(GetTargetTradeMoney and GetTargetTradeMoney()) or 0
    trade.items = TradeHasItems()
    trade.before = GetMoney()
end)

local function OpenWith(who, lent, amount)
    for _, loan in ipairs(Data().list) do
        if loan.lent == lent and loan.amount == amount and Open(loan) and loan.asked ~= "paid" and With(loan, who) then return loan end
    end
end

local function TradeDone(t)
    if not (M.enabled and M.db.trade) or t.items or not t.before or not t.who then return end
    local _, who = Member(t.who)
    if not who then return end
    local name = Shown(who)
    local moved = t.got - t.gave
    if moved == 0 or GetMoney() - t.before ~= moved then return end -- cancelled, or both gave gold
    local money = ns.Money(math.abs(moved), true)
    if moved < 0 then
        local loan = OpenWith(who, false, -moved)
        if loan then
            ns.Print("Paying " .. name .. " back? |cffffd100/zod loans paid " .. loan.n .. "|r says so.")
        else
            ns.Print("You gave " .. name .. " " .. money .. ". |cffffd100/zod loans lend " .. who .. " "
                .. ns.PlainMoney(-moved) .. "|r writes it down as a loan.")
        end
    else
        local loan = OpenWith(who, true, moved)
        if loan then
            ns.Print(name .. " paid you back " .. money .. "? |cffffd100/zod loans paid " .. loan.n .. "|r says so.")
        else
            ns.Print(name .. " gave you " .. money .. ". |cffffd100/zod loans borrow " .. who .. " "
                .. ns.PlainMoney(moved) .. "|r writes it down as a loan.")
        end
    end
end

M:On("TRADE_CLOSED", function()
    local t = trade
    trade = nil
    if t then ns.After(1, function() TradeDone(t) end) end -- the gold lands after the window closes
end)

---------------------------------------------------------------------------
-- /zod loans
---------------------------------------------------------------------------

local function Numbered(arg)
    local n = tonumber(arg)
    local loan = n and Find(n)
    if not loan then
        ns.Print("no loan " .. (arg ~= "" and arg or "number") .. ". /zod loans list shows them, with their numbers.")
        return
    end
    return loan
end

function M:Slash(arg)
    local verb, rest = arg:match("^(%S*)%s*(.-)$")
    verb = verb:lower()
    if verb == "" then
        ns.Show("loans")
    elseif verb == "lend" or verb == "borrow" then
        local who, after = ns.ReadName(rest, Known)
        local amount, note = ParseMoney(after or "")
        local loan, said = self:Add(verb == "lend", who, amount, note)
        if not loan then
            ns.Print(said .. " For example /zod loans " .. verb .. " Bob 5g for the mount.")
            return
        end
        ns.Print("loan " .. loan.n .. ": " .. Describe(loan) .. "."
            .. (loan.agreed and (" " .. Shown(loan.who) .. " had written it down already, so it is agreed.")
                or not (M.db.share and InGuild(loan.who)) and ""
                or loan.said and (" Waiting for " .. Shown(loan.who) .. " to agree.")
                or (" " .. Shown(loan.who) .. " is asked when they can be.")))
    elseif verb == "ok" or verb == "no" or verb == "paid" then
        local loan = Numbered(rest)
        if not loan then return end
        local ok, said
        if verb == "ok" then ok, said = self:Agree(loan) elseif verb == "no" then ok, said = self:Refuse(loan) else ok, said = self:Paid(loan) end
        if not ok then ns.Print(said) return end
        if verb == "paid" and loan.asked == "paid" then
            ns.Print("asked " .. Shown(loan.who) .. " to agree that you paid back " .. ns.Money(loan.amount, true) .. ".")
        else
            ns.Print("loan " .. loan.n .. ": " .. PlainState(loan) .. ".")
        end
    elseif verb == "forget" then
        local loan = Numbered(rest)
        if not loan then return end
        local stays = loan.agreed and not loan.paid
        self:Forget(loan)
        ns.Print("forgot loan " .. loan.n .. "." .. (stays and (" " .. Shown(loan.who) .. " still has it.") or ""))
    elseif verb == "list" then
        local list = Data().list
        if #list == 0 then ns.Print("no loans written down.") return end
        local owed, owe = self:Totals()
        ns.Print("owed to you " .. ns.Money(owed, true) .. ", you owe " .. ns.Money(owe, true) .. ":")
        for _, loan in ipairs(list) do
            print("  |cffffd100" .. loan.n .. "|r  " .. Describe(loan) .. (loan.note ~= "" and ("  |cff999999" .. loan.note .. "|r") or "")
                .. "  |cff999999" .. PlainState(loan) .. "|r")
        end
    else
        ns.Print("use /zod loans lend Bob 5g, borrow Bob 5g, list, paid 3, ok 3, no 3 or forget 3.")
    end
end


---------------------------------------------------------------------------
-- Home, hints, search and the page
---------------------------------------------------------------------------

function M:Card()
    local owed, owe, nOwed, nOwe, ask = self:Totals()
    if nOwed + nOwe + ask == 0 then return nil end
    local lines = {}
    if nOwed > 0 then lines[#lines + 1] = { "Owed to you", T.Paint(ns.Money(owed, true), T.GREEN) .. "  |cff999999" .. nOwed .. "|r" } end
    if nOwe > 0 then lines[#lines + 1] = { "You owe", T.Paint(ns.Money(owe, true), T.RED) .. "  |cff999999" .. nOwe .. "|r" } end
    if ask > 0 then lines[#lines + 1] = { "To answer", T.Paint(ask .. (ask == 1 and " loan" or " loans"), T.GOLD) } end
    return { title = "Guild loans", lines = lines, button = { "All", function() ns.Show("loans") end } }
end

function M:Hints(add)
    for _, loan in ipairs(Data().list) do
        if loan.claim then add(Shown(loan.who) .. (loan.claim == "add" and " asks you to agree to a loan" or " says a loan is paid back"), 40, "loans") end
    end
end

function M:Find(part, add, has)
    for _, loan in ipairs(Data().list) do
        if has(loan.who) or (loan.note ~= "" and has(loan.note)) then add("Loan", Shown(loan.who), Describe(loan), "loans") end
    end
end

local message = ""

ns.AddPage({
    key = "loans", title = "Guild loans", order = 44, group = "Planning", module = "loans",
    Build = function(page, f)
        local w = ns.PAGE_W
        page.off = T.OffNote(f, M)
        local body = CreateFrame("Frame", nil, f)
        body:SetAllPoints(f)
        page.body = body

        page.who = T.Edit(body, 140, 24)
        page.who:SetPoint("TOPLEFT", 0, 0)
        page.who.edit:SetMaxLetters(48)
        page.amount = T.Edit(body, 100, 24)
        page.amount:SetPoint("TOPLEFT", 146, 0)
        page.amount.edit:SetMaxLetters(20)
        page.note = T.Edit(body, 220, 24)
        page.note:SetPoint("TOPLEFT", 252, 0)
        page.note.edit:SetMaxLetters(NOTE_MOST)
        T.Placeholder(page.who, "Who")
        T.Placeholder(page.amount, "5g 20s")
        T.Placeholder(page.note, "A note, if you like")
        T.TabOrder(page.who, page.amount, page.note)
        page.who.edit:SetScript("OnEnterPressed", function() page.amount.edit:SetFocus() end)
        page.amount.edit:SetScript("OnEnterPressed", function() page.note.edit:SetFocus() end)
        page.note.edit:SetScript("OnEnterPressed", function(self)
            self:ClearFocus()
            message = "Not written down yet: click I lent or I borrowed."
            page:Refresh()
        end)
        local function Submit(lent)
            local amount = ParseMoney(page.amount.edit:GetText() or "")
            local loan, said = M:Add(lent, page.who.edit:GetText(), amount, page.note.edit:GetText())
            if loan then
                message = "Loan " .. loan.n .. ": " .. Describe(loan) .. "."
                page.who.edit:SetText("")
                page.amount.edit:SetText("")
                page.note.edit:SetText("")
            else
                message = said
            end
            page:Refresh()
        end
        local lend = T.Button(body, "I lent", 110, function() Submit(true) end)
        lend:SetPoint("TOPLEFT", 478, 0)
        local borrow = T.Button(body, "I borrowed", 110, function() Submit(false) end)
        borrow:SetPoint("TOPLEFT", 594, 0)
        page.said = T.Text(body, "GameFontHighlightSmall", T.DIM)
        page.said:SetPoint("TOPLEFT", 0, -32)
        page.said:SetWidth(w)
        page.said:SetJustifyH("LEFT")

        page.list = T.Table(body, { { "#", 36 }, { "Who", 120 }, { "Amount", 110, "RIGHT" }, { "Note", w - 36 - 120 - 110 - 80 - 160 },
            { "Since", 80, "RIGHT" }, { "State", 160, "RIGHT" } }, w, ns.PAGE_H - 88)
        page.list:SetPoint("TOPLEFT", 0, -54)
        page.list.onClick = function(n)
            page.list.selected = n
            page:Refresh()
        end
        local function Act(fn)
            return function()
                local loan = page.list.selected and Find(page.list.selected)
                if not loan then return end
                local ok, said = fn(M, loan)
                message = (ok == false and said) or ""
                if fn == M.Forget then page.list.selected = nil end
                page:Refresh()
            end
        end
        -- Right-click on a loan: picks it and asks on the button, so a slip of the mouse settles nothing.
        page.list.onRightClick = function(n)
            page.list.selected = n
            message = ""
            page:Refresh()
            T.Disarm(page.acts[1])
            page.acts[1]:GetScript("OnClick")(page.acts[1])
        end
        local x = 0
        page.acts = {}
        for _, spec in ipairs({ { "Paid back", M.Paid }, { "Agree", M.Agree }, { "Refuse", M.Refuse }, { "Forget", M.Forget } }) do
            local b = T.Button(body, spec[1], 90, Act(spec[2]))
            b:SetPoint("BOTTOMLEFT", x, 0)
            if spec[2] == M.Forget or spec[2] == M.Paid then b.confirm = "Sure?" end
            page.acts[#page.acts + 1] = b
            x = x + 96
        end
        page.hint = T.Text(body, "GameFontHighlightSmall", T.MUTED)
        page.hint:SetPoint("BOTTOMLEFT", x + 4, 6)
        page.hint:SetWidth(540 - (x + 4) - 8) -- ends before "Forget the paid ones"
        page.hint:SetWordWrap(false)
        local clear = T.Button(body, "Forget the paid ones", 170, function()
            M:ForgetPaid()
            page.list.selected = nil
            message = ""
            page:Refresh()
        end)
        clear:SetPoint("BOTTOMRIGHT", 0, 0)
        clear.confirm = "Sure? Click again"
    end,
    Refresh = function(page)
        local on = M.enabled
        page.off:SetShown(not on)
        page.body:SetShown(on)
        if not on then return end
        local owed, owe = M:Totals()
        page.said:SetText(message ~= "" and message or ("Owed to you " .. ns.Money(owed, true) .. ", you owe " .. ns.Money(owe, true)
            .. ". A name, an amount (5g, 50s) and a note, then who lent it."))
        local rows = {}
        local list = {}
        for _, loan in ipairs(Data().list) do list[#list + 1] = loan end
        table.sort(list, function(a, b)
            if Open(a) ~= Open(b) then return Open(a) end
            return a.n > b.n
        end)
        for _, loan in ipairs(list) do
            local amount = ns.Money(loan.amount, true)
            if Open(loan) then amount = T.Paint((loan.lent and "+" or "-"), loan.lent and T.GREEN or T.RED) .. amount end
            rows[#rows + 1] = { tostring(loan.n), Shown(loan.who), amount, loan.note or "", ns.WhenCell(loan.at, true), State(loan), data = loan.n }
        end
        page.list:SetRows(rows, "No loans written down yet.")
        page.hint:SetText(page.list.selected and "" or "Click a loan to pick it.")
        for _, b in ipairs(page.acts) do T.Off(b, page.list.selected == nil, "Click a loan in the list first.") end
    end,
})
