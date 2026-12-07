local ADDON, ns = ...

-- Themes. One table describes a theme; every other file only asks ns.Theme().
--   media      ornament textures
--   styles     frame styles: kind "corners" (one corner, mirrored) or "edge" (a backdrop edge strip of eight pieces)
--   bars, borders   what SharedMedia lists, and so EUI too
--   profile    what a themed EUI profile uses

ns.themes = {}

function ns.AddTheme(key, theme)
    ns.themes[key] = theme
end

function ns.Theme()
    return ns.themes[ns.db and ns.db.theme] or ns.themes.ashen
end

local M = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

ns.AddTheme("ashen", {
    name = "Ashen Light",
    media = { ring = M .. "Ring", mask = M .. "Mask", crest = M .. "Crest" },
    colors = { back = { 0.063, 0.075, 0.094 }, text = { 0.937, 0.886, 0.769 } },
    styles = {
        corners = { name = "Corners", kind = "corners", file = M .. "Corner" },
        slim = { name = "Slim frame", kind = "edge", file = M .. "EdgeSlim" },
        ornate = { name = "Ornate frame", kind = "edge", file = M .. "EdgeOrnate" },
    },
    styleOrder = { "corners", "slim", "ornate" },
    ringHole = 0.69, -- how much of the ring's width the portrait fills
    bars = { ["Ashen Glass"] = M .. "BarGlass", ["Ashen Smooth"] = M .. "BarSmooth", ["Ashen Stone"] = M .. "BarStone" },
    borders = { ["Ashen Light Slim"] = M .. "EdgeSlim", ["Ashen Light Ornate"] = M .. "EdgeOrnate" },
    previewBar = M .. "BarGlass",
    profile = { bar = "sm:Ashen Glass", border = "sm:Ashen Light Slim", borderSize = 1, borderOffset = 3 },
})

-- As the file loads, so that EUI finds the textures a profile names when it logs in.
local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
if LSM then
    for _, theme in pairs(ns.themes) do
        for name, file in pairs(theme.bars) do LSM:Register("statusbar", name, file) end
        for name, file in pairs(theme.borders) do LSM:Register("border", name, file) end
    end
    ns.mediaOK = true
end
