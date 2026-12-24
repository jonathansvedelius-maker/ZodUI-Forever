// node tools/run.js : tests the addon in a Lua VM with a stubbed game, then checks what it counts on in the
// installed EllesmereUI (run it again after an EUI update).
const fs = require("fs");
const path = require("path");
const root = path.join(__dirname, "..");
const vm = require("../../tools/vm.js"); // LuaJIT where there is one, else fengari

let bad = 0;
const fail = (s) => { bad++; console.log("FAIL  " + s); };
const read = (f) => fs.readFileSync(f, "utf8");

const toc = read(path.join(root, "ZodUI_Ellesmere.toc"));
const order = toc.split(/\r?\n/).filter((l) => /\.lua$/.test(l) && !l.startsWith("#"));
const src = Object.fromEntries(order.map((f) => [f, read(path.join(root, f))]));
const code = (f) => src[f].replace(/--.*$/gm, "");

// What no file may do to EUI
for (const f of order) {
    for (const re of [/hooksecurefunc/, /HookScript/, /EllesmereUIDB/, /EUI[.:]_/, /EllesmereUI[.:]_/, /\bEUI\.\w+\s*=[^=]/, /OnUpdate/, /SetAttribute/])
        if (re.test(code(f))) fail(f + " matches " + re);
}

// The textures: 32-bit uncompressed TGA, sides a power of two
const media = fs.readdirSync(path.join(root, "Media"));
for (const f of media) {
    const b = fs.readFileSync(path.join(root, "Media", f));
    const [w, h] = [b.readUInt16LE(12), b.readUInt16LE(14)];
    if (!f.endsWith(".tga") || b[2] !== 2 || b[16] !== 32 || (w & (w - 1)) || (h & (h - 1))) fail("Media/" + f + ` type ${b[2]} ${w}x${h} ${b[16]} bit`);
}

// The Lua tests
const q = (s) => "[==========[\n" + s + "]==========]";
const chunk = "ORDER={" + order.map((f) => q(f).replace("\n", "")).join(",") + "} SRC={" + order.map((f) => `["${f}"]=` + q(src[f])).join(",")
    + "} MEDIA={" + media.map((f) => `["${f.replace(".tga", "")}"]=true`).join(",") + "}";
const tests = "local bad = (function()\n" + read(path.join(__dirname, "tests.lua")) + "\nend)()\nif bad > 0 then error(bad .. ' failed', 0) end";
if (!vm.run([{ name: "files", code: chunk }, { name: "tests.lua", code: tests }], !process.argv.includes("--fengari"))) bad++;

// The contract with the installed EUI
const addons = process.env.WOW_ADDONS || "C:/Games/World of Warcraft/_forever_/Interface/AddOns";
if (!fs.existsSync(path.join(addons, "EllesmereUI"))) console.log("EllesmereUI is not installed here: contract not checked");
else {
    const all = (dir) => fs.readdirSync(dir, { withFileTypes: true, recursive: true }).filter((e) => e.isFile() && e.name.endsWith(".lua"))
        .map((e) => read(path.join(e.parentPath || e.path, e.name))).join("\n");
    const core = all(path.join(addons, "EllesmereUI")), uf = all(path.join(addons, "EllesmereUIUnitFrames"));
    const opts = fs.existsSync(path.join(addons, "EllesmereUIOptions")) ? all(path.join(addons, "EllesmereUIOptions")) : "";
    let n = 0;
    const need = (text, re, what) => { n++; if (!re.test(text)) fail("EllesmereUI no longer has " + what); };
    for (const fn of ["RegisterPlugin", "OpenPlugin", "IsSearchPrebuild", "RefreshPage", "SetContentHeader", "RegisterOnHide",
        "GetActiveProfileName", "ExportProfile", "DecodeImportString", "EncodePayload", "ImportProfileInteractive",
        "GetProfileList", "SwitchProfile", "RefreshAllAddons", "InvalidatePageCache", "ApplyProfileData", "GetActiveProfileData", "SaveCurrentAsProfile", "DeleteProfile", "ProfileChangesFont", "ProfileChangesWindowSkins", "ProfileChangesStyle"])
        need(core + opts, new RegExp("EllesmereUI[.:]" + fn + "\\b"), fn);
    for (const w of ["SectionHeader", "Toggle", "Slider", "Dropdown", "ColorPicker", "WideButton", "DualRow"])
        need(core + opts, new RegExp("function \\w+[.:]" + w + "\\b"), "widget " + w);
    for (const u of ["Player", "Target", "Focus", "Pet", "TargetTarget", "FocusTarget", "Boss"])
        need(uf, new RegExp("EllesmereUIUnitFrames_" + u + "\\b|\"EllesmereUIUnitFrames_\"|EllesmereUIUnitFrames_Boss\""), "frame " + u);
    need(uf, /frame\.Castbar = CreateCastBar/, "cast bars at frame.Castbar");
    need(uf, /uf\.Castbar and uf\.Castbar:GetParent\(\)/, "the cast bar's holder");
    // What the suite's profile changes
    for (const [mod, re] of [["ActionBars", /positions = EAB\.db\.profile\.barPositions/], ["ActionBars", /s\.keybindFontSize/], ["Minimap", /minimap:SetPoint\(p\.position\.point/],
        ["Minimap", /ResolveElementAnchor\(p\.clockPosition or "top"/], ["Minimap", /ResolveElementAnchor\(p\.locationPosition or "bottom"/], ["Minimap", /belowMap\s*= \{ "TOP",/],
        ["Chat", /cfg\.chatPosition/], ["DamageMeters", /frame:SetPoint\("TOPLEFT", UIParent, "BOTTOMLEFT", pos\.x, pos\.y\)/], ["DamageMeters", /frame:SetSize\(wdb\.width/]]) {
        const dir = path.join(addons, "EllesmereUI" + mod);
        if (fs.existsSync(dir)) need(all(dir), re, mod + " " + re);
    }
    const rb = path.join(addons, "EllesmereUIResourceBars");
    if (fs.existsSync(rb)) need(all(rb), /"ERB_CastBarFrame"/, "the player's cast bar");
    for (const [dir, re, what] of [["EllesmereUIActionBars", /"EABBar_" \.\. key/, "the action bars' names"],
        ["EllesmereUIDamageMeters", /"EllesmereUIDMFrame" \.\. /, "the damage meters' names"], ["EllesmereUIRaidFrames", /"ERFGroupHeader" \.\. /, "the raid groups' names"],
        ["EllesmereUIRaidFrames", /"EllesmereUIRaidFrameContainer"/, "the raid's container"], ["EllesmereUIRaidFrames", /"ERFFlatHeader"/, "the merged raid"],
        ["EllesmereUIChat", /l = -10,\s+r = 10,\s+t = 3,/, "the chat panel's margins"]])
        if (fs.existsSync(path.join(addons, dir))) need(all(path.join(addons, dir)), re, what);
    const rf = path.join(addons, "EllesmereUIRaidFrames");
    if (fs.existsSync(rf)) for (const f of ["ERFPartyHeader", "ERFPartySelfButton"]) need(all(rf), new RegExp(`"${f}"`), "party frame " + f);
    for (const k of src["Profile.lua"].match(/\bs\.\w+/g)) need(uf + core, new RegExp("\\b" + k.slice(2) + "\\b"), "profile key " + k.slice(2));
    // The soft look's keys, where EUI reads them
    const np = path.join(addons, "EllesmereUINameplates");
    if (fs.existsSync(np)) for (const k of ["cornerRadius", "cornerRadiusAuras", "wrapBorderCastbar", "healthBarTexture"]) need(all(np), new RegExp(`\\bp\\.${k}\\b`), "nameplate key " + k);
    if (fs.existsSync(rf)) for (const k of ["cornerRadius", "borderTexture", "healthBarTexture", "borderColor", "borderAlpha", "borderSize", "borderClassColored"]) need(all(rf), new RegExp(`\\b${k}\\b`), "raid frame key " + k);
    for (const k of ["cornerRadius", "auraBorderCornerRadius", "auraBorderTexture"]) need(uf, new RegExp(`\\b${k}\\b`), "unit frame key " + k);
    // Halo's outline and cast bar (Profile.lua: Outline, CastBar), where EUI reads them
    if (fs.existsSync(rb)) for (const k of ["gradientEnabled", "classColored", "fillR", "spellTextY", "timerY", "spellTextSize", "timerSize"]) need(all(rb), new RegExp(`\\bcb\\.${k}\\b`), "cast bar key " + k);
    if (fs.existsSync(rb)) need(all(rb), /\bc\.borderR\b/, "the bars' key borderR");
    const ab = path.join(addons, "EllesmereUIActionBars"), cdm = path.join(addons, "EllesmereUICooldownManager");
    if (fs.existsSync(ab)) for (const k of ["borderColor", "shapeBorderColor"]) need(all(ab), new RegExp(`\\bs\\.${k}\\b`), "action bar key " + k);
    if (fs.existsSync(cdm)) need(all(cdm), /\b(barData|bd)\.borderR\b/, "cooldown bar key borderR");
    need(uf, /\bauraBorderR\b/, "unit frame key auraBorderR");
    need(uf, /settings\.highlightColor\b/, "unit frame key highlightColor");
    if (fs.existsSync(np)) for (const k of ["targetBorderColor", "hoverBorderColor", "customBorderColor"]) need(all(np), new RegExp(`\\bp\\.${k}\\b`), "nameplate key " + k);
    const abr = path.join(addons, "EllesmereUIAuraBuffReminders");
    if (fs.existsSync(abr)) need(all(abr), /\bp\.borderR\b/, "buff reminder key borderR");
    need(core, /STYLE_OK = \{ solid = true, glow = true, shadow = true \}/, "rounding on its solid, glow and shadow borders");
    console.log(n + " things checked in the installed EllesmereUI, plugin API " + ((core.match(/PLUGIN_API_VERSION\s*=\s*(\d+)/) || [])[1] || "?"));
}
console.log(bad ? bad + " FAILED" : "All good");
process.exit(bad ? 1 : 0);
