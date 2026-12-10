-- SunnyD: the four-trade drink that the Wandering Girplan takes for a solo trip to Toybox Meadow (916).
-- Items 810100-810107 (free on the live DB 2026-12-06). Recipes are all trivial 200.
--   810100 Chronal Clay, 810101 Void-Spun Thread, 810102 Prismatic Essence, 810103 Rift Citrus
--          (rare rift drops: 0.1% per rift mob kill, one of the four at random; see rift_drop.lua)
--   810104 Sunny Jug (Pottery, kiln), 810105 Fine Mesh Filter (Tailoring, sewing kit),
--   810106 Artificial Flavors and Coloring (Baking, oven), 810107 SunnyD (Brewing, brew barrel)
-- Every other input is vendor-bought or a common world drop (Spider Silk).
-- BACKUP FIRST: DB_NAME=peq LOGIN_DB_NAME=voidforged_login ./backup.sh

START TRANSACTION;

DROP TEMPORARY TABLE IF EXISTS sd_item;
CREATE TEMPORARY TABLE sd_item AS SELECT * FROM items WHERE id = 16901;   -- Block of Clay: plain combinable
DROP TEMPORARY TABLE IF EXISTS sd_all;
CREATE TEMPORARY TABLE sd_all LIKE items;

-- id, name, lore text, icon taken from an existing item, tradeable (nodrop 1 = tradeable in EQEmu)
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810100, Name='Chronal Clay',
  lore='Clay that remembers being a pot.', icon=(SELECT icon FROM items WHERE id=16901) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810101, Name='Void-Spun Thread',
  lore='Spun from nothing. Holds anything.', icon=(SELECT icon FROM items WHERE id=13041) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810102, Name='Prismatic Essence',
  lore='Every colour at once, a little sticky.', icon=(SELECT icon FROM items WHERE id=22106) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810103, Name='Rift Citrus',
  lore='Sour in three timelines.', icon=(SELECT icon FROM items WHERE id=32049) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810104, Name='Sunny Jug',
  lore='A cheerful jug, fired hard.', icon=(SELECT icon FROM items WHERE id=16580) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810105, Name='Fine Mesh Filter',
  lore='Nothing gets through. Except juice.', icon=(SELECT icon FROM items WHERE id=1004) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810106, Name='Artificial Flavors and Coloring',
  lore='Contains no fruit. Proudly.', icon=(SELECT icon FROM items WHERE id=22112) WHERE id=16901;
INSERT INTO sd_all SELECT * FROM sd_item;  UPDATE sd_all SET id=810107, Name='SunnyD',
  lore='The Wandering Girplan would do anything for one of these.', icon=(SELECT icon FROM items WHERE id=13006),
  nodrop=0 WHERE id=16901;   -- SunnyD itself: No Trade (one drink = one trip for the maker)

UPDATE sd_all SET price=0, sellrate=1, stacksize=20, loregroup=0, magic=0;
INSERT INTO items SELECT * FROM sd_all;

-- Recipes: container rows use the shared world/bag container type (15 oven, 16 sewing kit, 19 brew barrel, 22 kiln)
INSERT INTO tradeskill_recipe (name,tradeskill,skillneeded,trivial,nofail,notes) VALUES
 ('Sunny Jug',69,0,200,0,'SunnyD quest'),
 ('Fine Mesh Filter',61,0,200,0,'SunnyD quest'),
 ('Artificial Flavors and Coloring',60,0,200,0,'SunnyD quest'),
 ('SunnyD',65,0,200,0,'SunnyD quest');
SET @r1 := (SELECT id FROM tradeskill_recipe WHERE name='Sunny Jug' AND notes='SunnyD quest');
SET @r2 := (SELECT id FROM tradeskill_recipe WHERE name='Fine Mesh Filter' AND notes='SunnyD quest');
SET @r3 := (SELECT id FROM tradeskill_recipe WHERE name='Artificial Flavors and Coloring' AND notes='SunnyD quest');
SET @r4 := (SELECT id FROM tradeskill_recipe WHERE name='SunnyD' AND notes='SunnyD quest');

-- (recipe, item, success, fail, components, container). Rift parts and made parts come back on a failed
-- combine (failcount 1), so a fail costs only vendor items.
INSERT INTO tradeskill_recipe_entries (recipe_id,item_id,successcount,failcount,componentcount,iscontainer) VALUES
 (@r1,22,0,0,0,1), (@r1,16901,0,0,1,0), (@r1,13006,0,0,1,0), (@r1,16906,0,0,1,0), (@r1,810100,0,1,1,0), (@r1,810104,1,0,0,0),
 (@r2,16,0,0,0,1), (@r2,13041,0,0,2,0), (@r2,1004,0,0,1,0), (@r2,810101,0,1,1,0), (@r2,810105,1,0,0,0),
 (@r3,15,0,0,0,1), (@r3,15961,0,0,1,0), (@r3,16592,0,0,1,0), (@r3,13087,0,0,1,0), (@r3,810102,0,1,1,0), (@r3,810106,1,0,0,0),
 (@r4,19,0,0,0,1), (@r4,810104,0,1,1,0), (@r4,810105,0,1,1,0), (@r4,810106,0,1,1,0), (@r4,13006,0,0,1,0), (@r4,16596,0,0,1,0),
 (@r4,810103,0,1,1,0), (@r4,810107,1,0,0,0);

SELECT id,Name,nodrop,stacksize FROM items WHERE id BETWEEN 810100 AND 810107;
SELECT r.id,r.name,r.tradeskill,r.trivial,COUNT(e.id) entries FROM tradeskill_recipe r JOIN tradeskill_recipe_entries e ON e.recipe_id=r.id WHERE r.notes='SunnyD quest' GROUP BY r.id;
COMMIT;
