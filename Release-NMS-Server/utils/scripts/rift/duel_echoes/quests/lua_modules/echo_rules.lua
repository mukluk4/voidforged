local C=require("duel_echoes_config")
local R={}
local names={"WAR","CLR","PAL","RNG","SHD","DRU","MNK","BRD","ROG","SHM","NEC","WIZ","MAG","ENC","BST","BER"}
function R.combo(mask,base)
    if mask==0 then mask=2^(base-1) end
    local t={}
    for i,n in ipairs(names) do if math.floor(mask/2^(i-1))%2==1 then table.insert(t,n) end end
    table.sort(t)
    return table.concat(t,"/")
end
function R.week(now)
    local t=os.date("*t",now)
    return os.date("%Y%m%d",os.time{year=t.year,month=t.month,day=t.day-(t.wday+5)%7,hour=12})
end
function R.scale(w)
    local s=C.scale
    local k=s.mode=="compound" and (1+s.per_win)^w or 1+s.per_win*w
    return k,1+(k-1)*s.defense_rate
end
function R.ranked(r)
    return r.result and r.result~="void" and (not r.gm or C.rules.rank_gm_runs) and r.wins>0
end
function R.pay(r,best,used)
    if not R.ranked(r) then return 0 end
    local a=C.rewards
    local rounds=a.per_round_scales and r.wins*(r.wins+1)/2 or r.wins
    local n=rounds*a.per_round_won+(r.wins>best and a.new_best_bonus or 0)
    for threshold,bonus in pairs(a.streak_bonus) do if r.wins>=threshold then n=n+bonus end end
    return math.max(0,a.weekly_token_cap>0 and math.min(n,a.weekly_token_cap-used) or n)
end
function R.better(a,b)
    if a.wins~=b.wins then return a.wins>b.wins end
    if a.seconds~=b.seconds then return a.seconds<b.seconds end
    return a.date<b.date
end
function R.insert(rows,r)
    if not R.ranked(r) then return rows end
    for i,old in ipairs(rows) do
        if old.char==r.char then
            if not R.better(r,old) then return rows end
            table.remove(rows,i)
            break
        end
    end
    local row={}
    for _,k in ipairs({"char","name","combo","level","hp","wins","seconds","date"}) do row[k]=r[k] end
    table.insert(rows,row)
    table.sort(rows,R.better)
    rows[C.board.top_n+1]=nil
    return rows
end
function R.signature(c)
    local t={c:GetLevel(),c:GetClassesBitmask(),c:GetClass()}
    local inv=c:GetInventory()
    for slot=0,22 do
        local it=inv:GetItem(slot)
        table.insert(t,it.valid and it:GetID() or 0)
        if it.valid then for a=0,5 do table.insert(t,it:GetAugmentItemID(a)) end end
        table.insert(t,"/")
    end
    for i=0,11 do table.insert(t,c:FindMemmedSpellBySlot(i)) end
    return table.concat(t,",")
end
return R
