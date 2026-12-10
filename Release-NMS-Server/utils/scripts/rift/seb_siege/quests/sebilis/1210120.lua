-- SEB: Trakanon (npc_types 1210120, a copy of 89154, no loot). Scaled as a rift boss of the run's tier.
local seb = require("seb_core")

function event_spawn(e)
    e.self:SetSpecialAbility(21, 1)   -- no fleeing
    seb.scale(e.self, true)
end

function event_death_complete(e)
    seb.trak_dead()
end
