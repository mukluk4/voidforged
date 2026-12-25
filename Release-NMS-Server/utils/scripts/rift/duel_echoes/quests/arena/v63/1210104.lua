-- Captain Cuddles (npc_types 1210104, Seb's sample teddy) in the Duel of Echoes arena: measures the player before round 1.
local A=require("echo_arena")
function event_spawn(e) A.cuddles_spawn(e.self) end
function event_damage_taken(e) return A.cuddles_damage(e) end
