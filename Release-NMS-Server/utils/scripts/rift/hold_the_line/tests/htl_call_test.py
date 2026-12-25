"""Call of Heroes / Avengers, Assemble: python tests/htl_call_test.py [htl_call.lua] (from hold_the_line/)."""
import sys
from lupa import lua51
L = lua51.LuaRuntime()
L.globals().SRC = open(sys.argv[1] if len(sys.argv) > 1 else "lua_modules/htl_call.lua").read()
L.execute(r'''
local none = {valid=false}
local function who(id, o)
  local c = {valid=true, id=id, hp=100, client=true, msgs={}, moves={}}
  for k,v in pairs(o or {}) do c[k]=v end
  function c:GetID() return self.id end
  function c:IsClient() return self.client end
  function c:CastToClient() return self.client and self or none end
  function c:GetHP() return self.hp end
  function c:IsDead() return self.dead or false end
  function c:GetX() return 10 end  function c:GetY() return 20 end
  function c:GetZ() return 30 end  function c:GetHeading() return 40 end
  function c:GetCleanName() return "Caller" end
  function c:Message(_, m) self.msgs[#self.msgs+1]=m end
  function c:GMMove() self.gm=true end
  function c:MovePCInstance(...) self.moves[#self.moves+1]={...} end
  return c
end
local me, near, dead, npc, away = who(1), who(2), who(3,{hp=0}), who(4,{client=false}), who(5)
local here = {[1]=me,[2]=near,[3]=dead}
local inst=87
eq = {get_zone_id=function() return 317 end, get_zone_instance_id=function() return inst end,
  get_entity_list=function() return {
    GetClientByID=function(_,id) return here[id] or none end, GetMobID=function(_,id) return here[id] or none end} end}
local function team(t) return {valid=true, GetMember=function(_,i) return t[i+1] or none end} end
local M = assert(loadstring(SRC))()
local all = {me,near,dead,npc,away}
for _, raid in ipairs{false,true} do
  me.msgs, near.moves = {}, {}
  me.GetGroup=function() return raid and none or team(all) end
  me.GetRaid=function() return raid and team(all) or none end
  M.call(me, raid)
  local m = near.moves[1]
  assert(#near.moves==1 and not near.gm, "the living ally here must be moved by its own client")
  assert(m[1]==317 and m[2]==87 and m[3]==10 and m[4]==20 and m[5]==30 and m[6]==40, "wrong place")
  assert(#dead.moves==0 and #npc.moves==0 and #away.moves==0 and #me.moves==0, "moved someone it should not")
  assert(me.msgs[1]=="You call 1 hero to your side.", me.msgs[1])
end
inst=0; near.moves={}; M.call(me,true); assert(near.moves[1][2]==-1, 'main copy must not be re-sharded')
all = {me,dead}; me.msgs={}; M.call(me,true); assert(me.msgs[1]:find("No one here"))
me.GetGroup=function() return none end; me.msgs={}; M.call(me,false); assert(me.msgs[1]:find("aren't in a group"))
''')
print("PASS: Call of Heroes and Avengers, Assemble")
