-- 2026-12-07: Rift_Ember (1200025), an invisible untargetable copy of Rift_Controller (1200000). Left where a
-- Molten champion dies; quests/global/Rift_Ember.lua casts Supernova from it a few seconds later.
DROP TEMPORARY TABLE IF EXISTS tmp_ember;
CREATE TEMPORARY TABLE tmp_ember SELECT * FROM npc_types WHERE id = 1200000;
UPDATE tmp_ember SET id = 1200025, name = 'Rift_Ember', lastname = '';
INSERT INTO npc_types SELECT * FROM tmp_ember;
DROP TEMPORARY TABLE tmp_ember;
SELECT id, name, race, bodytype FROM npc_types WHERE id = 1200025;
