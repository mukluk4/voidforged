-- ============================================================================
-- LAST STAND: instance controller (npc_types 1210001, name Last_Stand_Controller)
-- Deploy to: quests/global/Last_Stand_Controller.lua
-- Invisible, untargetable; one spawn2 row in anguish at instance version 60. Does nothing elsewhere.
-- ============================================================================

local ls = require("laststand_core")

function event_spawn(e)
    if not ls.in_arena() then return end
    if ls.start() then eq.set_timer("ls_tick", 1000) end
end

function event_timer(e)
    if e.timer == "ls_tick" and not ls.tick(e.self) then eq.stop_timer(e.timer) end
end
