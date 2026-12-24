-- THE ESSENCE OF DI`ZOK: the Chardok controller (invisible, one spawn at the zone-in). Runs the hunt once a second.
-- Deploy to: quests/chardok/v66/1211200.lua
local dz = require("dizok_core")
function event_spawn(e) dz.start(); eq.set_timer("dz_tick", 1000) end
function event_timer(e)
    if e.timer == "dz_tick" and not dz.tick() then eq.stop_timer(e.timer) end
end
