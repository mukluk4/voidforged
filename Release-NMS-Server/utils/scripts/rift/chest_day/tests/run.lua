-- Chest Day tests. Run from rift/chest_day: luajit tests/run.lua <server lua_modules folder (for json.lua)>
--   add "balance" as the last word for a table of simulated scores
package.path = "quests/lua_modules/?.lua;" .. (arg[1] or "../../../../../Release-NMS-Quests/lua_modules") .. "/?.lua;" .. package.path
local X = dofile("tests/sim.lua")
local C, M, V = require("chestday_config"), require("chestday_maps"), require("vf_contract")
local A = require("chestday")
math.randomseed(7)
local herald = X.client(9000, "Herald")
local F = C.first_npc
local function host(c, text) return A.host { self = herald, other = c, message = text } end
local function has(list, text) for _, s in ipairs(list) do if s:find(text, 1, true) then return s end end end
local function A_mob(m) return m.kind > F + 1 and m.kind < F + 7 end
local function state() return V.read("run_" .. X.instance) end
local function kill(n) X.npcs[n.id] = nil A.kill { self = n } n.valid = false end
local function tick() X.now = X.now + 1 X.move() local t = X.all(F)[1] if t then A.tick(t) end end
local function begin(list, text)
    X.npcs = {}
    for _, c in ipairs(list) do c:GMMove(0, 0, 0) end
    assert(host(list[1], text or "mimic start"))
    for _, c in ipairs(list) do assert(X.zoned[c.id] == "in", list[1].said[#list[1].said]) A.enter { self = c } end
end
local function loose() local n = 0 for _, m in ipairs(X.all()) do if A_mob(m) then n = n + 1 end end return n end

-- maps: six portals and enough hiding places per hoard, on the same floor
for name, m in pairs(M) do
    assert(#m.portals >= C.max_portals and #m.spots >= 12, name)
    for _, l in ipairs({ m.portals, m.spots }) do for _, p in ipairs(l) do assert(#p == 4 and X.dist(p, m.start) < 420 and math.abs(p[3] - m.start[3]) < 25, name) end end
end
-- rules
assert(A.tier(0, 1) == 10 and A.tier(0, 10) == 19 and A.tier(300, 1) == 120 and A.tier(300, 10) == 282)
assert(A.marks { marks = 99.9 } == 99 and A.marks { marks = 1e6 } == C.marks_max)
assert(math.abs(A.point_marks(250) - 26 * C.marks_scale) < 1e-9, "same shape as a Hold the Line wave at tier 250")
local r = {}
assert(not A.calls_mama(r, function() return 100 end) and not A.calls_mama(r, function() return 100 end) and A.calls_mama(r, function() return 100 end))
r = {}
assert(A.pick(r, 100, function() return 1 end) == "baby" and A.pick(r, 139, function() return 1 end) == "runner" and A.pick(r, 140, function() return 1 end) == "baby")

-- GM gate
local p = X.client(50) p.status = 0
assert(A.menu_link(p) == nil and host(p, "mimic start") and has(p.said, "not open yet") and not host(p, "hunt"))
assert(host(p, "mimic return") and has(p.said, "No active contract"))

-- a run nobody plays: one portal, mimics escape after 45 s, no marks, home at the end
local a = X.client(1, "Ann")
assert(A.menu_link(a) == "[Chest Day]" and host(a, "mimic") and has(a.said, "Twin Peaks"))
begin { a }
for _ = 1, 14 do tick() end
assert(loose() == 0)
tick()
assert(#X.all(F + 1) == 1 and loose() == C.opening_burst and has(a.marquee, "Chest Day!"))
local most = 0
for _ = 1, 599 do tick() most = math.max(most, loose()) end
assert(most <= 12 and #X.all(F + 1) == 1 and has(a.said, "No new portal") and state().escaped > 80)
tick()
assert(loose() == 0 and #X.all(F + 7) == 0 and has(a.said, "gone for good. 0 left") and has(a.marquee, "Final score: 0") and not a.marks and #X.weekly == 0)
for _ = 1, 20 do tick() end
assert(X.zoned[1] == "home" and #X.all() == 0 and state().done)
assert(host(a, "mimic start") and X.zoned[1] == "in", "a finished run must not block the next")
X.npcs = {}

-- group: weakest record sets the tier, everyone is paid the same, records, titles, weekly chest, a cut-off member is owed
X.db, X.weekly = {}, {}
local b, c, d = X.client(2, "Bo"), X.client(3, "Cy"), X.client(4, "Di")
X.deepest = { [2] = 300, [3] = 200, [4] = 250 }
X.group { b, c, d }
begin { b, c, d }
assert(state().record == 200 and state().size == 3)
for _ = 1, 15 do tick() end
assert(X.all(F + 7)[1] and #X.all(F + 7) == C.piles and X.all()[3].tier == 80)
local mamas = 0
for i = 1, 599 do
    for _, m in ipairs(X.all()) do
        if A_mob(m) then
            if m.kind == F + 5 and m.hp == m.max then
                mamas = mamas + 1
                m.hp = m.max * .5
            elseif i % 3 == 0 then kill(m) end
        end
    end
    if i == 200 then
        assert(A.death { self = c } == 1 and X.dist(c, M[state().hoard].start) < 1)
        A.leave { self = d }   -- leaves: no pay
    end
    if i == 598 then c.away = true end   -- linkdead for the finish
    tick()
end
tick()
local v = state()
assert(v.portals == 6 and #X.all(F + 1) == 0 and mamas > 0 and v.count.mama == mamas and v.count.twin == 2 * mamas, "mamas " .. mamas)
assert(has(b.said, "of 10 loot piles saved: +"))
assert(v.score > C.exterminator_score and b.marks == A.marks(v) and has(b.marquee, "Twin Peaks is down") and has(b.said, "with every portal open"))
assert(b.titles[C.first_title] and b.titles[C.first_title + 1] and not d.marks and not c.marks)
assert(#X.weekly == 1 and X.weekly[1][2] == "mimic" and tonumber(b.bucket.cd_best) == v.score)
c.away = false
A.menu_link(c) A.menu_link(c)
assert(c.marks == b.marks, "owed marks are paid once")
assert(host(b, "mimic records") and has(b.said, "Best group score: " .. v.score .. ", Bo, Cy"))
for _ = 1, 20 do tick() end
assert(X.zoned[2] == "home" and #X.all() == 0)
print("full-clear score in the group test: " .. v.score .. ", " .. mamas .. " Twin Peaks")

-- GM test run: no rewards or records; the live cap holds; runners keep moving away
X.group { b }
b.group, b.marks, X.db = nil, nil, {}
begin({ b }, "mimic test druushk")
assert(state().hoard == "druushk")
for _ = 1, 20 do tick() end
local caught, moves = 0, 0
for _ = 1, 575 do
    tick()
    b[1], b[2], b[3] = unpack(M.druushk.portals[1])
    for _, m in ipairs(X.all(F + 3)) do
        assert(not m.target, "runners never fight back")
        if X.dist(m, b) > 60 then moves = moves + 1 else caught = caught + 1 end
        m:AddToHateList(b)
    end
    -- reach every quota so all portals open, then stop killing and let the room fill
    local s = state()
    if s.portals < 6 then for _, m in ipairs(X.all()) do if A_mob(m) and m.kind ~= F + 3 then kill(m) end end end
    assert(loose() <= C.live_cap + 3, "cap: " .. loose())
end
assert(moves > caught, "runners stay away: " .. moves .. "/" .. caught)
for _ = 1, 40 do tick() end
assert(not b.marks and not V.read("mimic_best_solo") and state().done)

-- one thief: takes a pile, is caught (pile returns), the next one gets away (pile gone)
X.db = {}
b:GMMove(0, 0, 0)
begin({ b }, "mimic test nexona")
local function thief()
    for _ = 1, 200 do
        tick()
        for _, m in ipairs(X.all(F + 3)) do if m.temp == "Loot_Thief" then return m end end
    end
    error("no thief came")
end
local t1 = thief()
assert(#X.all(F + 7) == 9 and has(b.said, "grabbed a loot pile"))
kill(t1)
tick()
assert(#X.all(F + 7) >= 9 and has(b.said, "Thief caught"))
local t2, held = thief(), 0
while X.npcs[t2.id] do tick() held = held + 1 end
assert(held >= C.thief_run_sec - 1 and has(b.said, "gone for good"))
X.npcs = {}
X.db = {}

-- #reload quest mid-run: score and portals come back, stray mimics are cleared
X.db = {}
begin({ b }, "mimic test xygoz")
for _ = 1, 100 do tick() for _, m in ipairs(X.all()) do if A_mob(m) then kill(m) end end end
local before = state()
assert(#X.all(F + 7) == 10)
assert(before.portals == 2 and before.score > 0)
package.loaded.chestday = nil
A = require("chestday")
tick() tick()
assert(#X.all(F + 7) == 10)
assert(#X.all(F + 1) == 2 and state().score >= before.score and loose() <= 2)
-- zone crash: the run is paid on return, once, and the player is free again
package.loaded.chestday = nil
A = require("chestday")
X.npcs = {}
local s = state()
s.test = false V.write("run_" .. s.id, s)
b.marks = nil
A.enter { self = b }
assert(b.marks == A.marks(s) and X.zoned[2] == "home" and V.read("active_2") == nil)
A.enter { self = b }
assert(b.marks == A.marks(s) and X.zoned[2] == "thevoida")
print("PASS: maps, rules, GM gate, idle run, group run, deaths, leaving, linkdead pay, records, test run, cap, runners, loot piles, reload, crash")

if arg[#arg] == "balance" then
    -- A player walks to the nearest mimic and needs `secs` seconds to kill a first-minute mimic; `aoe` hit at once.
    print("record  players  secs/kill  hits  score  portals  Twin Peaks  marks each   (average of 12 runs)")
    for _, t in ipairs({ { 1, 2, 1, 500 }, { 1, 1, 4, 500 }, { 2, 2, 4, 500 }, { 2, 1, 8, 500 },
        { 4, 1, 4, 500 }, { 6, 1, 8, 500 }, { 2, 1, 8, 250 }, { 2, 1, 8, 100 }, { 1, 2, 1, 100 } }) do
        local sum, por, mam, pay = 0, 0, 0, 0
        for run_ = 1, 12 do
            X.db, X.npcs = {}, {}
            local list = {}
            for i = 1, t[1] do list[i] = X.client(100 + i) X.deepest[100 + i] = t[4] end
            if t[1] > 1 then X.group(list) end
            begin(list)
            local base
            for _ = 1, 616 do
                tick()
                for _, pc in ipairs(list) do
                    local left, hits = 1, 0
                    local near = {}
                    for _, m in ipairs(X.all()) do if A_mob(m) then near[#near + 1] = m end end
                    table.sort(near, function(x, y) return X.dist(x, pc) < X.dist(y, pc) end)
                    if near[1] then
                        base = base or 1000 * (1 + .15 * (A.tier(t[4], 1) - 1)) * C.hp_mult.mimic
                        if X.dist(near[1], pc) > 15 then X.step(pc, near[1], 45) end
                        for _, m in ipairs(near) do
                            if hits < t[3] and X.dist(m, pc) <= 20 then
                                hits = hits + 1
                                m.hp = m.hp - base / t[2]
                                if m.hp <= 0 then kill(m) end
                            end
                        end
                    end
                end
            end
            local st = state()
            sum, por, mam, pay = sum + st.score, por + st.portals, mam + st.count.mama, pay + A.marks(st)
        end
        print(string.format("%6d %8d %10d %5d %6.0f %8.1f %11.1f %11.0f", t[4], t[1], t[2], t[3], sum / 12, por / 12, mam / 12, pay / 12))
    end
end
