-- ============================================================================
-- SEB: the Herald (npc_types 1210100), The Void
-- Deploy to: quests/thevoida/1210100.lua
-- Starts a siege of Sebilis for the hailer's party and sends players back into a running one.
-- ============================================================================

local seb = require("seb_core")
local cfg = seb.cfg

local function link(text) return "[" .. eq.say_link(text, true, text) .. "]" end

local function active_instance(client)
    local inst = tonumber(eq.get_data(seb.key_active(client:CharacterID())))
    if inst and eq.get_data(seb.key_run(inst)) ~= "" then return inst end
    return nil
end

local function may_begin(client)
    if client:IsRaidGrouped() then
        local raid = client:GetRaid()
        if raid.valid and not raid:IsLeader(client) then return false end
    elseif client:IsGrouped() then
        local group = client:GetGroup()
        if group.valid and not group:IsLeader(client) then return false end
    end
    return true
end

-- The leader plus raid/group members within party_range of the Herald; members already in a siege stay behind
local function party_of(npc, client)
    local party, skipped, seen = { client }, {}, { [client:CharacterID()] = true }
    local function add(m)
        if not (m and m.valid) or seen[m:CharacterID()] then return end
        seen[m:CharacterID()] = true
        if m:CalculateDistance(npc) > cfg.party_range then return end
        if active_instance(m) then skipped[#skipped + 1] = m:GetCleanName(); return end
        party[#party + 1] = m
    end
    if client:IsRaidGrouped() then
        local raid = client:GetRaid()
        if raid.valid then for i = 0, 71 do add(raid:GetMember(i)) end end
    elseif client:IsGrouped() then
        local group = client:GetGroup()
        if group.valid then
            for i = 0, 5 do
                local m = group:GetMember(i)
                if m.valid and m:IsClient() then add(m:CastToClient()) end
            end
        end
    end
    return party, skipped
end

local function begin(npc, client)
    if active_instance(client) then
        npc:Say("Your siege is still going. " .. link("return") .. " to it.")
        return
    end
    if not may_begin(client) then
        npc:Say("Only your leader can begin a siege for your party.")
        return
    end
    local party, skipped = party_of(npc, client)
    local ids = {}
    for _, m in ipairs(party) do ids[#ids + 1] = m:CharacterID() end
    local tier = seb.tier_for(ids)
    local z = cfg.zone
    local inst = eq.create_instance(z.short_name, z.version, cfg.instance_seconds)
    if inst <= 0 then
        npc:Say("The way to Sebilis will not open. Try again in a moment.")
        return
    end
    eq.set_data(seb.key_run(inst), #party .. "|" .. tier, tostring(cfg.instance_seconds))
    npc:Say(string.format("%d of you, at tier %d. Take %d camps, then kill Trakanon, all within %d minutes. The clock starts when you arrive.",
        #party, tier, cfg.camps_to_win, math.floor(cfg.time_limit / 60)))
    if #skipped > 0 then
        npc:Say(table.concat(skipped, ", ") .. " already " .. (#skipped == 1 and "has" or "have") .. " a siege going and stay behind.")
    end
    local s = cfg.start
    for _, m in ipairs(party) do
        eq.assign_to_instance_by_char_id(inst, m:CharacterID())
        eq.set_data(seb.key_active(m:CharacterID()), tostring(inst), tostring(cfg.instance_seconds))
        m:MovePCInstance(z.zone_id, inst, s[1], s[2], s[3], s[4])
    end
end

local function records(client)
    for _, b in ipairs({ { "solo", 1 }, { "group", 2 }, { "raid", 7 } }) do
        local v = eq.get_data(seb.key_best(b[2])) or ""
        local secs, tier, names = v:match("^(%d+)|(%d+)|(.*)$")
        if secs then
            client:Message(15, string.format("Fastest %s siege: %d:%02d at tier %s, %s.", b[1],
                math.floor(secs / 60), secs % 60, tier, names))
        else
            client:Message(15, string.format("Fastest %s siege: none yet.", b[1]))
        end
    end
end

function event_say(e)
    local npc, client, msg = e.self, e.other, e.message
    if msg:findi("hail") then
        npc:Say(string.format("%s. Sebilis is overrun again. Take back its old camps one by one, and Trakanon will come out to stop you.",
            client:GetCleanName()))
        if active_instance(client) then
            npc:Say("Your siege is still going. " .. link("return") .. " to it.")
        else
            npc:Say("Will you " .. link("begin") .. " a siege? I can tell you " .. link("how it works") .. " or show the " .. link("records") .. ".")
        end
    elseif msg:findi("begin") then
        begin(npc, client)
    elseif msg:findi("return") then
        local inst = active_instance(client)
        if not inst then npc:Say("You have no siege going."); return end
        local s = cfg.start
        client:MovePCInstance(cfg.zone.zone_id, inst, s[1], s[2], s[3], s[4])
    elseif msg:findi("how it works") then
        client:Message(15, string.format("A Battlefield flag appears at one of Sebilis's old camps. Fight your way there, clear the camp, and stand by the flag."))
        client:Message(15, string.format("Hold it through %d waves and the camp is yours; the flag moves to another camp. Take %d camps and Trakanon wakes in his lair.",
            cfg.waves_per_camp, cfg.camps_to_win))
        client:Message(15, string.format("Kill him within %d minutes of arriving. If everyone leaves the flag for %d seconds during a hold, that camp's waves start over.",
            math.floor(cfg.time_limit / 60), cfg.leave_seconds))
        client:Message(15, "Everything in the siege is scaled to a rift tier: three quarters of your party's weakest rift record.")
    elseif msg:findi("records") then
        records(client)
    end
end
