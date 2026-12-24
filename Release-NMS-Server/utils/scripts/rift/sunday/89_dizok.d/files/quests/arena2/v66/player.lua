-- THE ESSENCE OF DI`ZOK: players in the event's Arena Two (instance version 66). Never loads in the Pit Fights arena.
-- Deploy to: quests/arena2/v66/player.lua
local arena = require("dizok_arena")
function event_say(e) return arena.gm_say(e) and 1 or 0 end
