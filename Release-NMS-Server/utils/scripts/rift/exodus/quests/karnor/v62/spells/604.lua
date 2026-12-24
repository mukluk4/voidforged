-- EXODUS only (this folder never loads in normal Karnor): evacuations do not take hold on members of a run.
-- One file per evacuation spell (spells_new effect 88), all the same; the rule is exo.evac in exodus_core.
local exo = require("exodus_core")
function event_spell_effect(e) return exo.evac(e.target) end
