function event_spawn(e) eq.set_timer("duel",200) end
function event_timer(e)
    if e.timer=="duel" then require("echo_arena").tick(e.self) end
end
