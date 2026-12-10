-- The Void's saved spawn state still has the tier vendors at their old spots (moved 2026-11-30); drop it so
-- the zone boots from spawn2. Runs before the server starts, so nothing re-saves it.
DELETE FROM zone_state_spawns WHERE zone_id = (SELECT zoneidnumber FROM zone WHERE short_name = 'thevoida' LIMIT 1);
