local ADDON, ns = ...

-- /zod load: which addons take longest to load. The timing is done by the small
-- companion addon !!!ZodUILoad (LoadTimer\ in this repo), which the game loads
-- before every other addon; ZodUI itself loads near the end, too late to time the
-- rest. This file only reads what the companion kept in ZodUILoadDB and shows it.

local MOST = 15     -- rows /zod load shows; /zod load all shows every one
local LATE_NAMES = 10

local function Ms(ms)
    if ms >= 1000 then return string.format("%.2f s", ms / 1000) end
    if ms >= 10 then return string.format("%.0f ms", ms) end
    return string.format("%.1f ms", ms)
end

-- The kept loads, newest first, with anything malformed left out.
local function Runs()
    local db = ZodUILoadDB
    if type(db) ~= "table" then return nil end
    local runs = {}
    for _, run in ipairs(type(db.runs) == "table" and db.runs or {}) do
        if type(run) == "table" and type(run.rows) == "table" then runs[#runs + 1] = run end
    end
    return runs
end

-- { name, ms } rows of one load that are well formed.
local function Rows(run)
    local out = {}
    for _, r in ipairs(run.rows) do
        if type(r) == "table" and type(r[1]) == "string" and type(r[2]) == "number" then out[#out + 1] = r end
    end
    return out
end

-- The report as lines: a summary, the slowest addons of the newest load (all of
-- them with `all`), then what loaded later on demand.
function ns.LoadLines(runs, all, now)
    local run = runs[1]
    local rows = Rows(run)
    -- The one that loaded just before each addon (rows are kept in load order): a
    -- slow addon is sometimes slow work left behind by that neighbour.
    local before = {}
    for i, r in ipairs(rows) do
        if before[r[1]] == nil then before[r[1]] = i > 1 and rows[i - 1][1] or false end
    end
    local sum, n = {}, {}
    for _, r in ipairs(runs) do
        for _, row in ipairs(Rows(r)) do
            sum[row[1]] = (sum[row[1]] or 0) + row[2]
            n[row[1]] = (n[row[1]] or 0) + 1
        end
    end
    table.sort(rows, function(a, b)
        if a[2] ~= b[2] then return a[2] > b[2] end
        return a[1] < b[1]
    end)
    local total = 0
    for _, r in ipairs(rows) do total = total + r[2] end

    local when = type(run.at) == "number" and ns.Ago((now or time()) - run.at) or "unknown"
    local kind = run.kind == "reload" and "reload" or "login"
    local head = string.format("last load (%s, %s): %s in %d addons", kind, when, Ms(total), #rows)
    if type(run.world) == "number" then head = head .. ", then " .. Ms(run.world) .. " until in the world" end
    local lines = { head .. "." }

    local shown = all and #rows or math.min(MOST, #rows)
    for i = 1, shown do
        local name, ms = rows[i][1], rows[i][2]
        local line = string.format("%d. %s  %s", i, name, Ms(ms))
        if total > 0 then line = line .. string.format("  %d%%", math.floor(ms / total * 100 + 0.5)) end
        line = line .. "  |cff999999" .. (before[name] and ("after " .. before[name]) or "loaded first") .. "|r"
        if n[name] and n[name] >= 2 then
            line = line .. string.format("  |cff999999avg %s over %d|r", Ms(sum[name] / n[name]), n[name])
        end
        lines[#lines + 1] = line
    end
    if shown < #rows then
        lines[#lines + 1] = string.format("|cff999999%d more: /zod load all|r", #rows - shown)
    end

    local late = {}
    for _, name in ipairs(type(run.late) == "table" and run.late or {}) do
        if type(name) == "string" then late[#late + 1] = name end
    end
    if #late > 0 then
        local names = {}
        for i = 1, math.min(LATE_NAMES, #late) do names[i] = late[i] end
        local text = "Loaded later, on demand (not timed): " .. table.concat(names, ", ")
        if #late > LATE_NAMES then text = text .. string.format(" and %d more", #late - LATE_NAMES) end
        lines[#lines + 1] = text
    end
    lines[#lines + 1] = "|cff999999An addon that does its work when another one has loaded can show up under that one.|r"
    if type(run.login) == "table" and #run.login > 0 then
        lines[#lines + 1] = "|cff999999What each addon then does at login: /zod load login|r"
    end
    return lines
end

-- { name, ms, costliest frame } rows of the newest load's login work that are well formed, or nil when it
-- was not measured (no profiler in this client, or its ten seconds in the world are not over yet).
-- Rows are { name, after, peak, screen, total }: the ms after the loading screen, the costliest frame, the ms in
-- the loading screen and the two together. A load kept by the first version of the companion has no screen
-- column: its run.before (the same frames) stands in, with the addons that only cost something there.
local function LoginRows(run)
    if type(run.login) ~= "table" then return nil end
    local out, seen = {}, {}
    local before = type(run.before) == "table" and run.before or {}
    for _, r in ipairs(run.login) do
        if type(r) == "table" and type(r[1]) == "string" and type(r[2]) == "number" and not seen[r[1]] then
            local screen = type(r[4]) == "number" and r[4] or (type(before[r[1]]) == "number" and before[r[1]]) or 0
            out[#out + 1] = { r[1], r[2], type(r[3]) == "number" and r[3] or 0, screen, r[2] + screen }
            seen[r[1]] = true
        end
    end
    for name, ms in pairs(before) do
        if type(name) == "string" and type(ms) == "number" and ms > 0 and not seen[name] then
            out[#out + 1] = { name, 0, 0, ms, ms }
            seen[name] = true
        end
    end
    return out
end

-- The login work as lines, most costly first: what each addon cost in the loading screen (its loading and its
-- login handlers, which the game runs in one long frame) and after it, until ten seconds in the world.
function ns.LoginLines(run, all, now)
    local rows = LoginRows(run)
    table.sort(rows, function(a, b)
        if a[5] ~= b[5] then return a[5] > b[5] end
        return a[1] < b[1]
    end)
    local screen, after = 0, 0
    for _, r in ipairs(rows) do screen, after = screen + r[4], after + r[2] end
    local total = screen + after
    local when = type(run.at) == "number" and ns.Ago((now or time()) - run.at) or "unknown"
    local kind = run.kind == "reload" and "reload" or "login"
    local lines = { string.format("login work of the last load (%s, %s), %d addons: %s in the loading screen, %s after it until 10s in the world.",
        kind, when, #rows, Ms(screen), Ms(after)) }
    local shown = all and #rows or math.min(MOST, #rows)
    for i = 1, shown do
        local name, ms, peak, inScreen, sum = rows[i][1], rows[i][2], rows[i][3], rows[i][4], rows[i][5]
        local line = string.format("%d. %s  %s", i, name, Ms(sum))
        if total > 0 then line = line .. string.format("  %d%%", math.floor(sum / total * 100 + 0.5)) end
        local parts = {}
        if inScreen >= 0.05 then parts[#parts + 1] = "loading screen " .. Ms(inScreen) end
        if ms >= 0.05 then parts[#parts + 1] = "after " .. Ms(ms) end
        if peak > 0 then parts[#parts + 1] = "costliest frame " .. Ms(peak) end
        lines[#lines + 1] = line .. "  |cff999999" .. table.concat(parts, ", ") .. "|r"
    end
    if shown < #rows then
        lines[#lines + 1] = string.format("|cff999999%d more: /zod load login all|r", #rows - shown)
    end
    lines[#lines + 1] = "|cff999999Counted by the game's addon profiler, frame by frame. The loading screen holds each addon's loading and its login"
        .. " handlers together; the game does not tell them apart. The costliest frame is of the whole session so far.|r"
    -- The companion's check (1.5.0 on): what the game summed for all addons against what was put on one, and how
    -- often every addon had to be read.
    local check = run.check
    if type(check) == "table" and type(check[1]) == "number" and type(check[2]) == "number" and type(check[3]) == "number"
        and type(run.frames) == "number" then
        lines[#lines + 1] = string.format("|cff999999Check: %s of the game's %s for all addons put on an addon; every addon read in %d of %d frames.|r",
            Ms(check[2]), Ms(check[1]), check[3], run.frames)
    end
    return lines
end

ns.pluginCommands = ns.pluginCommands or {}
ns.pluginCommands.load = function(arg)
    local word, more = (arg or ""):lower():match("^%s*(%S*)%s*(%S*)")
    local login = word == "login"
    if login then word = more end
    if word ~= "" and word ~= "all" then
        ns.Print("/zod load shows the addons slowest to load, /zod load login what each then does at login; add all for every one.")
        return
    end
    local runs = Runs()
    if not runs then
        ns.Print("load times need the small companion addon !!!ZodUILoad, which comes with ZodUI and loads before the others. Install it, then restart the game.")
        return
    end
    if #runs == 0 then
        ns.Print("No load measured yet: it is kept once you are in the world. /reload, then /zod load.")
        return
    end
    if login and not LoginRows(runs[1]) then
        ns.Print("No login work measured for the last load: it is kept 10 seconds after you enter the world, and needs the game's addon profiler.")
        return
    end
    local lines = login and ns.LoginLines(runs[1], word == "all") or ns.LoadLines(runs, word == "all")
    ns.Print(lines[1])
    for i = 2, #lines do print("  " .. lines[i]) end
end
