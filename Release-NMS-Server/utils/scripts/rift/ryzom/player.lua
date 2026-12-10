-- player.lua for every Ryzom expansion zone (copy into quests/<zone>/). Hailstone-only gate.
local gate = require("hailstone_gate")

function event_enter_zone(e)
    gate.enter(e)
end

function event_timer(e)
    gate.timer(e)
end
