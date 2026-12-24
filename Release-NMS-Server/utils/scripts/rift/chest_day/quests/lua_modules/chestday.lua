-- Chest Day (rift/chest_day): a 10 minute mimic hunt in a dragon hoard of Veeshan's Peak (version 66, private copy).
-- By Vonova (submitted 2026-12-24). Hosted by Herald_of_Events (thevoida 1210100), loaded there with pcall. Settings: chestday_config.lua.
-- Uses the shared contract layer (vf_contract.lua) for groups, instances and buckets, and the rift's own tier scaling.
--
-- Buckets: vf_contract_run_<instance>, vf_contract_active_<char>, vf_contract_mimic_pay_<char> (marks owed to someone who
-- was away at the end), vf_contract_mimic_best_solo / _group, character buckets cd_best, vf_title_<set>.
-- Mobs are only spawned from the timer's tick, never inside a death event.
local wk_ok, wkev = pcall(require, "vf_weekly_events")
if not wk_ok then wkev = nil end
local C = require("chestday_config")
local M = require("chestday_maps")
local V = require("vf_contract")
local A = {}

local OFFSET = { portal = 1, mimic = 2, runner = 3, baby = 4, mama = 5, twin = 6, pile = 7 }
local YELLOW = 15

local run             -- this zone's run: saved to a bucket, so it survives #reload quest
local live = {}       -- [entity id as text] = { kind, born, ... }: mobs of this run, rebuilt after a reload
local dirty, saved_at = false, 0

-- ----------------------------------------------------------------------------------------------------------------
-- Rules (no game calls, so tests can check them)
-- ----------------------------------------------------------------------------------------------------------------
function A.minute(v, now) return math.max(1, math.min(C.event_min, math.floor((now - v.t0) / 60) + 1)) end

function A.tier(record, minute)
    local start = math.max(C.start_min, math.floor(record * C.start_pct / 100))
    local step = math.max(C.step_min, math.floor(record * C.step_pct / 100))
    return start + step * (minute - 1)
end

function A.quota(portals) return C.quota_per_portal * portals end
function A.point_marks(tier) return C.marks_scale * (C.marks_base + C.marks_per_tier * tier) end
function A.marks(v) return math.min(C.marks_max, math.floor(v.marks + 1e-6)) end

-- Points for the group, and what they are worth in marks at the current tier
function A.gain(v, points, now)
    v.score = v.score + points
    v.marks = v.marks + points * A.point_marks(A.tier(v.record or 0, A.minute(v, now)))
end

function A.pick(v, now, rand)
    if now >= (v.next_baby or 0) and rand(100) <= C.baby_pct then
        v.next_baby = now + C.baby_gap_sec
        return "baby"
    end
    return rand(100) <= C.runner_pct and "runner" or "mimic"
end

-- A killed baby: does mama come? Certain after C.mama_after_misses babies without her.
function A.calls_mama(v, rand)
    if (v.misses or 0) >= C.mama_after_misses or rand(100) <= C.mama_pct then
        v.misses = 0
        return true
    end
    v.misses = (v.misses or 0) + 1
    return false
end

function A.new(hoard)
    return { kind = "mimic", zone = "veeshan", hoard = hoard, start = M[hoard].start, score = 0, marks = 0, minute_score = 0,
        checked = 0, portals = 0, record = nil, count = { mimic = 0, runner = 0, baby = 0, twin = 0, mama = 0 }, escaped = 0,
        piles = {} }   -- per pile: "back" (put it down next tick), "home", "held" (a runner has it) or "gone"
end

-- ----------------------------------------------------------------------------------------------------------------
-- The Herald
-- ----------------------------------------------------------------------------------------------------------------
local function gm(c) return c:Admin() >= C.gm_min_status end
local function open_to(c) return V.valid(C) and (not C.gm_only or gm(c)) end
local function say_link(text, label) return "[" .. eq.say_link(text, true, label) .. "]" end

-- Marks earned by someone who was disconnected when the run ended
function A.claim(c)
    local owed = V.read("mimic_pay_" .. V.id(c))
    if not owed then return end
    V.write("mimic_pay_" .. V.id(c), nil)
    c:AddAlternateCurrencyValue(V.currency(), owed.marks)
    V.tell(c, "Chest Day: " .. owed.marks .. " Chronal Marks from the run you were cut off from.")
end

function A.menu_link(c)
    A.claim(c)
    if open_to(c) then return say_link("mimic", "Chest Day") end
end

local function records(c)
    for _, b in ipairs({ "solo", "group" }) do
        local r = V.read("mimic_best_" .. b)
        V.tell(c, r and string.format("Best %s score: %d, %s (%s).", b, r.score, r.names, M[r.hoard] and M[r.hoard].name or r.hoard)
            or "Best " .. b .. " score: none yet.")
    end
    V.tell(c, "Your best: " .. (tonumber(c:GetBucket("cd_best")) or 0) .. ".")
end

local function help(c)
    V.tell(c, string.format("Chest Day (an event by Vonova): mimics are pouring out of a portal in a dragon's hoard. You have %d minutes to kill as many as you can. 1 to %d players.",
        C.event_min, C.max_group))
    V.tell(c, string.format("Every minute your points are checked. Do well and another portal opens, up to %d. Mimics get tougher each minute and escape after %d seconds.",
        C.max_portals, C.escape_sec))
    V.tell(c, string.format("Points: mimic %d, one that runs %d, baby %d, Twin Peaks %d. Hurting a baby may upset its mama.",
        C.points.mimic, C.points.runner, C.points.baby, C.points.mama))
    if C.piles > 0 then
        V.tell(c, string.format("Runners steal the loot piles. Kill the thief and the loot goes back. Each pile still there at the end is worth %d points.",
            C.pile_points))
    end
    V.tell(c, say_link("mimic start", "start") .. " " .. say_link("mimic return", "return") .. " " .. say_link("mimic records", "records"))
end

function A.host(e)
    local c, t = e.other, e.message:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if t ~= "mimic" and not t:match("^mimic ") then return false end
    if t == "mimic return" then V.resume(c, "mimic") return true end
    if not V.valid(C) then V.tell(c, "Chest Day is closed.") return true end
    if not open_to(c) then V.tell(c, "Chest Day is not open yet.") return true end
    local test = t:match("^mimic test (%w+)$")
    if t == "mimic records" then records(c)
    elseif t == "mimic start" or test and gm(c) and M[test] then
        local v = A.new(test or C.hoards[math.random(#C.hoards)])
        v.test = test ~= nil
        local rift = require("rift_core")
        V.start(C, e, v, function(m, run_)
            local deepest = rift.get_deepest(m:CharacterID())
            run_.record = math.min(run_.record or deepest, deepest)
            run_.size = (run_.size or 0) + 1
            return { name = m:GetCleanName() }
        end)
    elseif test and gm(c) then V.tell(c, "Hoards: " .. table.concat(C.hoards, ", ") .. ".")
    else help(c) end
    return true
end

-- ----------------------------------------------------------------------------------------------------------------
-- In the hoard
-- ----------------------------------------------------------------------------------------------------------------
local function save(v)
    V.save(v)
    dirty, saved_at = false, os.time()
end

local function banner(v, text)
    V.each(v, function(c)
        c:SendMarqueeMessage(YELLOW, text)
        V.tell(c, text)
    end)
end

local function member(c)
    local p = run and not run.over and run.players[V.id(c)]
    if p and not p.out then return p end
end

local function remove(key)
    local a, n = live[key], V.actor(tonumber(key))
    live[key] = nil
    if n and n:GetNPCTypeID() == C.first_npc + OFFSET[a.kind] then n:Depop() end
end

local function count_loose()
    local n = 0
    for _, a in pairs(live) do if a.kind ~= "portal" and a.kind ~= "pile" then n = n + 1 end end
    return n
end

local function add(v, kind, pos)
    local now = os.time()
    local n = V.spawn(C, OFFSET[kind], pos)
    live[tostring(n:GetID())] = { kind = kind, born = now }
    if kind == "portal" or kind == "pile" then return n end
    require("rift_core").apply_tier_scaling(n, A.tier(v.record or 0, A.minute(v, now)), kind == "mama")
    local mult = C.hp_mult[kind] * (1 + C.hp_per_extra_player * ((v.size or 1) - 1))
    n:ModifyNPCStat("max_hp", tostring(math.max(1, math.floor(n:GetMaxHP() * mult))))
    n:Heal()
    n:SendIllusionPacket({ race = C.look.race, gender = C.look.gender, texture = 0, helmtexture = 0, size = C.size[kind] })
    n:SetRunning(true)
    if kind == "runner" or kind == "baby" then
        n:SetDisableMelee(true)
        n:ModifyNPCStat("runspeed", tostring(C.runner_speed))
    end
    return n
end

local function open_portal(v, burst)
    v.portals = v.portals + 1
    local p = M[v.hoard].portals[v.portals]
    add(v, "portal", p)
    if burst then
        for _ = 1, C.opening_burst do
            if count_loose() < C.live_cap then add(v, A.pick(v, os.time(), math.random), p) end
        end
    end
    v.next_spawn = v.next_spawn or {}
    v.next_spawn[v.portals] = os.time() + C.spawn_every_sec
    dirty = true
end

local function pile_pos(v, i) return M[v.hoard].spots[M[v.hoard].piles[i]] end

local function piles_left(v)
    local n = 0
    for _, s in ipairs(v.piles) do if s ~= "gone" and s ~= "held" then n = n + 1 end end
    return n
end

-- Puts down piles that are new or were just won back
local function lay_piles(v)
    for i, s in ipairs(v.piles) do
        if s == "back" then
            local n = add(v, "pile", pile_pos(v, i))
            live[tostring(n:GetID())].i = i
            v.piles[i], dirty = "home", true
        end
    end
end

local function take_pile(v, i)
    for k, a in pairs(live) do
        if a.kind == "pile" and a.i == i then remove(k) break end
    end
    v.piles[i], dirty = "held", true
end

-- Nearest player who may be attacked, and how far
local function nearest(v, pos, now)
    local best, dist
    V.each(v, function(c, p)
        if now >= (p.safe_until or 0) then
            local d = V.distance(V.pos(c), pos)
            if not dist or d < dist then best, dist = c, d end
        end
    end)
    return best, dist
end

-- Runners and babies: NPCs walk back to their guard point by themselves, so moving that point moves them, and roots,
-- snares and stuns still hold them. Their npc_types row has "immune to aggro" (24): being hit never turns them around.
local function run_to(n, a, p)
    a.dest, a.rest = p, nil
    n:SaveGuardSpot(p[1], p[2], p[3], p[4])
end

-- A pile nobody else is after, or nil
local function free_pile(v)
    local wanted, list = {}, {}
    for _, a in pairs(live) do if a.goal then wanted[a.goal] = true end end
    for i, s in ipairs(v.piles) do if s == "home" and not wanted[i] then list[#list + 1] = i end end
    if #list > 0 then return list[math.random(#list)] end
end

-- True while a runner is busy stealing: it runs to a pile, stops to grab it, then bolts.
local function steal(v, n, a, now)
    if a.kind ~= "runner" or a.carry then return false end
    if a.goal and v.piles[a.goal] ~= "home" then a.goal, a.grab, a.dest = nil, nil, nil end
    if not a.goal then
        a.goal = free_pile(v)
        if not a.goal then return false end
        run_to(n, a, pile_pos(v, a.goal))
    end
    if V.distance(V.pos(n), a.dest) > 15 then a.grab = nil return true end
    a.grab = a.grab or now + C.grab_sec
    if now < a.grab then return true end
    take_pile(v, a.goal)
    a.carry, a.took, a.goal, a.grab, a.dest = a.goal, now, nil, nil, nil
    n:TempName("Loot_Thief")
    V.announce(v, "A mimic grabbed a loot pile and is running for it!")
    return false
end

-- One of the hiding places furthest from every player, never the one it is at.
local function flee(v, n, a, now)
    if steal(v, n, a, now) then return end
    local pos = V.pos(n)
    if a.dest then
        if V.distance(pos, a.dest) > 15 then return end
        if not a.rest then a.rest = now + C.runner_rest_sec end
        if now < a.rest then return end
    end
    local list = {}
    for i, s in ipairs(M[v.hoard].spots) do
        if V.distance(pos, s) > 25 then
            local _, d = nearest(v, s, now)
            list[#list + 1] = { d = d or 0, i = i }
        end
    end
    table.sort(list, function(x, y) return x.d > y.d or x.d == y.d and x.i < y.i end)
    run_to(n, a, M[v.hoard].spots[list[math.random(math.min(6, #list))].i])
end

local function fight(v, n, a, now)
    if n:IsEngaged() then return end
    local c = nearest(v, V.pos(n), now)
    if c then n:AddToHateList(c, 1) end
end

local function move_mimics(v, now)
    local keys = {}
    for k in pairs(live) do keys[#keys + 1] = k end   -- a copy: twins are added and piles taken as we go
    for _, k in ipairs(keys) do
        local a = live[k]
        local n = V.actor(tonumber(k))
        if not a then   -- a pile taken a moment ago in this same pass
        elseif not n or n:GetNPCTypeID() ~= C.first_npc + OFFSET[a.kind] then
            live[k] = nil
            if a.carry then v.piles[a.carry] = "back" elseif a.kind == "pile" and v.piles[a.i] == "home" then v.piles[a.i] = "back" end
        elseif a.kind ~= "portal" and a.kind ~= "pile" then
            local hp = n:GetHPRatio()
            local stay = a.kind == "mama" and C.mama_stay_sec or C.escape_sec + (hp < 100 and C.hurt_grace_sec or 0)
            if a.kind == "mama" and hp <= C.twins_at_hp_pct and not a.twins then
                a.twins = true
                local pos = V.pos(n)
                add(v, "twin", pos)
                add(v, "twin", pos)
                banner(v, "Twin Peaks calls her Lil Peaks!")
            end
            if now - a.born >= stay and now - (a.took or 0) >= C.thief_run_sec then
                if a.carry then
                    v.piles[a.carry] = "gone"
                    V.announce(v, "A loot pile is gone for good. " .. piles_left(v) .. " left in place.")
                end
                remove(k)
                v.escaped, dirty = v.escaped + 1, true
                if a.kind == "mama" then banner(v, "Twin Peaks takes her loot and leaves.") end
            elseif a.kind == "runner" or a.kind == "baby" then flee(v, n, a, now)
            else fight(v, n, a, now) end
        end
    end
end

local function mama_alive()
    for _, a in pairs(live) do if a.kind == "mama" then return true end end
end

local function mama(v, now)
    if not v.mama_at or now < v.mama_at or mama_alive() then return end
    local pos = v.mama_pos
    v.mama_at, v.mama_pos, dirty = nil, nil, true
    add(v, "mama", pos)
    banner(v, "You hurt her baby. TWIN PEAKS has arrived!")
end

-- Called from the mimics' own death scripts. Only counts here; anything it brings is spawned by the next tick.
function A.kill(e)
    local v, k = run, tostring(e.self:GetID())
    local a = live[k]
    if not v or v.over or not a or a.kind == "portal" or a.kind == "pile" or e.self:GetNPCTypeID() ~= C.first_npc + OFFSET[a.kind] then return end
    live[k] = nil
    local now = os.time()
    if now >= v.t0 + C.event_min * 60 then return end
    local n = C.points[a.kind]
    A.gain(v, n, now)
    v.minute_score, dirty = v.minute_score + n, true
    v.count[a.kind] = v.count[a.kind] + 1
    if a.carry then
        v.piles[a.carry] = "back"
        V.announce(v, "Thief caught. The loot pile is back in place.")
    end
    if a.kind == "baby" and A.calls_mama(v, math.random) then
        if not v.mama_at then v.mama_at, v.mama_pos = now + C.mama_delay_sec, V.pos(e.self) end
        V.announce(v, "The baby mimic squeals. Something very large heard it.")
    elseif a.kind == "mama" then
        banner(v, "Twin Peaks is down! +" .. n .. " points.")
        if not v.test then V.each(v, function(c) V.title(c, C.first_title) end) end
    end
end

-- ----------------------------------------------------------------------------------------------------------------
-- The clock
-- ----------------------------------------------------------------------------------------------------------------
local function minute_check(v, minute)
    local need, got = A.quota(v.portals), v.minute_score
    v.checked, v.minute_score, dirty = minute, 0, true
    local left = C.event_min - minute
    if left <= 0 then return end
    local tail = string.format(" Score %d, %d minute%s left.", v.score, left, left == 1 and "" or "s")
    if got < need then
        V.announce(v, string.format("Minute %d: %d of %d points. No new portal.%s", minute, got, need, tail))
    elseif v.portals < C.max_portals then
        open_portal(v, true)
        banner(v, string.format("Portal %d of %d is open!", v.portals, C.max_portals))
        V.announce(v, string.format("Minute %d: %d of %d points. The new portal is at %s.%s", minute, got, need,
            V.loc(M[v.hoard].portals[v.portals]), tail))
    else
        A.gain(v, C.full_quota_bonus, os.time())
        V.announce(v, string.format("Minute %d: %d of %d points with every portal open. +%d bonus. Score %d, %d minute%s left.",
            minute, got, need, C.full_quota_bonus, v.score, left, left == 1 and "" or "s"))
    end
end

-- One player's reward, once. c is nil for someone who is not here: their marks wait at the Herald.
local function pay(v, id, c)
    local p = v.players[id]
    if p.paid or p.out then return end
    p.paid = true
    local marks = v.test and 0 or A.marks(v)
    if not c then
        if marks > 0 then
            local owed = V.read("mimic_pay_" .. id)
            V.write("mimic_pay_" .. id, { marks = marks + (owed and owed.marks or 0) }, 30 * 86400)
        end
        return
    end
    V.tell(c, string.format("Score %d: %d mimics, %d runners, %d babies, %d Lil Peaks, %d Twin Peaks. %d escaped. %d Chronal Marks.",
        v.score, v.count.mimic, v.count.runner, v.count.baby, v.count.twin, v.count.mama, v.escaped, marks))
    if v.test then return end
    if marks > 0 then c:AddAlternateCurrencyValue(V.currency(), marks) end
    if v.score > (tonumber(c:GetBucket("cd_best")) or 0) then
        c:SetBucket("cd_best", tostring(v.score))
        V.tell(c, "That is your best score.")
    end
    if v.portals >= C.max_portals and v.score >= C.exterminator_score then V.title(c, C.first_title + 1) end
    if wkev and v.score >= C.finish_min_score then wkev.mark_finish(c, "mimic") end
end

local function record(v)
    if v.test or v.score <= 0 then return end
    local key = "mimic_best_" .. ((v.size or 1) == 1 and "solo" or "group")
    local best = V.read(key)
    if best and best.score >= v.score then return end
    local names = {}
    for _, p in pairs(v.players) do if not p.out then names[#names + 1] = p.name end end
    table.sort(names)
    eq.set_data("vf_contract_" .. key, require("json").encode({ score = v.score, names = table.concat(names, ", "), hoard = v.hoard }))
    V.announce(v, "A new server record!")
end

local function finish(v, now)
    v.over, v.close_at = true, now + C.closing_sec
    for k in pairs(live) do remove(k) end
    if #v.piles > 0 then
        local n = piles_left(v)
        A.gain(v, n * C.pile_points, now)
        V.announce(v, string.format("%d of %d loot piles saved: +%d points.", n, #v.piles, n * C.pile_points))
    end
    banner(v, "Time! Final score: " .. v.score)
    record(v)
    V.each(v, function(c) pay(v, V.id(c), c) end)
    for id in pairs(v.players) do pay(v, id, nil) end
    V.announce(v, "You go home in " .. C.closing_sec .. " seconds.")
    save(v)
end

local function close(v, controller)
    v.done = true
    for k in pairs(live) do remove(k) end
    local here = {}
    V.each(v, function(c) here[#here + 1] = c end)
    for id in pairs(v.players) do V.out(v, id) end
    save(v)
    for _, c in ipairs(here) do c:MovePC(unpack(v.home)) end
    controller:Depop()
end

-- After #reload quest this file starts empty: read the run back, clear mobs nobody tracks and put the portals back.
local function recover()
    local v = V.read("run_" .. eq.get_zone_instance_id())
    if not v or v.kind ~= "mimic" or v.done then return end
    local stale = {}
    for n in eq.get_entity_list():GetNPCList().entries do
        local off = n:GetNPCTypeID() - C.first_npc
        if off >= 1 and off <= 7 then stale[#stale + 1] = n end
    end
    for _, n in ipairs(stale) do n:Depop() end
    live, run = {}, v
    if not v.over then
        local open = v.portals
        v.portals = 0
        for _ = 1, open do open_portal(v, false) end
        for i, s in ipairs(v.piles) do if s ~= "gone" then v.piles[i] = "back" end end
    end
    return v
end

function A.tick(controller)
    local v = run or recover()
    if not v or v.done then return end
    local now = os.time()
    local any = false
    for _, p in pairs(v.players) do if not p.out then any = true end end
    if not any or v.over and now >= v.close_at then return close(v, controller) end
    if v.over or now < v.t0 then return end
    if now >= v.t0 + C.event_min * 60 then return finish(v, now) end

    if v.portals == 0 then
        for i = 1, math.min(C.piles, #M[v.hoard].piles) do v.piles[i] = "back" end
        open_portal(v, true)
        banner(v, "It's Chest Day! A mimic portal is open.")
        V.announce(v, string.format("Portal at %s. Get %d points in the first minute to open another.",
            V.loc(M[v.hoard].portals[1]), A.quota(1)))
    end
    local minute = math.floor((now - v.t0) / 60)
    if minute > v.checked then minute_check(v, minute) end
    local left = v.t0 + C.event_min * 60 - now
    for _, s in ipairs({ 30, 10 }) do
        if left <= s and (v.called or 99) > s then
            v.called = s
            banner(v, s .. " seconds left!")
            break
        end
    end
    for i = 1, v.portals do
        if now >= v.next_spawn[i] then
            v.next_spawn[i] = now + C.spawn_every_sec
            if count_loose() < C.live_cap then add(v, A.pick(v, now, math.random), M[v.hoard].portals[i]) end
        end
    end
    lay_piles(v)
    mama(v, now)
    move_mimics(v, now)
    if dirty and now - saved_at >= 5 then save(v) end
end

-- ----------------------------------------------------------------------------------------------------------------
-- Players
-- ----------------------------------------------------------------------------------------------------------------
local function init(v)
    live, run = {}, v
    v.t0 = os.time() + C.prep_sec
    v.ends = math.max(v.ends, v.t0 + C.event_min * 60 + C.closing_sec + 60)
end

function A.enter(e)
    local c = e.self
    local id = V.id(c)
    -- The zone went down during the run: pay for what was scored, then go home.
    local old = V.read("run_" .. eq.get_zone_instance_id())
    local p = old and old.kind == "mimic" and old.initialized and not old.done and old.players[id]
    if p and not p.out and not eq.get_entity_list():GetNPCByNPCTypeID(C.first_npc).valid then
        V.tell(c, "The hoard collapsed. Your run is over.")
        pay(old, id, c)
        V.out(old, id)
        V.save(old)
        c:MovePC(unpack(old.home))
        return
    end
    local v = V.enter(C, c, "mimic", init)
    if not v then return end
    if not run or run.uid ~= v.uid then
        live, run = {}, nil
        recover()
    end
    if run.over then return end
    V.tell(c, M[run.hoard].name .. ". Mimics pay the whole group. Dying only costs you time, but leaving ends your run.")
    if os.time() < run.t0 then c:SendMarqueeMessage(YELLOW, "Chest Day starts in " .. (run.t0 - os.time()) .. " seconds") end
end

function A.death(e)
    local p = member(e.self)
    if not p then return 0 end
    p.safe_until = os.time() + C.respawn_grace_sec
    V.restore(e.self, run.start)
    V.tell(e.self, "Chewed up. You are back at the entrance; the clock is still running.")
    return 1
end

function A.leave(e)
    if not member(e.self) then return end
    V.out(run, V.id(e.self))
    save(run)
end

return A
