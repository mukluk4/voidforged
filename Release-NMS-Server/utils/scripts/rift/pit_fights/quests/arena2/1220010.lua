-- Arena fighter / stable resident body. The arena script sends payload 1 with a fly mode (1 = flying) for a
-- hovering boss: eq.fly_mode tells every client in the zone, which mob:SetFlyMode alone doesn't (the client
-- would keep pulling the model down onto the floor).
function event_payload(e)
    if e.payload_id == 1 then eq.fly_mode(tonumber(e.payload_value) or 0) end
end

-- The boss look again (arena_fight.lua dress): clients still loading the zone dropped the first one.
-- Sent at 1.5 s and 5 s after dressing.
function event_timer(e)
    if e.timer ~= "ab_redress" then return end
    local cfg = require("arena_config")
    local b = cfg.bosses[e.self:GetEntityVariable("ab_look")]
    local n = (tonumber(e.self:GetEntityVariable("ab_redress_n")) or 0) + 1
    e.self:SetEntityVariable("ab_redress_n", tostring(n))
    if n >= 2 then eq.stop_timer(e.timer) else eq.set_timer(e.timer, 3500) end
    if not b then return end
    e.self:SendIllusionPacket({ race = b.race, gender = b.gender, texture = b.texture, helmtexture = b.helm or b.texture, size = b.size })
end
