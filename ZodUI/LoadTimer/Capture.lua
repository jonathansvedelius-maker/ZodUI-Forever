local ADDON = ...

-- ZodUI Load Timer: how long each addon takes to load, and what it costs at login, for /zod load in ZodUI.
--
-- LOADING. The game loads addons by folder name (dependencies first) and fires ADDON_LOADED
-- for each one right after its files have run. This addon's name starts with "!!!"
-- so it loads before the others; the time between one ADDON_LOADED and the next is
-- what the second addon took. That time also holds what other addons did in their
-- own ADDON_LOADED handlers for the one before, so an addon that waits and does its
-- work there can show up under its neighbour.
--
-- debugprofilestop() and not GetTime(): GetTime() only moves once a frame, and the
-- whole loading screen is a handful of frames.
--
-- LOGIN WORK. What an addon does at PLAYER_LOGIN, on entering the world and in the first
-- seconds after (timers it set) cannot be timed from outside it. The game's own addon
-- profiler (C_AddOnProfiler) knows what each addon cost in the last frame, so every frame
-- from the start until SETTLE seconds in the world that cost is added up. A frame's cost
-- is read in the frame after it, so it counts as login work when the frame before this
-- one was already past PLAYER_LOGIN.
--
-- Kept in ZodUILoadDB.runs, newest first, the last KEEP loads:
--   { at = time(), kind = "login" | "reload", addons = ms from this file to PLAYER_LOGIN,
--     world = ms from PLAYER_LOGIN until in the world, rows = { { name, ms }, ... },
--     late = { names loaded after login, on demand },
--     login = { { name, ms, costliest frame ms }, ... } (added SETTLE seconds in the world),
--     before = { [name] = ms in the frames before login }, frames = how many were followed,
--     trace = the first frames: { phase (0 loading, 1 login), ms since the last, all addons' cost } }

local KEEP = 5
local SETTLE = 10   -- seconds in the world that still count as login
local TRACE = 40
local LAST_TIME, PEAK_TIME = 3, 4
if Enum and Enum.AddOnProfilerMetric then
    LAST_TIME = Enum.AddOnProfilerMetric.LastTime or LAST_TIME
    PEAK_TIME = Enum.AddOnProfilerMetric.PeakTime or PEAK_TIME
end

local clock = debugprofilestop
local start = clock()
local last = start
local rows, late = {}, {}
local loginAt, worldAt, run

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")

local function Round(ms)
    return math.floor(ms * 100 + 0.5) / 100
end

---------------------------------------------------------------------------
-- Login work, from the game's profiler
---------------------------------------------------------------------------

local profiler = C_AddOnProfiler
local following = false
local names = { ADDON }          -- the addons followed: the ones loaded so far
local before, after = {}, {}     -- [name] = ms in the frames before login / from login on
local wasLogin = false           -- was the frame before this one past PLAYER_LOGIN?
local frames, trace, lastFrame = 0, {}, start

local function Metric(name, metric)
    local ok, value = pcall(profiler.GetAddOnMetric, name, metric)
    return ok and type(value) == "number" and value or 0
end

local function Finish()
    following = false
    frame:SetScript("OnUpdate", nil)
    if not run then return end
    local login = {}
    for _, name in ipairs(names) do
        local ms = after[name]
        if ms and ms > 0 then login[#login + 1] = { name, Round(ms), Round(Metric(name, PEAK_TIME)) } end
    end
    local kept = {}
    for name, ms in pairs(before) do
        if ms > 0 then kept[name] = Round(ms) end
    end
    run.login, run.before, run.frames, run.trace = login, kept, frames, trace
end

local function OnUpdate()
    local now = clock()
    local into = wasLogin and after or before
    for i = 1, #names do
        local name = names[i]
        local ms = Metric(name, LAST_TIME)
        if ms > 0 then into[name] = (into[name] or 0) + ms end
    end
    frames = frames + 1
    if frames <= TRACE then
        local all = 0
        if profiler.GetOverallMetric then
            local ok, value = pcall(profiler.GetOverallMetric, LAST_TIME)
            all = ok and type(value) == "number" and value or 0
        end
        trace[frames] = { wasLogin and 1 or 0, Round(now - lastFrame), Round(all) }
    end
    lastFrame = now
    wasLogin = loginAt ~= nil
    if worldAt and now - worldAt >= SETTLE * 1000 then Finish() end
end

if type(profiler) == "table" and profiler.GetAddOnMetric then
    local ok, enabled = pcall(profiler.IsEnabled or function() return true end)
    if ok and enabled then
        following = true
        frame:SetScript("OnUpdate", OnUpdate)
    end
end

---------------------------------------------------------------------------
-- Loading
---------------------------------------------------------------------------

frame:SetScript("OnEvent", function(self, event, arg1, arg2)
    local now = clock()
    if event == "ADDON_LOADED" then
        if type(arg1) ~= "string" then return end
        if arg1 == ADDON then
            if type(ZodUILoadDB) ~= "table" then ZodUILoadDB = {} end
            if type(ZodUILoadDB.runs) ~= "table" then ZodUILoadDB.runs = {} end
        elseif loginAt then
            late[#late + 1] = arg1
        else
            rows[#rows + 1] = { arg1, Round(now - last) }
            names[#names + 1] = arg1
        end
        last = now
    elseif event == "PLAYER_LOGIN" then
        loginAt = now
    elseif event == "PLAYER_ENTERING_WORLD" and not run then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        self:UnregisterEvent("PLAYER_LOGIN")
        worldAt = now
        run = {
            at = time(),
            kind = arg2 and "reload" or "login",
            addons = Round((loginAt or now) - start),
            world = Round(now - (loginAt or now)),
            rows = rows,
            late = late,
        }
        if type(ZodUILoadDB) ~= "table" then ZodUILoadDB = {} end
        if type(ZodUILoadDB.runs) ~= "table" then ZodUILoadDB.runs = {} end
        local runs = ZodUILoadDB.runs
        table.insert(runs, 1, run)
        for i = #runs, KEEP + 1, -1 do runs[i] = nil end
    end
end)
