"""A #reload quest in the middle of a rift: python reload_test.py <dir with lua_modules> <Rift_Controller.lua>
Runs the real rift_core and controller against a small fake server; a "reload" is a new Lua state with the same
saved buckets, the same NPCs and no spawn event, as on the server."""
import sys, pathlib
from lupa import lua51
mods, ctl = (pathlib.Path(p).resolve().as_posix() for p in sys.argv[1:3])
MOCK = r'''
package.path = MODS .. "/?.lua;" .. package.path
local real = os.time
os.time = function(t) if t then return real(t) end return W.now end
local anything
anything = setmetatable({}, {__index=function() return function() return anything end end, __call=function() return anything end})
local client = {valid=true, Message=function(_,_,m) W.say(m) end, CharacterID=function() return 7 end,
  GetX=function() return 1 end, GetY=function() return 1 end, GetZ=function() return 1 end, GetHeading=function() return 0 end}
setmetatable(client, {__index=function() return function() return 0 end end})
local function list() local done=false return {entries=function() if not done then done=true return client end end} end
eq = setmetatable({
  get_zone_instance_id=function() return 77 end, get_zone_instance_version=function() return 1 end,
  get_zone_short_name=function() return "grelleth" end, get_zone_id=function() return 1 end,
  get_data=function(k) return W.get(k) end, set_data=function(k,v) W.set(k,v) end, delete_data=function(k) W.set(k,"") end,
  set_timer=function(n) W.timer(n,true) end, stop_timer=function(n) W.timer(n,false) end,
  spawn2=function(id) W.spawn(id) return anything end, debug=function() end,
  get_characters_in_instance=function() return {} end,
  get_entity_list=function() return setmetatable({GetClientList=list, IsMobSpawnedByNpcTypeID=function(_,id) return W.up(id) end,
    GetNPCList=function() return {entries=function() end} end, GetMobList=function() return {entries=function() end} end},
    {__index=function() return function() return anything end end}) end,
}, {__index=function() return function() return 0 end end})
rift = require("rift_core")
rift.in_rift = function() return true end
rift.log = function(ev) W.say("LOG " .. ev) end
rift.grant_rewards = function() W.say("PAID") end
dofile(CTL)
'''
class World:
    def __init__(s): s.now=1800000000; s.data={"gr_tier_77":"500","gr_start_77":str(1800000000)}; s.timers=set(); s.said=[]; s.npcs=[]; s.load()
    def load(s):
        s.L=lua51.LuaRuntime(); g=s.L.globals(); g.MODS=mods; g.CTL=ctl
        g.W=s.L.table_from({"now":s.now,"say":s.said.append,"get":lambda k:s.data.get(k,""),"set":s.data.__setitem__,
            "timer":lambda n,on:(s.timers.add if on else s.timers.discard)(n),"spawn":s.npcs.append,"up":lambda i:i in s.npcs})
        s.L.execute(MOCK)
    def run(s,code): return s.L.execute(code)
    def spawn(s): s.run("event_spawn{self={}}")
    def tick(s,n=1):
        for _ in range(n):
            s.now+=1; s.L.globals().W.now=s.now
            if "rift_master_tick" in s.timers: s.run('event_timer{self={},timer="rift_master_tick"}')
def begin():
    w=World(); w.spawn(); w.tick(3); return w
def pct(w): return int(w.run("return rift.percent()"))
def kill(w,n):
    need=w.run("return require('rift_config').progress_required or 10000")
    for _ in range(n): w.run("rift.add_progress(%d,1,1,1,0)"%(need/20))
bad=[]
def check(name,ok):
    print(("ok   " if ok else "FAIL ")+name); 
    if not ok: bad.append(name)
# 1. mid-rift
w=begin(); kill(w,8); before=pct(w); w.load(); w.tick(2)
check("timer still running after a reload (at %d%%)"%before, "rift_master_tick" in w.timers and before>0)
check("progress kept", pct(w)==before)
kill(w,2); check("kills still count", pct(w)>before)
check("players are told once", sum("resumes at" in str(x) for x in w.said)==1); w.tick(5)
check("and only once", sum("resumes at" in str(x) for x in w.said)==1)
g=w.run("return rift.NPC.GUARDIAN"); kill(w,20)
check("the Guardian arrives, one of it", w.npcs.count(g)==1)
# 2. Guardian up, then a second reload
w.load(); w.tick(2); check("Guardian not doubled by a reload", w.npcs.count(g)==1)
w.run("rift.complete(1,1,1,0)"); check("the kill clears and pays once", w.said.count("PAID")==1 and "LOG clear" in w.said)
# 3. after the clear
w.tick(2); w.timers.add("rift_master_tick"); p=w.npcs.count(w.run("return rift.NPC.PORTAL")); w.load(); w.tick(3)
check("a finished rift stays finished", w.said.count("PAID")==1 and "rift_master_tick" not in w.timers and w.npcs.count(w.run("return rift.NPC.PORTAL"))==p)
# 4. time still runs out
w=begin(); kill(w,4); w.load(); w.tick(2); w.now+=100000; w.tick(1)
check("time still runs out after a reload", "LOG fail" in w.said and "rift_master_tick" not in w.timers)
# 5. no reload: nothing new
w=begin(); w.tick(10); check("without a reload the rift starts once", w.said.count("LOG start")==1)
sys.exit(bool(bad))
