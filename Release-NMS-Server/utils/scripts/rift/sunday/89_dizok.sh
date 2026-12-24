# Sunday step 89 (12-27): The Essence of Di`zok by Xereau and Bonehead, GM-only test install (utils/scripts/rift/dizok,
# user go 12-24). A party hunts nameds in a private Chardok (version 66) for golem parts, then watches the golem fight in
# a private Arena Two (version 66). Hosted by the Herald of Events.
# Pay cut to the 40 marks a minute event rule (user 12-24).
# What it changes: npc_types, spawngroup and spawnentry 1211200-1211299, tint 1211201, zone/spawn2/doors rows of chardok v66
# and arena2 v66 (one transaction, with a clash check first); five modules in both lua_modules folders; quests/chardok/v66
# and quests/arena2/v66; Di`zok's lines in the live Herald (after steps 78 and 85), global_player.pl (InGreaterRift),
# spells/44892.pl and 5824.pl (blocked inside), and its name in vf_weekly_events (step 72).
# GM-only: data bucket dz_mode is unset = "gm". No client patch and no patch note until it opens (then credit both).
# Rifts: none. Hold the Line: none, except that a finished golem counts as a weekly event for the chest once that bonus is on.
RUN_AFTER_FAILURE=1

SQL=$D/sql/2026_12_24_01_dizok
HERALD=quests/thevoida/1210100.lua
PLAYER=quests/global/global_player.pl
DEPLOYED="" NEWDIRS="" SQL_DONE=0

# ---- shared helpers (same block as step 77) ----
sum5() { md5sum < "$1" | cut -d' ' -f1; }
put() {  # put <file> <path under runtime>: lib.sh deploy, making new folders first; remembered for undo
	local dir=$RT/$(dirname "$2") d add=""
	[ -e "$1" ] || { echo "  MISSING: $1"; return 1; }
	if [ ! -d "$dir" ]; then
		d=$dir; while [ ! -d "$d" ]; do add="$add $d"; d=$(dirname "$d"); done
		mkdir -p "$dir" || return 1
		NEWDIRS="$add $NEWDIRS"
	fi
	DEPLOYED="$2 $DEPLOYED"
	deploy "$1" "$2"
}
take_back() {  # undeploy what put deployed (backup back, or a new file removed), then the empty new folders
	local p d
	for p in $DEPLOYED; do undeploy "$p"; done
	for d in $NEWDIRS; do rmdir "$d" 2>/dev/null && echo "  removed empty folder ${d#$RT/}"; done
}
files_ready() {  # deploy.tsv: <file under $D> TAB <path under runtime> TAB <md5>
	local src dst want n=0 bad=0
	while IFS=$'\t' read -r src dst want; do
		[ -n "$src" ] || continue
		if [ ! -e "$D/$src" ]; then echo "  MISSING: $src"; bad=1; continue; fi
		[ "$(sum5 "$D/$src")" = "$want" ] || { echo "  MD5 MISMATCH: $src"; bad=1; }
		if [ -e "$RT/$dst" ] && [ "$(sum5 "$RT/$dst")" != "$want" ]; then echo "  CLASH: $dst is already live with other content"; bad=1; fi
		n=$((n + 1))
	done < $D/deploy.tsv
	[ $bad = 0 ] && echo "  ok: $n files match deploy.tsv, none would overwrite a different live file"
}
files_apply() {
	local src dst want
	if [ "$DRY" = 1 ]; then echo "  would deploy $(grep -c . $D/deploy.tsv) files"; return 0; fi
	while IFS=$'\t' read -r src dst want; do
		[ -n "$src" ] || continue
		put "$D/$src" "$dst" >/dev/null || { echo "  FAILED to deploy $dst"; return 1; }
	done < $D/deploy.tsv
	echo "  deployed $(grep -c . $D/deploy.tsv) files (live copies kept as .bak_${STAMP}_sunday where one existed)"
}
files_verify() {
	local src dst want n=0 bad=0
	while IFS=$'\t' read -r src dst want; do
		[ -n "$src" ] || continue
		[ -e "$RT/$dst" ] && [ "$(sum5 "$RT/$dst")" = "$want" ] || { echo "  WRONG: $dst"; bad=1; }
		n=$((n + 1))
	done < $D/deploy.tsv
	[ $bad = 0 ] && echo "  ok: $n files live with their md5s"
}
sql_tx() {  # sql_tx <file> [guard file]: one transaction; a dry run puts the rows in, then rolls back
	local f=$1 g=$2 rc
	[ -e "$f" ] || { echo "  MISSING: $f"; return 1; }
	{
		echo "START TRANSACTION;"
		[ -n "$g" ] && cat "$g"
		if [ "$DRY" = 1 ]; then grep -viE '^\s*(START TRANSACTION|BEGIN|COMMIT)\s*;\s*$' "$f"; echo "ROLLBACK;"
		else grep -viE '^\s*(START TRANSACTION|BEGIN)\s*;\s*$' "$f"; fi
	} | dbq | sed 's/^/  | /'
	rc=${PIPESTATUS[1]}
	if [ "$rc" != 0 ]; then echo "  SQL FAILED: $(basename "$f") (nothing committed)"; return 1; fi
	if [ "$DRY" = 1 ]; then echo "  ok: dry run $(basename "$f") (rolled back)"; else echo "  applied $(basename "$f") (committed)"; fi
}
# ---- end of shared helpers ----

build_edits() {  # build_edits <out dir>
	local f s
	rm -rf $1 && mkdir -p $1 || return 1
	python3 $D/edit_live.py herald $RT/$HERALD $1/herald.lua && python3 $D/edit_live.py player $RT/$PLAYER $1/player.pl || return 1
	for s in 44892 5824; do python3 $D/edit_live.py $s $RT/quests/global/spells/$s.pl $1/$s.pl || return 1; done
	f=$RT/lua_modules/vf_weekly_events.lua
	if [ ! -e $f ]; then echo "  weekly events not live: name skipped"
	elif ! grep -q '^    dizok ' $f; then python3 $D/edit_live.py weekly $f $1/weekly.lua || return 1; fi
	echo "  ok: Herald, player and spell script edits fit"
}

rows_there() { db_value "SELECT (SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211200 AND 1211299) + (SELECT COUNT(*) FROM spawngroup WHERE id BETWEEN 1211200 AND 1211299) + (SELECT COUNT(*) FROM npc_types_tint WHERE id = 1211201) + (SELECT COUNT(*) FROM zone WHERE short_name IN ('chardok','arena2') AND version = 66) + (SELECT COUNT(*) FROM spawn2 WHERE zone IN ('chardok','arena2') AND version = 66);"; }

ready() {
	local m
	have_file $SQL.sql && have_file ${SQL}_undo.sql && files_ready || return 1
	for m in champion_affixes rift_config arena_config json; do have_file $RT/lua_modules/$m.lua || return 1; done
	expect "rows already in Di\`zok's numbers" "$(rows_there)" 0 &&
	expect "npcs it copies" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id IN (1200000,1200009,1200020,1200050,1220010,1120001240);')" 6 &&
	build_edits /tmp/dizok89
}

apply() {
	local out=$D/build s
	build_edits $out && sql_tx $SQL.sql || return 1
	[ "$DRY" = 1 ] || SQL_DONE=1
	files_apply && put $out/herald.lua $HERALD && put $out/player.pl $PLAYER || return 1
	for s in 44892 5824; do put $out/$s.pl quests/global/spells/$s.pl || return 1; done
	if [ -e $out/weekly.lua ]; then
		put $out/weekly.lua lua_modules/vf_weekly_events.lua && put $out/weekly.lua quests/lua_modules/vf_weekly_events.lua || return 1
	fi
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "npc_types" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211200 AND 1211299;')" 48 &&
	expect "npc NULL text" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211200 AND 1211299 AND (name IS NULL OR lastname IS NULL OR special_abilities IS NULL);')" 0 &&
	expect "zone rows v66" "$(db_value "SELECT COUNT(*) FROM zone WHERE short_name IN ('chardok','arena2') AND version=66;")" 2 &&
	expect_at_least "Chardok spawns" "$(db_value "SELECT COUNT(*) FROM spawn2 WHERE zone='chardok' AND version=66;")" 300 &&
	expect "not open to players" "$(db_value "SELECT COUNT(*) FROM data_buckets WHERE \`key\`='dz_mode' AND value='on';")" 0 &&
	expect "Herald has Di\`zok" "$(grep -c 'dzhub.on_say(npc, client, msg)' $RT/$HERALD)" 1 &&
	expect "InGreaterRift knows it" "$(grep -c 'dz_inst_' $RT/$PLAYER)" 1 &&
	files_verify
}

undo() {
	take_back
	if [ "$SQL_DONE" = 1 ]; then apply_sql ${SQL}_undo.sql; fi
	return 0
}
