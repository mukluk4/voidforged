-- Rift Evoker (npc 1200021) gets its own copy of the Default Wizard List (2) without the nukes;
-- Rift_Anachronism.lua casts a random nuke every 12 s instead. List 2 itself is untouched.
INSERT INTO npc_spells (id, name, parent_list, attack_proc, proc_chance, range_proc, rproc_chance, defensive_proc, dproc_chance,
  fail_recast, engaged_no_sp_recast_min, engaged_no_sp_recast_max, engaged_b_self_chance, engaged_b_other_chance, engaged_d_chance,
  pursue_no_sp_recast_min, pursue_no_sp_recast_max, pursue_d_chance, idle_no_sp_recast_min, idle_no_sp_recast_max, idle_b_chance)
SELECT 700060, 'Rift Evoker List', parent_list, attack_proc, proc_chance, range_proc, rproc_chance, defensive_proc, dproc_chance,
  fail_recast, engaged_no_sp_recast_min, engaged_no_sp_recast_max, engaged_b_self_chance, engaged_b_other_chance, engaged_d_chance,
  pursue_no_sp_recast_min, pursue_no_sp_recast_max, pursue_d_chance, idle_no_sp_recast_min, idle_no_sp_recast_max, idle_b_chance
FROM npc_spells WHERE id = 2;
INSERT INTO npc_spells_entries (npc_spells_id, spellid, type, minlevel, maxlevel, manacost, recast_delay, priority, resist_adjust, min_hp, max_hp)
SELECT 700060, spellid, type, minlevel, maxlevel, manacost, recast_delay, priority, resist_adjust, min_hp, max_hp
FROM npc_spells_entries WHERE npc_spells_id = 2 AND type <> 1;
UPDATE npc_types SET npc_spells_id = 700060 WHERE id = 1200021;
