-- THE ESSENCE OF DI`ZOK: Sirablo in the arena. Deploy to: quests/arena2/v66/1211201.lua
local arena = require("dizok_arena")
function event_spawn(e) e.self:AddNimbusEffect(513); eq.set_timer("dz_nimbus", 1500) end     -- Nimbus of the Dead
function event_timer(e) eq.stop_timer(e.timer); e.self:RemoveNimbusEffect(513); e.self:AddNimbusEffect(513) end
function event_say(e) arena.sirablo_say(e) end
