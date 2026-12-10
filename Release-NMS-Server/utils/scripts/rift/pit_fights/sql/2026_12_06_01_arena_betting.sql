-- Pit Fights (2026-12-06): a nightly fight between two classic bosses in The Arena Two (arena2), with bets taken in The Void.
-- Safe to rerun: deletes its own rows first (the secret salt is kept, so old matches keep their results).
-- Uses: npc_types 1220000-1220099 (5 in use), spawngroups 1220000-1220002, data bucket ab_salt.
-- Needs (copied from): npc_types 1200050 (Chronal Artificer), 1200000 (rift controller), 32040 (Lord Nagafen, PEQ).
-- No server restart needed (no zone rows): #repop in The Void and The Arena Two, then #reload quest.
-- Undo: run the DELETE block below on its own (and DELETE FROM data_buckets WHERE `key` LIKE 'ab\_%').
START TRANSACTION;

DELETE FROM spawn2     WHERE spawngroupID BETWEEN 1220000 AND 1220002;
DELETE FROM spawnentry WHERE spawngroupID BETWEEN 1220000 AND 1220002;
DELETE FROM spawngroup WHERE id BETWEEN 1220000 AND 1220002;
DELETE FROM npc_types  WHERE id BETWEEN 1220000 AND 1220099;

-- The Bookie (The Void) and the Usher (The Arena Two): copies of the Chronal Artificer
CREATE TEMPORARY TABLE ab_npc SELECT * FROM npc_types WHERE id = 1200050;
UPDATE ab_npc SET id = 1220000, name = 'Pit_Bookie', lastname = 'Pit Fights';
INSERT INTO npc_types SELECT * FROM ab_npc;
-- The Bookie: an ogre of Rallos Zek, god of war (race 325; The Void loads this model)
UPDATE npc_types SET race = 325, gender = 0, texture = 0, helmtexture = 0, size = 7 WHERE id = 1220000;
UPDATE ab_npc SET id = 1220002, name = 'Pit_Usher', lastname = 'Pit Fights';
INSERT INTO npc_types SELECT * FROM ab_npc;
-- The Usher stands out: a tall human in a robe (race 1, robe texture 10, size 10)
UPDATE npc_types SET race = 1, gender = 0, texture = 10, helmtexture = 0, size = 10 WHERE id = 1220002;
DROP TEMPORARY TABLE ab_npc;

-- The fight controller: a copy of the rift controller (invisible, untargetable)
CREATE TEMPORARY TABLE ab_npc SELECT * FROM npc_types WHERE id = 1200000;
UPDATE ab_npc SET id = 1220001, name = 'Arena_Fight_Controller';
INSERT INTO npc_types SELECT * FROM ab_npc;
DROP TEMPORARY TABLE ab_npc;

-- The fighter: one body for every boss (the script sets the look and name). Huge health so real hits are
-- cosmetic (the script sets health every second); no spells, loot, faction, regen or XP.
-- Special abilities: immune to mez, charm, stun, snare, fear, fleeing, pacify (13-17, 21, 31), no damage from
-- players or bots (47, 57), never aggroes players or bots (49, 56). Not 35 ("no harm from client"): it blocks
-- every attacker, so the two fighters couldn't hit each other.
CREATE TEMPORARY TABLE ab_npc SELECT * FROM npc_types WHERE id = 32040;
UPDATE ab_npc SET id = 1220010, name = 'Arena_Champion', lastname = '', level = 70, hp = 50000000,
  mindmg = 500, maxdmg = 1500, npc_spells_id = 0, loottable_id = 0, merchant_id = 0, npc_faction_id = 0,
  hp_regen_rate = 0, hp_regen_per_second = 0, aggroradius = 0, assistradius = 0, exp_mod = 0,
  raid_target = 0, isquest = 0, rare_spawn = 0,
  special_abilities = '13,1^14,1^15,1^16,1^17,1^21,1^31,1^47,1^49,1^56,1^57,1';
INSERT INTO npc_types SELECT * FROM ab_npc;
-- The stable residents: bosses not fighting tonight, standing behind the stands. Same body, but immune to
-- everything (19, 20, 35) and never aggro (24). The script places and dresses them.
UPDATE ab_npc SET id = 1220011, name = 'Arena_Resident',
  special_abilities = '13,1^14,1^15,1^16,1^17,1^19,1^20,1^21,1^24,1^31,1^35,1^47,1^49,1^56,1^57,1';
INSERT INTO npc_types SELECT * FROM ab_npc;
DROP TEMPORARY TABLE ab_npc;

INSERT INTO spawngroup (id, name) VALUES
  (1220000, 'arena_bookie'), (1220001, 'arena_fight_controller'), (1220002, 'arena_usher');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES
  (1220000, 1220000, 100), (1220001, 1220001, 100), (1220002, 1220002, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime) VALUES
  (1220000, 'thevoida', 0, 146.36, -194.09, -57.69, 86.2, 30),   -- the Bookie (set in game)
  (1220001, 'arena2',   0, -415.0, -15.0, 4.0, 0, 30),
  (1220002, 'arena2',   0, -131.56, 54.0, -5.81, 113.0, 30);   -- the Usher: west of the fight circle, facing it (set in game)

-- The secret that fixes each fight's result. Written once and never shown to players; keep it out of git.
INSERT INTO data_buckets (`key`, `value`, expires)
  SELECT 'ab_salt', MD5(CONCAT(RAND(), NOW(), UUID())), 0 FROM DUAL
  WHERE NOT EXISTS (SELECT 1 FROM data_buckets WHERE `key` = 'ab_salt');

-- Zone state saving would otherwise bring back the old spawn lists without the new NPCs
DELETE FROM zone_state_spawns WHERE zone_id IN (459, 180);
COMMIT;

SELECT
  (SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1220000 AND 1220099) AS npc_types_5,
  (SELECT COUNT(*) FROM spawn2 WHERE spawngroupID BETWEEN 1220000 AND 1220002) AS spawns_3,
  (SELECT COUNT(*) FROM data_buckets WHERE `key` = 'ab_salt') AS salt_1;

-- 2026-12-07: Bookie and Usher spawn untargetable (body type 11 only reaches clients in the spawn packet);
-- arena_core.apply_visibility restores a normal body when Pit Fights is switched on (they need a repop then).
UPDATE npc_types SET bodytype = 11 WHERE id = 1220000;   -- the Bookie only; the Usher stays targetable (arena2 is closed until go-live)

-- 2026-12-08: the Usher fully usable (normal body), and a second Bookie in the arena next to him (1220003, a copy of
-- the Bookie with a normal body; script quests/arena2/1220003.lua). Arena2 is closed to players until go-live.
UPDATE npc_types SET bodytype = 1 WHERE id = 1220002;
DELETE FROM spawn2     WHERE spawngroupID = 1220003;
DELETE FROM spawnentry WHERE spawngroupID = 1220003;
DELETE FROM spawngroup WHERE id = 1220003;
DELETE FROM npc_types  WHERE id = 1220003;
CREATE TEMPORARY TABLE ab_npc SELECT * FROM npc_types WHERE id = 1220000;
UPDATE ab_npc SET id = 1220003, bodytype = 1;
INSERT INTO npc_types SELECT * FROM ab_npc;
DROP TEMPORARY TABLE ab_npc;
INSERT INTO spawngroup (id, name) VALUES (1220003, 'arena_bookie_arena2');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (1220003, 1220003, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime) VALUES
  (1220003, 'arena2', 0, -131.56, 66.0, -5.81, 113.0, 30);   -- beside the Usher (12 units north)
DELETE FROM zone_state_spawns WHERE zone_id = 180;
