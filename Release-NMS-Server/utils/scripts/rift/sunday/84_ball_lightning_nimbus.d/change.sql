START TRANSACTION;
UPDATE armor_set_nimbus SET nimbus_effect = 675 WHERE class_id = 12 AND gear_tier = 5 AND nimbus_effect = 644;
COMMIT;
