// Runs ZodUI outside the game: loads the files the .toc lists into a Lua VM with a
// stubbed WoW API (stub.lua) and drives them through test.lua.
//   node tools/run.js              every test
//   node tools/run.js kept counts  only these files of tools/tests
// test.lua is one play session; each file in tools/tests runs in a Lua of its own (see tests/_world.lua).
// The Lua VM (fengari) is installed by `npm ci` in tools. With LuaJIT on the PATH (or its path in LUAJIT) the same
// tests run there in a few seconds; --fengari keeps to the slow one.
const fs = require("fs");
const path = require("path");

const vm = require("./vm.js");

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

// A page's icon is named in Core/Skin.lua; a missing file shows as a green square in the game.
const iconList = /for key in \(([\s\S]*?)\):gmatch/.exec(fs.readFileSync(path.join(addonDir, "Core", "Skin.lua"), "utf8"));
const icons = iconList ? iconList[1].replace(/[".]/g, " ").trim().split(/\s+/).concat("search", "boss") : [];
const noIcon = icons.filter((name) => !fs.existsSync(path.join(addonDir, "Media", "Icons", name + ".tga")));
if (icons.length < 20 || noIcon.length) {
    console.log("Missing in Media/Icons: " + (noIcon.join(", ") || "the list in Core/Skin.lua was not found"));
    process.exit(1);
}

// The looks' textures (Ashen Light's, Halo's, Signal's): a path in the code with no file, or a file the game can't draw.
const skin = fs.readFileSync(path.join(addonDir, "Core", "Skin.lua"), "utf8");
const ashen = new Set(), halo = new Set(["Check"]), signal = new Set(["Check"]), enamel = new Set(["Check"]); // Check: by look.dir in ApplySkin
for (const m of skin.matchAll(/MEDIA \.\. "(\w+)"/g)) ashen.add(m[1]);
for (const m of skin.matchAll(/HALO \.\. "(\w+)"/g)) halo.add(m[1]);
for (const m of skin.matchAll(/SIGNAL \.\. "(\w+)"/g)) signal.add(m[1]);
for (const m of skin.matchAll(/ENAMEL \.\. "(\w+)"/g)) enamel.add(m[1]);
const looks = [...[...ashen].map((n) => ["Ashen", n]), ...[...halo].map((n) => ["Halo", n]), ...[...signal].map((n) => ["Signal", n]), ...[...enamel].map((n) => ["Enamel", n])];
for (const [look, name] of looks) {
    const file = path.join(addonDir, "Media", look, name + ".tga");
    const d = fs.existsSync(file) ? fs.readFileSync(file) : null;
    const pow2 = (n) => n > 0 && (n & (n - 1)) === 0;
    const w = d && d.readUInt16LE(12), h = d && d.readUInt16LE(14);
    if (!d || d[2] !== 2 || d[16] !== 32 || !pow2(w) || !pow2(h) || d.length < 18 + w * h * 4 || (name.startsWith("Edge") && w !== h * 8)) {
        console.log("Media/" + look + "/" + name + ".tga: missing, or not an uncompressed 32-bit TGA with power-of-two sides");
        process.exit(1);
    }
}
if (ashen.size < 8 || halo.size < 4 || signal.size < 4 || enamel.size < 4) {
    console.log("Media/Ashen, Media/Halo, Media/Signal or Media/Enamel: the texture names in Core/Skin.lua were not found");
    process.exit(1);
}

const quote = (file) => "[==========[" + fs.readFileSync(path.join(addonDir, file), "utf8") + "]==========]";
const tool = (file) => ({ name: path.basename(file), code: fs.readFileSync(path.join(__dirname, file), "utf8") });
const world = [
    { name: "files", code: "ADDON_FILES = {\n" + files.map((f) => `  { "${f}", ${quote(f)} },`).join("\n") + "\n}" },
    { name: "companion", code: "COMPANION_FILES = {\n" + companion.map((f) => `  { "${f}", ${quote("LoadTimer/" + f)} },`).join("\n") + "\n}" },
    tool("stub.lua"),
];
const args = process.argv.slice(2);
const only = args.filter((a) => !a.startsWith("--"));
let ok = true;
if (args.includes("--bench")) ok = vm.run([...world, tool("bench.lua")]); // its numbers compare only on the same VM
else {
    const tests = fs.readdirSync(path.join(__dirname, "tests")).filter((f) => f.endsWith(".lua") && !f.startsWith("_"))
        .filter((f) => !only.length || only.includes(f.replace(".lua", "")));
    if (only.length && tests.length !== only.length) {
        console.log("No such file in tools/tests: " + only.join(" "));
        process.exit(1);
    }
    const fast = !args.includes("--fengari");
    console.log("Lua: " + vm.which(fast));
    for (const f of tests) ok = vm.run([...world, tool("tests/_world.lua"), tool("tests/" + f)], fast) && ok;
    if (!only.length) ok = vm.run([...world, tool("test.lua")], fast) && ok;
    console.log(ok ? "Every test passed" : "SOME TESTS FAILED");
}
process.exit(ok ? 0 : 1);
