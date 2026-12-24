-- Whymsydale (toybox, 916): new name and safe point for the candy layout; still GM-only. Saved spawns are cleared so the
-- old toys do not come back from the last shutdown.
START TRANSACTION;
UPDATE zone SET long_name='Whymsydale', safe_x=-1020.7, safe_y=-246.1, safe_z=2.5 WHERE short_name='toybox' AND version=0 AND zoneidnumber=916;
DELETE FROM zone_state_spawns WHERE zone_id=916 AND instance_id=0;
COMMIT;
