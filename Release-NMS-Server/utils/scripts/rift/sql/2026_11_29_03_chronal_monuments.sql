-- Chronal Rift Monuments (plugins/monument.pl, quests/global/1200132.pl). Rerunnable.
-- 1. The monument NPC: a big Chronal crystal, can't be attacked, never aggroes.
DELETE FROM npc_types WHERE id = 1200132;
CREATE TEMPORARY TABLE mon_tmp AS SELECT * FROM npc_types WHERE id = 1200010;
UPDATE mon_tmp SET id = 1200132, name = 'a_Chronal_Monument', lastname = '', level = 65, race = 591, class = 1,
	bodytype = 11, gender = 2, texture = 0, helmtexture = 0, size = 20, hp = 1000000, loottable_id = 0, merchant_id = 0,
	alt_currency_id = 0, npc_spells_id = 0, npc_faction_id = 0, aggroradius = 0, assistradius = 0, npc_aggro = 0,
	runspeed = 0, walkspeed = 0, special_abilities = '19,1^20,1^24,1^25,1^35,1', findable = 1, trackable = 1,
	show_name = 1, isquest = 1, untargetable = 0, skip_global_loot = 1, version = 0;
INSERT INTO npc_types SELECT * FROM mon_tmp;
DROP TEMPORARY TABLE mon_tmp;

-- 2. The reward pool: the Legendary copy (base id + 2000000) of every item that drops from a creature spawning in a
--    Classic through Planes of Power zone (expansion 0-4). Wearable or usable gear only.
CREATE TABLE IF NOT EXISTS monument_legendary_pool (item_id INT UNSIGNED NOT NULL PRIMARY KEY);
DELETE FROM monument_legendary_pool;
INSERT IGNORE INTO monument_legendary_pool (item_id)
SELECT DISTINCT leg.id
FROM zone z
JOIN spawn2 s2        ON s2.zone = z.short_name AND s2.version = 0
JOIN spawnentry se    ON se.spawngroupID = s2.spawngroupID
JOIN npc_types n      ON n.id = se.npcID
JOIN loottable_entries lte ON lte.loottable_id = n.loottable_id
JOIN lootdrop_entries lde  ON lde.lootdrop_id = lte.lootdrop_id
JOIN items base       ON base.id = lde.item_id
JOIN items leg        ON leg.id = base.id + 2000000
WHERE z.version = 0 AND z.expansion BETWEEN 0 AND 4
  AND base.itemclass = 0 AND base.slots > 0 AND base.Name NOT LIKE '#%';
