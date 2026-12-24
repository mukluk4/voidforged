-- In-memory zone for Chest Day tests: real vf_contract.lua and the server's json.lua, everything else simulated.
-- Mobs run toward their guard point or their target, as the server's AI does. Times are seconds; X.now is the clock.
local X = { now = 1000000, db = {}, npcs = {}, clients = {}, serial = 500, instance = 0, illusions = 0, zoned = {} }
os.time = function() return X.now end
package.loaded.laststand_config = { reward = { currency_id = 4 } }
X.deepest = {}
package.loaded.rift_core = { get_deepest = function(id) return X.deepest[id] or 0 end,
    apply_tier_scaling = function(n, tier, boss) n.tier, n.boss = tier, boss n.max = math.floor(n.max * (1 + (boss and .25 or .15) * (tier - 1))) n.hp = n.max end }
X.weekly = {}
package.preload.vf_weekly_events = function() return { mark_finish = function(c, key) table.insert(X.weekly, { c.id, key }) end } end
local mt = { valid = true }
mt.__index = mt
local function noop() end
local function no() return false end
for _, k in ipairs({ "BuffFadeDetrimental", "NotifyNewTitlesAvailable", "SetRunning", "SetDisableMelee" }) do mt[k] = noop end
for _, k in ipairs({ "IsDead", "IsRaidGrouped" }) do mt[k] = no end
function mt:IsLD() return self.ld or false end
function mt:IsGrouped() return self.group ~= nil end
function mt:GetGroup() return self.group end
function mt:IsClient() return not self.kind end
function mt:CastToClient() return self end
function mt:CastToNPC() return self end
function mt:Admin() return self.status or 255 end
function mt:GetLevel() return 65 end
function mt:GetCleanName() return self.name end
function mt:GetID() return self.id end
function mt:CharacterID() return self.id end
function mt:GetNPCTypeID() return self.kind end
function mt:GetX() return self[1] end
function mt:GetY() return self[2] end
function mt:GetZ() return self[3] end
function mt:GetHeading() return 0 end
function mt:GetMaxHP() return self.max end
function mt:GetHP() return self.hp end
function mt:SetHP(n) self.hp = n end
function mt:Heal() self.hp = self.max end
function mt:GetHPRatio() return self.hp / self.max * 100 end
function mt:ModifyNPCStat(k, v)
    assert(type(k) == "string" and type(v) == "string", "ModifyNPCStat takes strings")
    if k == "max_hp" then self.max = tonumber(v) elseif k == "runspeed" then self.speed = tonumber(v) end
end
function mt:SendIllusionPacket(t) assert(t.race and t.size) X.illusions = X.illusions + 1 end
function mt:IsEngaged() return self.target ~= nil end
function mt:TempName(n) self.temp = n end
function mt:AddToHateList(c)
    if self.kind == 1211103 or self.kind == 1211104 then return end   -- special ability 24: never gains hate
    self.target = self.target or c end
function mt:SaveGuardSpot(x, y, z, h) assert(h) self.guard = { x, y, z } end
function mt:Depop() self.valid = false X.npcs[self.id] = nil end
function mt:Message(_, t) table.insert(self.said, t) end
function mt:SendMarqueeMessage(kind, t) assert(type(kind) == "number" and type(t) == "string") table.insert(self.marquee, t) end
function mt:GetBucket(k) return self.bucket[k] or "" end
function mt:SetBucket(k, v) assert(type(v) == "string") self.bucket[k] = v end
function mt:EnableTitleSet(id) self.titles[id] = true end
function mt:AddAlternateCurrencyValue(id, n) assert(id == 4 and n == math.floor(n)) self.marks = (self.marks or 0) + n end
function mt:GMMove(x, y, z) self[1], self[2], self[3] = x, y, z end
function mt:MovePC(...) self.home = { ... } self:GMMove(0, 0, 0) X.zoned[self.id] = "home" end
function mt:MoveZone(z) X.zoned[self.id] = z end
function mt:MovePCInstance(_, _, x, y, z) self:GMMove(x, y, z) X.zoned[self.id] = "in" end
local function thing(id, x, y, z) return setmetatable({ x, y, z, id = id }, mt) end
function X.client(id, name)
    local c = thing(id, 0, 0, 0)
    c.name, c.said, c.marquee, c.bucket, c.titles, c.hp, c.max = name or "P" .. id, {}, {}, {}, {}, 10000, 10000
    X.clients[id] = c
    return c
end
function X.group(list)
    local g = { valid = true }
    function g:IsLeader(c) return c.id == list[1].id end
    function g:GroupCount() return #list end
    function g:GetMember(i) return list[i + 1] or { valid = false } end
    for _, c in ipairs(list) do c.group = g end
end
function X.all(kind)
    local out = {}
    for _, n in pairs(X.npcs) do if not kind or n.kind == kind then out[#out + 1] = n end end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
local missing = { valid = false }
local el = {
    GetNPCByID = function(_, id) return X.npcs[id] or missing end,
    GetClientByCharID = function(_, id) local c = X.clients[id] return c and not c.away and c or missing end,
    GetNPCByNPCTypeID = function(_, kind) return X.all(kind)[1] or missing end,
    GetNPCList = function()
        local l, i = X.all(), 0
        return { entries = function() i = i + 1 return l[i] end }
    end,
    RemoveFromHateLists = function(_, c) for _, n in pairs(X.npcs) do if n.target == c then n.target = nil end end end }
eq = { get_data = function(k) return X.db[k] or "" end,
    set_data = function(k, v, ttl) assert(type(v) == "string" and (ttl == nil or type(ttl) == "string")) X.db[k] = v end,
    delete_data = function(k) X.db[k] = nil end, get_entity_list = function() return el end,
    get_zone_instance_id = function() return X.instance end, get_zone_short_name = function() return "veeshan" end,
    get_zone_id = function() return 459 end, get_zone_id_by_name = function() return 108 end,
    say_link = function(_, _, label) return label end,
    create_instance = function(z, version, ttl) assert(z == "veeshan" and version == 66 and ttl > 780) X.instance = X.instance + 1 return X.instance end,
    destroy_instance = noop, assign_to_instance_by_char_id = noop, check_instance_by_char_id = function() return true end,
    spawn2 = function(kind, _, _, x, y, z)
        X.serial = X.serial + 1
        local n = thing(X.serial, x, y, z)
        n.kind, n.max, n.hp, n.speed, n.guard = kind, 1000, 1000, 1.4, { x, y, z }
        X.npcs[n.id] = n
        return n
    end }
local function step(n, p, dist)
    local dx, dy = p[1] - n[1], p[2] - n[2]
    local d = math.sqrt(dx * dx + dy * dy)
    if d <= dist then n[1], n[2], n[3] = p[1], p[2], p[3] or n[3] else n[1], n[2] = n[1] + dx / d * dist, n[2] + dy / d * dist end
end
X.step = step
function X.move() for _, n in pairs(X.npcs) do step(n, n.target or n.guard, 30 * n.speed) end end
function X.dist(a, b) return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
return X
