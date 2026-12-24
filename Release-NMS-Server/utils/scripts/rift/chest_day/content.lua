-- Chest Day SQL generator. Never connects to a database. Run from this folder:
--   luajit content.lua            -> install rehearsal (ends ROLLBACK)
--   luajit content.lua --commit   -> the same SQL ending COMMIT (sql/2026_12_24_01_chest_day.sql)
--   luajit content.lua --revert   -> removes what the install adds (sql/2026_12_24_01_chest_day_undo.sql)
package.path = "quests/lua_modules/?.lua;" .. package.path
local C = require("chestday_config")
local M = require("chestday_maps")
local mode = arg[1]
local function sql(f, ...) print(select("#", ...) > 0 and string.format(f, ...) or f) end

local NPCS, ver = 8, C.instance_version
local last_npc, last_title = C.first_npc + NPCS - 1, C.first_title + #C.titles - 1

if mode == "--revert" then
    sql("-- Chest Day: removes everything 2026_12_24_01_chest_day.sql adds. Restart afterwards.")
    sql("-- Buckets stay (cd_best, vf_contract_mimic_*); so do titles already earned by characters until relog.")
    sql("START TRANSACTION;")
    sql("DELETE FROM npc_types WHERE id BETWEEN %d AND %d;", C.first_npc, last_npc)
    sql("DELETE FROM titles WHERE title_set BETWEEN %d AND %d;", C.first_title, last_title)
    sql("DELETE FROM zone WHERE short_name='veeshan' AND version=%d;", ver)
    sql("COMMIT;")
    return
end

sql("-- Chest Day (rift/chest_day): 8 npc_types, 2 titles, zone row veeshan version %d. Made by content.lua.", ver)
sql("-- Stops with \"Duplicate entry '1'\" before changing anything if an id is taken or a template is missing.")
sql("START TRANSACTION;")
sql("CREATE TEMPORARY TABLE cd_guard (id INT PRIMARY KEY);")
sql("INSERT INTO cd_guard VALUES (1);")
local function stop_if(cond) sql("INSERT INTO cd_guard SELECT 1 FROM DUAL WHERE %s;", cond) end
stop_if(string.format("EXISTS (SELECT 1 FROM npc_types WHERE id BETWEEN %d AND %d)", C.first_npc, last_npc))
stop_if(string.format("EXISTS (SELECT 1 FROM titles WHERE title_set BETWEEN %d AND %d)", C.first_title, last_title))
stop_if("(SELECT COUNT(*) FROM npc_types WHERE id IN (1200000,1200020,1200023,1200050))<>4")
stop_if("(SELECT COUNT(*) FROM zone WHERE short_name='veeshan' AND version=0)<>1")
stop_if(string.format("EXISTS (SELECT 1 FROM zone WHERE short_name='veeshan' AND version=%d)", ver))
stop_if(string.format("EXISTS (SELECT 1 FROM spawn2 WHERE zone='veeshan' AND version IN (-1,%d))", ver))

-- Copies of the rift's own templates, so the tier scaling starts from the numbers it was tuned for
local function npc(offset, from, name, set)
    sql("CREATE TEMPORARY TABLE cd_npc SELECT * FROM npc_types WHERE id=%d;", from)
    sql("UPDATE cd_npc SET id=%d, name='%s'%s;", C.first_npc + offset, name, set or "")
    sql("INSERT INTO npc_types SELECT * FROM cd_npc;")
    sql("DROP TEMPORARY TABLE cd_npc;")
end
local function mob(offset, from, name, size, runs)
    npc(offset, from, name, string.format(", lastname='', `class`=1, race=%d, gender=%d, texture=0, helmtexture=0, size=%d,"
        .. " loottable_id=0, skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, aggroradius=1, assistradius=0,"
        .. " special_abilities='14,1^17,1^21,1%s'", C.look.race, C.look.gender, size, runs and "^24,1" or ""))
end
npc(0, 1200000, "Chest_Day_Timer")
local prop = ", lastname='', `class`=1, race=%d, gender=%d, texture=0, helmtexture=0, size=%d, loottable_id=0,"
    .. " skip_global_loot=1, npc_spells_id=0, npc_faction_id=0, exp_mod=0, special_abilities='19,1^20,1^24,1^25,1^35,1'"
npc(1, 1200050, "Mimic_Portal", prop:format(329, 2, 10))
npc(7, 1200050, "Loot_Pile", prop:format(C.pile_look.race, C.pile_look.gender, C.pile_look.size))
mob(2, 1200020, "Ravenous_Mimic", C.size.mimic)
mob(3, 1200020, "Skittish_Mimic", C.size.runner, true)
mob(4, 1200020, "Baby_Mimic", C.size.baby, true)
mob(5, 1200023, "Twin_Peaks", C.size.mama)
mob(6, 1200020, "Lil_Peak", C.size.twin)

-- The private copy: normal Veeshan's Peak spawns belong to version 0 and do not appear in it
local s = M[C.hoards[1]].start
sql("CREATE TEMPORARY TABLE cd_zone SELECT * FROM zone WHERE short_name='veeshan' AND version=0;")
sql("SET @cd_zone_id = (SELECT MAX(id)+1 FROM zone);")
sql("UPDATE cd_zone SET id=@cd_zone_id, version=%d, flag_needed='', min_status=0, min_level=0, cancombat=1, canbind=0, zone_exp_multiplier=0, safe_x=%.1f, safe_y=%.1f, safe_z=%.1f;",
    ver, s[1], s[2], s[3])
sql("INSERT INTO zone SELECT * FROM cd_zone;")
sql("DROP TEMPORARY TABLE cd_zone;")

for i, t in ipairs(C.titles) do
    sql("INSERT INTO titles (skill_id,min_skill_value,max_skill_value,min_aa_points,max_aa_points,`class`,gender,char_id,status,item_id,prefix,suffix,title_set)")
    sql("VALUES (-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,'','%s',%d);", t:gsub("'", "''"), C.first_title + i - 1)
end
sql("SELECT (SELECT COUNT(*) FROM npc_types WHERE id BETWEEN %d AND %d) AS npcs_must_be_8,", C.first_npc, last_npc)
sql("  (SELECT COUNT(*) FROM zone WHERE short_name='veeshan' AND version=%d) AS zone_must_be_1,", ver)
sql("  (SELECT COUNT(*) FROM titles WHERE title_set BETWEEN %d AND %d) AS titles_must_be_2;", C.first_title, last_title)
sql("DROP TEMPORARY TABLE cd_guard;")
sql(mode == "--commit" and "COMMIT;" or "ROLLBACK;")
