-- THE ESSENCE OF DI`ZOK: Sirablo's pet, the strength test. Deploy to: quests/chardok/v66/1211202.lua
local dz = require("dizok_core")
function event_spawn(e) dz.pet_spawn(e.self) end
function event_damage_taken(e) return dz.pet_damage(e) end
