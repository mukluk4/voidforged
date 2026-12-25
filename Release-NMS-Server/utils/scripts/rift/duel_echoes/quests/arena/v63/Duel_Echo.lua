local A=require("echo_arena")
function event_damage_taken(e) A.damage(e,true) end
function event_death(e) A.killed(e.self) end
