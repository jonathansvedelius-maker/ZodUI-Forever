-- For the files in this folder: each runs in a Lua of its own (run.js), on top of stub.lua, so none depends on what
-- another left behind. login() starts ZodUI afresh, as often as a file likes, with the saved data it is given.
W = World
local start, stubFrames = W.clock, #W.frames
local passed, failed = 0, 0
local chunks

function check(cond, what)
    if cond then passed = passed + 1 return end
    failed = failed + 1
    io.write("  FAIL: " .. what .. "\n")
end

function same(got, want, what)
    check(got == want, what .. ": " .. tostring(got) .. ", expected " .. tostring(want))
end

function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

function fire(event, ...)
    for _, f in ipairs(W.frames) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f, event, ...) end
    end
end

function pump(seconds, step)
    step = step or 0.5
    local from, up = W.clock, W.uptime
    for _ = 1, math.floor(seconds / step + 0.5) do
        W.uptime = W.uptime + step
        W.clock = from + math.floor(W.uptime - up)
        for _, f in ipairs(W.updaters) do
            if f.scripts.OnUpdate and f:IsVisible() then f.scripts.OnUpdate(f, step) end
        end
    end
end

function slash(msg)
    SlashCmdList.ZODUI(msg)
    pump(1)
end

-- Whether `text` stands somewhere on the screen now.
function has(text)
    for _, f in ipairs(W.kinds.FontString) do
        if rawget(f, "text") and f:IsVisible() and plain(f.text):find(text, 1, true) then return true end
    end
    return false
end

function printed(text)
    for _, line in ipairs(W.printed) do
        if plain(line):find(text, 1, true) then return true end
    end
    return false
end

-- How often the game function `name` was called; `at` and `value` count only the calls with that argument.
function called(name, at, value)
    local n = 0
    for _, c in ipairs(W.calls) do
        if c[1] == name and (at == nil or c[at + 1] == value) then n = n + 1 end
    end
    return n
end

function quiet() W.calls, W.printed, W.alerts = {}, {}, {} end

-- Day `n` before the start of the test, as ZodUI writes it.
function day(n) return date("%Y-%m-%d", start - n * 86400) end

-- A login on a new client: saved = { db, chardb } (both may be left out). Returns ZodUI's own table.
function login(saved)
    saved = saved or {}
    for i = #W.frames, stubFrames + 1, -1 do W.frames[i] = nil end
    W.updaters, W.kinds = {}, { FontString = {}, Button = {} }
    W.clock, W.level, W.xp, W.xpMax, W.money, W.instance, W.guild, W.units, W.roster = start, 24, 4000, 20000, 123456, nil, false, {}, {}
    W.combat, W.loaded = false, { ZodUI = true }
    quiet()
    ZodUIDB, ZodUICharDB = saved.db, saved.chardb
    if not chunks then
        chunks = {}
        for i, file in ipairs(ADDON_FILES) do chunks[i] = assert(load(file[2], "@" .. file[1])) end
    end
    local ns = {}
    for _, chunk in ipairs(chunks) do chunk("ZodUI", ns) end
    fire("ADDON_LOADED", "ZodUI")
    ns.db.general.toasts = false
    fire("PLAYER_LOGIN")
    fire("PLAYER_ENTERING_WORLD")
    pump(15)
    world = ns
    return ns
end

-- The last line of every file: what it found, and that ZodUI met no error of its own on the way.
function done(name)
    for _, e in ipairs(world.errors) do check(false, "an error in ZodUI: " .. tostring(e)) end
    for event in pairs(W.unknownEvents) do check(false, "an event the game does not have: " .. event) end
    for _, global in ipairs(W.Misspelt()) do check(false, "a global nobody knows: " .. global) end
    io.write("  " .. name .. ": " .. passed .. " checks passed, " .. failed .. " failed\n")
    if failed > 0 then error("FAILED", 0) end
end
