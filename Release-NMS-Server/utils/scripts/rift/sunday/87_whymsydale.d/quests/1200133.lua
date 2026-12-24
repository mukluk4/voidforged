-- Zone controller for toybox v0 (gen_zone_spawns.py stub). Spawn it at the safe point; it is invisible
-- and does the zone-wide bookkeeping. Signal 1 = the boss died.
local spawns = 300

function event_spawn(e)
	eq.set_timer("check", 30000)
end

function event_signal(e)
	if e.signal == 1 then
		eq.zone_emote(15, "The way out is open.")
		-- reward, lockout, rift completion etc. go here
	end
end

function event_timer(e)
	if e.timer == "check" then
		-- periodic checks (time limit, wave spawns ...) go here
	end
end
