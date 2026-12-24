# Sunday step (12-27, after 86_npckits_models): Whymsydale (zone 916 toybox, GM-only) rebuilt as a candy meadow (user go
# 2026-12-24: the Grab3D toys now live in Clugg's Winterhold). Server side only: collision map, walk map, zone name and
# safe point, 300 spawns in place of the 298 old ones, new names/looks on NPCs 1291000-1291012 (1291006-10 = coloured unicorn foals) (stats
# and loot unchanged), Sparkle's lines, and the looks-guard rows. Client files ship in 88_whymsydale_client;
# the zone stays GM-only (min_status 255).
# Runs with the server down (after the weekly reboot), so clearing the zone's saved spawns sticks.
# Hold the Line effect: none. .map/.nav are not in git (md5s in files.md5).
RUN_AFTER_FAILURE=1

NPCS='1291000,1291001,1291002,1291003,1291004,1291005,1291006,1291007,1291008,1291009,1291010,1291011,1291012'
GROUPS_LIKE="gzs_toybox_v0_%"
GUARD=$SUNDAY/checks/custom_looks.tsv

ready() {
	local f ov
	(cd $D && md5sum -c --quiet files.md5) || { echo "  files do not match files.md5"; return 1; }
	ov=$(awk -F'\t' '$1=="H" && $4=="m2/eq_race_model_overrides.txt" {print $2}' $VF/patch/manifest.txt)
	if grep -q '^\[race 10124\]' $VF/patch/objects/${ov:0:2}/$ov; then echo "  ok: step 86's models are live"
	elif [ "$DRY" = 1 ] && [ -e $SUNDAY/queue/86_npckits_models.sh ]; then echo "  ok: models come from 86_npckits_models (queued; dry run)"
	else echo "  step 86's models are not live"; return 1; fi
	expect "zone 916 is toybox and GM-only" "$(db_value "SELECT COUNT(*) FROM zone WHERE zoneidnumber=916 AND short_name='toybox' AND version=0 AND min_status=255;")" 1 &&
	expect "its NPCs exist" "$(db_value "SELECT COUNT(*) FROM npc_types WHERE id IN ($NPCS);")" 13 &&
	expect "spawns that are not ours" "$(db_value "SELECT COUNT(*) FROM spawn2 s JOIN spawngroup g ON g.id=s.spawngroupID WHERE s.zone='toybox' AND g.name NOT LIKE '$GROUPS_LIKE';")" 0
}

# this zone's rows as they are now, as SQL that puts them back
save_rows() {
	local db; db=$(docker ps --format '{{.Names}}' | grep -m1 db)
	dump() { docker exec "$db" sh -c 'mariadb-dump -uroot -p"$MARIADB_ROOT_PASSWORD" --single-transaction --skip-lock-tables --no-create-info --skip-triggers --compact --complete-insert --replace peq "$1" --where="$2"' sh "$1" "$2"; }
	{ echo "START TRANSACTION;"
	  echo "DELETE s FROM spawn2 s JOIN spawngroup g ON g.id=s.spawngroupID WHERE g.name LIKE '$GROUPS_LIKE';"
	  echo "DELETE e FROM spawnentry e JOIN spawngroup g ON g.id=e.spawngroupID WHERE g.name LIKE '$GROUPS_LIKE';"
	  echo "DELETE FROM spawngroup WHERE name LIKE '$GROUPS_LIKE';"
	  dump npc_types "id IN ($NPCS)" && dump zone "short_name='toybox'" && dump spawngroup "name LIKE '$GROUPS_LIKE'" &&
	  dump spawnentry "spawngroupID IN (SELECT id FROM spawngroup WHERE name LIKE '$GROUPS_LIKE')" &&
	  dump spawn2 "zone='toybox'" || return 1
	  echo "DELETE FROM zone_state_spawns WHERE zone_id=916 AND instance_id=0;"
	  echo "COMMIT;"; } > $1
	[ "$(grep -c 'INSERT\|REPLACE' $1)" -ge 5 ] || { echo "  the undo file is not complete"; return 1; }
	echo "  ok: old rows saved ($(stat -c %s $1) bytes)"
}

apply() {
	if [ "$DRY" = 1 ]; then save_rows $D/undo_dry.sql || return 1
	else [ -s $D/undo.sql ] || save_rows $D/undo.sql || return 1; fi
	deploy $D/toybox.map maps/base/toybox.map && deploy $D/toybox.nav maps/nav/toybox.nav &&
	deploy $D/quests/1291012.lua quests/toybox/v0/1291012.lua && deploy $D/quests/1200133.lua quests/toybox/v0/1200133.lua &&
	apply_sql $D/residents.sql && apply_sql $D/spawns.sql && apply_sql $D/zone.sql || return 1
	[ "$DRY" = 1 ] && return 0
	grep -q '^1291012	' $GUARD || { cp $GUARD $GUARD.bak_${STAMP}_whymsy; cat $D/looks.tsv >> $GUARD; }
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "new looks" "$(db_value "SELECT COUNT(*) FROM npc_types WHERE id IN ($NPCS) AND race BETWEEN 10113 AND 10124;")" 13 &&
	expect "spawns" "$(db_value "SELECT COUNT(*) FROM spawn2 WHERE zone='toybox';")" 300 &&
	expect "zone name" "$(db_value "SELECT long_name FROM zone WHERE short_name='toybox' AND version=0;")" Whymsydale &&
	expect "still GM-only" "$(db_value "SELECT min_status FROM zone WHERE short_name='toybox' AND version=0;")" 255 &&
	expect "saved spawns" "$(db_value "SELECT COUNT(*) FROM zone_state_spawns WHERE zone_id=916 AND instance_id=0;")" 0
}

undo() {
	[ -s $D/undo.sql ] && dbq < $D/undo.sql && echo "  old rows restored"
	undeploy maps/base/toybox.map; undeploy maps/nav/toybox.nav; undeploy quests/toybox/v0/1291012.lua; undeploy quests/toybox/v0/1200133.lua
	[ -e $GUARD.bak_${STAMP}_whymsy ] && cp $GUARD.bak_${STAMP}_whymsy $GUARD
	return 0
}
