-- Arena parse dummies (2026-12-09): six copies of the Rift Guardian row (1200001), tiers 1/100/200/300/400/500.
-- Lua (quests/arena/<id>.lua -> lua_modules/parse_dummy.lua) applies tier scaling, 2B HP, regen and no-fight flags.
DELETE FROM spawn2 WHERE spawngroupID BETWEEN 5020080 AND 5020085;
DELETE FROM spawnentry WHERE spawngroupID BETWEEN 5020080 AND 5020085;
DELETE FROM spawngroup WHERE id BETWEEN 5020080 AND 5020085;
DELETE FROM npc_types WHERE id BETWEEN 1200080 AND 1200085;

CREATE TEMPORARY TABLE pd_tmp AS SELECT * FROM npc_types WHERE id = 1200001;
UPDATE pd_tmp SET id=1200080, name='Dummy', lastname='Tier 1', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020080, 'arena_parse_dummy_1');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020080, 1200080, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020080, 'arena', 0, -83.27, -0.10, 3.13, 398.25, 30, 0, 0);
UPDATE pd_tmp SET id=1200081, name='Dummy', lastname='Tier 100', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020081, 'arena_parse_dummy_100');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020081, 1200081, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020081, 'arena', 0, -52.14, 126.45, 3.13, 392.25, 30, 0, 0);
UPDATE pd_tmp SET id=1200082, name='Dummy', lastname='Tier 200', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020082, 'arena_parse_dummy_200');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020082, 1200082, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020082, 'arena', 0, -33.03, 204.16, 3.13, 392.25, 30, 0, 0);
UPDATE pd_tmp SET id=1200083, name='Dummy', lastname='Tier 300', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020083, 'arena_parse_dummy_300');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020083, 1200083, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020083, 'arena', 0, -13.92, 281.87, 3.13, 392.25, 30, 0, 0);
UPDATE pd_tmp SET id=1200084, name='Dummy', lastname='Tier 400', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020084, 'arena_parse_dummy_400');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020084, 1200084, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020084, 'arena', 0, 5.19, 359.58, 3.13, 392.25, 30, 0, 0);
UPDATE pd_tmp SET id=1200085, name='Dummy', lastname='Tier 500', race=419, gender=2, texture=0, helmtexture=0, size=8, bodytype=34, loottable_id=0, merchant_id=0,
    npc_spells_id=0, npc_aggro=0, runspeed=0, walkspeed=0, npc_faction_id=0, aggroradius=0, assistradius=0,
    special_abilities='39,1^21,1^24,1^14,1^31,1^12,1^13,1';
INSERT INTO npc_types SELECT * FROM pd_tmp;
INSERT INTO spawngroup (id, name) VALUES (5020085, 'arena_parse_dummy_500');
INSERT INTO spawnentry (spawngroupID, npcID, chance) VALUES (5020085, 1200085, 100);
INSERT INTO spawn2 (spawngroupID, zone, version, x, y, z, heading, respawntime, variance, pathgrid)
    VALUES (5020085, 'arena', 0, 24.3, 437.3, 3.13, 392.25, 30, 0, 0);
DROP TEMPORARY TABLE pd_tmp;
