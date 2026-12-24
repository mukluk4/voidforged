-- THE ESSENCE OF DI`ZOK: players in the event's Chardok (instance version 66). Never loads in normal Chardok.
-- Deploy to: quests/chardok/v66/player.lua
-- A mob's hit becomes a share of the player's max health (dizok_config.damage); a non-zero return replaces it.
local dz = require("dizok_core")
function event_damage_taken(e) return dz.player_damage(e) end
function event_say(e) return dz.gm_say(e) and 1 or 0 end
