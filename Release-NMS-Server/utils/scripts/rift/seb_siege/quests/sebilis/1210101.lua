-- SEB: instance controller (npc_types 1210101). Invisible; one spawn2 row in sebilis at instance version 61.
local seb = require("seb_core")

function event_spawn(e)
    if seb.start() then eq.set_timer("seb_tick", 1000) end
end

function event_timer(e)
    if e.timer == "seb_tick" and not seb.tick(e.self) then eq.stop_timer(e.timer) end
end
