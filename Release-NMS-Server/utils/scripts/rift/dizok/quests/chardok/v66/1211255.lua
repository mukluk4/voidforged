-- THE ESSENCE OF DI`ZOK: Queen Velazul Di`zok (npc_types 1211255). Same as default.lua: Chardok has a script by her name, and it would win.
-- Deploy to: quests/chardok/v66/1211255.lua
local mob = require("dizok_core").mob
function event_spawn(e) mob.spawn(e) end
function event_timer(e) mob.timer(e) end
function event_damage_taken(e) return mob.damage_taken(e) end
function event_damage_given(e) return mob.damage_given(e) end
function event_combat(e) mob.combat(e) end
function event_death(e) mob.dying(e) end
function event_death_complete(e) mob.death(e) end
