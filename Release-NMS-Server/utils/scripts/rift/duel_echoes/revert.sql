-- Duel of Echoes: remove everything content.lua installs (npc 1210401-1210402, 1210400 reserved base; arena v63).
START TRANSACTION;
DELETE FROM npc_types WHERE id BETWEEN 1210400 AND 1210402;
DELETE FROM zone WHERE short_name='arena' AND version=63;
COMMIT;
-- Run data lives in data_buckets 'de_*' (boards, bests, pending pay); delete them only if removing the event for good.
