-- THE ESSENCE OF DI`ZOK: the golem's opponent; dizok_arena gives it a pit boss's look. Deploy to: quests/arena2/v66/1211206.lua
local arena = require("dizok_arena")
-- the look again at 1.5 and 5 seconds: a client still loading the zone drops the first one
function event_timer(e)
    if e.timer == "dz_dress" then eq.set_timer("dz_dress2", 3500) end
    eq.stop_timer(e.timer)
    arena.dress(e.self)
end
function event_payload(e) if e.payload_id == 1 then eq.fly_mode(tonumber(e.payload_value) or 0) end end   -- as Pit Fights' 1220010.lua
