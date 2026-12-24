-- The Essence of Di`zok, offline: the real event scripts on the Exodus tests' mock world.
local W = require("mock_eq")
local cfg = require("dizok_config")
local T = require("dizok_text")
local fails, checks = 0, 0
local function ok(v, what) checks = checks + 1; if not v then fails = fails + 1; print("  FAIL " .. what) end end
local function near(a, b, tol, what) ok(math.abs(a - b) <= tol, string.format("%s: %s, wanted %s", what, tostring(a), tostring(b))) end

-- Engine calls the mock doesn't have (each is checked to be a real binding)
local function none() end
for _, k in ipairs({ "ScaleNPC", "ClearItemList", "RemoveCash" }) do W.allow("npc", k, none) end
for _, k in ipairs({ "SetSpecialAbilityParam", "AddNimbusEffect", "RemoveNimbusEffect", "DoAnim", "CameraEffect", "SetFlyMode", "SendIllusionPacket" }) do W.allow("mob", k, none) end
W.allow("npc", "SendPayload", none)
W.allow("npc", "SaveGuardSpot", function(e, x, y, z, h) e.guard = { x, y, z, h } end)
W.allow("mob", "GetSpecialAbilityParam", function() return 0 end)
W.allow("npc", "GetSpellScale", function() return 100 end)

SpecialAbility = { unstunable = 15, unsnareable = 16, unslowable = 12, unmezable = 13, uncharmable = 14, unfearable = 17 }

local A, B, C
local HERALD = 1210100
local function modules()          -- a new zone process
    for name in pairs(package.loaded) do if name:sub(1, 6) == "dizok_" and name ~= "dizok_config" and name ~= "dizok_text" then package.loaded[name] = nil end end
end
local function chardok_scripts()
    for _, n in ipairs(cfg.named) do
        if n.npc ~= 1211255 then W.load_npc_script(EXO .. "/quests/chardok/v66/default.lua", n.npc) end
        W.load_npc_script(EXO .. "/quests/chardok/v66/default.lua", n.stand_in)
    end
end
local function to_zone(z, inst, list)
    modules()
    W.crash()
    W.set_zone(z.short_name, z.zone_id, z.version, inst)
    if z == cfg.chardok then chardok_scripts() end
    local s = z == cfg.chardok and cfg.start or cfg.arena_start
    for _, c in ipairs(list) do W.enter_zone(c, s[1], s[2], s[3]) end
end
local function dz() return require("dizok_core") end
local function S() return dz().state() end
local function named(i) return W.npcs(cfg.named[i].npc)[1] end
local function sirablo() return W.npcs(cfg.npc.sirablo)[1] end
local function marks(c) return W.state(c).currency[4] or 0 end
local function kill(i) local n = named(i); assert(n, "no " .. cfg.named[i].name); W.hit(A, n, 2 ^ 50) end

-- Three friends at the Herald, one of them far off; returns the run's instance
local function begin()
    W.reset()
    modules()
    for id, n in pairs({ [1211205] = "Greuel", [1211206] = "Pit_Champion" }) do W.npc_types[id] = { name = n, hp = 50000000 } end
    for _, n in ipairs(cfg.named) do W.npc_types[n.npc] = { name = n.name:gsub(" ", "_") } end
    W.set_zone("thevoida", 459, 0, 0)
    A = W.add_client({ name = "Ann", admin = 200, max_hp = 90000 }); B = W.add_client({ name = "Bob", max_hp = 80000 })
    C = W.add_client({ name = "Cat", max_hp = 100000, x = 5000 })
    W.make_group(A, { B, C })
    local h = W.spawn(HERALD, 0, 0, 0, 0)
    W.say(A, "hail", h)
    ok(W.saw(A, "keep the Void's events") or #W.speech > 0, "the Herald answers")
    W.say(A, "dizok", h)
    W.say(B, "dizok", h); ok(W.saw(B, "no such thing"), "closed to players while GM only")
    local hour = tostring(os.time() + 3600)
    local function locked(c) return (eq.get_data(dz().key_lock(c:CharacterID())) or "") ~= "" end
    local function lock() for _, c in ipairs({ A, B, C }) do eq.set_data(dz().key_lock(c:CharacterID()), hour) end end
    lock(); W.say(A, "dizok gm unlock", h); ok(not locked(A) and locked(B) and locked(C), "gm unlock clears the GM alone")
    lock(); W.say(A, "dizok gm unlock cat", h); ok(locked(A) and locked(B) and not locked(C), "gm unlock <name>")
    lock(); W.say(A, "dizok gm unlock all", h); ok(not locked(A) and not locked(B) and locked(C), "gm unlock all: those beside the Herald")
    lock(); W.say(B, "dizok gm unlock all", h); ok(locked(A) and locked(B) and locked(C), "a player can't")
    for _, c in ipairs({ A, B, C }) do eq.delete_data(dz().key_lock(c:CharacterID())) end
    W.say(A, "dizok begin", h)
    local inst = W.state(A).zoned_to and W.state(A).zoned_to.instance_id
    ok(inst and inst > 0, "the leader is moved to a new copy")
    ok(W.state(B).zoned_to ~= nil and W.state(C).zoned_to == nil, "the near member comes, the far one stays")
    ok(W.saw(A, "Cat (too far away)"), "who stays, and why")
    W.disconnect(C)
    to_zone(cfg.chardok, inst, { A, B })
    W.spawn(cfg.npc.controller, 865, 130, 106, 0)
    W.advance(2)
    return inst
end

local function strength(hit)
    W.say(A, "ready to hunt", sirablo())
    W.advance(3)
    local pet = W.npcs(cfg.npc.pet)[1]
    ok(pet, "the pet is there")
    for i = 1, 40 do
        if hit and i <= 25 then
            W.hit(A, pet, hit); W.hit(B, pet, hit / 2)
        end
        ok(W.npc_hits(pet, B, 500) == 0, "the pet does no damage")
        W.advance(1)
        pet = W.npcs(cfg.npc.pet)[1]
        if not pet then break end
    end
    W.advance(6)
end

print("story, strength test, start")
do
    begin()
    ok(#W.npcs(cfg.npc.sirablo) == 1 and #W.npcs(cfg.npc.pet) == 1 and #W.npcs(cfg.npc.way_home) == 1, "Sirablo, his pet and the portal")
    for _, w in ipairs({ "hail", "ditched", "flesh", "power", "gods", "we", "deal" }) do
        local n = #W.speech
        W.say(B, w, sirablo())
        ok(#W.speech == n + 1, "Sirablo answers [" .. w .. "]")
    end
    W.move(B, 400, 119, 106); W.advance(2)
    ok(W.state(B).x == cfg.start[1] or W.state(B).zoned_to, "nobody walks off before the start")
    if not W.state(B).alive then W.enter_zone(B, cfg.start[1], cfg.start[2], cfg.start[3]) end
    W.say(B, "ready to hunt", sirablo()); ok(S().phase == "story", "only the one who brought them decides")
    strength(300000)
    ok(S().phase == "ready", "the test ends: " .. S().phase)
    near(S().D, 225000, 25000, "D is the members' average")
    near(S().H, 85000, 1, "H is the median")
    ok(W.saw(A, "The necromancer's pet turns and attacks you."), "the pet turns")
    ok(#W.npcs(cfg.npc.pet) == 0, "the pet is gone")
    ok(not S().guess, "measured")
    W.say(A, "now", sirablo())
    ok(S().phase == "hunt" and S().stage == 1, "the hunt starts")
    local up = 0
    for i in ipairs(cfg.named) do if named(i) then up = up + 1 end end
    ok(up == 31, "31 nameds up, 5 targets hidden: " .. up)
    for k = 1, 6 do ok(cfg.named[S().targets[k]].cluster == k, "one target per cluster") end
    ok((W.bucket("dz_lock_" .. W.state(A).char_id) or "") ~= "", "locked out for 6 hours")
    ok(W.saw(B, "50 minutes remaining"), "the clock is announced")
    near(W.state(named(S().targets[1])).max_hp, S().D * 2 * 25, 1e7, "first named's health: 25 s for two")
end

print("no hits on the pet: the cap, and his other line")
do
    begin()
    strength(nil)
    ok(S().guess and S().D == cfg.cap.dps and S().H <= cfg.cap.hp, "a party nobody measured starts at the cap")
    local said = false
    for _, s in ipairs(W.speech) do said = said or s.text:find("COULD sense", 1, true) end
    ok(said, "he applauds their restraint")
end

local function to_hunt(hit)
    local inst = begin()
    strength(hit or 300000)
    W.say(A, "now", sirablo())
    W.advance(1)
    return inst
end

print("the hunt: parts, Essence, growth, damage")
do
    local inst = to_hunt()
    local D0 = S().D
    local t1 = S().targets[1]
    local side
    for i in ipairs(cfg.named) do if i ~= t1 and named(i) then side = i; break end end
    kill(side)
    ok(S().essence == 1 and S().got == 0 and S().kills == 1, "a side named gives Essence")
    ok(marks(A) == 0, "and no pay on the spot")
    local hp = W.state(named(t1)).max_hp
    local jug = named(t1):GetEntityVariable("champion_affix"):find("Juggernaut") and 1.25 or 1
    near(hp / (D0 * 2 * 25 * jug), 1.04, 0.02, "the rest grow 4 percent")
    W.advance(200)
    ok(not named(side), "a dead named stays dead")
    for k = 1, 6 do
        ok(named(S().targets[k]), "target " .. k .. " is up")
        kill(S().targets[k])
        W.advance(3)
        ok(S().got == k and marks(A) == 50 * k and marks(B) == 50 * k, "part " .. k .. " pays both")
        if k < 6 then
            ok(W.saw(A, cfg.named[S().targets[k + 1]].name), "the next target is named")
            local at_corpse = 0
            for _, n in ipairs(W.npcs(cfg.npc.sirablo)) do if n:GetEntityVariable("dz_place") == "corpse" then at_corpse = at_corpse + 1 end end
            ok(at_corpse == 1, "one Sirablo at the last target")
        end
    end
    ok(S().kills == 7, "kills counted")
    -- damage: a share of the player's own health, growing, never past the ceiling
    local n
    for i in ipairs(cfg.named) do n = n or named(i) end
    local lo, hi = 1e9, 0
    for _ = 1, 200 do W.state(B).hp = 80000; local d = W.npc_hits(n, B, 999999); lo, hi = math.min(lo, d), math.max(hi, d) end
    ok(lo >= 80000 * .07 * 1.13 and hi <= 80000 * .11 * 1.15, "named hits " .. lo .. "-" .. hi)
    S().kills = 35
    hi = 0
    for _ = 1, 300 do W.state(B).hp = 80000; hi = math.max(hi, W.npc_hits(n, B, 999999)) end
    near(hi / 80000, .11 * dz().dmg_growth(35), .01, "hits at 35 kills")
    S().kills = 7
    -- six parts, but not all of them say the word
    W.say(B, "ready to leave", sirablo()); ok(S() ~= nil, "a member can't decide")
    S().essence = 14
    W.say(A, "ready to leave", sirablo())
    ok(S() == nil, "Chardok lets go of the run")
    local z = W.state(A).zoned_to
    ok(z and z.zone_id == 180 and W.state(B).zoned_to.zone_id == 180, "both are taken to the arena")
    local run = dz().load(inst)
    ok(run.phase == "wait" and run.bout and run.bout.hurt ~= run.bout.boss, "the bout is rolled and saved")
    ok(marks(A) == 300 + 200 + math.floor(run.left / 300) * 30 + 14 * 15, "Chardok pay: " .. marks(A))
end

print("a reload and a crash in the middle of the hunt")
do
    local inst = to_hunt()
    do
        local i = S().targets[S().stage]
        local n, l = named(i), cfg.named[i].loc
        ok(W.state(n).guard and W.state(n).guard[1] == l[1] and W.state(n).guard[2] == l[2], "its spot is its home")
        W.state(n).hate = {}
        W.state(n).x, W.state(n).y = l[1] + 400, l[2] + 300
        local ax, ay = W.state(A).x, W.state(A).y
        for _, c in ipairs({ A, B, C }) do if c then W.state(c).x, W.state(c).y = l[1] + 380, l[2] + 300 end end
        W.advance(12)
        ok(W.state(n).x == l[1] + 400, "it stays while the party is near it")
        for _, c in ipairs({ A, B, C }) do if c then W.state(c).x, W.state(c).y = ax, ay end end
        W.state(n).hate = {}
        W.advance(12)
        ok(W.state(n).x == l[1] and W.state(n).y == l[2], "home again")
    end
    kill(S().targets[1]); W.advance(2)
    local before = { S().targets[2], S().D, S().t0 }
    modules(); W.reload_quests(); chardok_scripts()
    W.advance(3)
    ok(S() and S().got == 1 and S().targets[2] == before[1] and S().D == before[2] and S().t0 == before[3], "a reload resumes the run")
    to_zone(cfg.chardok, inst, {})
    W.spawn(cfg.npc.controller, 865, 130, 106, 0)
    W.advance(8)
    local up = 0
    for i in ipairs(cfg.named) do if named(i) then up = up + 1 end end
    ok(up == 31, "after a crash the living nameds are back: " .. up)
    ok(#W.npcs(cfg.npc.sirablo) == 2, "and both Sirablos")
end

print("time runs out")
do
    to_hunt()
    W.advance(cfg.time_limit - 30)
    ok(S().phase == "hunt" and S().warned == 5, "all warnings given once: " .. S().warned)
    W.advance(40)
    ok(S().phase == "over", "without six parts the run ends")
    ok(W.saw(B, "Half a golem's no golem at all"), "he says so")
    W.advance(cfg.return_after + 5)
    ok(W.state(B).zoned_to and W.state(B).zoned_to.zone_id == 459, "everyone goes home")

    local inst = to_hunt()
    for k = 1, 6 do kill(S().targets[k]); W.advance(1) end
    W.advance(cfg.time_limit)
    ok(dz().load(inst).phase == "wait", "with six parts the arena waits")
    ok(marks(A) == 300 + 200, "but no time bonus: " .. marks(A))
end

-- To the arena with this much Essence and a forced result
local function to_arena(force, essence)
    local inst = to_hunt()
    for k = 1, 6 do kill(S().targets[k]); W.advance(1) end
    S().essence, S().force = essence, force
    W.say(A, "ready to leave", sirablo())
    local run = dz().load(inst)
    to_zone(cfg.arena, run.arena, { A, B })
    W.spawn(cfg.npc.arena_controller, 0, 0, 0, 0)
    W.advance(3)
    return inst, run
end

for _, result in ipairs({ "win", "lose" }) do
    print("the arena: " .. result)
    local inst, run = to_arena(result, result == "win" and 20 or 5)
    local arena = require("dizok_arena")
    local paid = marks(B)
    for _, g in ipairs({ "rallos", "innoruuk", "bertoxxulous", "bristlebane", "quellious" }) do ok(#W.npcs(cfg.npc[g]) == 1, g .. " watches") end
    W.say(B, "hail", sirablo()); W.say(B, "time", sirablo())
    W.advance(60)
    modules(); W.reload_quests()                      -- a reload in the scene
    W.advance(1); arena = require("dizok_arena")
    local t = 0
    while arena.state().phase == "scene" and t < 400 do
        if t == 200 then W.move(B, 3, 79, -5) end      -- into the circle
        W.advance(1); t = t + 1
    end
    ok(arena.state().phase == "fight", "the scene leads to the fight after " .. t)
    if not W.state(B).alive then W.enter_zone(B, cfg.arena_start[1], cfg.arena_start[2], cfg.arena_start[3]) end
    ok(#W.npcs(cfg.npc.golem) == 1 and #W.npcs(cfg.npc.opponent) == 1, "two fighters")
    ok(#W.npcs(cfg.npc.bristlebane) == 0, "Bristlebane is in the shadows")
    local low = 100
    W.advance(30)
    modules(); W.reload_quests()                      -- a reload in the fight
    W.advance(1); arena = require("dizok_arena")
    while arena.state().phase == "fight" do
        W.advance(1)
        local g = W.npcs(cfg.npc.golem)[1]
        if g then low = math.min(low, 100 * g:GetHP() / g:GetMaxHP()) end
    end
    ok(#W.npcs(cfg.npc[result == "win" and "opponent" or "golem"]) == 0, "the loser falls")
    if result == "win" then near(low, run.bout.left, 2, "the golem ends on its share") end
    W.advance(60)
    ok(arena.state().phase == "over", "the closing scene ends")
    ok(#W.npcs(cfg.npc.way_home) == 1, "the way home opens")
    if result == "win" then
        ok(marks(B) == paid, "the bounty waits for a hail")
        W.say(B, "hail", sirablo())
        ok(marks(B) == paid + 700 + 5 * run.bout.left, "the bounty: " .. marks(B) - paid)
        local m = marks(B)
        W.say(B, "hail", sirablo()); ok(marks(B) == m, "only once")
        local a = marks(A)
        W.advance(cfg.return_after + 3)
        ok(marks(A) == a + 700 + 5 * run.bout.left, "someone who forgot gets it on the way out")
    else
        ok(#W.npcs(cfg.npc.sirablo) == 0 and marks(B) == paid, "Sirablo is gone and nothing is paid")
        W.say(B, "go home", W.npcs(cfg.npc.way_home)[1])
        ok(W.state(B).zoned_to and W.state(B).zoned_to.zone_id == 459, "the portal leads to The Void")
    end
end

print("a win nobody stayed to see is paid at the Herald")
do
    local inst, run = to_arena("win", 20)
    W.disconnect(B)
    W.set_zone("thevoida", 459, 0, 0)
    W.advance(cfg.arena_seconds + 10)
    modules(); W.reload_quests()
    W.connect(B); W.move(B, 0, 0, 0)
    local had = marks(B)
    local h = W.spawn(HERALD, 0, 0, 0, 0)
    W.say(B, "hail", h)
    ok(marks(B) == had + 700 + 5 * run.bout.left, "the Herald pays: " .. marks(B) - had)
end

print("an old arena that closes late leaves a newer run alone")
do
    local _, run = to_arena("win", 20)
    local ann, bob = A:CharacterID(), B:CharacterID()
    W.say(B, "time", sirablo())
    for _ = 1, 900 do if dz().load(run.inst).phase == "over" then break end W.advance(1) end
    ok(dz().load(run.inst).phase == "over", "the bout is over")
    eq.set_data(dz().key_active(ann), "9999")          -- a GM cleared the lockout and Ann began again
    W.advance(cfg.return_after + 5)
    ok(eq.get_data(dz().key_active(ann)) == "9999", "Ann keeps her new run")
    ok((eq.get_data(dz().key_active(bob)) or "") == "", "Bob's old run is cleared")
end

print("numbers")
do
    local d = dz()
    ok(d.win_chance(0) == 0 and d.win_chance(14) == 50 and d.win_chance(25) == 95 and d.win_chance(30) == 95, "win chances")
    near(d.dmg_growth(14), 1.28, .001, "damage after 14 kills"); near(d.dmg_growth(20), 1.48, .001, "after 20")
    local wins = 0
    math.randomseed(5)
    for _ = 1, 4000 do if d.roll_bout({ essence = 14 }).win then wins = wins + 1 end end
    near(wins / 40, 50, 3, "wins at 14 Essence")
    local arena = require("dizok_arena")
    for seed = 1, 300 do
        local left = seed % 95 + 1
        local p = arena.plan(seed * 7919, left)
        for i = 1, p.n - 1 do
            if p.win[i] < left - .01 or p.lose[i] <= 0 or p.win[i] > p.win[i - 1] then ok(false, "plan " .. seed); break end
        end
        if p.lose[p.n] ~= 0 or p.win[p.n] ~= left then ok(false, "plan end " .. seed) end
    end
    for _, list in ipairs({ T.scene, T.won, T.lost }) do
        for _, s in ipairs(list) do ok(#s[3] < 480 and not s[3]:find("[\128-\255]"), "line fits and is plain: " .. s[3]:sub(1, 30)) end
    end
end

print(string.format("%d checks, %d failed", checks, fails))
return fails == 0
