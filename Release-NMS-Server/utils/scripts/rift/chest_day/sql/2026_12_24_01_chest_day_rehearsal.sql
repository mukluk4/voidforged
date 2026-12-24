-- Chest Day (rift/chest_day): 8 npc_types, 2 titles, zone row veeshan version 66. Made by content.lua.
-- Stops with "Duplicate entry '1'" before changing anything if an id is taken or a template is missing.
START TRANSACTION;
CREATE TEMPORARY TABLE cd_guard (id INT PRIMARY KEY);
INSERT INTO cd_guard VALUES (1);
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE EXISTS (SELECT 1 FROM npc_types WHERE id BETWEEN 1211100 AND 1211107);
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE EXISTS (SELECT 1 FROM titles WHERE title_set BETWEEN 300720 AND 300721);
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE (SELECT COUNT(*) FROM npc_types WHERE id IN (1200000,1200020,1200023,1200050))<>4;
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE (SELECT COUNT(*) FROM zone WHERE short_name='veeshan' AND version=0)<>1;
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE EXISTS (SELECT 1 FROM zone WHERE short_name='veeshan' AND version=66);
INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE EXISTS (SELECT 1 FROM spawn2 WHERE zone='veeshan' AND version IN (-1,66));
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200000;
UPDATE cd_npc SET id=1211100, name='Chest_Day_Timer';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200050;
UPDATE cd_npc SET id=1211101, name='Mimic_Portal', lastname='', `class`=1, race=329, gender=2, texture=0, helmtexture=0, size=10, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, special_abilities='19,1^20,1^24,1^25,1^35,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200050;
UPDATE cd_npc SET id=1211107, name='Loot_Pile', lastname='', `class`=1, race=376, gender=2, texture=0, helmtexture=0, size=5, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, special_abilities='19,1^20,1^24,1^25,1^35,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200020;
UPDATE cd_npc SET id=1211102, name='Ravenous_Mimic', lastname='', `class`=1, race=378, gender=2, texture=0, helmtexture=0, size=6, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0, special_abilities='14,1^17,1^21,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200020;
UPDATE cd_npc SET id=1211103, name='Skittish_Mimic', lastname='', `class`=1, race=378, gender=2, texture=0, helmtexture=0, size=5, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0, special_abilities='14,1^17,1^21,1^24,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200020;
UPDATE cd_npc SET id=1211104, name='Baby_Mimic', lastname='', `class`=1, race=378, gender=2, texture=0, helmtexture=0, size=2, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0, special_abilities='14,1^17,1^21,1^24,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200023;
UPDATE cd_npc SET id=1211105, name='Twin_Peaks', lastname='', `class`=1, race=378, gender=2, texture=0, helmtexture=0, size=14, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0, special_abilities='14,1^17,1^21,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=1200020;
UPDATE cd_npc SET id=1211106, name='Lil_Peak', lastname='', `class`=1, race=378, gender=2, texture=0, helmtexture=0, size=7, loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0, special_abilities='14,1^17,1^21,1';
INSERT INTO npc_types SELECT * FROM cd_npc;
DROP TEMPORARY TABLE cd_npc;
CREATE TEMPORARY TABLE cd_zone SELECT * FROM zone WHERE short_name='veeshan' AND version=0;
SET @cd_zone_id = (SELECT MAX(id)+1 FROM zone);
UPDATE cd_zone SET id=@cd_zone_id, version=66, flag_needed='', min_status=0, min_level=0, cancombat=1, canbind=0, zone_exp_multiplier=0, safe_x=1375.9, safe_y=1268.5, safe_z=772.1;
INSERT INTO zone SELECT * FROM cd_zone;
DROP TEMPORARY TABLE cd_zone;
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','Chest Inspector',300720);
INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)
VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','Mimic Exterminator',300721);
SELECT (SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211100 AND 1211107) AS npcs_must_be_8,
  (SELECT COUNT(*) FROM zone WHERE short_name='veeshan' AND version=66) AS zone_must_be_1,
  (SELECT COUNT(*) FROM titles WHERE title_set BETWEEN 300720 AND 300721) AS titles_must_be_2;
DROP TEMPORARY TABLE cd_guard;
ROLLBACK;
