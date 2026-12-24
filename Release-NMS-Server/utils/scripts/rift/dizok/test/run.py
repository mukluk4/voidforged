"""Runs the event's offline tests with lupa (Lua 5.1), on the strict mock world of the Exodus tests.
Usage: python run.py [file.lua] (default test_dizok.lua). Exit code 1 on an error or a failed check.
The Herald is not in the package: the test makes one from ../contracts/herald (or HERALD=<file>) with patches/edit_live.py."""
import glob, os, re, subprocess, sys, tempfile
import lupa.lua51 as l
here = os.path.dirname(os.path.abspath(__file__)).replace("\\", "/")
root = os.path.dirname(here)
herald = os.path.join(root, "quests/thevoida/1210100.lua")
made = not os.path.exists(herald) or "HERALD" in os.environ
if made:
    world = tempfile.TemporaryDirectory()               # the package as installed: our quests plus the edited Herald
    subprocess.run(["cp", "-R", os.path.join(root, "quests"), world.name], check=True)
    os.makedirs(os.path.join(world.name, "quests/thevoida"), exist_ok=True)
    subprocess.run([sys.executable, os.path.join(root, "patches/edit_live.py"), "herald",
                    os.environ.get("HERALD", os.path.join(root, "../contracts/herald/1210100.lua")),
                    os.path.join(world.name, "quests/thevoida/1210100.lua")], check=True)
L = l.LuaRuntime(unpack_returned_tuples=True)
L.globals().EXO = (world.name if made else root).replace("\\", "/")
L.execute(f"math.randomseed({os.environ.get('SEED', 1)})")
paths = ["lua_modules", "test", "../exodus/test", "../seb_siege/lua_modules", "../exodus/lua_modules", "../pit_fights/lua_modules", "../heist/lua_modules", "../duel_echoes/lua_modules",
         "../contracts/lua_modules", "../chest_day/lua_modules", "../weekly_events/lua_modules", "../lua_modules",
         "../deep_501/files/lua_modules", "../../../../../Release-NMS-Quests/lua_modules"]
L.execute('package.path = "' + ";".join(f"{root}/{p}/?.lua" for p in paths) + ';" .. package.path')
# The loop must hold its list (see entries() in dizok_core.lua)
for f in glob.glob(os.path.join(root, "**", "*.lua"), recursive=True):
    for i, line in enumerate(open(f, encoding="utf-8"), 1):
        if re.search(r"List\(\)\.entries", line) and not line.lstrip().startswith("--") and "1210100" not in f:
            sys.exit(f"{f}:{i}: loops over a list nobody holds")
run = L.eval('function(p) local f, e = loadfile(p) if not f then error(e) end return f() end')
try:
    ok = run(os.path.join(here, sys.argv[1] if len(sys.argv) > 1 else "test_dizok.lua"))
except Exception as e:
    print("LUA ERROR:", e); sys.exit(1)
sys.exit(1 if ok is False else 0)
