-- Parse dummies in Arena (2026-12-09): one per rift tier 1/100/200/300/400/500.
-- Each starts from the Rift Guardian's base row and gets the Guardian's own tier scaling (AC, resists,
-- penetration), then huge HP and a fast regen so it never dies. It never fights back.
-- A parse runs from the first hit until 10 s pass with no damage. Every player is told their DPS;
-- parses of 5 minutes or more are stored one line per player in /data/logs/parse_dummy.log
-- (summarise with utils/scripts/rift/parse_dummy_report.py: averages by class combo per tier).
local rift = require("rift_core")

local M = {}

M.TIERS = { [1200080] = 1, [1200081] = 100, [1200082] = 200, [1200083] = 300, [1200084] = 400, [1200085] = 500 }

local DUMMY_HP     = 2000000000
local REGEN_BELOW  = 0.90    -- heal to full whenever it drops under this share of max HP (checked every second)
local IDLE_END_S   = 10      -- a parse ends after this many seconds with no damage
local STORE_MIN_S  = 300     -- parses this long or longer are stored
local STORE_LEVEL  = 65      -- only level 65 characters are stored (user 2026-12-09)
local LOG_PATH     = "/data/logs/parse_dummy.log"

local CLASS = { "WAR","CLR","PAL","RNG","SHD","DRU","MNK","BRD","ROG","SHM","NEC","WIZ","MAG","ENC","BST","BER" }

-- parse state per dummy entity id
local parses = {}

local function class_combo(client)
    local mask = client:GetClassesBitmask()
    if not mask or mask == 0 then mask = 2 ^ (client:GetClass() - 1) end
    local names = {}
    for i = 1, #CLASS do
        if math.floor(mask / 2 ^ (i - 1)) % 2 == 1 then names[#names + 1] = CLASS[i] end
    end
    table.sort(names)
    return table.concat(names, "/")
end

local function write_log(lines)
    local f = io.open(LOG_PATH, "a")
    if not f then return end
    for _, l in ipairs(lines) do f:write(l, "\n") end
    f:close()
end

local function end_parse(npc)
    local id = npc:GetID()
    local p = parses[id]
    parses[id] = nil
    npc:WipeHateList()
    npc:Heal()
    if not p then return end
    local secs = math.max(p.last - p.first, 1)
    local stored = secs >= STORE_MIN_S
    local lines = {}
    for char_id, d in pairs(p.players) do
        local dps = d.dmg / secs
        local keep = stored and d.level == STORE_LEVEL
        local c = eq.get_entity_list():GetClientByCharID(char_id)
        if c and c.valid then
            c:Message(257, string.format("Tier %d Parse Dummy tells you, '%d damage over %d:%02d = %.0f DPS%s'", p.tier,
                d.dmg, math.floor(secs / 60), secs % 60, dps,
                keep and " (stored for class balancing)"
                    or (stored and " (only level 65 parses are stored)" or " (only 5:00+ parses are stored)")))
        end
        if keep then
            lines[#lines + 1] = string.format("%s UTC|tier %d|%d|%d|%s|%d|%.1f",
                os.date("!%Y-%m-%d %H:%M:%S"), p.tier, secs, d.level, d.classes, d.dmg, dps)
        end
    end
    if #lines > 0 then write_log(lines) end
end

function M.event_spawn(e)
    local npc = e.self
    local tier = M.TIERS[npc:GetNPCTypeID()] or 1
    rift.apply_tier_scaling(npc, tier, true)
    -- never fights back, never moves
    npc:ModifyNPCStat("min_hit", "0")
    npc:ModifyNPCStat("max_hit", "0")
    npc:ModifyNPCStat("spellscale", "0")
    npc:SetSpecialAbility(39, 1) -- DisableMelee
    npc:SetSpecialAbility(21, 1) -- FleeingImmunity
    npc:SetSpecialAbility(24, 1) -- AggroImmunity (never aggros on its own)
    npc:ModifyNPCStat("max_hp", tostring(DUMMY_HP))
    npc:Heal()
    -- name comes from npc_types (tier in words: the client strips digits from NPC names)
    eq.set_timer("pd_tick", 1000)
end

function M.event_damage_taken(e)
    local npc = e.self
    local dmg = tonumber(e.damage) or 0
    if dmg <= 0 then return end
    local src = eq.get_entity_list():GetMobID(e.entity_id)
    if not src or not src.valid then return end
    if src:IsPet() or src:IsCharmed() then
        local owner = src:GetOwner()
        if owner and owner.valid then src = owner end
    end
    if not src:IsClient() then return end
    local c = src:CastToClient()
    local id = npc:GetID()
    local now = os.time()
    local p = parses[id]
    if not p then
        p = { tier = M.TIERS[npc:GetNPCTypeID()] or 1, first = now, last = now, players = {} }
        parses[id] = p
    end
    p.last = now
    local cid = c:CharacterID()
    local d = p.players[cid]
    if not d then
        d = { dmg = 0, level = c:GetLevel(), classes = class_combo(c) }
        p.players[cid] = d
    end
    d.dmg = d.dmg + dmg
end

function M.event_timer(e)
    if e.timer ~= "pd_tick" then return end
    local npc = e.self
    if npc:GetHP() < npc:GetMaxHP() * REGEN_BELOW then npc:Heal() end
    local p = parses[npc:GetID()]
    if p and os.time() - p.last >= IDLE_END_S then end_parse(npc) end
end

function M.event_death(e)
    -- should never happen (2 billion HP + regen); close the parse if it does
    end_parse(e.self)
end

return M
