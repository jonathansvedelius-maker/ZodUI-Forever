local ADDON, ns = ...

-- The crest: a free ornament of our own, moved in EUI's Unlock Mode.

local crest

local function Place()
    if not crest then return end
    local p = ns.db.crestPos
    crest:ClearAllPoints()
    if p then
        crest:SetPoint(p.point or "CENTER", UIParent, p.relPoint or p.point or "CENTER", p.x or 0, p.y or 0)
    else
        crest:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 210)
    end
end

function ns.ApplyCrest()
    local db = ns.db
    if not (db.enabled and db.crest) then
        if crest then crest:Hide() end
        return
    end
    if not crest then
        crest = CreateFrame("Frame", "ZodUIEllesmereCrest", UIParent)
        crest:SetFrameStrata("LOW")
        crest:EnableMouse(false)
        crest.art = crest:CreateTexture(nil, "ARTWORK")
        crest.art:SetAllPoints(crest)
    end
    crest.art:SetTexture(ns.Theme().media.crest)
    crest.art:SetVertexColor(db.tint.r, db.tint.g, db.tint.b)
    crest:SetSize(db.crestWidth, db.crestWidth / 4)
    crest:SetAlpha(db.alpha / 100)
    Place()
    crest:Show()
end

function ns.RegisterCrest()
    local EUI = ns.EUI
    if not (EUI and EUI.MakeUnlockElement and EUI.RegisterUnlockElements) then return end
    EUI:RegisterUnlockElements({
        EUI.MakeUnlockElement({
            key = ADDON .. "_Crest", label = "ZodUI Crest", group = "ZodUI", order = 1,
            getFrame = function() return crest end,
            getSize = function() return ns.db.crestWidth, ns.db.crestWidth / 4 end,
            savePos = function(_, point, relPoint, x, y)
                ns.db.crestPos = point and { point = point, relPoint = relPoint, x = x, y = y } or nil
                Place()
            end,
            loadPos = function() return ns.Copy(ns.db.crestPos) end,
            clearPos = function()
                ns.db.crestPos = nil
                Place()
            end,
            applyPos = Place,
            isHidden = function() return not (ns.db.enabled and ns.db.crest) end,
            noInitHook = true,
            noSpecLayout = true,
            noResize = true,
            elementOptions = EUI.GetPluginModuleKey and {
                module = EUI.GetPluginModuleKey(ADDON, "Theme"), page = "Ornaments",
            } or nil,
        }),
    }, ADDON)
end
