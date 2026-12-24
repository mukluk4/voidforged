-- Whymsydale (toybox, zone 916) new residents, 2026-12-24: the toys moved to Clugg's Winterhold, so the zone's own
-- NPC rows get the candy looks (models ship in Sunday step 86). Stats and loot are unchanged. Take a backup first.
-- 1291006-1291010 (old toy trash) become the coloured unicorn foals. Sparkle at 19 stands as tall as a size 22 frost giant.
START TRANSACTION;
UPDATE npc_types SET name='a_cupcake_kitty',           race=10114, gender=2, texture=0, size=6 WHERE id=1291000;
UPDATE npc_types SET name='a_dancing_flower',          race=10119, gender=2, texture=0, size=6 WHERE id=1291001;
UPDATE npc_types SET name='a_sparkling_heart',         race=10115, gender=2, texture=0, size=6 WHERE id=1291002;
UPDATE npc_types SET name='a_bumbling_bee_wee',        race=10118, gender=2, texture=0, size=6 WHERE id=1291003;
UPDATE npc_types SET name='a_candy_unicorn',           race=10113, gender=2, texture=0, size=5 WHERE id=1291004;
UPDATE npc_types SET name='a_twirling_lollipop',       race=10116, gender=2, texture=0, size=6 WHERE id=1291005;
UPDATE npc_types SET name='a_royal_bee_wee',           race=10118, gender=2, texture=0, size=12 WHERE id=1291011;
UPDATE npc_types SET name='Sparkle_the_Candy_Unicorn', race=10113, gender=2, texture=0, size=19 WHERE id=1291012;
UPDATE npc_types SET name='a_mint_unicorn_foal', race=10120, gender=2, texture=0, size=3.5 WHERE id=1291006;
UPDATE npc_types SET name='a_blueberry_unicorn_foal', race=10121, gender=2, texture=0, size=3.5 WHERE id=1291007;
UPDATE npc_types SET name='a_lemon_unicorn_foal', race=10122, gender=2, texture=0, size=3.5 WHERE id=1291008;
UPDATE npc_types SET name='a_grape_unicorn_foal', race=10123, gender=2, texture=0, size=3.5 WHERE id=1291009;
UPDATE npc_types SET name='an_orange_unicorn_foal', race=10124, gender=2, texture=0, size=3.5 WHERE id=1291010;
COMMIT;
SELECT id, name, race, size FROM npc_types WHERE id BETWEEN 1291000 AND 1291012;
