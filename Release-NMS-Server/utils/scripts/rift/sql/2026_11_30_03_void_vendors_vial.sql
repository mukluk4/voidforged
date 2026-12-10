-- 2026-11-30 (applied live, backups spawn2_bak_2026_11_30_vendors, items_bak_2026_11_30_vial):
-- Void tier vendors in unlock order (Armor, Jewelry, Augments, Weapons); T4 group one slot onto the platform, T5 group moved out from the center.
-- Vial of Swirling Smoke stacks to 100.
UPDATE items SET stackable=1, stacksize=100 WHERE id=14402;
CREATE TEMPORARY TABLE pos AS SELECT id,x,y,z,heading FROM spawn2 WHERE id IN (3400345,3388454,3400346,3406299,3400348,3400347,3400349,3406300,3400351,3400350,3400352,3406301,3400354,3400353,3400355,3406302,3400357,3400356,3400358,3406303);
UPDATE spawn2 s JOIN pos p ON p.id=3406299 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3388454;
UPDATE spawn2 s JOIN pos p ON p.id=3400346 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400345;
UPDATE spawn2 s JOIN pos p ON p.id=3388454 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400346;
UPDATE spawn2 s JOIN pos p ON p.id=3400345 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3406299;
UPDATE spawn2 s JOIN pos p ON p.id=3406300 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400347;
UPDATE spawn2 s JOIN pos p ON p.id=3400349 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400348;
UPDATE spawn2 s JOIN pos p ON p.id=3400347 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400349;
UPDATE spawn2 s JOIN pos p ON p.id=3400348 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3406300;
UPDATE spawn2 s JOIN pos p ON p.id=3406301 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400350;
UPDATE spawn2 s JOIN pos p ON p.id=3400352 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400351;
UPDATE spawn2 s JOIN pos p ON p.id=3400350 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3400352;
UPDATE spawn2 s JOIN pos p ON p.id=3400351 SET s.x=p.x+(0), s.y=p.y+(0), s.z=p.z, s.heading=p.heading WHERE s.id=3406301;
UPDATE spawn2 s JOIN pos p ON p.id=3406302 SET s.x=p.x+(-2.1), s.y=p.y+(-9.8), s.z=p.z, s.heading=p.heading WHERE s.id=3400353;
UPDATE spawn2 s JOIN pos p ON p.id=3400355 SET s.x=p.x+(-2.1), s.y=p.y+(-9.8), s.z=p.z, s.heading=p.heading WHERE s.id=3400354;
UPDATE spawn2 s JOIN pos p ON p.id=3400353 SET s.x=p.x+(-2.1), s.y=p.y+(-9.8), s.z=p.z, s.heading=p.heading WHERE s.id=3400355;
UPDATE spawn2 s JOIN pos p ON p.id=3400354 SET s.x=p.x+(-2.1), s.y=p.y+(-9.8), s.z=p.z, s.heading=p.heading WHERE s.id=3406302;
UPDATE spawn2 s JOIN pos p ON p.id=3406303 SET s.x=p.x+(8.1), s.y=p.y+(-9.3), s.z=p.z, s.heading=62 WHERE s.id=3400356;
UPDATE spawn2 s JOIN pos p ON p.id=3400358 SET s.x=p.x+(8.1), s.y=p.y+(-9.3), s.z=p.z, s.heading=62 WHERE s.id=3400357;
UPDATE spawn2 s JOIN pos p ON p.id=3400356 SET s.x=p.x+(8.1), s.y=p.y+(-9.3), s.z=p.z, s.heading=62 WHERE s.id=3400358;
UPDATE spawn2 s JOIN pos p ON p.id=3400357 SET s.x=p.x+(8.1), s.y=p.y+(-9.3), s.z=p.z, s.heading=62 WHERE s.id=3406303;
