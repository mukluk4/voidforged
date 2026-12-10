-- SEB: the Battlefield flag (npc_types 1210102). Doesn't fight; the controller moves it from camp to camp.
function event_spawn(e)
    e.self:SetSpecialAbility(24, 1)   -- never aggros
    e.self:SetSpecialAbility(35, 1)   -- players can't hurt it
    e.self:SetSpecialAbility(19, 1)   -- melee immune
    eq.set_timer("glow", 3000)
end

function event_timer(e)
    if e.timer == "glow" then e.self:DoAnim(math.random(1, 2) == 1 and 29 or 0) end
end

function event_say(e)
    e.self:Say("Clear the camp, then stand by me and hold it against what comes.")
end
