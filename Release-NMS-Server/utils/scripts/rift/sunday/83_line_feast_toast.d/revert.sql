-- Puts the click version of Feast of the Line back (values read from the live row 2026-12-24) and removes the Toast.
-- If Toasts have already been handed out, take 810018 off players first (inventory rows would point at no item).
START TRANSACTION;
UPDATE items SET
	itemtype = 21, casttime_ = 0,
	clickeffect = 44860, clicktype = 3, casttime = 7000, maxcharges = 1,
	recastdelay = 5, recasttype = 13, potionbelt = 1,
	astr = 0, asta = 0, aagi = 0, adex = 0, awis = 0, aint = 0, acha = 0,
	heroic_str = 0, heroic_sta = 0, heroic_agi = 0, heroic_dex = 0, heroic_wis = 0, heroic_int = 0, heroic_cha = 0,
	hp = 0, mana = 0, endur = 0, ac = 0,
	mr = 0, fr = 0, cr = 0, dr = 0, pr = 0,
	heroic_mr = 0, heroic_fr = 0, heroic_cr = 0, heroic_dr = 0, heroic_pr = 0,
	regen = 0, manaregen = 0, enduranceregen = 0
WHERE id = 810012;
DELETE FROM items WHERE id = 810018;
UPDATE items SET icon = 2045 WHERE id BETWEEN 810010 AND 810017;
COMMIT;
