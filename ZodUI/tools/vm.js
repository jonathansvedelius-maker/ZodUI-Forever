// Runs Lua chunks one after the other in one fresh Lua: in LuaJIT where there is one (the game's Lua is 5.1, as
// LuaJIT's), otherwise in fengari, a Lua 5.3 in JavaScript.
const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawnSync } = require("child_process");

let found;
function luajit() {
    if (found === undefined) {
        const exe = process.env.LUAJIT || "luajit";
        const r = spawnSync(exe, ["-v"], { encoding: "utf8" });
        found = !r.error && r.status === 0 && /^LuaJIT/.test(r.stdout + r.stderr) ? exe : null;
    }
    return found;
}

// chunks: [{ name, code }]. Prints what they print; returns whether all ran to the end.
function run(chunks, fast) {
    return fast && luajit() ? native(chunks) : fengari(chunks);
}

function native(chunks) {
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), "zodui-"));
    try {
        const list = chunks.map((c, i) => {
            const file = path.join(dir, i + ".lua");
            fs.writeFileSync(file, c.code);
            return `{ ${JSON.stringify(file)}, ${JSON.stringify("@" + c.name)} }`;
        });
        const main = path.join(dir, "main.lua");
        fs.writeFileSync(main, `for _, c in ipairs({ ${list.join(", ")} }) do
    local f = assert(io.open(c[1], "rb"))
    local code = f:read("*a")
    f:close()
    local chunk, why = loadstring(code, c[2])
    local ok = chunk ~= nil
    if ok then ok, why = pcall(chunk) end
    if not ok then print("ERROR in " .. c[2]:sub(2) .. ": " .. tostring(why)) os.exit(1) end
end
os.exit(0)`);
        const r = spawnSync(luajit(), [main], { stdio: "inherit" });
        return r.status === 0;
    } finally {
        fs.rmSync(dir, { recursive: true, force: true });
    }
}

function fengari(chunks) {
    const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
    const L = lauxlib.luaL_newstate();
    lualib.luaL_openlibs(L);
    for (const c of chunks) {
        if (lauxlib.luaL_loadbuffer(L, to_luastring(c.code), null, to_luastring("@" + c.name)) !== lua.LUA_OK
            || lua.lua_pcall(L, 0, 0, 0) !== lua.LUA_OK) {
            console.log("ERROR in " + c.name + ": " + to_jsstring(lua.lua_tostring(L, -1)));
            return false;
        }
    }
    return true;
}

module.exports = { run, which: (fast) => (fast && luajit() ? "LuaJIT" : "fengari") };
