-- Takes The Essence of Di`zok out again (2026_12_24_01_dizok.sql). Then remove its Lua files, and restart the server.
START TRANSACTION;
DELETE FROM spawn2         WHERE zone IN ('chardok', 'arena2') AND version = 66;
DELETE FROM doors          WHERE zone IN ('chardok', 'arena2') AND version = 66;
DELETE FROM zone           WHERE short_name IN ('chardok', 'arena2') AND version = 66;
DELETE FROM spawnentry     WHERE spawngroupID BETWEEN 1211200 AND 1211299;
DELETE FROM spawngroup     WHERE id BETWEEN 1211200 AND 1211299;
DELETE FROM npc_types      WHERE id BETWEEN 1211200 AND 1211299;
DELETE FROM npc_types_tint WHERE id = 1211201;
DELETE FROM data_buckets   WHERE `key` REGEXP '^dz_(run|inst|active|close|lock)_';   -- keeps dz_claim_*: marks players are owed
DELETE z FROM zone_state_spawns z JOIN instance_list i ON i.id = z.instance_id WHERE i.version = 66 AND i.zone IN (103, 180);
COMMIT;
