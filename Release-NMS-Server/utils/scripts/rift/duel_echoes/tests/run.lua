package.path="quests/lua_modules/?.lua;"..(arg[1] or "C:/EQEMU/build/bin/RelWithDebInfo/quests/lua_modules").."/?.lua;"..package.path
local json=require("json")
local LOG=os.tmpname()
local db={}
eq={get_data=function(k) return db[k] or "" end,set_data=function(k,v) db[k]=v end,delete_data=function(k) db[k]=nil end}
package.loaded.laststand_config={reward={currency_id=4}}
local function noop() end
local function yes() return true end
local function no() return false end
local function zero() return 0 end
local c={valid=true,GetBucket=function(_,k) return db[k] or "" end,SetBucket=function(_,k,v) db[k]=v end,
    AddAlternateCurrencyValue=function(self,id,n) assert(id==4) self.paid=(self.paid or 0)+n end,
    Message=noop,CharacterID=function() return 42 end,IsLD=no,IsRaidGrouped=no,IsGrouped=no,IsDead=no,GetGM=no,
    Admin=zero,GetX=zero,GetZ=zero,GetY=zero,GetHeading=zero,GetLevel=function() return 65 end}

local C=require("duel_echoes_config")
C.stats.log_path=LOG
local D=require("echo_records")
local R=require("echo_rules")
local B=require("echo_build")
local A=require("echo_arena")
local now=os.time{year=2027,month=1,day=4,hour=0}
assert(R.week(now-1)=="20261228" and R.week(now)=="20270104")
assert(R.combo(2+64+2048,1)=="CLR/MNK/WIZ")
assert(R.combo(0,12)=="WIZ")
local k,d=R.scale(9)
assert(math.abs(k-2.35794769)<.001 and d==1+(k-1)/2)
C.scale.mode="additive"
assert(R.scale(4)==1.4)
C.scale.mode="compound"
local rows={}
for i=1,13 do R.insert(rows,{char=i,wins=i,seconds=i*20,date=i,result="loss"}) end
assert(#rows==10 and rows[1].wins==13)
R.insert(rows,{char=13,wins=13,seconds=220,date=50,result="loss"})
assert(rows[1].date==50 and #rows==10)
local reward={char=42,wins=10,result="timeout"}
assert(C.gm_only==false)
assert(R.pay(reward,9,0)==625 and R.pay(reward,10,58)==575) -- 10x50 + 25 + 50 (+50 new best); uncapped
reward.gm=true
assert(R.pay(reward,0,0)==0)
reward.gm=false
reward.result="void"
assert(R.pay(reward,0,0)==0)
local time=os.time
os.time=function(t) if t then return time(t) end return now end
eq.clock=os.time
local id,gem=77,1
C.enabled,C.verified,C.entry.keeper_npc_id=true,true,1900
C.sample.enabled=false  -- the classic flow first; the Cuddles sample has its own test below
local function empty() return {} end
local function invalid() return {valid=false} end
local function pool() return 5000 end
c.AccountID=function() return 101 end
c.GetCleanName=function() return "Test" end
c.GetClassesBitmask=function() return 1 end
c.GetClass=c.GetClassesBitmask
c.GetInventory=function() return {GetItem=invalid} end
c.FindMemmedSpellBySlot=function() return gem end
c.GetPet=invalid
c.GetSkill=zero
c.GetMemmedSpells,c.GetLearnedDisciplines,c.GetBuffs=empty,empty,empty
c.GetInvul=function() return false end
c.GMMove,c.MovePC,c.MovePCInstance=noop,noop,noop
c.GetY=function() return -44.6 end
c.GetHP=function() return 1000 end
c.Damage=function() end
c.GetClassesBitmask=function() return 1 end
c.GetX=function() return 516 end
c.GetFeigned,c.IsCasting=no,no
for _,n in ipairs({"GetAC","GetATK","GetMR","GetCR","GetFR","GetDR","GetPR","GetMaxHP","GetMaxMana","GetMaxEndurance","GetMana","GetEndurance"}) do c[n]=pool end
c.SetHP,c.SetMana,c.SetEndurance,c.BuffFadeDetrimental=noop,noop,noop,noop
local m={valid=true,GetNPCTypeID=function() return 1902 end,CastToNPC=function(self) return self end,
    GetMaxMana=pool,GetBuffs=empty,GetPet=invalid,GetX=c.GetX,GetY=c.GetY,SetFlyMode=noop,GMMove=noop,SetSpecialAbility=noop,IsRooted=no,GetHeading=zero,FaceTarget=noop,GetNPCStat=zero,GetCleanName=function() return "Echo" end,IsCasting=no,IsMezzed=no,IsStunned=no,
    CheckLoS=yes,IsEngaged=yes,GetHPRatio=pool,GetMana=pool}
for _,n in ipairs({"SetLevel","CloneAppearance","TempName","SetSlotTint","SetSpecialAbility","ModifyNPCStat","SetMana","SetHP","AddToHateList","WipeHateList","Depop","SetPseudoRoot"}) do m[n]=noop end
eq.get_zone_instance_id=zero
eq.get_zone_id_by_name,eq.get_zone_id=pool,pool
eq.check_instance_by_char_id=yes
eq.assign_to_instance_by_char_id=noop
eq.create_instance=function() return id end
eq.get_entity_list=function() return {GetMobList=function() return {entries=noop} end,
    GetNPCByNPCTypeID=function() return m end,GetClientByCharID=function() return c end} end
eq.spawn2=function() return m end
dofile("quests/thevoida/Keeper_of_Echoes.lua")
-- VF 12-20 GM test mode: a status-1 player is refused, a status-80 GM gets in but is unranked/unpaid
do
    local said
    c.Message=function(self,t,s) said=s end
    C.gm_only=true
    c.Admin=function() return 1 end
    created=false
    local ci=eq.create_instance
    eq.create_instance=function(...) created=true return ci(...) end
    event_say{other=c,message="enter"}
    assert(said=="The mirror is not ready yet." and not created, "gm_only must refuse status 1")
    eq.create_instance=ci
    C.gm_only=false
    c.Admin=zero
    c.Message=noop
end
print("PASS: GM test mode refuses status 1")
local function advance(t) now=now+t A.tick(m) end
local function enter()
    db.de_account_101=nil
    id=id+1
    eq.get_zone_instance_id=zero
    event_say{other=c,message="enter"}
    eq.get_zone_instance_id=eq.create_instance
    A.enter(c)
    advance(10)
    advance(1)
    return D.read("entry_"..id).uid
end
local uid=enter()
advance(15)
A.killed(m)
advance(1)
advance(30)
advance(10)
assert(A.death(c)==1)
advance(1)
assert(D.read("run_"..uid).wins==1 and c.paid==100)
D.claim(c)
D.collect()
assert(#D.read("top_all")==1 and c.paid==100)
uid=enter()
gem=2
advance(1)
assert(D.read("run_"..uid).result=="void")
uid=enter()
local inv=c.GetInventory
c.GetInventory=function() return {GetItem=function(_,slot)
    return {valid=slot==13,GetID=pool,GetAugmentItemID=zero}
end} end
advance(1)
assert(D.read("run_"..uid).result=="void")
c.GetInventory=inv
uid=enter()
A.killed(m)
A.death(c)
advance(1)
assert(D.read("run_"..uid).wins==0 and c.paid==100)
uid=enter()
advance(181)
assert(D.read("run_"..uid).result=="timeout")
print("PASS: scaling, combo, weekly reset, caps, ranks, countdown, win, rest, loss, claim, snapshot void, tie and timeout")

-- VF 12-20: Captain Cuddles measures the player, round 1 Echo HP = D x first_round_s
do
    C.sample.enabled=true
    local logs={}
    local dbg=eq.debug
    eq.debug=function(s) logs[#logs+1]=s end
    m.Heal=noop
    c.GetUltimateOwner=function(self) return self end
    c.IsClient=yes
    c.CastToClient=function(self) return self end
    c.valid=true
    local el=eq.get_entity_list
    eq.get_entity_list=function() local t=el() t.GetMobID=function() return c end return t end
    local built
    local B=require("echo_build")
    local bb=B.build
    B.build=function(a,mm,cc,w,dps) built=dps return bb(a,mm,cc,w,dps) end
    uid=enter()                       -- 11 s pass with no hits: still measuring
    for s=1,20 do A.cuddles_damage({damage=40000,entity_id=1}) advance(1) end
    advance(1)
    local found
    for _,l in ipairs(logs) do if l:find("40000 DPS measured") then found=true end end
    assert(found,"sample must measure 40000 DPS: "..table.concat(logs," | "))
    advance(11)                       -- countdown, then the Echo spawns
    assert(built==40000,"round 1 Echo must be built from D, got "..tostring(built))
    eq.debug=dbg
    B.build=bb
    eq.get_entity_list=el
end
print("PASS: Captain Cuddles sample sets D; round 1 Echo HP from D")

-- 12-25: never hitting Captain Cuddles ends the run unpaid and sends the player home
do
    local moved,said,paid=0,{},c.paid
    local mp,msg=c.MovePC,c.Message
    c.MovePC=function() moved=moved+1 end
    c.Message=function(_,_,x) said[#said+1]=x end
    uid=enter()                       -- 11 s in
    advance(48)
    assert(not D.read("run_"..uid) and moved==0,"sent back too early")
    advance(1)
    local run=D.read("run_"..uid)
    assert(run and run.result=="void" and run.wins==0 and moved==1 and c.paid==paid)
    assert(table.concat(said," "):find("never hit Captain Cuddles"))
    advance(5)
    assert(moved==1,"only sent back once")
    c.MovePC,c.Message=mp,msg
end
print("PASS: never hitting Captain Cuddles sends you back unpaid")

-- 12-25: the run is complete at 10 wins
do
    C.sample.enabled=false
    local paid,said,msg=c.paid,{},c.Message
    c.Message=function(_,_,x) said[#said+1]=x end
    uid=enter()
    for n=1,10 do
        assert(not D.read("run_"..uid),"ended before round "..n)
        advance(15) A.killed(m) advance(1)
        if n<10 then advance(C.rounds.rest_s) advance(C.rounds.countdown_s) advance(1) end
    end
    local run=D.read("run_"..uid)
    assert(run and run.result=="complete" and run.wins==10)
    assert(c.paid-paid==625,"round 10 pays 500 + 25 + 50 + 50 best, got "..(c.paid-paid))
    c.Message=msg
    C.sample.enabled=true
end
print("PASS: complete at round 10, 625 marks")

-- Combat policies with real priority, reuse, cast gap, and buff handling.
for _,n in ipairs({"gate","succor","teleport","translocate","charm","summon_pet","mesmerize","fear","stun","debuff"}) do eq["is_"..n.."_spell"]=no end
eq.is_valid_spell=yes
eq.is_stackable_dot=no
eq.is_gate_spell=function(n) return n==1 end
eq.is_effect_in_spell=function(n,spa) return n==5 and spa==99 end
eq.is_beneficial_spell=function(n) return n==3 or n==4 end
eq.is_regular_single_target_heal_spell=eq.is_beneficial_spell
eq.is_damage_spell=yes
eq.get_spell=function() return {Mana=zero,EndurCost=zero,Range=pool,RecastTime=pool,CastTime=zero} end
c.GetMemmedSpells=function() return {1,2,3} end
m.FindBuff,c.FindBuff=no,no
m.GetID,c.GetID=pool,zero
local casts={}
m.CastSpell=function(_,spell,target) table.insert(casts,{spell,target}) return true end
local function buff(id)
    return {GetSpellID=function() return id end,GetTicsRemaining=function() return 8 end,GetCasterLevel=pool}
end
local buffs={}
m.ApplySpellBuff=noop
m.SetBuffDuration=function(_,id,duration) buffs[id]=duration end
local a=B.snapshot(c)
assert(#a.skills==2)
B.build(a,m,c,0)
m.GetHPRatio=function() return 20 end
B.tick(a,m,c,.1)
assert(#casts==0)
B.tick(a,m,c,1)
assert(casts[1][1]==3 and casts[1][2]==5000)
c.GetBuffs=function() return {buff(4)} end
m.GetBuffs=function() return {buff(5)} end
B.tick(a,m,c,1.2)
assert(buffs[4]==8 and buffs[5]==8 and #casts==1)
m.GetBuffs=empty
B.tick(a,m,c,2)
m.GetBuffs=function() return {buff(5)} end
B.tick(a,m,c,3)
assert(buffs[5]==4 and casts[2][1]==2 and casts[2][2]==0)
print("PASS: blocked gate, reaction, emergency heal, recast, damage, buff mirror and root diminishing returns")

-- 12-25: the fight log, where the damage came from, and an Echo that errors
do
    local lines={}
    for l in io.lines(LOG) do lines[#lines+1]=json.decode(l) end
    local n={}
    for _,l in ipairs(lines) do n[l.ev]=(n[l.ev] or 0)+1 assert(l.uid and l.name=="Test" and l.at) end
    assert(n.round>=4 and n.finish>=5 and n.sample==1,"log events missing")
    local paid
    for _,l in ipairs(lines) do if l.ev=="finish" and l.wins==1 and l.result=="loss" then paid=l.marks end end
    assert(paid==100,"logged marks must match the payout, got "..tostring(paid))

    C.sample.enabled=false
    m.GetHPRatio=function() return 37 end
    m.IsPet=no m.GetBuffs=empty c.GetBuffs=empty
    local el=eq.get_entity_list
    eq.get_entity_list=function() local t=el() t.GetMobID=function() return m end return t end
    local said={}
    c.Message=function(_,_,x) said[#said+1]=x end
    local bt=B.tick
    B.tick=function() error("boom") end
    -- real damage path: player_hit resizes the blow, the client loses that much
    local hp=5000
    c.GetHP=function() return hp end
    c.Damage=function(self) local got=A.player_hit{self=self,entity_id=1,damage=1,spell_id=65535} hp=5000-got end
    enter()
    for i=1,40 do advance(1) end
    A.player_hit{self=c,entity_id=1,damage=5,spell_id=77}
    A.death(c)
    advance(1)
    B.tick=bt
    eq.get_entity_list=el
    local text=table.concat(said,"\n")
    assert(text:find("What hurt you: ") and text:find("37%% health left"),text)
    local err,last
    for l in io.lines(LOG) do l=json.decode(l) if l.ev=="error" then err=l end if l.ev=="round" then last=l end end
    assert(err and err.why:find("boom"),"an Echo error must be logged for ordinary players")
    assert(not text:find("Echo error"),"players never see the raw error")
    assert(last.by.strikes and last.by.spells and last.by["Mirror Rampage"] and last.echo_left==37)
    print(text:match("What hurt you[^\n]*"))
    -- an unwritable log changes nothing
    C.stats.log_path="/no/such/dir/x.log"
    enter()
    C.stats.log_path=LOG
    os.remove(LOG)
end
print("PASS: fight log, feedback, Echo errors, unwritable log")
