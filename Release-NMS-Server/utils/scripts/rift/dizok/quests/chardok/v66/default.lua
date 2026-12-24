-- THE ESSENCE OF DI`ZOK: every mob in the event's Chardok (instance version 66) without a script of its own, nameds included.
-- Deploy to: quests/chardok/v66/default.lua
local mob = require("dizok_core").mob
function event_spawn(e) mob.spawn(e) end
function event_timer(e) mob.timer(e) end
function event_damage_taken(e) return mob.damage_taken(e) end
function event_damage_given(e) return mob.damage_given(e) end
function event_combat(e) mob.combat(e) end
function event_death(e) mob.dying(e) end
function event_death_complete(e) mob.death(e) end
