// Runs ZodUI outside the game: loads the files the .toc lists into a Lua VM with a
// stubbed WoW API (stub.lua) and drives them through test.lua.
//   node tools/run.js
// The Lua VM (fengari) is borrowed from Undead Route's tools when it is not installed here.
const fs = require("fs");
const path = require("path");

let fengari;
try {
    fengari = require("fengari");
} catch (e) {
    fengari = require(path.join(__dirname, "..", "..", "UndeadRoute", "tools", "node_modules", "fengari"));
}
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = fengari;

const addonDir = path.resolve(__dirname, "..");
const tocName = fs.readdirSync(addonDir).find((f) => f.toLowerCase().endsWith(".toc"));
const files = fs.readFileSync(path.join(addonDir, tocName), "utf8").split(/\r?\n/)
    .map((line) => line.trim())
    .filter((line) => line && !line.startsWith("#"))
    .map((line) => line.replace(/\\/g, "/"));

// The load timer companion (LoadTimer\!!!ZodUILoad) is its own addon; test.lua loads it on its own.
const companionDir = path.join(addonDir, "LoadTimer");
const companionToc = path.join(companionDir, "!!!ZodUILoad.toc");
const companion = fs.existsSync(companionToc) ? fs.readFileSync(companionToc, "utf8").split(/\r?\n/)
    .map((line) => line.trim()).filter((line) => line && !line.startsWith("#")).map((line) => line.replace(/\\/g, "/")) : [];
// Syntax the game's Lua 5.1 does not have but this VM (5.3) would accept.
let bad = 0;
for (const file of files.concat(companion.map((f) => "LoadTimer/" + f))) {
    const lines = fs.readFileSync(path.join(addonDir, file), "utf8").split(/\r?\n/);
    lines.forEach((line, i) => {
        const code = line.replace(/--.*$/, "").replace(/"(?:[^"\\]|\\.)*"/g, '""');
        if (/\/\/|<<|>>|\bgoto\b|[^=~<>]&[^&]|::\w+::/.test(code)) {
            console.log(`Lua 5.3 syntax in ${file}:${i + 1}: ${line.trim()}`);
            bad++;
        }
    });
}
if (bad) process.exit(1);

// Motion.lua ships in both addons (neither needs the other), so the two copies must stay the same file.
const twin = path.join(addonDir, "..", "UndeadRoute", "Motion.lua");
if (fs.existsSync(twin) && fs.readFileSync(twin, "utf8") !== fs.readFileSync(path.join(addonDir, "Core", "Motion.lua"), "utf8")) {
    console.log("Core/Motion.lua and UndeadRoute/Motion.lua differ: copy the changed one over the other.");
    process.exit(1);
}

// A page's icon is named in Core/Skin.lua; a missing file shows as a green square in the game.
const iconList = /for key in \(([\s\S]*?)\):gmatch/.exec(fs.readFileSync(path.join(addonDir, "Core", "Skin.lua"), "utf8"));
const icons = iconList ? iconList[1].replace(/[".]/g, " ").trim().split(/\s+/).concat("search", "boss") : [];
const noIcon = icons.filter((name) => !fs.existsSync(path.join(addonDir, "Media", "Icons", name + ".tga")));
if (icons.length < 20 || noIcon.length) {
    console.log("Missing in Media/Icons: " + (noIcon.join(", ") || "the list in Core/Skin.lua was not found"));
    process.exit(1);
}

// Ashen Light's textures: a path in the code with no file, or a file the game can't draw.
const ashen = new Set();
for (const m of fs.readFileSync(path.join(addonDir, "Core", "Skin.lua"), "utf8").matchAll(/MEDIA \.\. "(\w+)"/g)) ashen.add(m[1]);
for (const name of ashen) {
    const file = path.join(addonDir, "Media", "Ashen", name + ".tga");
    const d = fs.existsSync(file) ? fs.readFileSync(file) : null;
    const pow2 = (n) => n > 0 && (n & (n - 1)) === 0;
    const w = d && d.readUInt16LE(12), h = d && d.readUInt16LE(14);
    if (!d || d[2] !== 2 || d[16] !== 32 || !pow2(w) || !pow2(h) || d.length < 18 + w * h * 4 || (name.startsWith("Edge") && w !== h * 8)) {
        console.log("Media/Ashen/" + name + ".tga: missing, or not an uncompressed 32-bit TGA with power-of-two sides");
        process.exit(1);
    }
}
if (ashen.size < 8) {
    console.log("Media/Ashen: the texture names in Core/Skin.lua were not found");
    process.exit(1);
}

let L;

function run(code, name) {
    if (lauxlib.luaL_loadbuffer(L, to_luastring(code), null, to_luastring("@" + name)) !== lua.LUA_OK
        || lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) {
        console.log("ERROR in " + name + ": " + to_jsstring(lua.lua_tostring(L, -1)));
        process.exit(1);
    }
}

const quote = (file) => "[==========[" + fs.readFileSync(path.join(addonDir, file), "utf8") + "]==========]";
// Once in each look that draws its own way: Ashen Light and the game's (TEST_LOOK in test.lua).
for (const look of ["ashen", "game"]) {
    console.log("=== look: " + look);
    L = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(L);
    run(`TEST_LOOK = "${look}"`, "look");
    run("ADDON_FILES = {\n" + files.map((f) => `  { "${f}", ${quote(f)} },`).join("\n") + "\n}", "files");
    run("COMPANION_FILES = {\n" + companion.map((f) => `  { "${f}", ${quote("LoadTimer/" + f)} },`).join("\n") + "\n}", "companion");
    run(fs.readFileSync(path.join(__dirname, "stub.lua"), "utf8"), "stub.lua");
    const script = process.argv.includes("--bench") ? "bench.lua" : "test.lua";
    run(fs.readFileSync(path.join(__dirname, script), "utf8"), script);
}
