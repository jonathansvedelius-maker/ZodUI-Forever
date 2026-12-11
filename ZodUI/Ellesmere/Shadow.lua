local ADDON, ns = ...

-- Enamel's depth: a soft shadow under the player's, the target's, the focus's and each party member's frame, as if each were a
-- raised tile lit from the top left. The shadow is our own texture on a frame of our own, one level below the frame it lies
-- under, falling down and to the right. Nothing of EUI's is changed. Only in a look that has it (theme.shadow) and with
-- db.shadows on. Frames are made and placed out of combat.

local FILE = "Interface\\AddOns\\" .. ADDON .. "\\Media\\EnamelShadow" -- tools/enamel.py: 64 x 64, its blur 20 in from each side
local SPREAD = 14 -- how far the shadow reaches outside the frame
local DROP_X, DROP_Y = 3, -6 -- the light from the top left: the shadow falls right and down
local MARGIN = 20

local shadows = {} -- by the frame's name
ns.shadows = shadows

function ns.ShadowOn()
    local db, theme = ns.db, ns.Theme()
    return db and db.enabled and db.shadows ~= false and theme and theme.shadow and true or false
end

local function New(frame)
    local s = CreateFrame("Frame", nil, frame)
    s:EnableMouse(false)
    s.tex = s:CreateTexture(nil, "BACKGROUND")
    s.tex:SetTexture(FILE)
    if s.tex.SetTextureSliceMargins then s.tex:SetTextureSliceMargins(MARGIN, MARGIN, MARGIN, MARGIN) end
    s.tex:SetAllPoints()
    return s
end

-- Out of combat only (ns.ApplyDecor). frames: unit -> the global names of its frames (Decor.lua). find(name): the frame, if it
-- may be drawn on.
function ns.ApplyShadow(frames, find)
    local on = ns.ShadowOn()
    local theme = ns.Theme()
    local a = theme and theme.shadow and theme.shadow.alpha or 0.7
    local live = {}
    for unit in pairs({ player = true, target = true, focus = true, party = true }) do
        for _, name in ipairs(frames[unit] or {}) do
            local frame = on and ns.db.units[unit] and find(name)
            if frame then
                local s = shadows[name] or New(frame)
                shadows[name] = s
                s:ClearAllPoints()
                s:SetPoint("TOPLEFT", frame, "TOPLEFT", -SPREAD + DROP_X, SPREAD + DROP_Y)
                s:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", SPREAD + DROP_X, -SPREAD + DROP_Y)
                s:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
                s.tex:SetVertexColor(0, 0, 0)
                s.tex:SetAlpha(a)
                s:Show()
                live[name] = true
            end
        end
    end
    for name, s in pairs(shadows) do
        if not live[name] then s:Hide() end
    end
end
