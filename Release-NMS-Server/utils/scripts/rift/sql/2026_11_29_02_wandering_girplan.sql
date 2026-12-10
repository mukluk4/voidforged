-- The Wandering Girplan (plugins/girplan.pl, quests/global/1200130.pl + 1200131.pl).
-- Two level 80 Girplans, one picked each week: Top_Ten_Tank (starts in tank form) and World`s_Best_Wizard
-- (starts in wizard form). Meant to be nearly unkillable at level 65. Tuning lives here (HP, damage, AC)
-- and in the plugin (form swap, spells, prisms). Rerunnable.

DELETE FROM npc_types WHERE id IN (1200130, 1200131);

CREATE TEMPORARY TABLE girplan_tmp AS SELECT * FROM npc_types WHERE id = 1200010;
UPDATE girplan_tmp SET
	id = 1200130, name = 'Top_Ten_Tank', lastname = 'The Wandering Girplan', level = 80, race = 419, class = 1,
	bodytype = 1, gender = 0, texture = 0, helmtexture = 0, size = 8,
	hp = 20000000, mana = 100000, hp_regen_rate = 20000, hp_regen_per_second = 0, mana_regen_rate = 1000,
	loottable_id = 0, merchant_id = 0, alt_currency_id = 0, npc_spells_id = 0, npc_faction_id = 0,
	mindmg = 3000, maxdmg = 9000, attack_count = 0, attack_delay = 18,
	npcspecialattks = '', special_abilities = '1,1^2,1^5,1^6,1^7,1^12,1^13,1^14,1^15,1^16,1^17,1^18,1^21,1^31,1',
	aggroradius = 0, assistradius = 0, npc_aggro = 0, runspeed = 1.25, walkspeed = 0.8,
	MR = 600, CR = 600, DR = 600, FR = 600, PR = 600, Corrup = 600, PhR = 600,
	see_invis = 1, see_invis_undead = 1, see_hide = 1, see_improved_hide = 1,
	AC = 5000, ATK = 3000, Accuracy = 3000, Avoidance = 100, slow_mitigation = 90,
	STR = 500, STA = 500, DEX = 500, AGI = 500, _INT = 500, WIS = 500, CHA = 500,
	spellscale = 800, healscale = 100, raid_target = 0, rare_spawn = 1, unique_spawn_by_name = 1,
	trackable = 1, findable = 1, show_name = 1, untargetable = 0, isquest = 1, exp_mod = 0,
	skip_global_loot = 1, version = 0, maxlevel = 0, scalerate = 100, always_aggro = 0;
INSERT INTO npc_types SELECT * FROM girplan_tmp;
UPDATE girplan_tmp SET id = 1200131, name = 'World`s_Best_Wizard', class = 12;
INSERT INTO npc_types SELECT * FROM girplan_tmp;
DROP TEMPORARY TABLE girplan_tmp;

