-- Sparkle the Candy Unicorn, Whymsydale boss (toybox v0)
function event_spawn(e)
	e.self:Emote("shakes the sugar from its mane, its lilac horn glittering.")
end

function event_combat(e)
	if e.joined then
		e.self:Shout("Nobody plays rough in MY meadow!")
	end
end

function event_death_complete(e)
	eq.zone_emote(15, e.self:GetCleanName() .. " topples over in a puff of powdered sugar!")
	eq.signal(1200133, 1)   -- tell the zone controller the boss is down
end
