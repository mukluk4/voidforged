local C=require("duel_echoes_config")
local R=require("echo_rules")
local D=require("echo_records")
local B=require("echo_build")
local json=require("json")
local A={}
-- One zone process owns the active combat state. A restart invalidates the attempt.
local r,a,row,phase,due,started,missing,lastLock,lastDiag,lastErr,pending_pct,pending_kind
local function clock() return eq.clock() end
local function elapsed(start) return (clock()-start)%4294967.296 end
local function owner(c) return r and c.valid and r.char==c:CharacterID() and not r.result end
local function echo() return eq.get_entity_list():GetNPCByNPCTypeID(C.entry.keeper_npc_id+2) end
-- 12-25: one JSON line per event for the fight monitor. A logging problem never touches the fight.
local function log(ev,t)
    if not C.stats.log_path then return end
    pcall(function()
        t.ev,t.at=ev,os.time()
        if r then t.uid,t.name,t.combo,t.gm=r.uid,r.name,r.combo,r.gm and true or false end
        local line=json.encode(t)
        local f=io.open(C.stats.log_path,"a")
        if f then f:write(line,"\n") f:close() end
    end)
end
-- "Mirror Rampage 46%, strikes 31%, spells 23%": where the damage of a round came from, biggest first
local function sources(by)
    local list,total={},0
    for k,n in pairs(by) do list[#list+1]={k,n} total=total+n end
    if total<=0 then return nil end
    table.sort(list,function(x,y) return x[2]>y[2] end)
    local out={}
    for i=1,math.min(3,#list) do out[i]=string.format("%s %d%%",list[i][1],math.floor(list[i][2]*100/total+.5)) end
    return table.concat(out,", ")
end
local function clear()
    local m=echo()
    if m.valid then
        local pet=m:GetPet()
        if pet.valid then pet:Depop() end
        m:WipeHateList()
        m:Depop()
    end
end
local function restore(c)
    c:BuffFadeDetrimental()
    c:SetHP(c:GetMaxHP())
    c:SetMana(c:GetMaxMana())
    c:SetEndurance(c:GetMaxEndurance())
end
local function report(c,result)
    if not row then return end
    row.seconds=math.max(.01,row.kill or elapsed(started))
    row.result=result
    row.dps=(row.melee+row.spell+row.pet)/row.seconds
    row.incoming=row.taken/row.seconds
    local m=echo()
    row.echo_left=result=="win" and 0 or m.valid and math.floor(m:GetHPRatio()+.5) or nil
    if c.valid then
        row.mana_used=row.mana-c:GetMana()
        row.endurance_used=row.endurance-c:GetEndurance()
        c:Message(15,string.format("Round %d | %s | %.1fs | %.1f DPS | %.1f incoming DPS",row.round,result,row.seconds,row.dps,row.incoming))
        if C.stats.feedback and (result=="loss" or result=="timeout") then
            local from=sources(row.by)
            if from then c:Message(15,"What hurt you: "..from..". Biggest hit: "..row.biggest..".") end
            if row.echo_left then c:Message(15,"Your Echo had "..row.echo_left.."% health left.") end
        end
    end
    log("round",{round=row.round,result=result,seconds=row.seconds,echo_hp=row.hp,echo_left=row.echo_left,dps=row.dps,
        melee=row.melee,spell=row.spell,pet=row.pet,taken=row.taken,by=row.by,biggest=row.biggest,
        max_hp=c.valid and c:GetMaxHP() or nil,measured=r.dps})
    if C.stats.record_rounds then D.write("round_"..r.uid.."_"..row.round,row) end
    row=nil
end
local function finish(c,result,leaving)
    if not r or r.result then return end
    if c.valid and R.signature(c)~=r.signature then result="void" end
    phase="closed"
    report(c,result)
    clear()
    D.finish(r,result)
    log("finish",{result=result,wins=r.wins,fight_s=r.seconds,run_s=r.finished-r.date,
        marks=c.valid and R.pay(r,tonumber(c:GetBucket("de_best")) or 0,0) or nil})
    due=os.time()+C.entry.idle_close_s
    if c.valid and not c:IsLD() then
        D.claim(c)
        if not leaving then c:MovePC(unpack(r.home)) end
    end
end
local function countdown(c)
    c:GMMove(unpack(C.entry.start))
    phase,due="count",os.time()+C.rounds.countdown_s
    c:Message(15,"Round "..(r.wins+1).." begins in "..C.rounds.countdown_s.." seconds.")
end
function A.enter(c)
    if not C.enabled or not C.verified then return end
    local id=eq.get_zone_instance_id()
    local entry=D.read("entry_"..id)
    if not entry or entry.char~=c:CharacterID() or entry.account~=c:AccountID() then
        return c:MoveZone(C.entry.hub_zone)
    end
    if r and r.uid==entry.uid and owner(c) then missing=nil return end
    r=entry
    row,missing,lastLock=nil,nil,0
    -- VF 12-20: say why an entry is refused (was silent)
    local why=D.read("started_"..r.uid) and "this run already started (zone restart?)"
        or D.read("account_"..r.account)~=r.uid and ("account lock mismatch: "..tostring(D.read("account_"..r.account)))
        or R.signature(c)~=r.signature and "your gear, augments, level, classes or gems changed since you entered"
    if why then
        c:Message(13,"[Duel] Run voided: "..why..".")
        eq.debug("Duel of Echoes void on entry for "..c:GetCleanName()..": "..why.." | entry sig "..tostring(r.signature).." | now "..R.signature(c))
        log("void",{why=why})
        return finish(c,"void")
    end
    D.write("started_"..r.uid,true,C.entry.duration)
    local controller=eq.spawn2(C.entry.keeper_npc_id+1,0,0,C.entry.center[1],C.entry.center[2],C.entry.center[3],0)
    if not controller.valid then return finish(c,"void") end
    a=B.snapshot(c)
    if C.sample and C.sample.enabled and not r.dps then return A.sample_start(c) end
    countdown(c)
end
-- ------------------------------------------------ Captain Cuddles: measure the player before round 1 (VF 12-20)
local smp
local function cuddles() return eq.get_entity_list():GetNPCByNPCTypeID(C.sample.npc) end
function A.sample_start(c)
    smp={bins={},since=os.time()}
    phase="sample"
    c:GMMove(unpack(C.entry.start))
    local e=C.entry.enemy
    local w=eq.spawn2(C.sample.npc,0,0,e[1],e[2],e[3],e[4])
    if not w.valid then r.dps=C.sample.floor_dps return countdown(c) end
    c:Message(15,string.format("Captain Cuddles waits for you. Hit him with everything for %d seconds: your Echo will be measured against you. If you don't hit him within %d seconds, you are sent back.",C.sample.window,C.sample.no_hit_s))
end
function A.cuddles_spawn(npc)
    npc=npc:CastToNPC()
    npc:SetFlyMode(1)
    npc:GMMove(unpack(C.entry.enemy))
    npc:SetSpecialAbility(21,1) npc:SetSpecialAbility(39,1)
    for _,n in ipairs({13,14,15,17}) do npc:SetSpecialAbility(n,1) end
    npc:ModifyNPCStat("max_hp","2000000000")
    npc:Heal()
end
function A.cuddles_damage(e)
    if phase~="sample" or not smp or (e.damage or 0)<=0 then return 0 end
    local m=eq.get_entity_list():GetMobID(e.entity_id)
    if not m.valid then return 0 end
    local o=m:GetUltimateOwner()
    if not (o.valid and o:IsClient() and owner(o:CastToClient())) then return 0 end
    local t=clock()
    smp.open=smp.open or t
    local i=math.floor(elapsed(smp.open)/(C.sample.window/C.sample.bins))+1
    if i>=1 and i<=C.sample.bins then smp.bins[i]=(smp.bins[i] or 0)+e.damage end
    return 0
end
local function sample_lock(c,why)
    local list={}
    for i=1,C.sample.bins do list[i]=smp.bins[i] or 0 end
    table.sort(list)
    local n=#list
    local mid=n%2==1 and list[(n+1)/2] or (list[n/2]+list[n/2+1])/2
    local rate=mid/(C.sample.window/C.sample.bins)
    r.dps=math.max(C.sample.floor_dps,rate)
    eq.debug(string.format("Duel sample %s: %.0f DPS measured, D=%.0f (%s)",r.uid,rate,r.dps,why))
    log("sample",{rate=rate,used=r.dps,why=why})
    local w=cuddles()
    if w.valid then w:Depop() end
    smp=nil
    c:Message(15,string.format("Captain Cuddles waddles off. Measured: %.0f damage per second.",r.dps))
    countdown(c)
end
local function start(c)
    local m=eq.spawn2(C.entry.keeper_npc_id+2,0,0,unpack(C.entry.enemy))
    if not m.valid then return finish(c,"void") end
    m=m:CastToNPC()
    -- VF 12-20: the platform isn't in the server's floor map; pin the Echo to it (no drop to the ground below)
    m:SetFlyMode(1)
    m:GMMove(unpack(C.entry.enemy))
    B.build(a,m,c,r.wins,r.dps)
    a.burst_at,a.burst_warned,a.swing_at,a.burst_t,a.crit_t=nil,nil,nil,nil,nil  -- each round's clock starts at 0
    row={uid=r.uid,round=r.wins+1,scale=R.scale(r.wins),hp=a.hp,combo=r.combo,melee=0,spell=0,pet=0,taken=0,by={},biggest=0,
        mana=c:GetMana(),endurance=c:GetEndurance()}
    phase,started,lastErr="fight",clock(),nil
    m:AddToHateList(c,1,0,false)
    c:Message(15,"Fight! "..C.rounds.timer_s.." seconds.")
end
-- VF 12-20: a landed Echo hit on the duelist becomes a share of the duelist's max HP (Seb's model, config hits)
local BURST={BER="Mirror Frenzy",WAR="Mirror Rampage",ROG="Mirror Backstab",MNK="Mirror Flurry of Kicks",
    PAL="Mirror Smite",SHD="Mirror Harm Touch",RNG="Mirror Volley",BST="Mirror Maul",BRD="Mirror Crescendo",
    WIZ="Mirror Blast",MAG="Mirror Blast",NEC="Mirror Blight",ENC="Mirror Mind Spike",CLR="Mirror Judgement",
    DRU="Mirror Storm",SHM="Mirror Curse"}
local ORDER={"BER","ROG","MNK","WAR","SHD","PAL","RNG","BST","BRD","WIZ","MAG","NEC","ENC","CLR","DRU","SHM"}
-- 12-21: Fortitude-type avoidance (SPA 172) and invulnerability (SPA 40) stop the scripted strikes and bursts
local function shielded(c)
    if c:GetInvul() then return true end
    for _,b in pairs(c:GetBuffs()) do
        local id=b:GetSpellID()
        if eq.is_valid_spell(id) and (eq.is_effect_in_spell(id,172) or eq.is_effect_in_spell(id,40)) then return true end
    end
    return false
end
local function burst_name(c)
    local combo=R.combo(c:GetClassesBitmask(),c:GetClass())
    for _,k in ipairs(ORDER) do if combo:find(k) then return BURST[k] end end
    return "Mirror Strike"
end
local burst_floor  -- 12-21: a burst can't kill you from half health or more
local function sized_hit(c,m,pct,floor,kind)
    local hp0=c:GetHP()
    pending_pct,burst_floor,pending_kind=pct,floor,kind
    local ok=pcall(c.Damage,c,m,math.max(1,a.hit or 1),65535,1,false)
    pending_pct,burst_floor,pending_kind=nil,nil,nil
    return ok and math.max(0,hp0-c:GetHP()) or 0
end
function A.player_hit(e)
    local H=C.hits
    if not (H and H.enabled) or phase~="fight" or not row or (e.damage or 0)<=0 or e.is_damage_shield then return 0 end
    if not owner(e.self) then return 0 end
    local src=eq.get_entity_list():GetMobID(e.entity_id)
    if not src.valid then return 0 end
    if src:IsPet() then src=src:GetOwner() end
    if not src.valid or src:GetNPCTypeID()~=C.entry.keeper_npc_id+2 then return 0 end
    local sid=e.spell_id or 0
    local band=(sid==0 or sid==65535) and H.melee or (e.is_buff_tic and H.dot or H.spell)
    if (sid==0 or sid==65535) and a then a.melee_at=elapsed(started) end
    local k=R.scale(r.wins)
    local pct,cap
    if pending_pct then  -- a mirror crit or burst sized by the caller
        pct,cap=pending_pct*k,(H.burst and H.burst.ceiling or 60)/100
    else
        pct,cap=math.random(math.floor(band[1]*100),math.floor(band[2]*100))/10000*k,H.ceiling/100
    end
    local n=math.floor(e.self:GetMaxHP()*math.min(pct,cap))
    if burst_floor and e.self:GetHP()*2>=e.self:GetMaxHP() then n=math.min(n,e.self:GetHP()-1) end
    n=math.max(1,math.min(n,2147483647))
    local kind=pending_kind or (band==H.melee and "swings" or band==H.dot and "damage over time" or "spells")
    row.by[kind]=(row.by[kind] or 0)+n
    row.biggest=math.max(row.biggest,n)
    return n
end
function A.damage(e,outgoing)
    if not row or phase~="fight" or e.damage<=0 then return end
    local src=eq.get_entity_list():GetMobID(e.entity_id)
    local physical=e.spell_id<=0 or e.spell_id==65535
    if outgoing then
        if not src.valid then return end
        local master=src:GetUltimateOwner()
        if src:IsClient() and owner(src:CastToClient()) then
            local k=physical and "melee" or "spell"
            row[k]=row[k]+e.damage
        elseif master.valid and master:IsClient() and owner(master:CastToClient()) then row.pet=row.pet+e.damage
        elseif src:IsClient() then row.invalid=true end
    elseif owner(e.self) then
        row.taken=row.taken+(e.counted or e.damage)
        if physical and src.valid and src:GetNPCTypeID()==C.entry.keeper_npc_id+2 then B.proc(a,src,e.self) end
    end
end
function A.killed(m)
    if phase=="fight" and row and m:GetNPCTypeID()==C.entry.keeper_npc_id+2 then
        row.kill=elapsed(started)
        phase="pending"
    end
end
function A.death(c)
    if not owner(c) then return 0 end
    c:SetHP(math.max(1,c:GetMaxHP()))
    if phase=="pending" and C.rules.tie_is_win then restore(c) return 1 end
    phase="loss"
    return 1
end
function A.leave(c) if owner(c) then finish(c,"forfeit",true) end end
function A.disconnect(c) if owner(c) then missing=os.time() end end
local function win(c)
    local seconds=row.kill
    if seconds>=C.rounds.timer_s then return finish(c,"timeout") end
    if r.wins==0 and seconds<C.alerts.min_kill_s then
        r.fast=true
        eq.debug("Duel fast first kill "..r.uid.." in "..seconds)
    end
    if r.dps and seconds>0 then  -- the ratchet: a round fought faster than D raises D
        local rate=(row.melee+row.spell+row.pet)/seconds
        if rate>r.dps*C.sample.ratchet_share then r.dps=math.min(rate,r.dps*C.sample.max_step) end
    end
    report(c,"win")
    r.wins=r.wins+1
    r.seconds=r.seconds+seconds
    if C.rules.restore_between_rounds then restore(c) end
    if r.wins>=C.scale.max_rounds then return finish(c,"complete") end
    phase,due="rest",os.time()+C.rounds.rest_s
    c:Message(15,"Streak "..r.wins..". Rest for "..C.rounds.rest_s.." seconds.")
end
function A.tick(controller)
    if not r then return end
    local now=os.time()
    local c=eq.get_entity_list():GetClientByCharID(r.char)
    if r.result then
        if not c.valid and now>=due then controller:Depop() eq.destroy_instance(r.id) end
        return
    end
    if not c.valid or c:IsLD() then
        missing=missing or now
        if now-missing>=C.rules.ld_grace_s then return finish(c,"forfeit",true) end
        if not c.valid then return end
    else missing=nil end
    if now-lastLock>=30 then
        if D.read("account_"..r.account)~=r.uid then return finish(c,"void") end
        D.write("account_"..r.account,r.uid,C.entry.idle_close_s)
        lastLock=now
    end
    local mobs=eq.get_entity_list():GetMobList()
    for mob in mobs.entries do
        if mob:IsMerc() or mob:IsBot() or mob:IsClient() and mob:GetID()~=c:GetID() then
            return finish(c,"void")
        end
    end
    if c:GetGM() or c:Admin()>=C.gm_min_status then r.gm=true end
    if R.signature(c)~=r.signature or c:IsGrouped() or c:IsRaidGrouped() or row and row.invalid then return finish(c,"void") end
    if phase=="loss" then restore(c) return finish(c,"loss") end
    local o=C.entry.center
    local L=C.entry.leash or {80,85,35}
    if math.abs(c:GetX()-o[1])>L[1] or math.abs(c:GetY()-o[2])>L[2] or math.abs(c:GetZ()-o[3])>L[3] then
        -- VF 12-20 (user): wandering off no longer ends the run: you are pulled back to the Echo (or the start)
        local m=echo()
        if phase=="fight" and m.valid then c:GMMove(m:GetX(),m:GetY(),m:GetZ(),c:GetHeading())
        else c:GMMove(unpack(C.entry.start)) end
        c:Message(13,"The mirror pulls you back.")
    end
    if phase=="pending" then return win(c) end
    if phase=="fight" then
        local t=elapsed(started)
        if t>=C.rounds.timer_s then return finish(c,"timeout") end
        local m=echo()
        if not m.valid then return finish(c,"void") end
        local ok,err=pcall(B.tick,a,m,c,t)   -- VF 12-20 TEMP: surface a Lua error in the Echo's brain
        if not ok and (not lastErr or t-lastErr>=5) then
            lastErr=t
            log("error",{round=row.round,why=tostring(err)})
            if c:Admin()>=(C.gm_min_status or 80) then c:Message(13,"[Echo error] "..tostring(err)) end
        end
        -- VF 12-20: the platform has no path data, so the Echo can't walk; melee Echoes step next to you
        if not a.caster and not m:IsRooted() and not m:IsMezzed() and not m:IsStunned() then
            local dx,dy=c:GetX()-m:GetX(),c:GetY()-m:GetY()
            local d=math.sqrt(dx*dx+dy*dy)
            if d>10 then
                local f=(d-6)/d
                m:GMMove(m:GetX()+dx*f,m:GetY()+dy*f,c:GetZ(),m:GetHeading())
                m:FaceTarget(c)
            end
        end
        -- VF 12-20: the engine's own swings never came (0 incoming in testing), so if no Echo melee has landed
        -- for two swing timers while in reach, the script swings: a hit is rolled against a miss chance and then
        -- sized by player_hit like any other melee hit.
        -- 12-20 (user: "stand there dps all day"): the Echo strikes on its own clock, whatever the engine does,
        -- every strike_s seconds, casting or not; riposte/parry/dodge can't stop it, only the miss roll
        if not a.caster and not m:IsMezzed() and not m:IsStunned() then
            local d=math.sqrt((c:GetX()-m:GetX())^2+(c:GetY()-m:GetY())^2)
            local sw=C.hits.strike_s or 2
            if d<=15 and t-(a.swing_at or 0)>=sw then
                a.swing_at=t
                a.strikes=(a.strikes or 0)+1
                if math.random()>=(C.hits.miss or 0.2) and not shielded(c) then
                    local H=C.hits
                    -- 12-21: no crit within 2 s of a burst (a crit + Mirror Rampage landed 30k in one second)
                    local crit=math.random()<(H.crit_chance or 0) and t-(a.burst_t or -99)>=2
                    if crit then a.crit_t=t end
                    local pct=math.random(math.floor(H.melee[1]*100),math.floor(H.melee[2]*100))/10000*(crit and (H.crit_mult or 2) or 1)
                    local lost=sized_hit(c,m,pct,nil,crit and "critical hits" or "strikes")
                    if crit then c:Message(13,m:GetCleanName().." scores a critical hit! ("..lost..")") end
                    a.landed=(a.landed or 0)+1
                    a.lost=(a.lost or 0)+lost
                end
            end
        end
        -- 12-20 mirror burst: telegraphed big hit themed on your class (casters too)
        local BU=C.hits.burst
        if BU and BU.enabled and not m:IsMezzed() and not m:IsStunned() then
            if not a.burst_at or a.burst_at<t-60 then a.burst_at=t+math.random(BU.every[1],BU.every[2]) a.burst_warned=nil end
            local name=burst_name(c)
            if not a.burst_warned and t>=a.burst_at-BU.warn_s then
                a.burst_warned=true
                c:Message(13,m:GetCleanName().." gathers itself for "..name.."!")
            end
            if t>=a.burst_at and t-(a.crit_t or -99)<2 then
                a.burst_at=t+1   -- 12-21: wait a beat after a crit
            elseif t>=a.burst_at then
                a.burst_at=t+math.random(BU.every[1],BU.every[2])
                a.burst_warned=nil
                a.burst_t=t
                if shielded(c) then
                    c:Message(15,m:GetCleanName().."'s "..name.." is turned aside!")
                else
                    local lost=sized_hit(c,m,math.random(BU.pct[1]*100,BU.pct[2]*100)/10000,true,name)
                    c:Message(13,m:GetCleanName().."'s "..name.." hits YOU for "..lost.."!")
                    a.lost=(a.lost or 0)+lost
                end
            end
        end
        -- VF 12-20 TEMP: why does the Echo deal 0? GM-only status every 5 s (remove after)
        if c:Admin()>=(C.gm_min_status or 80) and (not lastDiag or t-lastDiag>=5) then
            lastDiag=t
            local tg=m:GetTarget()
            c:Message(15,string.format("[Echo diag] strikes=%d landed=%d hp_lost=%d hit=%s | engaged=%s target=%s dist=%.0f los=%s mez=%s stun=%s fear=%s root=%s maxhit=%s delay=%s far=%s",
                a.strikes or 0,a.landed or 0,a.lost or 0,tostring(a.hit),tostring(m:IsEngaged()),tg.valid and tg:GetCleanName() or "none",
                math.sqrt((c:GetX()-m:GetX())^2+(c:GetY()-m:GetY())^2),tostring(m:CheckLoS(c)),
                tostring(m:IsMezzed()),tostring(m:IsStunned()),tostring(m:IsFeared()),tostring(m:IsRooted()),
                tostring(m:GetNPCStat("max_hit")),tostring(m:GetNPCStat("attack_delay")),tostring(a.far)))
        end
    elseif phase=="sample" then
        local w=cuddles()
        if w.valid then w:Heal() end
        if smp.open then
            if elapsed(smp.open)>=C.sample.window then sample_lock(c,"measured") end
        elseif now-smp.since>=C.sample.no_hit_s then
            -- user 12-25: never hitting Cuddles ends the run: unpaid, unranked, back where you came from
            if w.valid then w:Depop() end
            smp=nil
            c:Message(13,"You never hit Captain Cuddles, so there is no Echo to fight. The mirror sends you back.")
            log("void",{why="never hit Captain Cuddles"})
            return finish(c,"void")
        end
    elseif now>=due then
        if phase=="count" then start(c) else countdown(c) end
    end
end
return A

