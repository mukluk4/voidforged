-- The Herald with the Chest Day lines added: routing next to Seb. Needs the Herald script as the first argument.
--   luajit tests/herald_test.lua <1210100.lua> <server lua_modules folder>
package.path = "quests/lua_modules/?.lua;" .. arg[2] .. "/?.lua;" .. package.path
local X = dofile("tests/sim.lua")
require("string_ext")
for _, m in ipairs({ "exodus_hub", "duel_hub", "heist_hub", "paradoxhunt", "salvage" }) do package.preload[m] = function() error("not installed") end end
package.loaded.seb_core = { cfg = { party_range = 100, min_status = 0, gm_status = 80, zone = {}, start = { 0, 0, 0, 0 } },
    key_active = function(id) return "a" .. id end, key_run = function(i) return "r" .. i end, key_best = function(n) return "b" .. n end }
dofile(arg[1])
local npc, gm, pl = X.client(9000, "Herald"), X.client(1), X.client(2)
npc.out = {}
npc.Say = function(self, t) table.insert(self.out, t) end
pl.status = 0
local function say(c, msg)
    npc.out, c.said = {}, {}
    event_say { self = npc, other = c, message = msg }
    return table.concat(npc.out, "|"), table.concat(c.said, "|")
end
local n, c = say(gm, "Hail, Herald")
assert(n:find("[Chest Day]", 1, true) and n:find("Siege of Sebilis", 1, true), n)
n = say(pl, "Hail")
assert(not n:find("Chest Day", 1, true) and n:find("Siege of Sebilis", 1, true), n)
n, c = say(gm, "mimic return")
assert(n == "" and c == "No active contract.")
n, c = say(gm, "mimic records")
assert(n == "" and c:find("Best solo score", 1, true))
n = say(gm, "return")
assert(n:find("no siege going", 1, true))
n, c = say(pl, "mimic start")
assert(n == "" and c:find("not open yet", 1, true))
n = say(gm, "mimic test druushk")
assert(X.zoned[1] == "in" and n == "")
print("PASS: Herald link, GM gate and commands, Seb's own words untouched")
