-- Hold the Line Call of the Hero clickies (items 810025 group, 810026 raid "Avengers, Assemble").
-- Like the Call of the Hero spell, they only reach players in the caster's own zone and instance: the
-- entity list holds only those, so anyone elsewhere is skipped.
local M = {}

local function pull(caster, mob)
    if mob.valid and mob:GetID() ~= caster:GetID() then
        mob:GMMove(caster:GetX(), caster:GetY(), caster:GetZ(), caster:GetHeading())
        return 1
    end
    return 0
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
            if m.valid and list:GetMobID(m:GetID()).valid then n = n + pull(caster, m) end
        end
    end
    caster:Message(15, n > 0 and string.format("You call %d hero%s to your side.", n, n == 1 and "" or "es")
        or "No one here answers: the call only reaches allies in this zone.")
end

return M
