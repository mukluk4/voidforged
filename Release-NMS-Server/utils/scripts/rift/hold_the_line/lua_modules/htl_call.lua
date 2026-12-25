-- Hold the Line Call of the Hero clickies (items 810025 group, 810026 raid "Avengers, Assemble").
-- Like the Call of the Hero spell, they only reach players in the caster's own zone and instance: the
-- entity list holds only those, so anyone elsewhere is skipped.
local M = {}

-- MovePCInstance to the zone and instance they are already in: the player's client is told to move and nobody
-- zones. GMMove was not enough: it changes the server's position, but the called player's client stayed put
-- (player report, 2026-12-25). The dead are skipped.
local function pull(caster, mob)
    if not mob.valid or not mob:IsClient() or mob:GetID() == caster:GetID() then return 0 end
    local c = mob:CastToClient()
    if not c.valid or c:GetHP() <= 0 or c:IsDead() then return 0 end
    -- -1 = the zone's main copy: with 0, a crowded zone (The Void, 30+ players) could send them to another copy
    local inst = eq.get_zone_instance_id()
    c:MovePCInstance(eq.get_zone_id(), inst == 0 and -1 or inst, caster:GetX(), caster:GetY(), caster:GetZ(),
        caster:GetHeading())
    c:Message(15, caster:GetCleanName() .. " calls you to their side.")
    return 1
end

function M.call(caster, raid)
    local list, n = eq.get_entity_list(), 0
    if raid then
        local r = caster:GetRaid()
        if not r.valid then caster:Message(13, "You aren't in a raid.") return end
        for i = 0, 71 do
            local m = r:GetMember(i)
            if m.valid and list:GetClientByID(m:GetID()).valid then n = n + pull(caster, m) end
        end
    else
        local g = caster:GetGroup()
        if not g.valid then caster:Message(13, "You aren't in a group.") return end
        for i = 0, 5 do
            local m = g:GetMember(i)
            if m.valid and list:GetClientByID(m:GetID()).valid then n = n + pull(caster, m) end
        end
    end
    caster:Message(15, n > 0 and string.format("You call %d hero%s to your side.", n, n == 1 and "" or "es")
        or "No one here answers: the call only reaches living allies in this zone.")
end

return M
