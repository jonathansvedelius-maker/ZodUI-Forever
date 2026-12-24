local _, ns = ...

-- Snapshots: the settings of one or a few of EUI's modules (unit frames, raid frames, nameplates) saved, to be put back later
-- without the rest of the profile. EUI's profiles are all or nothing; a snapshot lets you try other raid frames and go back to
-- yours while the nameplates stay. Put back live, on trial in the bar (Live.lua), on the profile in use.
-- ns.db.snapshots = list of { name, at, profile, addons = folder -> settings }. EUI's Unlock Mode layout and its fonts are its
-- own, apart from the modules: ApplyProfileData only changes them when they are handed to it, and a snapshot never holds them.

ns.SNAP_KINDS = { { "uf", "EllesmereUIUnitFrames", "Unit frames" }, { "raid", "EllesmereUIRaidFrames", "Raid frames" },
    { "plates", "EllesmereUINameplates", "Nameplates" } }
local MOST = 20

local function Kinds(addons)
    local names = {}
    for _, k in ipairs(ns.SNAP_KINDS) do
        if type(addons[k[2]]) == "table" then names[#names + 1] = k[3] end
    end
    return names
end
ns.SnapKinds = Kinds

-- The chosen modules of the profile in use saved as `name`. True, or false and why.
function ns.SaveSnapshot(name)
    name = type(name) == "string" and name:match("^%s*(.-)%s*$") or ""
    if name == "" then return false, "no name" end
    if not ns.CanLive() then return false, "this EllesmereUI can't take settings back live" end
    if #ns.db.snapshots >= MOST then return false, "there are " .. MOST .. " already: delete one first" end
    local want = {}
    for _, k in ipairs(ns.SNAP_KINDS) do
        if ns.db.snapWhich[k[1]] then want[k[2]] = true end
    end
    if not next(want) then return false, "no module chosen" end
    local addons = ns.LiveExport(want)
    if not addons or not next(addons) then return false, "those modules are off" end
    table.insert(ns.db.snapshots, 1, { name = name, at = time(), profile = ns.EUI.GetActiveProfileName(), addons = addons })
    return true
end

-- Snapshot `i` back on the profile in use, on trial.
function ns.RestoreSnapshot(i)
    local snap = ns.db.snapshots[i]
    if not snap then return end
    return ns.Live(snap.name .. " (" .. table.concat(Kinds(snap.addons), ", ") .. ")", function() return ns.Copy(snap.addons) end)
end

function ns.DeleteSnapshot(i)
    table.remove(ns.db.snapshots, i)
end
