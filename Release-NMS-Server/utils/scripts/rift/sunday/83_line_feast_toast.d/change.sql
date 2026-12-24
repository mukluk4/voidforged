-- User 2026-12-24 (food and drink players carry now, + 50%).
-- Feast of the Line = Legends' Blessing (25866) + 50% rounded up, as a food. Keeps its name, icon,
-- No Trade, stack of 20 and its old 200 HP / 20 mana regen. Undo: revert.sql.
START TRANSACTION;
UPDATE items f JOIN items b ON b.id = 25866 SET
	f.itemtype = 14, f.casttime_ = b.casttime_,
	f.clickeffect = -1, f.clicktype = 0, f.casttime = 0, f.maxcharges = 0,
	f.recastdelay = 0, f.recasttype = b.recasttype, f.potionbelt = 0,
	f.astr = 53, f.asta = 53, f.aagi = 53, f.adex = 53, f.awis = 53, f.aint = 53, f.acha = 53,
	f.heroic_str = 23, f.heroic_sta = 23, f.heroic_agi = 23, f.heroic_dex = 23,
	f.heroic_wis = 23, f.heroic_int = 23, f.heroic_cha = 23,
	f.hp = 375, f.mana = 225, f.endur = 225, f.ac = 38,
	f.mr = 38, f.fr = 38, f.cr = 38, f.dr = 38, f.pr = 38,
	f.heroic_mr = 23, f.heroic_fr = 23, f.heroic_cr = 23, f.heroic_dr = 23, f.heroic_pr = 23,
	f.regen = 200, f.manaregen = 20, f.enduranceregen = 8
WHERE f.id = 810012;

-- Toast of the Line (810018): copy of Heroes' Blessing (25865), + 50% rounded up. No Trade, not summoned, stack of 20.
CREATE TEMPORARY TABLE line_toast SELECT * FROM items WHERE id = 25865;
UPDATE line_toast SET
	id = 810018, Name = 'Toast of the Line', lore = 'Toast of the Line',
	nodrop = 0, fvnodrop = 1, summonedflag = 0, stacksize = 20,
	astr = 53, asta = 53, aagi = 53, adex = 53, awis = 53, aint = 53, acha = 53,
	heroic_str = 23, heroic_sta = 23, heroic_agi = 23, heroic_dex = 23,
	heroic_wis = 23, heroic_int = 23, heroic_cha = 23,
	hp = 375, mana = 375, endur = 375, ac = 38,
	mr = 23, fr = 23, cr = 23, dr = 23, pr = 23, svcorruption = 8,
	heroic_mr = 23, heroic_fr = 23, heroic_cr = 23, heroic_dr = 23, heroic_pr = 23,
	attack = 23, healamt = 23, spelldmg = 23;
INSERT INTO items SELECT * FROM line_toast;
DROP TEMPORARY TABLE line_toast;

-- Weekly chest rewards: one icon each (all eight shared the layer cake, 2045)
UPDATE items SET icon = CASE id
	WHEN 810010 THEN 696   -- Potion of Chronal Insight: blue flask
	WHEN 810011 THEN 692   -- Potion of Chronal Fortune: gold flask
	WHEN 810012 THEN 3707  -- Feast of the Line: roast on a platter
	WHEN 810013 THEN 587   -- Potion of Chronal Momentum: red bottle
	WHEN 810014 THEN 645   -- Tribute Token: gold coin
	WHEN 810015 THEN 867   -- Rift Skip Ticket: paper ticket
	WHEN 810016 THEN 6662  -- Lockout Reset Token: gold key
	WHEN 810017 THEN 913   -- Rift Reroll Token: copper gear
	WHEN 810018 THEN 709   -- Toast of the Line: tankard
	END
WHERE id BETWEEN 810010 AND 810018;
COMMIT;
