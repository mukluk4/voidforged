-- THE ESSENCE OF DI`ZOK: Sirablo in Chardok. Deploy to: quests/chardok/v66/1211201.lua
local dz = require("dizok_core")
function event_spawn(e) e.self:AddNimbusEffect(513); eq.set_timer("dz_nimbus", 1500) end     -- Nimbus of the Dead
function event_timer(e) eq.stop_timer(e.timer); e.self:RemoveNimbusEffect(513); e.self:AddNimbusEffect(513) end
function event_say(e) dz.sirablo_say(e) end
