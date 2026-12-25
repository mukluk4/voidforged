-- TEST ADAPTER ONLY, not deployed: Duel of Echoes runs on the Herald of Events through lua_modules/duel_hub.lua.
local H=require("duel_hub")
function event_spawn(e) H.on_spawn(e.self) end
function event_timer(e) H.on_timer(e.self,e.timer) end
function event_say(e) H.say(e.other,e.message:lower()) end
