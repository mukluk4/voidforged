-- Mock EQEmu world to exercise the Nemesis flow end to end
local N = os.getenv("NEM")
local R = os.getenv("RUNTIME")
package.path = N .. "/lua_modules/?.lua;" .. R .. "/lua_modules/?.lua;" .. package.path
string.findi = function(s, p) return s:lower():find(p:lower()) end

local function printf_check(msg)
  local stripped = msg:gsub("%%%%", "")
  if stripped:find("%%") then print("!!! PRINTF HAZARD: " .. msg) end
  return (msg:gsub("%%%%", "%%"))
end

local buckets, now_inst, clients, npcs, timers = {}, 0, {}, {}, {}
local NOW = 1000000
os.time = function() return NOW end
local function iter(list) local i = 0 return function() i = i + 1 return list[i] end end

local function mockobj(t)
  return setmetatable(t, { __index = function(_, k) return function() return 0 end end })
end

SpecialAbility = setmetatable({}, { __index = function() return 1 end })

local nextid = 100
local function new_npc(type_id, x, y, z, h)
  nextid = nextid + 1
  local vars, stats = {}, { max_hp = 10000, min_hit = 100, max_hit = 500 }
  local n
  n = mockobj{ valid = true, id = nextid, type_id = type_id, name = "mob" .. nextid, lastname = "", inst = now_inst,
    GetID = function() return n.id end,
    GetNPCTypeID = function() return type_id end,
    IsClient = function() return false end, IsNPC = function() return true end,
    EntityVariableExists = function(_, k) return vars[k] ~= nil end,
    GetEntityVariable = function(_, k) return vars[k] or "" end,
    SetEntityVariable = function(_, k, v) vars[k] = v end,
    TempName = function(_, s) n.name = s end,
    GetCleanName = function() return (n.name:gsub("_", " ")) end,
    ChangeLastName = function(_, s) n.lastname = s end,
    ModifyNPCStat = function(_, k, v) stats[k] = tonumber(v) end,
    GetMaxHP = function() return stats.max_hp end, GetMinDMG = function() return stats.min_hit end,
    GetMaxDMG = function() return stats.max_hit end,
    Depop = function(_, b) n.valid = false; print("  [depop " .. n.name .. " respawn=" .. tostring(b) .. "]") end,
    GetX = function() return x or 0 end, GetY = function() return y or 0 end, GetZ = function() return z or 0 end, GetHeading = function() return h or 0 end,
    Emote = function(_, s) printf_check(s) end, Say = function(_, s) print("  SAY: " .. printf_check(s)) end,
    stats = stats, vars = vars,
  }
  return n
end

local function new_client(name, char_id, admin)
  local c
  c = mockobj{ valid = true, name = name, cid = char_id, shards = 0, plat = 0,
    IsClient = function() return true end, CastToClient = function() return c end,
    CharacterID = function() return char_id end, GetCleanName = function() return name end, GetName = function() return name end,
    Admin = function() return admin or 0 end,
    Message = function(_, color, s) print("  MSG>" .. name .. ": " .. printf_check(s)) end,
    AddAlternateCurrencyValue = function(_, id, v) c.shards = c.shards + v end,
    AddMoneyToPP = function(_, cp, sp, gp, pp) c.plat = c.plat + pp end,
    GetBucket = function() return "" end,
  }
  return c
end

local scripts = {}
eq = mockobj{
  get_data = function(k) local b = buckets[k]; if not b then return "" end; return b end,
  set_data = function(k, v) buckets[k] = tostring(v) end,
  delete_data = function(k) buckets[k] = nil end,
  get_zone_instance_id = function() return now_inst end,
  get_zone_short_name = function() return "chardok" end,
  get_zone_long_name = function() return "Chardok" end,
  world_wide_message = function(c, s) print("WORLD: " .. printf_check(s)) end,
  set_timer = function(name, ms, mob) timers[#timers + 1] = { name = name, mob = mob } end,
  stop_timer = function() end,
  debug = function(s) print("DEBUG: " .. s) end,
  say_link = function(t) return t end,
  spawn2 = function(type_id, a, b, x, y, z, h)
    if FAIL_SPAWN then return { valid = false } end
    local n = new_npc(type_id, x, y, z, h)
    npcs[#npcs + 1] = n
    scripts.anach.event_spawn({ self = n })
    return n
  end,
  get_entity_list = function()
    return mockobj{
      GetClientList = function() local l = {} for _, c in ipairs(clients) do if c.inst == now_inst then l[#l + 1] = c end end return { entries = iter(l) } end,
      GetNPCList = function() local l = {} for _, n in ipairs(npcs) do if n.valid and n.inst == now_inst then l[#l + 1] = n end end return { entries = iter(l) } end,
      IsMobSpawnedByNpcTypeID = function(_, t) for _, n in ipairs(npcs) do if n.valid and n.inst == now_inst and n.type_id == t then return true end end return false end,
      GetNPCByID = function(_, id) for _, n in ipairs(npcs) do if n.id == id then return n end end return { valid = false } end,
    }
  end,
  get_characters_in_instance = function() return {} end,
}

local function load_script(path)
  local env = setmetatable({}, { __index = _G })
  local f = assert(loadfile(path))
  setfenv(f, env)
  f()
  return env
end
scripts.anach = load_script(N .. "/quests/global/Rift_Anachronism.lua")
scripts.zeb   = load_script(N .. "/quests/thevoida/459000.lua")
local rift = require("rift_core")
local nemesis = require("nemesis")

local function start_rift(inst, tier)
  now_inst = inst
  buckets["gr_tier_" .. inst] = tostring(tier)
  buckets["gr_start_" .. inst] = tostring(NOW)
  rift.start()
end

local function check(cond, what) print((cond and "PASS " or "FAIL ") .. what) end

print("== 1. birth with GM odds 100 in rift 101 (T50)")
local A = new_client("Alice", 1, 0); A.inst = 101
local B = new_client("Bob", 2, 0)
local G = new_client("Gm", 9, 255); G.inst = 0
clients = { A, B, G }
start_rift(101, 50)
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis odds 100" })
now_inst = 101
local m = eq.spawn2(1200020, 0, 0, 10, 20, 30, 0)
scripts.anach.event_slay({ self = m, other = A })
local first = tonumber(buckets.nem_index or "")
check(first ~= nil, "index has one nemesis: " .. tostring(buckets.nem_index))
print("  record: " .. tostring(buckets["nem_" .. tostring(first)]))
print("  victims: " .. tostring(buckets["nem_victims_" .. tostring(first)]))
check(m.vars.nemesis_escaping == "1", "mob is escaping")
scripts.anach.event_timer({ self = m, timer = "nemesis_escape" })
check(not m.valid, "mob depopped")
-- second death in same rift with odds 100: test mode skips per-rift limit -> second nemesis
local m2 = eq.spawn2(1200021, 0, 0, 1, 1, 1, 0)
scripts.anach.event_slay({ self = m2, other = A })
check(select(2, buckets.nem_index:gsub(",", "")) == 1, "test mode allows a second birth: " .. tostring(buckets.nem_index))
-- odds off: normal limits; per-character cooldown blocks
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis odds 0" })
check(buckets.nem_test_odds == nil, "odds override cleared")

print("== 2. hosting: rift 102 (T300) with GM host switch")
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis host" })
A.inst = 102; B.inst = 102
start_rift(102, 300)
print("  state: " .. tostring(buckets.gr_state_102))
local t = eq.spawn2(1200020, 0, 0, 50, 60, 70, 0)
scripts.anach.event_death_complete({ self = t })
local nem
for _, n in ipairs(npcs) do if n.type_id == 1200025 and n.valid then nem = n end end
check(nem ~= nil, "nemesis spawned at 1%")
if nem then
  print("  name=" .. nem.name .. " last=" .. nem.lastname .. " hp=" .. nem.stats.max_hp .. " affixes=" .. tostring(nem.vars.champion_affix))
end
print("  state: " .. tostring(buckets.gr_state_102))

print("== 3. growth: nemesis kills Alice twice and Bob once (cap 2 per rift)")
local C = new_client("Cara", 3, 0); C.inst = 102
clients[#clients + 1] = C
scripts.anach.event_slay({ self = nem, other = A })
scripts.anach.event_slay({ self = nem, other = B })
scripts.anach.event_slay({ self = nem, other = A })
local r = nemesis.load(tonumber(nem.vars.nemesis_id))
check(r.kills == 3 and r.total == 4, "kills counted 3 (1+2 cap), total 4: " .. r.kills .. "/" .. r.total)

print("== 4. Zebuxoruk list")
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "nemeses" })
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis list" })

print("== 5. death: Alice and Bob are victims, Cara collects all")
now_inst = 102
local id = tonumber(nem.vars.nemesis_id)
local pot_s, pot_p = r.shards, r.plat
scripts.anach.event_death_complete({ self = nem })
check(C.shards == pot_s and C.plat == pot_p, "Cara got the whole pot " .. C.shards .. "/" .. C.plat)
check(A.shards == 0 and B.shards == 0, "victims got nothing")
check(buckets["nem_" .. id] == nil, "record gone")
print("  index now: " .. tostring(buckets.nem_index) .. " state: " .. tostring(buckets.gr_state_102))

print("== 6. all-victims case + GM birth + fade")
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis birth 100" })
NOW = NOW + 8 * 86400
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "nemeses" })
check(buckets.nem_index == nil, "all faded after 8 days: " .. tostring(buckets.nem_index))
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis clear" })

print("== 7. normal odds: per-character cooldown")
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis odds 100" })
buckets.nem_test_odds = nil  -- simulate the real path with odds 100 via config
local cfgn = require("nemesis_config"); cfgn.birth_pct = 100
A.inst = 103; start_rift(103, 10)
buckets["nem_cd_1"] = "1"
local m3 = eq.spawn2(1200020, 0, 0, 1, 1, 1, 0)
scripts.anach.event_slay({ self = m3, other = A })
check(buckets.nem_index == nil, "Alice on cooldown: no birth")
local D = new_client("Dan", 4, 0); D.inst = 103; clients[#clients + 1] = D
scripts.anach.event_slay({ self = m3, other = D })
check(buckets.nem_index ~= nil, "Dan: birth")
local m4 = eq.spawn2(1200020, 0, 0, 1, 1, 1, 0)
local E = new_client("Eve", 5, 0); E.inst = 103; clients[#clients + 1] = E
scripts.anach.event_slay({ self = m4, other = E })
check(not buckets.nem_index:find(","), "one birth per rift: " .. buckets.nem_index)

print("== 8. tier rule: a bounty fed at Tier 400 doesn't hunt a Tier 100 rift, does hunt Tier 250")
buckets = {}
cfgn.birth_pct = 1
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis birth 400" })
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis host" })
A.inst = 201; B.inst = 0; C.inst = 0; D.inst = 0; E.inst = 0
start_rift(201, 100)
check(buckets.gr_state_201:find("nems=3"), "Tier 100 rift: not hosted (" .. buckets.gr_state_201 .. ")")
now_inst = 0
scripts.zeb.event_say({ self = new_npc(459000), other = G, message = "gm nemesis host" })
A.inst = 202
start_rift(202, 250)
check(buckets.gr_state_202:find("nems=1"), "Tier 250 rift: hosted (" .. buckets.gr_state_202 .. ")")

print("== 9. failed spawn: rift notes it, no false announcement")
FAIL_SPAWN = true
local t2 = new_npc(1200020, 1, 1, 1, 0); t2.inst = 202
scripts.anach.event_death_complete({ self = t2 })
FAIL_SPAWN = false
check(buckets.gr_state_202:find("nems=3"), "state 3 after failed spawn (" .. buckets.gr_state_202 .. ")")

print("== 10. restored body (zone state resume): keeps its id; a duplicate depops")
local id = tonumber(buckets.nem_index)
local rec = nemesis.load(id); rec.lock = 202; rec.lockt = NOW + 600; nemesis.save(rec)
now_inst = 202
local body = new_npc(1200025, 5, 5, 5, 0); body.inst = 202; body.vars.nemesis_id = tostring(id)
npcs[#npcs + 1] = body
timers = {}
scripts.anach.event_spawn({ self = body })
check(body.name:find("_") and body.vars.champion_affix ~= nil, "restored body re-initialised as " .. body.name)
local dup = new_npc(1200025, 5, 5, 5, 0); dup.inst = 202; dup.vars.nemesis_id = tostring(id)
npcs[#npcs + 1] = dup
timers = {}
scripts.anach.event_spawn({ self = dup })
check(timers[1] and timers[1].name == "rift_depop", "duplicate body depops")
local stray = new_npc(1200025, 5, 5, 5, 0); stray.inst = 202
npcs[#npcs + 1] = stray
timers = {}
scripts.anach.event_spawn({ self = stray })
check(timers[1] and timers[1].name == "rift_depop", "body with no id depops")

print("== 11. per-rift growth count survives a reload of the rift state")
rift_reload = require("rift_core")
now_inst = 202
scripts.anach.event_slay({ self = body, other = A })
scripts.anach.event_slay({ self = body, other = A })
now_inst = 999; rift.in_rift()  -- forces the module to load another instance's state
now_inst = 202
scripts.anach.event_slay({ self = body, other = A })
local r2 = nemesis.load(id)
check(r2.kills == 3, "counted kills still capped at 1+2 after reload: " .. r2.kills)
