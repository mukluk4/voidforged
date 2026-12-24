-- Chest Day: removes everything 2026_12_24_01_chest_day.sql adds. Restart afterwards.
-- Buckets stay (cd_best, vf_contract_mimic_*); so do titles already earned by characters until relog.
START TRANSACTION;
DELETE FROM npc_types WHERE id BETWEEN 1211100 AND 1211107;
DELETE FROM titles WHERE title_set BETWEEN 300720 AND 300721;
DELETE FROM zone WHERE short_name='veeshan' AND version=66;
COMMIT;
