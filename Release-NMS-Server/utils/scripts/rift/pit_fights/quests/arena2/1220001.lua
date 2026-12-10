-- ============================================================================
-- PIT FIGHTS: fight controller (npc_types 1220001), The Arena Two (arena2)
-- Deploy to: quests/arena2/1220001.lua
-- Invisible, untargetable. Walks the fighters out and runs the fight (see arena_fight.lua).
-- ============================================================================

local fight = require("arena_fight")

function event_spawn(e)
    eq.set_timer("ab_fight", 1000)
end

function event_timer(e)
    if e.timer == "ab_fight" then fight.tick() end
end
