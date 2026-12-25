-- Offline only. Stop on the first SQL error. No commit is emitted.
package.path="quests/lua_modules/?.lua;"..package.path
local function sql(fmt,...) print(string.format(fmt,...)) end
local function npc(id,name,race,hidden,fighter)
    local abilities=fighter and "14,1^17,1^21,1" or "19,1^20,1^24,1^35,1"
    sql([[INSERT INTO npc_types (id,name,lastname,level,`class`,race,bodytype,hp,hp_regen_rate,mindmg,maxdmg,runspeed,size,aggroradius,assistradius,npc_faction_id,special_abilities,loottable_id,skip_global_loot,exp_mod,untargetable,show_name)
VALUES (%d,'%s','',65,%d,%d,1,10000,0,1,2,%.2f,6,0,0,0,'%s',0,1,%d,%d,%d);]],id,name,fighter and 12 or 1,race,fighter and 1.25 or 0,abilities,fighter and 100 or 0,hidden and 1 or 0,hidden and 0 or 1)
end
local C=require("duel_echoes_config")
local n=C.entry.keeper_npc_id
if arg[1]=="--preview" then n=910350 print("-- Example IDs only. Do not install.") end
assert(n>0 and C.entry.arena_zone=="arena" and C.entry.arena_version==63,"Check the versioned paths and reserve IDs")
sql([[START TRANSACTION;
CREATE TEMPORARY TABLE de_guard (id INT PRIMARY KEY);
INSERT INTO de_guard VALUES (1);
INSERT INTO de_guard SELECT 1 WHERE
 (SELECT COUNT(*) FROM zone WHERE short_name='arena' AND version=0)<>1
 OR EXISTS (SELECT 1 FROM zone WHERE short_name='arena' AND version=63)
 OR EXISTS (SELECT 1 FROM spawn2 WHERE zone='arena' AND version IN (-1,63))
 OR EXISTS (SELECT 1 FROM npc_types WHERE id BETWEEN %d AND %d);
CREATE TEMPORARY TABLE de_zone AS SELECT * FROM zone WHERE short_name='arena' AND version=0;
UPDATE de_zone SET id=0,version=63,long_name='Duel of Echoes',cancombat=1,canbind=0,
 idle_when_empty=0,safe_x=491.05,safe_y=-45.41,safe_z=22.5,safe_heading=386.75,zone_exp_multiplier=1;
INSERT INTO zone SELECT * FROM de_zone;]],n,n+2)
-- VF 12-20: no Keeper NPC (user): Duel runs on Herald_of_Events (1210100) via duel_hub.lua. Id n stays reserved as the base.
npc(n+1,"Mirror_Warden",127,true)
npc(n+2,"Duel_Echo",1,false,true)
sql("UPDATE npc_types SET flymode=1 WHERE id=%d; -- VF 12-20: the duel platform is not in the floor map",n+2)
print(arg[2]=="--commit" and "COMMIT;" or "ROLLBACK;")
