-- ============================================================================
-- THE ESSENCE OF DI`ZOK (dizok_core.lua): the run's saved state, pay, and the Chardok half
-- Deploy to: lua_modules/dizok_core.lua
-- The Chardok controller (quests/chardok/v66/1211200.lua) calls dz.tick() once a second. The run lives in the data
-- bucket dz_run_<Chardok instance id> as JSON, written at every change, so a #reload quest or a zone crash resumes it.
-- One zone writes it at a time: Chardok until the party leaves, then the arena (dizok_arena.lua).
--
-- Phases: story -> test -> ready -> hunt -> (arena: wait -> scene -> fight -> end) -> over
-- ============================================================================

local cfg  = require("dizok_config")
local T    = require("dizok_text")
local json = require("json")
local affixes = require("champion_affixes")
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end

local dz = { cfg = cfg }

local INT_MAX, HP_MAX = 2147483647, 2 ^ 50
local STATE_TTL = tostring(4 * 3600)

-- ---------------------------------------------------------------- buckets
function dz.key_run(inst)    return "dz_run_" .. inst end        -- the run (JSON), by Chardok instance id
function dz.key_inst(inst)   return "dz_inst_" .. inst end       -- "chardok|<run>" or "arena|<run>": this copy is ours
function dz.key_active(char) return "dz_active_" .. char end     -- the run a character is in
function dz.key_claim(char)  return "dz_claim_" .. char end      -- marks owed: "amount|text"
function dz.key_lock(char)   return "dz_lock_" .. char end       -- when their lockout ends
function dz.key_close(inst)  return "dz_close_" .. inst end      -- the Herald or a GM asked to end the run
dz.key_mode = "dz_mode"

local function now() return os.time() end

function dz.log(line)
    local f = io.open("/data/logs/dizok.log", "a")
    if f then
        f:write(os.date("!%Y-%m-%d %H:%M:%S") .. " inst=" .. tostring(eq.get_zone_instance_id()) .. " " .. line .. "\n")
        f:close()
    end
end

-- ---------------------------------------------------------------- the run's record
function dz.new_run(inst, leader, members)
    local parts, targets = {}, {}
    for _, p in ipairs(cfg.parts) do parts[#parts + 1] = p end
    for i = #parts, 2, -1 do
        local j = math.random(i)
        parts[i], parts[j] = parts[j], parts[i]
    end
    return {
        inst = inst, leader = leader, members = members,         -- members: { ["char id"] = name }
        phase = "story", made = now(), t0 = 0,
        D = 0, H = 0, peak = 0, guess = false,                   -- guess: nobody hit the pet, so D is the cap
        parts = parts, targets = targets,                        -- targets[i] = index in cfg.named, picked when the clock starts
        stage = 0, got = 0, essence = 0, kills = 0,              -- stage: the target out now (1-6, 7 = all done)
        dead = {}, warned = 0, arena = 0,
    }
end

function dz.load(inst)
    local raw = eq.get_data(dz.key_run(inst)) or ""
    if raw == "" then return nil end
    local ok, run = pcall(json.decode, raw)
    if ok and type(run) == "table" and run.phase then return run end
    dz.log("state unreadable: " .. raw:sub(1, 200))
    return nil
end

function dz.store(run) eq.set_data(dz.key_run(run.inst), json.encode(run), STATE_TTL) end

-- Takes a character off this run; if they have started another one since, that one stays
function dz.forget(id, inst)
    if tonumber(eq.get_data(dz.key_active(id))) == inst then eq.delete_data(dz.key_active(id)) end
end
function dz.member_ids(run)
    local ids = {}
    for id in pairs(run.members) do ids[#ids + 1] = tonumber(id) end
    table.sort(ids)
    return ids
end

-- ---------------------------------------------------------------- people and text
-- Player-visible text is printf-formatted by the engine: a % must be doubled
local function esc(s) return (tostring(s):gsub("%%", "%%%%")) end
dz.esc = esc

-- Everyone on one of the zone's lists, copied. `for x in eq.get_entity_list():GetNPCList().entries` crashes the zone
-- sooner or later: the loop does not hold on to the list, so Lua can free it half way (seen 2026-12-24, 330 mobs).
local function entries(getter)
    local list, all = eq.get_entity_list()[getter](eq.get_entity_list()), {}
    for x in list.entries do all[#all + 1] = x end
    return all, list
end

function dz.clients()
    local list = {}
    for _, c in ipairs(entries("GetClientList")) do
        if c.valid then list[#list + 1] = c end
    end
    return list
end
local clients = dz.clients

local function is_alive(c) return c:GetHP() > 0 and not c:IsDead() end
local function dist2(x1, y1, x2, y2) return (x1 - x2) ^ 2 + (y1 - y2) ^ 2 end

function dz.tell(c, text, color) c:Message(color or 15, esc(text)) end
function dz.zone(text)
    for _, c in ipairs(clients()) do dz.tell(c, text) end
end

function dz.mmss(secs)
    secs = math.max(0, math.floor(secs))
    return string.format("%d:%02d", math.floor(secs / 60), secs % 60)
end

-- [word] in a line becomes a link that says it
local function linked(text)
    return (esc(text):gsub("%[([^%]]+)%]", function(w) return "[" .. eq.say_link(w, true, w) .. "]" end))
end
dz.linked = linked

function dz.find(npc_id)
    local m = eq.get_entity_list():GetNPCByNPCTypeID(npc_id)
    if m and m.valid then return m end
    return nil
end

-- Sirablo speaks: heard near him; with far = true everyone else in the zone reads the line too
function dz.sirablo_says(text, far)
    local best
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and npc:GetNPCTypeID() == cfg.npc.sirablo then
            if not best or npc:GetEntityVariable("dz_place") == "corpse" then best = npc end
        end
    end
    if best then best:Say(linked(text)) end
    if far or not best then
        for _, c in ipairs(clients()) do
            if not best or c:CalculateDistance(best) > 190 then
                c:Message(10, "Sirablo says, '" .. linked(text) .. "'")
            end
        end
    end
end

-- ---------------------------------------------------------------- pay
function dz.commas(n)
    local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (s:gsub("^,", ""))
end

local function add_claim(id, amount, text)
    local old = eq.get_data(dz.key_claim(id)) or ""
    local prev, prev_text = old:match("^(%d+)|(.*)$")
    eq.set_data(dz.key_claim(id), (tonumber(prev) or 0) + amount .. "|" .. ((prev_text and prev_text ~= "") and prev_text .. ", " or "") .. text)
end

-- Pays every member of the run. Someone in this zone gets it now; anyone else has it kept at the Herald of Events.
-- hold = true: nobody is paid now, everybody collects (the arena bounty: Sirablo or the Herald hands it over)
function dz.pay_roster(run, amount, why, hold)
    if run.no_pay or amount <= 0 then return end
    local here = {}
    for _, c in ipairs(clients()) do here[c:CharacterID()] = c end
    for _, id in ipairs(dz.member_ids(run)) do
        local c = here[id]
        if c and not hold then
            c:AddAlternateCurrencyValue(cfg.pay.currency_id, amount)
            dz.tell(c, string.format("You receive %s %s (%s).", dz.commas(amount), cfg.pay.currency, why))
        else
            add_claim(id, amount, why)
            if not c then
                eq.cross_zone_message_player_by_char_id(15, id, esc(string.format(
                    "The Essence of Di`zok: the Herald of Events in The Void holds %s %s for you (%s).", dz.commas(amount), cfg.pay.currency, why)))
            end
        end
    end
    dz.log(string.format("pay run=%d each=%d members=%d why=%s hold=%s", run.inst, amount, #dz.member_ids(run), why, tostring(hold or false)))
end

-- Pays what is kept for a character. Returns the amount (0 when nothing was owed)
function dz.claim(client)
    local key = dz.key_claim(client:CharacterID())
    local amount, text = (eq.get_data(key) or ""):match("^(%d+)|(.*)$")
    amount = tonumber(amount)
    if not amount then return 0 end
    eq.delete_data(key)      -- first, so nothing is ever paid twice
    client:AddAlternateCurrencyValue(cfg.pay.currency_id, amount)
    dz.tell(client, string.format("You receive %s %s from The Essence of Di`zok (%s).", dz.commas(amount), cfg.pay.currency, text))
    return amount
end

-- The bout's bounty, kept for every member to collect (once: S.paid). Called when the bout ends, or by the Herald
-- for a run whose arena closed before the end.
function dz.settle(run)
    if run.paid then return end
    run.paid = true
    dz.store(run)
    if run.bout and run.bout.win then
        dz.pay_roster(run, cfg.pay.win + cfg.pay.win_per_pct * run.bout.left, "the bounty", true)
    end
end

-- ---------------------------------------------------------------- curves
-- value at x on a list of { x, y } points, straight lines between them
function dz.curve(points, x)
    if x <= points[1][1] then return points[1][2] end
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        if x <= b[1] then return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
    end
    return points[#points][2]
end
function dz.win_chance(essence) return dz.curve(cfg.odds, essence) end
-- Growth of every living named after `kills` named deaths
function dz.hp_growth(kills) return 1 + cfg.fight.hp_step * kills end
function dz.dmg_growth(kills)
    local f = cfg.fight
    return 1 + f.dmg_step * math.min(kills, f.dmg_gentle) + f.dmg_wall * math.max(0, kills - f.dmg_gentle)
end

-- The bout, rolled once when the party leaves Chardok and saved: { win, left = winner's last health %, hurt, boss }
function dz.roll_bout(run)
    local win = math.random() * 100 < dz.win_chance(run.essence)
    if run.force == "win" then win = true elseif run.force == "lose" then win = false end
    local left = dz.curve(win and cfg.win_left or cfg.lose_left, run.essence) + math.random(-cfg.left_spread, cfg.left_spread)
    local pool = {}
    for key, b in pairs(require("arena_config").bosses) do
        if not b.retired and not cfg.never_opponent[key] then pool[#pool + 1] = key end
    end
    table.sort(pool)
    local hurt = table.remove(pool, math.random(#pool))
    return { win = win, left = math.max(1, math.min(95, math.floor(left + 0.5))), hurt = hurt, boss = pool[math.random(#pool)] }
end

-- ============================================================================
-- The Chardok half
-- ============================================================================
local S = nil            -- this zone's run (nil until the controller loads it)
local V = {}             -- not saved: timers, measures, queued lines
function dz.state() return S end

function dz.in_chardok()
    return eq.get_zone_short_name() == cfg.chardok.short_name and eq.get_zone_instance_version() == cfg.chardok.version
        and eq.get_zone_instance_id() > 0
end

local function save() if S then dz.store(S) end end

local BY_NPC = {}
for i, n in ipairs(cfg.named) do BY_NPC[n.npc] = i end
local OURS = {}
for _, id in pairs(cfg.npc) do OURS[id] = true end
function dz.named_index(npc) return BY_NPC[npc:GetNPCTypeID()] end
local EMBER = cfg.npc.ember

-- Lines and actions due later: { at, fn }
local function later(secs, fn) V.queue = V.queue or {}; V.queue[#V.queue + 1] = { at = now() + secs, fn = fn } end
local function run_queue()
    local q = V.queue
    if not q or #q == 0 then return end
    V.queue = {}
    for _, e in ipairs(q) do
        if e.at <= now() then e.fn() else V.queue[#V.queue + 1] = e end
    end
end

function dz.remaining()
    if not S or S.t0 == 0 then return cfg.time_limit end
    return cfg.time_limit - (now() - S.t0)
end

-- Players who count for mob health: everyone inside, but never more than came with the run
local function headcount()
    local n = 0
    for _, c in ipairs(clients()) do if S.members[tostring(c:CharacterID())] then n = n + 1 end end
    return math.max(1, n)
end

-- ---------------------------------------------------------------- sizing mobs
local function set_hp(npc, hp)
    npc:ModifyNPCStat("max_hp", string.format("%.0f", math.min(HP_MAX, math.max(cfg.fight.min_hp, math.floor(hp)))))
end

local function set_hits(npc, band, spell_band, mult)
    if S.H <= 0 then return end
    local lo = math.max(1, math.min(INT_MAX, math.floor(S.H * band[1] / 100 * mult)))
    local hi = math.max(lo, math.min(INT_MAX, math.floor(S.H * band[2] / 100 * mult)))
    npc:ModifyNPCStat("max_hit", tostring(hi))
    npc:ModifyNPCStat("min_hit", tostring(lo))
    local mid = (spell_band[1] + spell_band[2]) / 2
    npc:ModifyNPCStat("spellscale", tostring(math.max(100, math.min(1000000, math.floor(S.H * mid * mult / cfg.damage.ref_nuke)))))
end

-- Common to every mob in the copy: no loot, no fleeing, level, spells hard to resist
local function strip(npc)
    npc:ClearItemList(); npc:RemoveCash()
    npc:SetEntityVariable("no_loot_offers", "1")
    npc:SetSpecialAbility(21, 1)
    npc:ScaleNPC(cfg.fight.level)
    npc:SetSpecialAbility(43, 1)
    npc:SetSpecialAbilityParam(43, 0, -cfg.damage.penetration)
end

-- A plain mob: sized once D is known (before that it keeps the level's own numbers). V.sized and V.stripped are by
-- entity id and only in memory: a zone that restarts brings its mobs back at their template numbers, so they're done again.
function dz.size_trash(npc)
    V.sized = V.sized or {}
    if V.sized[npc:GetID()] or not S or S.D <= 0 then return end
    V.sized[npc:GetID()] = true
    local pct = npc:IsEngaged() and npc:GetMaxHP() > 0 and npc:GetHP() / npc:GetMaxHP() or 1
    set_hp(npc, S.D * headcount() * cfg.fight.trash_seconds)
    npc:SetHP(math.max(1, math.floor(npc:GetMaxHP() * math.min(1, pct))))
    set_hits(npc, cfg.damage.trash, cfg.damage.trash_spell, 1)
end

function dz.trash_spawn(npc)
    if npc:IsPet() then return end
    V.stripped, V.sized = V.stripped or {}, V.sized or {}
    V.stripped[npc:GetID()], V.sized[npc:GetID()] = true, nil
    strip(npc)
    dz.size_trash(npc)
end

-- A named's health and hits for the run as it is now, keeping its health percent
function dz.size_named(npc)
    if not S or S.D <= 0 then return end
    local pct = npc:GetMaxHP() > 0 and npc:GetHP() / npc:GetMaxHP() or 1
    if not npc:IsEngaged() then pct = 1 end
    local hp = S.D * headcount() * cfg.fight.named_seconds * dz.hp_growth(S.kills)
    if affixes.has(npc, "Juggernaut") then hp = hp * require("rift_config").champion.juggernaut.hp_mult end
    set_hp(npc, hp)
    npc:SetHP(math.max(1, math.floor(npc:GetMaxHP() * math.min(1, pct))))
    set_hits(npc, cfg.damage.named, cfg.damage.spell, dz.dmg_growth(S.kills))
end

function dz.named_spawn(npc)
    strip(npc)
    local l = cfg.named[dz.named_index(npc)].loc
    npc:SaveGuardSpot(l[1], l[2], l[3], l[4])      -- a script's spawn has no home by itself and would stay where a fight ended
    -- a zone that restarted brings the old variables back; the affixes start clean
    for _, v in ipairs({ "champion_affix", "enrage_done", "phased", "affix_pulses" }) do
        if npc:EntityVariableExists(v) then npc:DeleteEntityVariable(v) end
    end
    affixes.try_initialize(npc, { chance = 100, hp_mult = 1, count = cfg.affixes.count, tier = cfg.affixes.tier,
        exclude = cfg.affixes.exclude, title = false })
    dz.size_named(npc)
end

-- A living named of ours by its place in the list, or nil
local function named_npc(i) return dz.find(cfg.named[i].npc) end

local function target_slot(i)        -- which target (1-6) named i is, or nil
    for k, idx in ipairs(S.targets) do if idx == i then return k end end
end

local function spawn_named(i)
    local l = cfg.named[i].loc
    eq.spawn2(cfg.named[i].npc, 0, 0, l[1], l[2], l[3], l[4])
end

local function stand_in(i)
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and npc:GetEntityVariable("dz_stand_in") == tostring(i) then return npc end
    end
end

-- Every named that should be up is up, and hidden targets have their stand-in (also after a zone crash)
local function fill_zone()
    for i, n in ipairs(cfg.named) do
        local slot = target_slot(i)
        if slot and slot > S.stage then
            if not S["stand" .. slot] then
                S["stand" .. slot] = true      -- once: killing the stand-in doesn't bring it back
                local l = n.loc
                local m = eq.spawn2(n.stand_in, 0, 0, l[1], l[2], l[3], l[4])
                if m and m.valid then m:SetEntityVariable("dz_stand_in", tostring(i)) end
            end
        elseif not S.dead[tostring(i)] and not named_npc(i) then
            spawn_named(i)
        end
    end
end

-- Every mob's quest events (quests/chardok/v66/default.lua, and 1211255.lua for the Queen, whose name has a script)
dz.mob = {}
function dz.mob.spawn(e) if dz.named_index(e.self) then dz.named_spawn(e.self) else dz.trash_spawn(e.self) end end
function dz.mob.timer(e)
    if not dz.named_index(e.self) then return end
    dz.retaliating = e.timer == "affix_retaliate"
    local ok, err = pcall(affixes.on_timer, e)
    dz.retaliating = false
    if not ok then error(err, 0) end
end
function dz.mob.damage_taken(e) if dz.named_index(e.self) then return affixes.on_damage(e) end return 0 end
function dz.mob.damage_given(e) if dz.named_index(e.self) then return affixes.on_damage_given(e) end return 0 end
function dz.mob.combat(e) if dz.named_index(e.self) then dz.named_combat(e.self, e.joined) end end
function dz.mob.dying(e) if dz.named_index(e.self) then affixes.on_death(e.self) end end
function dz.mob.death(e) if dz.named_index(e.self) then dz.named_dead(e.self) end end

-- ---------------------------------------------------------------- damage players take
-- Lua player script (quests/chardok/v66/player.lua). A non-zero return replaces the hit; -1 cancels it.
dz.retaliating = false      -- set while champion_affixes hands out Thorns, Reflective and Storm damage (already capped there)
function dz.player_damage(e)
    if not S or (e.damage or 0) <= 0 or e.is_damage_shield then return 0 end
    local m = e.other
    if not m or not m.valid then return 0 end
    if m:IsPet() then m = m:GetOwner() end
    if not m or not m.valid or not m:IsNPC() then return 0 end
    local id = m:GetNPCTypeID()
    if id == cfg.npc.pet then return -1 end
    if S.H <= 0 or dz.retaliating then return 0 end
    local named = BY_NPC[id] ~= nil or id == EMBER
    local sid, band = e.spell_id or 0, nil
    if sid == 0 or sid == 65535 then band = named and cfg.damage.named or cfg.damage.trash
    elseif e.is_buff_tic then band = cfg.damage.dot
    else band = named and cfg.damage.spell or cfg.damage.trash_spell end
    local pct = math.random(band[1] * 100, band[2] * 100) / 10000
    if named then
        pct = pct * dz.dmg_growth(S.kills)
        if id ~= EMBER and (sid == 0 or sid == 65535) and m:GetEntityVariable("enrage_done") == "1" then
            pct = pct * require("rift_config").champion.enraged.damage_mult
        end
    end
    local own = e.self:GetMaxHP()
    local amount = math.min(own, cfg.cap.hp) * pct
    return math.max(1, math.min(INT_MAX, math.floor(math.min(amount, own * cfg.damage.ceiling / 100))))
end

-- ---------------------------------------------------------------- the strength test
local function median(list)
    table.sort(list)
    local n = #list
    if n == 0 then return 0 end
    return n % 2 == 1 and list[(n + 1) / 2] or (list[n / 2] + list[n / 2 + 1]) / 2
end

function dz.pet_spawn(npc)
    npc:ClearItemList(); npc:RemoveCash(); npc:SetEntityVariable("no_loot_offers", "1")
    npc:ScaleNPC(cfg.fight.level)
    npc:SetSpecialAbility(21, 1)
    npc:SetSpecialAbility(24, 1)                          -- quiet until Sirablo's pet "turns"
    npc:SetSpecialAbility(35, 1)
    npc:ModifyNPCStat("max_hp", string.format("%.0f", cfg.test.pet_hp))
    npc:ModifyNPCStat("min_hit", "1"); npc:ModifyNPCStat("max_hit", "1")
    npc:Heal()
end

local function pet_turns()
    local pet = dz.find(cfg.npc.pet)
    if not pet then return end
    for _, a in ipairs({ 24, 35 }) do pet:SetSpecialAbility(a, 0) end
    for _, c in ipairs(clients()) do
        if is_alive(c) then pet:AddToHateList(c, 1) end
    end
end

-- The pet's event_damage_taken: who did how much, second by second
function dz.pet_damage(e)
    if not S or S.phase ~= "test" or (e.damage or 0) <= 0 then return 0 end
    local m = e.other
    if (not m or not m.valid) and (e.entity_id or 0) ~= 0 then m = eq.get_entity_list():GetMobID(e.entity_id) end
    if not m or not m.valid then return 0 end
    if m:IsPet() then m = m:GetOwner() end
    if not m or not m.valid or not m:IsClient() then return 0 end
    local char, t = m:CastToClient():CharacterID(), now()
    V.hit_at = V.hit_at or t
    local bin = math.floor((t - V.hit_at) / (cfg.test.window / cfg.test.bins)) + 1
    if bin > cfg.test.bins then return 0 end
    V.sample = V.sample or {}
    V.sample[char] = V.sample[char] or {}
    V.sample[char][bin] = (V.sample[char][bin] or 0) + e.damage
    return 0
end

-- D (damage per second per player) and H (median max health) from the test, both held at the cap
local function lock_strength()
    local rates, hps, top = {}, {}, 0
    for _, c in ipairs(clients()) do
        if is_alive(c) and S.members[tostring(c:CharacterID())] then
            local bins, list = V.sample and V.sample[c:CharacterID()], {}
            for i = 1, cfg.test.bins do list[i] = bins and bins[i] or 0 end
            table.sort(list)
            local n = #list
            local mid = n % 2 == 1 and list[(n + 1) / 2] or (list[n / 2] + list[n / 2 + 1]) / 2
            rates[#rates + 1] = mid / (cfg.test.window / cfg.test.bins)
            top = math.max(top, rates[#rates])
            hps[#hps + 1] = c:GetMaxHP()
        end
    end
    local total = 0
    for _, r in ipairs(rates) do total = total + (r * 100 < top * cfg.test.idle_pct and top or r) end
    local per = #rates > 0 and total / #rates or 0
    S.guess = per <= 0
    if S.guess then per = cfg.cap.dps end
    S.D = math.floor(math.min(cfg.cap.dps, math.max(cfg.test.floor_dps, per)))
    S.peak = S.guess and 0 or S.D
    S.H = math.floor(math.min(cfg.cap.hp, #hps > 0 and median(hps) or cfg.cap.hp))
    dz.log(string.format("strength run=%d D=%d H=%d measured=%.0f guess=%s players=%d", S.inst, S.D, S.H, per, tostring(S.guess), #rates))
    V.sample = nil
end

local function test_tick()
    local t = now() - V.test_t0
    local pet = dz.find(cfg.npc.pet)
    if pet then pet:SetHP(pet:GetMaxHP()) end
    for i, step in ipairs(T.test) do
        if t >= step.at and (V.test_step or 0) < i then
            V.test_step = i
            if step.zone then dz.zone(step.zone) end
            if step.turn then pet_turns() end
            if step.say then dz.sirablo_says(step.say) end
        end
    end
    -- "Pet get lost!" at 24 s, or once the 20 seconds from the first hit are over, whichever is later
    local lost_at = 24
    if V.hit_at then lost_at = math.max(lost_at, V.hit_at - V.test_t0 + cfg.test.window) end
    if t >= lost_at - 5 and not V.sighed then V.sighed = true; dz.zone(T.test_sigh) end
    if t >= lost_at and not V.lost then
        V.lost = t
        dz.sirablo_says(T.test_lost)
        if pet then pet:Depop(false) end
        lock_strength()
        save()
    end
    if V.lost and t >= V.lost + 3 then
        S.phase = "ready"
        save()
        dz.sirablo_says(S.guess and T.test_none or T.test_hit)
    end
end

-- ---------------------------------------------------------------- D corrected by real fights
-- Health every fightable mob lost this second (one gone since last second lost what it had)
local function measure()
    local seen, dealt = {}, 0
    V.hp = V.hp or {}
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and not npc:IsPet() and not OURS[npc:GetNPCTypeID()] then
            local id, cur, max = npc:GetID(), npc:GetHP(), npc:GetMaxHP()
            seen[id] = true
            local last = V.hp[id]
            if last and last.max == max and last.hp > cur and (last.hp - cur) * 100 <= max * cfg.fight.gm_kill_pct then
                dealt = dealt + last.hp - cur
            end
            V.hp[id] = { hp = cur, max = max }
        end
    end
    for id, last in pairs(V.hp) do
        if not seen[id] then
            if last.hp * 100 <= last.max * cfg.fight.gm_kill_pct then dealt = dealt + last.hp end
            V.hp[id] = nil
        end
    end
    if dealt > 0 then
        for _, f in pairs(V.fights or {}) do f.sum, f.n = f.sum + dealt / headcount(), f.n + 1 end
    end
end

-- A named's event_combat: its fight starts being measured; it leashes home when the party leaves it
function dz.named_combat(npc, joined)
    if not S then return end
    V.fights = V.fights or {}
    local i = dz.named_index(npc)
    if joined then
        if npc:GetHP() >= npc:GetMaxHP() then dz.size_named(npc); npc:SetHP(npc:GetMaxHP()) end
        V.hp = nil        -- resizing isn't damage
        V.fights[i] = V.fights[i] or { sum = 0, n = 0, t0 = now(), plan = cfg.fight.named_seconds * dz.hp_growth(S.kills) }
    else
        V.fights[i] = nil
    end
end

local function correct(i)
    local f = V.fights and V.fights[i]
    if V.fights then V.fights[i] = nil end
    if not f or f.n < cfg.fight.min_seconds then return end
    local c, rate, old = cfg.fight, f.sum / f.n, S.D
    if rate * c.share > S.D then
        S.D = math.min(rate * c.share, S.D * c.max_step, cfg.cap.dps)
    elseif rate < S.D and now() - f.t0 > c.slow_mult * f.plan then
        S.D = math.max(rate, c.floor_of_peak * S.peak, cfg.test.floor_dps)
    end
    S.D = math.floor(S.D)
    S.guess = false
    S.peak = math.max(S.peak, S.D)
    if S.D ~= old then dz.log(string.format("D %d -> %d (rate %.0f over %d s, plan %.0f)", old, S.D, rate, now() - f.t0, f.plan)) end
end

-- ---------------------------------------------------------------- the hunt
local function target_name(slot) return cfg.named[S.targets[slot]].name end

local function place_sirablo(l, place)
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and npc:GetNPCTypeID() == cfg.npc.sirablo and npc:GetEntityVariable("dz_place") == place then npc:Depop(false) end
    end
    local m = eq.spawn2(cfg.npc.sirablo, 0, 0, l[1], l[2], l[3], l[4] or 0)
    if m and m.valid then m:SetEntityVariable("dz_place", place) end
end

-- The next target steps in for its stand-in, with all the growth so far
local function reveal(slot)
    S.stage = slot
    local i = S.targets[slot]
    if not i then return end
    local old = stand_in(i)
    if old then old:Depop(false) end
    spawn_named(i)
end

local function out_there()          -- Essence still to be had
    local n = 0
    for i in ipairs(cfg.named) do if not target_slot(i) and not S.dead[tostring(i)] then n = n + 1 end end
    return n
end

function dz.start_hunt()
    if not S or S.phase ~= "ready" then return end
    -- one target per cluster, in secret
    S.targets = {}
    for k = 1, cfg.clusters do
        local pool = {}
        for i, n in ipairs(cfg.named) do if n.cluster == k then pool[#pool + 1] = i end end
        S.targets[k] = pool[math.random(#pool)]
    end
    -- the roster is whoever came in and is still here; their lockout starts now
    local here = {}
    for _, c in ipairs(clients()) do here[tostring(c:CharacterID())] = true end
    for id in pairs(S.members) do
        if not here[id] then S.members[id] = nil; dz.forget(id, S.inst) end
    end
    S.phase, S.t0, S.stage = "hunt", now(), 1
    if not S.no_lock then
        for _, id in ipairs(dz.member_ids(S)) do
            eq.set_data(dz.key_lock(id), tostring(now() + cfg.lockout), tostring(cfg.lockout))
        end
    end
    eq.update_instance_timer(S.inst, cfg.time_limit + cfg.spare_seconds)
    fill_zone()
    save()
    V.remind_t = now()
    dz.sirablo_says(T.fill(T.first, { next = target_name(1) }), true)
    dz.zone(T.fill(T.clock, { minutes = math.floor(cfg.time_limit / 60) }))
    local names = {}
    for k = 1, cfg.clusters do names[k] = target_name(k) end
    dz.log(string.format("hunt run=%d players=%d targets=%s", S.inst, #dz.member_ids(S), table.concat(names, ", ")))
end

-- A named died
function dz.named_dead(npc)
    if not S or S.phase ~= "hunt" then return end
    local i = dz.named_index(npc)
    if not i or S.dead[tostring(i)] then return end
    S.dead[tostring(i)] = true
    correct(i)
    S.kills = S.kills + 1
    local slot, line = target_slot(i), nil
    local loc = { npc:GetX(), npc:GetY(), npc:GetZ(), npc:GetHeading() }
    local essence = 0
    if slot and slot == S.stage then
        S.got = S.got + 1
        local part = S.parts[S.got]
        reveal(slot + 1)
        line = T.fill(T.target[slot], { part = part, next = S.targets[slot + 1] and target_name(slot + 1) or "" })
        S.corpse = loc
        dz.zone(string.format("You have the %s. %d of %d body parts.", part, S.got, #cfg.parts))
        dz.pay_roster(S, cfg.pay.part, "the " .. part)
    else
        S.essence = S.essence + 1
        essence = 1
    end
    for k in ipairs(cfg.named) do
        local other = k ~= i and named_npc(k)
        if other then dz.size_named(other) end
    end
    V.hp = nil                                         -- resizing isn't damage
    save()
    V.remind_t = now()
    local n, left = S.essence, out_there()
    dz.log(string.format("dead %s kills=%d parts=%d essence=%d D=%d left=%s", cfg.named[i].name, S.kills, S.got, n, S.D, dz.mmss(dz.remaining())))
    if line then
        place_sirablo(loc, "corpse")
        later(1, function() dz.sirablo_says(line, true) end)
    end
    later(line and 6 or 0, function()
        dz.zone(T.stronger)
        dz.zone(string.format("%sEssence of Di`zok: %d harvested, %d still out there. %s left.",
            essence > 0 and "+1 Essence. " or "", n, left, dz.mmss(dz.remaining())))
    end)
end

-- ---------------------------------------------------------------- leaving
local function send_home(c, inst)          -- inst: the run being left (the arena passes its own)
    inst = inst or S and S.inst
    if inst then dz.forget(c:CharacterID(), inst) end
    local h = cfg.hub
    c:MovePC(h.zone_id, h.x, h.y, h.z, h.h)
end
dz.send_home = send_home

local function clear_fighters()
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and not npc:IsPet() and (BY_NPC[npc:GetNPCTypeID()] or npc:GetNPCTypeID() == cfg.npc.pet) then npc:Depop(false) end
    end
end

-- Six parts: pay the Chardok half, roll the bout, and take everyone here to the arena
function dz.leave_with_golem(timed_out)
    if not S or S.phase ~= "hunt" or S.got < #cfg.parts then return false end
    local a = cfg.arena
    local arena = eq.create_instance(a.short_name, a.version, cfg.arena_seconds)
    if arena <= 0 then
        dz.log("the arena copy would not open")
        dz.zone("The way to the Arena won't open. Sirablo mutters and tries again...")
        return false
    end
    local p, left = cfg.pay, timed_out and 0 or math.max(0, dz.remaining())
    local speed = math.floor(left / p.speed_step) * p.speed
    local essence = S.essence * p.essence
    S.bout = dz.roll_bout(S)
    S.arena, S.phase, S.left = arena, "wait", math.floor(left)
    save()
    eq.set_data(dz.key_inst(arena), "arena|" .. S.inst, STATE_TTL)
    eq.set_data("nozone_" .. arena, "1", tostring(cfg.arena_seconds))
    dz.pay_roster(S, p.golem + speed + essence, string.format("golem %d, time left %d, Essence %d", p.golem, speed, essence))
    for _, id in ipairs(dz.member_ids(S)) do
        eq.assign_to_instance_by_char_id(arena, id)
        eq.set_data(dz.key_active(id), tostring(S.inst), STATE_TTL)
        if wkev and not S.no_pay then wkev.mark_finish(id, cfg.weekly_key) end
    end
    dz.log(string.format("leave run=%d essence=%d left=%d win=%s to=%d%% hurt=%s boss=%s", S.inst, S.essence, S.left,
        tostring(S.bout.win), S.bout.left, S.bout.hurt, S.bout.boss))
    local s = cfg.arena_start
    for _, c in ipairs(clients()) do c:MovePCInstance(a.zone_id, arena, s[1], s[2], s[3], s[4]) end
    eq.update_instance_timer(S.inst, 120)
    S = nil              -- from here the arena writes the run
    V = { gone = true }
    return true
end

-- The run is over without a golem
local function finish(text)
    clear_fighters()
    if text then dz.sirablo_says(text, true) end
    S.phase, S.ended = "over", now()
    for _, id in ipairs(dz.member_ids(S)) do dz.forget(id, S.inst) end
    save()
    eq.delete_data("nozone_" .. S.inst)
    eq.update_instance_timer(S.inst, cfg.return_after + 60)
    dz.zone(string.format("The hunt is over. The Way Home at the entrance leads back, or you will be sent to The Void in %d seconds.", cfg.return_after))
    dz.log(string.format("over run=%d parts=%d essence=%d", S.inst, S.got, S.essence))
end

-- Asked for by the Herald or a GM (dz_close_<inst>)
local function abort()
    dz.zone("The hunt has been called off. Back to The Void.")
    clear_fighters()
    for _, id in ipairs(dz.member_ids(S)) do dz.forget(id, S.inst) end
    for _, c in ipairs(clients()) do send_home(c) end
    eq.delete_data(dz.key_close(S.inst))
    eq.delete_data(dz.key_run(S.inst))
    eq.delete_data("nozone_" .. S.inst)
    eq.update_instance_timer(S.inst, 60)
    S, V = nil, { gone = true }
end

-- ---------------------------------------------------------------- Sirablo's side of the talk
-- The one who started the run decides; if they're not here, anyone may
local function may_decide(client)
    if client:CharacterID() == S.leader then return true end
    for _, c in ipairs(clients()) do if c:CharacterID() == S.leader then return false end end
    return true
end

function dz.sirablo_say(e)
    local client, msg, npc = e.other, (e.message or ""):lower(), e.self
    if not S then return end
    local function ask(word) npc:Say(linked("That's for whoever brought you here to say, friend. They need only tell me [" .. word .. "].")) end
    if S.phase == "story" then
        if msg:find("ready to hunt", 1, true) then
            if not may_decide(client) then ask("ready to hunt"); return end
            S.phase = "test"
            V.test_t0, V.test_step, V.hit_at, V.sample, V.sighed, V.lost = now(), 0, nil, nil, nil, nil
            save()
        elseif msg:find("hail", 1, true) then npc:Say(linked(T.story.hail))
        else
            for _, k in ipairs(T.story_order) do
                if msg:find("%f[%a]" .. k .. "%f[%A]") then npc:Say(linked(T.story[k])); return end
            end
        end
    elseif S.phase == "ready" then
        if msg:find("%f[%a]now%f[%A]") then
            if may_decide(client) then dz.start_hunt() else ask("now") end
        elseif msg:find("hail", 1, true) then npc:Say(linked(S.guess and T.test_none or T.test_hit)) end
    elseif S.phase == "hunt" then
        if S.got >= #cfg.parts then
            if msg:find("ready to leave", 1, true) then
                if may_decide(client) then dz.leave_with_golem(false) else ask("ready to leave") end
            elseif msg:find("hail", 1, true) then npc:Say(linked(T.fill(T.target[cfg.clusters], { part = S.parts[#cfg.parts] }))) end
        elseif msg:find("hail", 1, true) then
            local last = S.stage - 1
            npc:Say(linked(last == 0 and T.fill(T.first, { next = target_name(1) })
                or T.fill(T.target[last], { part = S.parts[last], next = target_name(S.stage) })))
        end
    end
end

-- Way Home portal at the zone-in: one player leaves; the last one out ends the run
function dz.portal_say(e)
    local client, msg = e.other, (e.message or ""):lower()
    local over = not S or S.phase == "over"
    if msg:find("hail", 1, true) then
        if over then e.self:Say(linked("The hunt is over. Do you want to [go home] to The Void?"))
        else e.self:Say(linked("The hunt goes on without you if you [go home]. You can return through the Herald of Events while it lasts.")) end
    elseif msg:find("go home", 1, true) then
        if over then send_home(client) else
            local h = cfg.hub                -- still a member: the Herald's [return] brings them back
            client:MovePC(h.zone_id, h.x, h.y, h.z, h.h)
        end
    end
end

-- ---------------------------------------------------------------- once a second
function dz.start()
    if not dz.in_chardok() then return false end
    V = { boot = now() }
    S = dz.load(eq.get_zone_instance_id())
    if not S then return false end
    if S.phase == "test" then S.phase = "story" end       -- the test starts over
    if S.arena ~= 0 and S.phase ~= "hunt" and S.phase ~= "over" then S = nil; return false end   -- the arena has it
    return true
end

local function props()
    if not V.props_t or now() - V.props_t >= 10 then
        V.props_t = now()
        local have, portal = {}, false
        for _, npc in ipairs(entries("GetNPCList")) do
            if npc.valid then
                local id = npc:GetNPCTypeID()
                if id == cfg.npc.sirablo then
                    if npc:GetEntityVariable("dz_place") == "" then npc:SetEntityVariable("dz_place", "start") end
                    have[npc:GetEntityVariable("dz_place")] = true
                elseif id == cfg.npc.way_home then portal = true end
            end
        end
        if not have.start then place_sirablo(cfg.sirablo, "start") end
        if S.corpse and S.phase == "hunt" and not have.corpse then place_sirablo(S.corpse, "corpse") end
        if not portal then local l = cfg.exit; eq.spawn2(cfg.npc.way_home, 0, 0, l[1], l[2], l[3], l[4]) end
        if (S.phase == "story" or S.phase == "test") and not V.lost and not dz.find(cfg.npc.pet) then
            local l = cfg.pet
            eq.spawn2(cfg.npc.pet, 0, 0, l[1], l[2], l[3], l[4])
        end
    end
end

local function sweep()
    for _, npc in ipairs(entries("GetNPCList")) do
        if npc.valid and not npc:IsPet() then
            local id = npc:GetNPCTypeID()
            if not OURS[id] and not BY_NPC[id] and npc:GetHP() > 0 then
                if not (V.stripped or {})[npc:GetID()] then dz.trash_spawn(npc) else dz.size_trash(npc) end
            end
        end
    end
end

-- A named a party dragged off and left (a wipe) goes straight home; near its spot it walks back by itself
local function go_home()
    local people = clients()
    for _, npc in ipairs(entries("GetNPCList")) do
        local i = npc.valid and not npc:IsPet() and dz.named_index(npc)
        if i and npc:GetHP() > 0 and not npc:IsEngaged() then
            local l, x, y = cfg.named[i].loc, npc:GetX(), npc:GetY()
            local far, seen = dist2(x, y, l[1], l[2]) > cfg.fight.home_range ^ 2, false
            for _, c in ipairs(people) do seen = seen or dist2(x, y, c:GetX(), c:GetY()) < cfg.fight.home_range ^ 2 end
            if far and not seen then npc:GMMove(l[1], l[2], l[3], l[4]) end
        end
    end
end

local function leash()
    local l = cfg.start
    for _, c in ipairs(clients()) do
        if dist2(c:GetX(), c:GetY(), l[1], l[2]) > cfg.leash ^ 2 and c:Admin() < cfg.gm_status then
            dz.tell(c, "Not yet. Sirablo has a job for you first.", 13)
            c:MovePCInstance(cfg.chardok.zone_id, S.inst, l[1], l[2], l[3], l[4])
        end
    end
end

-- Returns false when there is nothing left to run here
function dz.tick()
    if V.gone then return false end
    if not S and not dz.start() then return false end
    if (eq.get_data(dz.key_close(S.inst)) or "") ~= "" then abort(); return false end
    if S.phase == "over" then
        if now() - (S.ended or 0) >= cfg.return_after then
            for _, c in ipairs(clients()) do send_home(c) end
            return false
        end
        return true
    end
    props()
    sweep()
    run_queue()
    if S.phase ~= "hunt" then
        leash()
        if S.phase == "test" then test_tick()
        elseif now() - S.made > cfg.story_seconds then finish("Well, if you're not the hunting sort, I'll find someone who is!") end
        return true
    end

    if not V.fill_t or now() - V.fill_t >= 5 then V.fill_t = now(); fill_zone(); go_home() end
    measure()
    local left = dz.remaining()
    if left <= 0 then
        if S.got >= #cfg.parts then
            if not V.up then V.up = true; dz.sirablo_says(T.time_golem, true); V.up_t = now() end
            if now() - V.up_t >= 4 then
                V.up_t = now()
                if dz.leave_with_golem(true) then return false end
            end
        else finish(T.time_up) end
        return true
    end
    for i, w in ipairs(cfg.warn_at) do
        if left <= w and S.warned < i then
            S.warned = i
            save()
            if left > w - 30 then dz.zone(string.format("%s left to coalesce the Di`zok Essence.", dz.mmss(left))) end
        end
    end
    V.remind_t = V.remind_t or now()
    if now() - V.remind_t >= cfg.remind_every then
        V.remind_t = now()
        if S.got >= #cfg.parts then dz.zone(string.format("You have all six body parts and %d Essence. Tell Sirablo when you are ready to leave. %s left.", S.essence, dz.mmss(left)))
        else dz.zone(string.format("Sirablo wants %s. %d of %d body parts, %d Essence, %s left.", target_name(S.stage), S.got, #cfg.parts, S.essence, dz.mmss(left))) end
    end
    return true
end

-- ---------------------------------------------------------------- GM commands: say "dz ..." anywhere in the copy
local GM = {}
GM.status = function(c)
    dz.tell(c, string.format("phase %s, D %d, H %d, kills %d, parts %d, Essence %d, %s left, win chance %.0f%%, named x%.2f health x%.2f damage",
        S.phase, S.D, S.H, S.kills, S.got, S.essence, dz.mmss(dz.remaining()), dz.win_chance(S.essence), dz.hp_growth(S.kills), dz.dmg_growth(S.kills)))
    for k, i in ipairs(S.targets) do dz.tell(c, string.format("  target %d: #%d %s%s", k, i, cfg.named[i].name, k == S.stage and " (now)" or k < S.stage and " (done)" or "")) end
end
GM.list = function(c)
    for i, n in ipairs(cfg.named) do
        dz.tell(c, string.format("#%d %s, cluster %d: %s", i, n.name, n.cluster, S.dead[tostring(i)] and "dead"
            or (target_slot(i) and target_slot(i) > S.stage) and "hidden target" or named_npc(i) and "up" or "MISSING"))
    end
end
GM.test = function() if S.phase == "story" then S.phase = "test"; V.test_t0, V.test_step, V.hit_at, V.lost, V.sighed = now(), 0, nil, nil, nil end end
GM.hunt = function(c, dps, hp)        -- "dz hunt [dps] [health]": straight to the hunt with these numbers
    if S.phase == "hunt" then return end
    S.D = math.floor(math.min(cfg.cap.dps, tonumber(dps) or cfg.cap.dps))
    S.H = math.floor(math.min(cfg.cap.hp, tonumber(hp) or cfg.cap.hp))
    S.peak, S.guess, S.phase, V.lost = S.D, false, "ready", 1
    local pet = dz.find(cfg.npc.pet)
    if pet then pet:Depop(false) end
    dz.start_hunt()
end
GM.goto = function(c, n)
    local l = n == "target" and cfg.named[S.targets[S.stage]] or cfg.named[tonumber(n) or 0]
    if l then l = l.loc; c:MovePCInstance(cfg.chardok.zone_id, S.inst, l[1], l[2], l[3], l[4]) end
end
GM.kill = function(c, n)              -- "dz kill target", "dz kill <#>", "dz kill essence <count>"
    local i = n == "target" and S.targets[S.stage] or tonumber(n)
    local m = i and cfg.named[i] and named_npc(i)
    if m then m:Kill() else dz.tell(c, "That named isn't up.") end
end
GM.essence = function(_, n) S.essence = math.max(0, tonumber(n) or 0); save() end
GM.kills = function(_, n)
    S.kills = math.max(0, tonumber(n) or 0)
    for k in ipairs(cfg.named) do local m = named_npc(k); if m then dz.size_named(m) end end
    V.hp = nil
    save()
end
GM.parts = function()                 -- all six, as if every target had died
    S.got, S.stage = #cfg.parts, cfg.clusters + 1
    for _, i in ipairs(S.targets) do
        S.dead[tostring(i)] = true
        local m = named_npc(i)
        if m then m:Depop(false) end
    end
    save()
end
GM.clock = function(_, m) S.t0 = now() - cfg.time_limit + math.floor((tonumber(m) or 5) * 60); save() end
GM.win = function() S.force = "win"; save() end
GM.lose = function() S.force = "lose"; save() end
GM.fair = function() S.force = nil; save() end
GM.pay = function(_, v) S.no_pay = v == "off" or nil; save() end
GM.leave = function(c) if not dz.leave_with_golem(false) then dz.tell(c, "Not yet: six parts are needed (dz parts).") end end
GM.close = function() eq.set_data(dz.key_close(S.inst), "1", "600") end

function dz.gm_say(e, commands)
    local c = e.self
    if c:Admin() < cfg.gm_status then return false end
    local cmd, a, b = (e.message or ""):lower():match("^%s*dz%s+(%a+)%s*(%S*)%s*(%S*)")
    if not cmd then return false end
    local fn = (commands or GM)[cmd]
    if not fn or (not commands and not S) then
        local names = {}
        for k in pairs(commands or GM) do names[#names + 1] = k end
        table.sort(names)
        dz.tell(c, "GM commands: dz " .. table.concat(names, ", dz "))
        return true
    end
    fn(c, a, b)
    dz.log(string.format("gm %s: %s %s %s", c:GetCleanName(), cmd, a, b))
    dz.tell(c, "dz " .. cmd .. ": done.")
    return true
end

return dz
