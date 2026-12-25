local A=require("echo_arena")
function event_enter_zone(e) A.enter(e.self) end
function event_death(e) return A.death(e.self) end
function event_zone(e) A.leave(e.self) end
function event_disconnect(e) A.disconnect(e.self) end
function event_damage_taken(e)
    local n=A.player_hit(e)   -- VF 12-20: Echo hits as a share of your max HP (0 = leave the hit as it was)
    e.counted=n>0 and n or nil
    A.damage(e,false)
    return n
end
