-- 2026-12-08: Archmage Gorraferg (Acrylia, 154388) loot matches TAKP npc 154040, always Legendary.
-- Pick 2 of 5 (weights as TAKP). The custom Sash/Sandals (980110/980111) are removed.
-- Adds TAKP's Shiny Metallic Sash 8018 (missing from our items) + Enchanted/Legendary copies,
-- built from Bracelet of the Manawielder 8019/1008019/2008019 as templates (same scaling: x1.5 / x2).
DELETE FROM loottable_entries WHERE loottable_id = 794327 AND lootdrop_id = 50210248;
DELETE FROM lootdrop_entries WHERE lootdrop_id = 50210248;
DELETE FROM lootdrop WHERE id = 50210248;
DELETE FROM items WHERE id IN (980110, 980111);

DROP TEMPORARY TABLE IF EXISTS tmp_it;
CREATE TEMPORARY TABLE tmp_it SELECT * FROM items WHERE id = 8019;
UPDATE tmp_it SET id = 8018, Name = 'Shiny Metallic Sash', lore = 'Shiny Metallic Sash', slots = 1048576, icon = 932,
  ac = 20, hp = 50, mana = 50, awis = 10, aint = 10, astr = 0, asta = 0, mr = 0, dr = 20, pr = 20, manaregen = 0,
  worneffect = 1299, worntype = 2, wornlevel = 55, weight = 15, size = 1, classes = 65535, races = 65535;
INSERT INTO items SELECT * FROM tmp_it;
DROP TEMPORARY TABLE tmp_it;

CREATE TEMPORARY TABLE tmp_it SELECT * FROM items WHERE id = 1008019;
UPDATE tmp_it SET id = 1008018, Name = 'Shiny Metallic Sash (Enchanted)', lore = 'Shiny Metallic Sash', slots = 1048576, icon = 932,
  ac = 30, hp = 75, mana = 75, awis = 15, aint = 15, astr = 0, asta = 0, mr = 0, dr = 30, pr = 30,
  worneffect = 1299, worntype = 2, wornlevel = 55, weight = 15, size = 1, classes = 65535, races = 65535;
INSERT INTO items SELECT * FROM tmp_it;
DROP TEMPORARY TABLE tmp_it;

CREATE TEMPORARY TABLE tmp_it SELECT * FROM items WHERE id = 2008019;
UPDATE tmp_it SET id = 2008018, Name = 'Shiny Metallic Sash (Legendary)', lore = 'Shiny Metallic Sash', slots = 1048576, icon = 932,
  ac = 40, hp = 100, mana = 100, awis = 20, aint = 20, astr = 0, asta = 0, mr = 0, dr = 40, pr = 40,
  worneffect = 1299, worntype = 2, wornlevel = 55, weight = 15, size = 1, classes = 65535, races = 65535;
INSERT INTO items SELECT * FROM tmp_it;
DROP TEMPORARY TABLE tmp_it;

-- Legendary-only drops, 2 of 5
UPDATE lootdrop_entries SET chance = 26.67 WHERE lootdrop_id = 807175;
UPDATE lootdrop_entries SET item_id = item_id + 2000000 WHERE lootdrop_id = 807175 AND item_id IN (8017, 8019, 8020, 8349);
UPDATE lootdrop_entries SET chance = 10 WHERE lootdrop_id = 807175 AND item_id IN (2008020, 2008349);
INSERT INTO lootdrop_entries (lootdrop_id, item_id, item_charges, equip_item, chance, multiplier) VALUES (807175, 2008018, 1, 0, 26.67, 1);

SELECT id, Name, slots, ac, hp, mana, awis, aint, dr, pr, heroic_int, manaregen, spelldmg, worneffect, nodrop FROM items WHERE id IN (8018, 1008018, 2008018, 980110, 980111);
SELECT lte.lootdrop_id, lte.mindrop, lte.droplimit, lde.item_id, i.Name, lde.chance FROM loottable_entries lte
  JOIN lootdrop_entries lde USING (lootdrop_id) JOIN items i ON i.id = lde.item_id WHERE lte.loottable_id = 794327;
