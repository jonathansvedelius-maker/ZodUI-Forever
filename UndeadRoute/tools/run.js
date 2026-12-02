// Loads the addon in a Lua VM with a stubbed WoW API and drives it.
// harness.lua (an Undead Paladin, the window and the reminders) and races.lua (every race and
// faction) each run in a Lua state of their own.
const fs = require("fs");
const path = require("path");
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");

const dir = process.argv[2];

// The game keeps the built quest lists between logins, under a key that holds Build.lua's ns.BUILD. A change to
// Build.lua that leaves the number alone would leave players with the lists of the old code, so that stops here:
// tools/build.lock remembers the file each number stood for. Raise ns.BUILD (or, for a change that cannot alter
// what is built, such as a comment: node tools/run.js . --same-build) and the lock follows.
{
    const crypto = require("crypto");
    const text = fs.readFileSync(path.join(dir, "Build.lua"), "utf8").split("\r\n").join("\n");
    const build = (text.match(/^ns[.]BUILD = ([0-9]+)/m) || [])[1];
    const hash = crypto.createHash("sha256").update(text).digest("hex");
    const lockFile = path.join(__dirname, "build.lock");
    const [lockBuild, lockHash] = fs.existsSync(lockFile) ? fs.readFileSync(lockFile, "utf8").trim().split(" ") : [];
    if (!build) {
        console.log("Build.lua has no ns.BUILD = <number> line.");
        process.exit(1);
    }
    if (hash !== lockHash) {
        if (build === lockBuild && !process.argv.includes("--same-build")) {
            console.log("Build.lua changed but ns.BUILD is still " + build + ": raise it, so quest lists kept by the old code are built again"
                + " (or run with --same-build when the change cannot alter what is built).");
            process.exit(1);
        }
        fs.writeFileSync(lockFile, build + " " + hash + "\n");
    }
}
const quote = (file) => () => "[==========[" + fs.readFileSync(path.join(dir, file), "utf8") + "]==========]";

for (const script of ["harness.lua", "races.lua"]) {
    const L = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(L);
    const code = fs.readFileSync(path.join(__dirname, script), "utf8")
        .replace("@DATA@", quote("Data.lua"))
        .replace("@GEN@", quote("Generated.lua"))
        .replace("@BUILD@", quote("Build.lua"))
        .replace("@REC@", quote("Recorded.lua"))
        .replace("@RECORDER@", quote("Recorder.lua"))
        .replace("@MOTION@", quote("Motion.lua"))
        .replace("@FDB@", quote("tools/foreverdb-sample.lua"))
        .replace("@ROUTE@", quote("Route.lua"))
        .replace("@WINDOW@", quote("Window.lua"))
        .replace("@GUIDE@", quote("Guide.lua"))
        .replace("@CORE@", quote("Core.lua"));
    if (lauxlib.luaL_loadbuffer(L, to_luastring(code), null, to_luastring(script)) !== lua.LUA_OK
        || lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) {
        console.log("ERROR in " + script + ": " + to_jsstring(lua.lua_tostring(L, -1)));
        process.exit(1);
    }
}
