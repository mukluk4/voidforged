local C=require("duel_echoes_config")
local R=require("echo_rules")
local B={}
local function allowed(id)
    if not id or id<=0 or id>=65535 or not eq.is_valid_spell(id) then return false end
    for _,n in ipairs(C.spells.blocked_ids) do if n==id then return false end end
    if eq.is_gate_spell(id) or eq.is_succor_spell(id) or eq.is_teleport_spell(id)
        or eq.is_translocate_spell(id) or eq.is_charm_spell(id) then return false end
    -- No charm, binds, travel, item creation, resurrection or headshots.
    -- 12-21: 40 (invulnerability: Harmshield, Divine Aura) too, so the Echo never goes untouchable
    for _,effect in ipairs({22,25,26,32,40,81,82,83,88,104,109,217}) do
        if eq.is_effect_in_spell(id,effect) then return false end
    end
    return true
end
local function role(id)
    if eq.is_summon_pet_spell(id) then return "pet" end
    if eq.is_beneficial_spell(id) then
        if eq.is_regular_single_target_heal_spell(id) or eq.is_complete_heal_spell(id) or eq.is_fast_heal_spell(id) then return "heal" end
        if eq.get_spell(id):BuffDuration()>0 then return "selfbuff" end
    elseif eq.is_mesmerize_spell(id) then return C.spells.allow_mez and "mez" or nil
    elseif eq.is_fear_spell(id) then return C.spells.allow_fear and "fear" or nil
    elseif eq.is_stackable_dot(id) then return "dot"
    elseif eq.is_effect_in_spell(id,11) then return "slow"
    elseif eq.is_effect_in_spell(id,3) then return "snare"
    elseif eq.is_stun_spell(id) then return "stun"
    elseif eq.is_damage_spell(id) then return "dd"
    elseif eq.is_debuff_spell(id) then return "debuff" end
end
function B.snapshot(c)
    local a={skills={},procs={},delay=32,damage=math.max(2,c:GetLevel()/4),attacks=1}
    local seen={}
    local function add(id,source,recast,cast)
        if seen[id] or not allowed(id) then return end
        local kind=role(id)
        if not kind then return end
        local s=eq.get_spell(id)
        seen[id]=true
        table.insert(a.skills,{id=id,kind=kind,source=source,range=s:Range(),mana=source=="gem" and s:Mana() or 0,
            endurance=s:EndurCost(),recast=recast or s:RecastTime()/1000,cast=cast or s:CastTime()})
    end
    if C.spells.source=="book" then
        local book=c:GetScribedSpells()
        table.sort(book,function(x,y) return x>y end)
        for _,k in ipairs(C.spells.roles) do
            if #a.skills>=C.spells.max_spells then break end
            for _,id in ipairs(book) do if allowed(id) and role(id)==k then add(id,"gem") break end end
        end
    else for _,id in ipairs(c:GetMemmedSpells()) do add(id,"gem") end end
    if C.echo.use_discs then for _,id in ipairs(c:GetLearnedDisciplines()) do add(id,"disc") end end
    if C.echo.use_aas then
        for _,aa in ipairs(C.aa_spells) do if c:GetAAByAAID(aa.id)>=aa.rank then add(aa.spell,"aa",aa.recast) end end
    end
    local pet=c:GetPet()
    if C.echo.copy_pet and pet.valid and pet:IsNPC() then add(pet:CastToNPC():GetPetSpellID(),"pet") end
    local inv=c:GetInventory()
    for slot=0,22 do
        local it=inv:GetItem(slot)
        if it.valid then
            local w=it:GetItem()
            if slot==13 and w:Damage()>0 then
                a.damage,a.delay=w:Damage(),math.max(5,w:Delay())
            elseif slot==14 and w:Damage()>0 and c:GetSkill(22)>0 then
                a.damage=(a.damage+w:Damage())/2
                a.attacks=2
            end
            if C.echo.use_clickies and not C.blocked_items[it:GetID()] then
                add(w:Click_Effect(),"item",w:RecastDelay(),w:CastTime())
            end
            if C.echo.use_procs and (slot==13 or slot==14) then
                for aug=-1,5 do
                    local part=aug<0 and it or it:GetAugment(aug)
                    if part.valid then
                        local base=part:GetItem()
                        local id=base:Proc_Effect()
                        if allowed(id) and role(id) then
                            table.insert(a.procs,{id=id,chance=math.min(1,a.delay/300*(1+base:ProcRate()/100))})
                        end
                    end
                end
            end
        end
    end
    if c:GetSkill(20)>0 then a.attacks=a.attacks+1 end
    local casters={WIZ=true,MAG=true,NEC=true,ENC=true,CLR=true,DRU=true,SHM=true}
    a.caster=true
    for class in R.combo(c:GetClassesBitmask(),c:GetClass()):gmatch("%a+") do
        if not casters[class] then a.caster=false end
    end
    return a
end
function B.buffs(a,m,c,initial)
    if initial and not C.echo.copy_buffs or not initial and not C.echo.mirror_new_buffs then return end
    local current={}
    for _,b in pairs(c:GetBuffs()) do
        local id,t=b:GetSpellID(),b:GetTicsRemaining()
        if eq.is_valid_spell(id) and eq.is_beneficial_spell(id) and not eq.is_effect_in_spell(id,40) then
            current[id]=t
            if not a.buffs[id] or t>a.buffs[id] then
                m:ApplySpellBuff(id,t)
                m:SetBuffDuration(id,t,b:GetCasterLevel())
            end
        end
    end
    a.buffs=current
end
function B.build(a,m,c,wins,dps)
    local k,d=R.scale(wins)
    local function stat(key,n) m:ModifyNPCStat(key,tostring(math.min(2147483647,math.floor(n)))) end
    m:SetLevel(c:GetLevel())
    m:CloneAppearance(c,false)
    m:TempName(string.format(C.echo.name_format,c:GetCleanName()))
    if C.echo.ghost_tint then for i=0,6 do m:SetSlotTint(i,155,213,255) end end
    for _,n in ipairs({14,17,21}) do m:SetSpecialAbility(n,1) end
    a.buffs,a.cc,a.seen,a.ready={}, {}, {}, {}
    a.bolt,a.next,a.far=nil,C.ai.reaction_ms/1000,nil
    B.buffs(a,m,c,true)
    -- 12-21: a share of the Cuddles parse (the Echo resists, heals and runes; Cuddles does none of that)
    local base=(dps and dps>0) and dps*C.sample.first_round_s*(C.sample.hp_share or 1) or c:GetMaxHP()*C.echo.hp_mult
    a.hp=math.min(2147483647,math.floor(base*k))
    a.endurance=math.floor(c:GetMaxEndurance()*k)
    a.hit=math.max(1,math.floor(a.damage*(2+c:GetLevel()/15)*C.echo.dmg_mult*k))
    stat("max_hp",a.hp)
    stat("max_mana",c:GetMaxMana()*k)
    if C.hits and C.hits.enabled then  -- VF 12-20: swings sized from your HP so they land with weight
        a.hit=math.floor(c:GetMaxHP()*C.hits.melee[2]/100*k)
        stat("max_hit",a.hit)
        stat("min_hit",math.floor(c:GetMaxHP()*C.hits.melee[1]/100*k))
    else
        stat("max_hit",a.hit)
        stat("min_hit",math.max(1,a.hit/5))
    end
    stat("attack_delay",a.delay)
    stat("attack_count",a.attacks)
    if C.hits and C.hits.enabled then  -- VF 12-20: one swing every ~3 s was riposted/dodged/parried every time
        stat("accuracy",C.hits.accuracy or 1000)
        stat("heroic_strikethrough",C.hits.strikethrough or 1000)
        for _,n in ipairs({5,6,7}) do m:SetSpecialAbility(n,1) end  -- 12-20: flurry, triple and quad attack  -- 12-20: cancels heroic riposte/parry/dodge/block bonuses
        stat("attack_count",math.max(a.attacks,C.hits.min_attacks or 3))
        stat("attack_delay",math.min(a.delay,C.hits.max_delay or 20))
    end
    stat("spellscale",100*k)
    stat("healscale",100*k)
    stat("ac",c:GetAC()*d) stat("atk",c:GetATK()*d)
    -- 12-21: resists copy at a share, or DoT/lifetap classes get resisted all fight
    local rs=C.scale.resist_share or 1
    for key,n in pairs({mr=c:GetMR(),fr=c:GetFR(),cr=c:GetCR(),dr=c:GetDR(),pr=c:GetPR()}) do stat(key,n*d*rs) end
    m:SetHP(a.hp)
    m:SetMana(m:GetMaxMana())
end
function B.proc(a,m,c)
    if a.proccing then return end
    a.proccing=true
    for _,p in ipairs(a.procs) do
        if math.random()<p.chance then m:SpellFinished(p.id,eq.is_beneficial_spell(p.id) and m or c) end
    end
    a.proccing=false
end
local function diminish(a,m)
    local seen={}
    for _,b in pairs(m:GetBuffs()) do
        local id=b:GetSpellID()
        if eq.is_valid_spell(id) then
            local k=eq.is_mesmerize_spell(id) and "mez" or eq.is_effect_in_spell(id,99) and "root"
            if k then
                local t=b:GetTicsRemaining()
                if not a.seen[id] or t>a.seen[id] then
                    local n=a.cc[k] or 0
                    t=math.max(1,math.floor(t*C.ai.cc_diminish^n))
                    m:SetBuffDuration(id,t)
                    a.cc[k]=n+1
                end
                seen[id]=t
            end
        end
    end
    a.seen=seen
end
function B.tick(a,m,c,t)
    B.buffs(a,m,c,false)
    diminish(a,m)
    if c:GetFeigned() then m:WipeHateList() m:InterruptSpell() a.far=nil return end
    if not m:IsEngaged() then m:AddToHateList(c,1,0,false) end
    local dist=math.sqrt((c:GetX()-m:GetX())^2+(c:GetY()-m:GetY())^2)
    local los=m:CheckLoS(c)
    m:SetPseudoRoot(a.caster and dist>18 and dist<95 and los and m:GetMana()>0)
    if dist>(a.caster and 100 or 20) or not los then a.far=a.far or t else a.far=nil end
    if m:IsMezzed() or m:IsStunned() or m:IsCasting() or t<a.next then return end
    a.next=t+C.ai.tick_ms/1000
    if C.ai.out_of_reach_bolt and a.far and t-a.far>=C.ai.out_of_reach_s then
        a.far=t
        c:Message(13,"Echo Bolt strikes through the mirror!")
        c:Damage(m,a.hit,65535,0,false)
        return
    end
    local weak=m:GetHPRatio()<C.ai.heal_below_pct
    local priorities={pet=2,heal=weak and 1 or nil,selfbuff=weak and 3 or 5,slow=6,dot=7,debuff=8,
        snare=dist>20 and 4 or nil,stun=c:IsCasting() and 3 or 12,dd=11,mez=9,fear=10}
    local best,score
    for _,s in ipairs(a.skills) do
        local kind=s.kind
        local p=priorities[kind]
        local own=eq.is_beneficial_spell(s.id)
        if kind=="pet" and (not C.echo.copy_pet or m:GetPet().valid) then p=nil end
        if kind=="selfbuff" and m:FindBuff(s.id) or not own and (not los or c:FindBuff(s.id) or s.range>0 and dist>s.range) then p=nil end
        if p and t>=(a.ready[s.id] or 0) and a.endurance>=s.endurance and m:GetMana()>=s.mana then
            if s.source=="disc" or s.source=="aa" then p=p-0.5 end
            if not score or p<score then best,score=s,p end
        end
    end
    if not best then return end
    local target=eq.is_beneficial_spell(best.id) and m or c
    a.ready[best.id]=t+3
    if m:CastSpell(best.id,target:GetID(),0,best.cast,best.mana) then
        a.endurance=a.endurance-best.endurance
        a.next=math.max(a.next,t+(best.cast+C.ai.cast_gap_ms)/1000)
        a.ready[best.id]=t+best.cast/1000+best.recast
    end
end
return B
