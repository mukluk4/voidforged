-- THE ESSENCE OF DI`ZOK: the arena controller (invisible). Runs the scene and the bout once a second.
-- Deploy to: quests/arena2/v66/1211204.lua
local arena = require("dizok_arena")
function event_spawn(e) arena.start(); eq.set_timer("dz_tick", 1000) end
function event_timer(e)
    if e.timer == "dz_tick" and not arena.tick() then eq.stop_timer(e.timer) end
end
