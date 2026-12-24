local A=require("chestday")
function event_spawn(e) eq.set_timer("chestday",1000) end
function event_timer(e) if e.timer=="chestday" then A.tick(e.self) end end
