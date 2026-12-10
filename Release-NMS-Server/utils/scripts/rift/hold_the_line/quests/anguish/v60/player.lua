-- ============================================================================
-- LAST STAND: player script for the Last Stand instance only (Anguish, instance version 60)
-- Deploy to: quests/anguish/v60/player.lua (versioned folder: never loads in normal Anguish or rift Anguish)
-- A player who dies in a stand is out of it (no corpses to rez, no "return"); The Void puts them beside the
-- Warden when they respawn there.
-- ============================================================================

local ls = require("laststand_core")

function event_death_complete(e)
    if ls.in_arena() then ls.on_death(e.self) end
end
