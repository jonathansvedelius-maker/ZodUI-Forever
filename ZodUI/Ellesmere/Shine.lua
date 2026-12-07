local _, ns = ...

-- The moving light: a glint that runs along the frame's metal and round the portrait's ring. The game plays it
-- (animation groups), so it costs no script. An animation stops when its frame hides: OnShow starts it again.

local EVERY = 8 -- seconds from one glint to the next
local GLINT = 44 -- the glint's width on a bar
local RUN, WAIT = 1.4, 0.5 -- how long it runs along the bar, and how far behind the ring's it starts

local function Play(groups)
    for _, g in ipairs(groups) do
        if not g:IsPlaying() then g:Play() end
    end
end

local function Loop(region)
    local g = region:CreateAnimationGroup()
    g:SetLooping("REPEAT")
    return g
end

-- For ornament `o`: one glint on the top edge, one on the bottom, each cut to the metal.
function ns.NewBarShine(o)
    local s = CreateFrame("Frame", nil, o)
    s:SetAllPoints(o)
    s:EnableMouse(false)
    s.clips, s.glints, s.groups, s.moves = {}, {}, {}, {}
    for i = 1, 2 do
        local edge, side = o.edges[i + 2], i == 1 and "TOP" or "BOTTOM"
        local clip = CreateFrame("Frame", nil, s)
        clip:EnableMouse(false)
        clip:SetClipsChildren(true)
        clip:SetPoint(side .. "LEFT", edge, side .. "LEFT")
        clip:SetPoint(side .. "RIGHT", edge, side .. "RIGHT")
        local inner = CreateFrame("Frame", nil, clip) -- a frame clips its children, not itself
        inner:SetAllPoints(clip)
        inner:EnableMouse(false)
        local t = inner:CreateTexture(nil, "OVERLAY")
        t:SetBlendMode("ADD")
        t:SetPoint("RIGHT", clip, "LEFT") -- waits out of sight
        local g = Loop(t)
        local move = g:CreateAnimation("Translation")
        move:SetStartDelay(WAIT)
        move:SetDuration(RUN)
        move:SetEndDelay(EVERY - RUN - WAIT)
        move:SetSmoothing("IN_OUT")
        s.clips[i], s.glints[i], s.groups[i], s.moves[i] = clip, t, g, move
    end
    s:SetScript("OnShow", function() Play(s.groups) end)
    s:Hide()
    return s
end

-- size: the ornament's corner size. limit: set on the party frames, which are kept calm.
function ns.PaintBarShine(s, style, size, level, limit)
    if not (ns.db.shine and style.band and not limit) then
        s:Hide()
        return
    end
    local band = math.max(2, math.floor(size * style.band + 0.5))
    for i, clip in ipairs(s.clips) do
        clip:SetHeight(band)
        clip:SetFrameLevel(level + 1)
        s.glints[i]:SetTexture(ns.Theme().media.glint)
        s.glints[i]:SetSize(GLINT, band)
        local w = clip:GetWidth()
        if issecretvalue and issecretvalue(w) or type(w) ~= "number" or w <= 0 then w = 220 end
        local way = math.floor(w + GLINT + 0.5)
        if s.way ~= way then
            s.groups[i]:Stop()
            s.moves[i]:SetOffset(way, 0)
            if i == #s.clips then s.way = way end
        end
    end
    s:Show()
    Play(s.groups)
end

-- For medallion `m`: an arc of light that goes round the ring and fades.
function ns.NewRingShine(m)
    local t = m:CreateTexture(nil, "OVERLAY", nil, 1)
    t:SetPoint("CENTER")
    t:SetBlendMode("ADD")
    t:SetAlpha(0)
    local spin = Loop(t)
    local turn = spin:CreateAnimation("Rotation")
    turn:SetDegrees(-360)
    turn:SetDuration(EVERY / 5) -- a whole number of turns between two glints: each starts at the same place
    local fade = Loop(t)
    for order, f in ipairs({ { 0, 1, 0, 0.3, 0 }, { 1, 0, 0.5, 0.6, EVERY - 1.4 } }) do -- from, to, delay, time, delay after
        local a = fade:CreateAnimation("Alpha")
        a:SetOrder(order)
        a:SetFromAlpha(f[1])
        a:SetToAlpha(f[2])
        a:SetStartDelay(f[3])
        a:SetDuration(f[4])
        a:SetEndDelay(f[5])
    end
    local groups = { spin, fade }
    m:SetScript("OnShow", function()
        if t:IsShown() then Play(groups) end
    end)
    m.shine, m.shineGroups = t, groups
end

function ns.PaintRingShine(m, size)
    m.shine:SetShown(ns.db.shine)
    if not ns.db.shine then
        for _, g in ipairs(m.shineGroups) do g:Stop() end
        return
    end
    m.shine:SetTexture(ns.Theme().media.ringGlint)
    m.shine:SetSize(size, size)
    Play(m.shineGroups)
end
