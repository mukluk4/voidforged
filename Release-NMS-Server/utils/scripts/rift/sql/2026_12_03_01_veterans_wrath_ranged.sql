-- Veteran's Wrath (AA 341) ranks 7-13: melee skill list -> all skills (-1), like ranks 1-6,
-- so archery/throwing keep the crit damage bonus past rank 6.
DELETE FROM aa_rank_effects WHERE rank_id IN (5551,5552,5553,7656,7657,7658,13023) AND effect_id = 330 AND slot > 1;
UPDATE aa_rank_effects SET base2 = -1 WHERE rank_id IN (5551,5552,5553,7656,7657,7658,13023) AND effect_id = 330 AND slot = 1;
SELECT rank_id, slot, effect_id, base1, base2 FROM aa_rank_effects WHERE rank_id IN (5551,5552,5553,7656,7657,7658,13023) ORDER BY rank_id;
