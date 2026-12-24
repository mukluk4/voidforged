-- ============================================================================
-- THE ESSENCE OF DI`ZOK (dizok_arena.lua): the gods' scene, the bout and the bounty, in a private Arena Two
-- Deploy to: lua_modules/dizok_arena.lua
-- The arena controller (quests/arena2/v66/1211204.lua) calls arena.tick() once a second.
-- The result was rolled and saved when the party left Chardok (dizok_core.roll_bout); this only shows it.
-- The bout is all show, as in Pit Fights: no hate, no real blows. Animations and spell effects, with health set by a
-- plan. Every step is saved, so a reload or a crash carries on where it was.
-- Phases here: wait (for [time]) -> scene -> fight -> end -> over
-- ============================================================================

local dz    = require("dizok_core")
local T     = require("dizok_text")
local pit   = require("arena_config")        -- Pit Fights: the bosses' names, looks and swings
local cfg   = dz.cfg
local N     = cfg.npc
local arena = {}

local S, V = nil, {}
local function now() return os.time() end
local function save() dz.store(S) end
local function flag(k) return S.flags[k] end

local GATE_FX, POOF_FX, BURST_FX, DRAIN_FX, HEAL_FX = 218, 95, 198, 101, 278      -- spells_new.spellanim

local function boss() return pit.bosses[S.bout.boss] end
local function vars() return { boss = boss().name, hurt = pit.bosses[S.bout.hurt].name } end

-- ---------------------------------------------------------------- the cast
local GODS = { rallos = N.rallos, innoruuk = N.innoruuk, bertoxxulous = N.bertoxxulous, bristlebane = N.bristlebane, quellious = N.quellious }
local NAME = { rallos = "Rallos Zek", innoruuk = "Innoruuk", bertoxxulous = "Bertoxxulous", bristlebane = "Bristlebane",
    quellious = "Quellious", sirablo = "Sirablo" }

-- Everyone in the arena reads a shout, wherever they stand
local function shout(who, text)
    for _, c in ipairs(dz.clients()) do c:Message(262, string.format("%s shouts, '%s'", NAME[who], dz.esc(text))) end
end

local function effect(npc, fx) if npc then npc:SendSpellEffect(fx, 1000, 0, true, 3000) end end

local function put(id, spot)
    local m = eq.spawn2(id, 0, 0, spot[1], spot[2], spot[3], spot[4])
    return m and m.valid and m:CastToNPC() or nil
end
local function gone(id) local m = dz.find(id); if m then m:Depop(false) end end

-- Where the two fighters stand: closer together for smaller opponents, never closer than their bodies need
local function fight_spots()
    local a, b = cfg.golem_spot, cfg.boss_spot
    local my = (a[2] + b[2]) / 2
    local fixed = { [49] = true, [158] = true, [196] = true }        -- dragons the client draws at one size
    local size = math.max(22, fixed[boss().race] and 60 or boss().size)
    local half = math.min((b[2] - a[2]) / 2, math.max(10, size / 2))
    return { a[1], my - half, a[3], a[4] }, { b[1], my + half, b[3] + (boss().lift or 0), b[4] }
end

function arena.dress(npc)          -- the opponent's look (also from its own timer: a client still loading misses the first)
    local b = S and boss() or pit.bosses[npc:GetEntityVariable("dz_look")]
    if not b then return end
    npc:SendIllusionPacket({ race = b.race, gender = b.gender, texture = b.texture, helmtexture = b.helm or b.texture, size = b.size })
end

local function set_pct(npc, pct) npc:SetHP(math.max(1, math.floor(npc:GetMaxHP() * pct / 100))) end

-- Whoever should be on stage is, and nobody else (checked every 3 s, so it also repairs a reload)
local function stage()
    for who, id in pairs(GODS) do
        local want = not flag(who .. "_left")
        if want and not dz.find(id) then put(id, cfg.arena_gods[who]) elseif not want then gone(id) end
    end
    local want = flag("sirablo_left") and "" or flag("sirablo_front") and "front" or "start"
    local s = dz.find(N.sirablo)
    if s and s:GetEntityVariable("dz_place") ~= want then s:Depop(false); s = nil end
    if want ~= "" and not s then
        local m = put(N.sirablo, want == "front" and cfg.sirablo_gods or cfg.arena_sirablo)
        if m then m:SetEntityVariable("dz_place", want) end
    end
    local ga, bb = fight_spots()
    if flag("golem") and not flag("golem_dead") then
        if not dz.find(N.golem) then
            local m = put(N.golem, ga)
            if m then m:SetPseudoRoot(true); set_pct(m, S.phase == "end" and S.bout.left or 100) end
        end
    else gone(N.golem) end
    if flag("boss") and not flag("boss_dead") then
        if not dz.find(N.opponent) then
            local m = put(N.opponent, bb)
            if m then
                if boss().fly then m:SetFlyMode(1); m:SendPayload(1, "1") end
                m:SetEntityVariable("dz_look", S.bout.boss)
                m:TempName((boss().name:gsub(" ", "_")))
                m:SetPseudoRoot(true)
                arena.dress(m)
                eq.set_timer("dz_dress", 1500, m)
                set_pct(m, S.phase == "end" and S.bout.left or 100)
            end
        end
    else gone(N.opponent) end
    if S.phase == "over" and not dz.find(N.way_home) then put(N.way_home, cfg.arena_exit) end
end

-- ---------------------------------------------------------------- the plan of the bout
-- Health of both after each beat. The loser reaches 0 on the last beat, the winner ends on its saved share. Seeded by
-- the run, so a reload rebuilds the same bout.
function arena.plan(seed, left)
    local s = seed % 2147483646 + 1
    local function R(lo, hi)
        s = (s * 16807) % 2147483647
        return lo + (s - 1) / 2147483646 * (hi - lo)
    end
    for _ = 1, 5 do R(0, 1) end
    local n = math.floor(cfg.bout_seconds / cfg.beat_seconds)
    local finisher = R(6, 12)
    local win, lose, ws, ls = {}, {}, 0, 0
    for i = 1, n - 1 do
        win[i], lose[i] = R(0.4, 1.6), R(0.4, 1.6)
        if R(0, 1) < 0.25 then win[i] = win[i] * 2 end             -- big blows
        if R(0, 1) < 0.25 then lose[i] = lose[i] * 2 end
        ws, ls = ws + win[i], ls + lose[i]
    end
    local p = { n = n, win = { [0] = 100 }, lose = { [0] = 100 } }
    for i = 1, n - 1 do
        p.win[i]  = p.win[i - 1]  - win[i]  / ws * (100 - left)
        p.lose[i] = p.lose[i - 1] - lose[i] / ls * (100 - finisher)
    end
    p.win[n], p.lose[n] = left, 0
    return p
end

local SWINGS = { 5, 8, 3, 4, 1, 6, 11 }
local function swing(npc, other, list)
    npc:FaceTarget(other)
    if math.random(100) <= 75 then npc:DoAnim(list[math.random(#list)]) end
end

local function fight_tick()
    local golem, foe = dz.find(N.golem), dz.find(N.opponent)
    if not golem or not foe then stage(); return end
    local t = now() - S.fight_t0
    local p = V.plan
    if not p then p = arena.plan(S.inst * 7919 + S.made, S.bout.left); V.plan = p end
    local winner, loser = foe, golem
    if S.bout.win then winner, loser = golem, foe end
    if t < cfg.bout_seconds then
        local beat = math.floor(t / cfg.beat_seconds)
        local part = (t % cfg.beat_seconds) / cfg.beat_seconds
        local function at(h) return math.max(1, h[beat] + (h[beat + 1] - h[beat]) * part) end
        set_pct(winner, at(p.win)); set_pct(loser, at(p.lose))
        swing(golem, foe, SWINGS); swing(foe, golem, boss().swings or SWINGS)
        if beat ~= V.beat then
            V.beat = beat
            golem:BuffFadeAll(); foe:BuffFadeAll()
            -- the beat's big blow shows as a cast on whoever takes it
            local dw, dl = p.win[beat] - p.win[beat + 1], p.lose[beat] - p.lose[beat + 1]
            local by, on = winner, loser
            if dw > dl then by, on = loser, winner end
            if math.max(dw, dl) >= 9 then
                by:DoAnim(math.random(43, 44))
                effect(on, math.random(2) == 1 and BURST_FX or DRAIN_FX)
            end
        end
        return
    end
    -- the last blow
    set_pct(winner, S.bout.left)
    effect(loser, BURST_FX)
    S.flags[S.bout.win and "boss_dead" or "golem_dead"] = true
    S.phase, S.step, S.step_at = "end", 0, now()
    dz.settle(S)                                    -- saves
    loser:Kill()
    dz.log(string.format("bout run=%d win=%s left=%d%% boss=%s", S.inst, tostring(S.bout.win), S.bout.left, S.bout.boss))
end

-- ---------------------------------------------------------------- the scenes
local ACT = {
    bristlebane_hides = function() effect(dz.find(N.bristlebane), POOF_FX); S.flags.bristlebane_left = true end,
    golem_appears = function()
        effect(dz.find(N.sirablo), GATE_FX)
        S.flags.sirablo_front, S.flags.golem = true, true
        V.show = GATE_FX
    end,
    boss_appears = function() S.flags.boss = true; V.show_boss = GATE_FX end,
    fight = function() S.phase, S.fight_t0 = "fight", now() end,
    sirablo_leaves = function() effect(dz.find(N.sirablo), GATE_FX); S.flags.sirablo_left = true end,
    shake = function()
        for _, c in ipairs(dz.clients()) do c:CameraEffect(3000, 6, c) end
        effect(dz.find(N.sirablo), HEAL_FX)
    end,
    rallos_leaves = function() effect(dz.find(N.rallos), GATE_FX); S.flags.rallos_left = true end,
    sirablo_returns = function() effect(dz.find(N.sirablo), GATE_FX); S.flags.sirablo_front = nil end,
    over = function() S.phase, S.ended = "over", now() end,
}

local function play(list)
    local step = list[S.step + 1]
    if not step or now() - S.step_at < step[1] then return end
    S.step, S.step_at = S.step + 1, now()
    local who, text = step[2], T.fill(step[3], vars())
    if step.act then ACT[step.act]() end
    save()
    if who == "zone" then dz.zone(text)
    elseif who == "sirablo" then
        for _, c in ipairs(dz.clients()) do c:Message(10, "Sirablo says, '" .. dz.esc(text) .. "'") end
    elseif who == "sirablo_shout" then shout("sirablo", text)
    else
        shout(who, text)
        local god = dz.find(GODS[who])
        if god then god:DoAnim(math.random(43, 44)) end
    end
    if step.act then
        stage()
        if V.show then effect(dz.find(N.golem), V.show); V.show = nil end
        if V.show_boss then effect(dz.find(N.opponent), V.show_boss); V.show_boss = nil end
    elseif step[1] == 0 or (list[S.step + 1] and list[S.step + 1][1] == 0) then
        play(list)                                  -- lines the script has no pause between
    end
end

-- Nobody but a GM stands in the circle once the golem is there
local function fence()
    local p, s = cfg.pit, cfg.arena_start
    for _, c in ipairs(dz.clients()) do
        if c:Admin() < cfg.gm_status and c:GetZ() < p.top_z and (c:GetX() - p.x) ^ 2 + (c:GetY() - p.y) ^ 2 < p.radius ^ 2 then
            dz.tell(c, "The circle belongs to the champions. Watch from out here!", 13)
            c:MovePCInstance(cfg.arena.zone_id, S.arena, s[1], s[2], s[3], s[4])
        end
    end
end

-- ---------------------------------------------------------------- talk
local function start_scene()
    S.phase, S.step, S.step_at = "scene", 0, now()
    save()
end

function arena.sirablo_say(e)
    local client, msg, npc = e.other, (e.message or ""):lower(), e.self
    if not S then return end
    local hail = msg:find("hail", 1, true)
    if S.phase == "wait" then
        if hail then npc:Say(dz.linked(T.arena_hail))
        elseif msg:find("%f[%a]time%f[%A]") then start_scene() end
    elseif S.phase == "over" and S.bout.win and hail then
        npc:Say(dz.linked(T.bounty))
        if dz.claim(client) == 0 then dz.tell(client, "You already have your share.") end
    end
end

function arena.portal_say(e)
    local msg = (e.message or ""):lower()
    if msg:find("hail", 1, true) then e.self:Say(dz.linked("Do you want to [go home] to The Void?"))
    elseif msg:find("go home", 1, true) then arena.home(e.other) end
end

function arena.home(client)
    if S and S.phase == "over" then dz.claim(client) end       -- a bounty nobody collected goes along
    dz.send_home(client, S and S.inst)
end

-- ---------------------------------------------------------------- once a second
function arena.start()
    V = {}
    S = nil
    local inst = eq.get_zone_instance_id()
    if inst <= 0 then return false end
    local run = (eq.get_data(dz.key_inst(inst)) or ""):match("^arena|(%d+)$")
    S = run and dz.load(run) or nil
    if not S or S.arena ~= inst then S = nil; return false end
    S.flags = S.flags or {}
    return true
end

function arena.state() return S end

function arena.tick()
    if V.gone then return false end
    if not S and not arena.start() then return false end
    if not V.stage_t or now() - V.stage_t >= 3 then V.stage_t = now(); stage() end
    if S.phase == "wait" then
        -- nobody clicks [time]: it starts by itself 3 minutes after the first player arrives
        if #dz.clients() > 0 then
            V.wait_t = V.wait_t or now()
            if now() - V.wait_t >= 180 then start_scene() end
        end
    elseif S.phase == "scene" then play(T.scene)
    elseif S.phase == "fight" then fight_tick()
    elseif S.phase == "end" then play(S.bout.win and T.won or T.lost)
    elseif S.phase == "over" and now() - S.ended >= cfg.return_after then
        for _, c in ipairs(dz.clients()) do arena.home(c) end
        for _, id in ipairs(dz.member_ids(S)) do dz.forget(id, S.inst) end
        eq.delete_data("nozone_" .. S.arena)
        eq.update_instance_timer(S.arena, 60)
        V.gone = true
        return false
    end
    if S.flags.golem and (S.phase == "scene" or S.phase == "fight") then fence() end
    return true
end

-- ---------------------------------------------------------------- GM commands: say "dz ..."
arena.GM = {
    status = function(c)
        dz.tell(c, string.format("phase %s, step %d, win %s, left %d%%, %s against %s (hurt: %s), Essence %d",
            S.phase, S.step or 0, tostring(S.bout.win), S.bout.left, "Greuel", S.bout.boss, S.bout.hurt, S.essence))
    end,
    time = function() if S.phase == "wait" then start_scene() end end,
    skip = function()             -- to the countdown, or to the end of the bout
        if S.phase == "wait" then start_scene() end
        if S.phase == "scene" then
            S.flags.bristlebane_left, S.flags.sirablo_front, S.flags.golem, S.flags.boss = true, true, true, true
            S.step, S.step_at = math.max(S.step, #T.scene - 6), now()
            save(); stage()
        elseif S.phase == "fight" then S.fight_t0 = now() - cfg.bout_seconds; save() end
    end,
    win = function() if S.phase == "wait" or S.phase == "scene" then S.essence, S.force = math.max(1, S.essence), "win"; S.bout = dz.roll_bout(S); save() end end,
    lose = function() if S.phase == "wait" or S.phase == "scene" then S.force = "lose"; S.bout = dz.roll_bout(S); save() end end,
    boss = function(c, key)       -- "dz boss quarm": another opponent, before he appears
        if pit.bosses[key] and not S.flags.boss then S.bout.boss = key; save() else dz.tell(c, "No such boss, or he is already here.") end
    end,
    pay = function(_, v) S.no_pay = v == "off" or nil; save() end,
}
function arena.gm_say(e)
    if not S then return false end
    return dz.gm_say(e, arena.GM)
end

return arena
