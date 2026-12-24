# Sunday step 85 (12-27): Chest Day by Vonova, GM-only test install (utils/scripts/rift/chest_day, user go 12-24).
# A 10 minute mimic hunt for 1-6 players in a private copy (version 66) of a Veeshan's Peak hoard, hosted by the Herald of
# Events. Pay cut to the 40 marks a minute event rule (user 12-24): marks_scale 0.02, marks_max 400.
# What it changes: npc_types 1211100-1211107 (stock races), title sets 300720-300721, zone row veeshan v66 (one
# transaction with its own clash guard); four modules in both lua_modules folders (vf_contract.lua is step 77's copy);
# quests/veeshan/v66/; Chest Day's lines in the live Herald (after step 78) and its name in vf_weekly_events (step 72);
# client patch: veeshan_chr.txt plus the mimic model line.
# GM-only: gm_only = true. Rifts: none. Hold the Line: none, except that a finish of 100+ points counts as a weekly
# event for the chest once that bonus is on.
RUN_AFTER_FAILURE=1

SQL=$D/sql/2026_12_24_01_chest_day
HERALD=quests/thevoida/1210100.lua
CHR_BEFORE=527fb7e1273386fd443a7125f717ccf1
PATCH_LINES=' - Chronal Ascent Charm (levitation) on the Hold the Line vendor now costs 5,000 Chronal Marks
 - Creature model fix for Veeshan'"'"'s Peak'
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

live_f() { awk -F'\t' -v p="$1" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt; }

build_edits() {  # build_edits <out dir>
	local f
	rm -rf $1 && mkdir -p $1 || return 1
	python3 $D/edit_live.py herald $RT/$HERALD $1/herald.lua || return 1
	python3 $D/edit_live.py chr $VF/patch/objects/${CHR_BEFORE:0:2}/$CHR_BEFORE $1/veeshan_chr.txt || return 1
	f=$RT/lua_modules/vf_weekly_events.lua
	if [ ! -e $f ]; then echo "  weekly events not live: name skipped"
	elif ! grep -q '^    mimic ' $f; then python3 $D/edit_live.py weekly $f $1/weekly.lua || return 1; fi
	echo "  ok: Herald and client file edits fit"
}

ready() {
	cmp -s <(grep -v '^COMMIT;' $SQL.sql) <(grep -v '^ROLLBACK;' ${SQL}_rehearsal.sql) || { echo "  rehearsal differs from install"; return 1; }
	have_file ${SQL}_undo.sql && files_ready && have_file $RT/lua_modules/json.lua && have_file $RT/lua_modules/rift_core.lua &&
	have_file $RT/lua_modules/laststand_config.lua &&
	expect "live veeshan_chr.txt" "$(live_f veeshan_chr.txt)" $CHR_BEFORE &&
	expect_at_least "mimic model in the patch" "$(grep -c $'\tmim_chr.s3d$' $VF/patch/manifest.txt)" 1 &&
	build_edits /tmp/chestday85
}

apply() {
	local out=$D/build m s old new day
	build_edits $out || return 1
	if [ "$DRY" = 1 ]; then
		dbq < ${SQL}_rehearsal.sql >/dev/null && echo "  ok: rehearsal (rolled back)" || { echo "  REHEARSAL FAILED"; return 1; }
	else
		sql_tx $SQL.sql || return 1
		SQL_DONE=1
	fi
	files_apply && put $out/herald.lua $HERALD || return 1
	if [ -e $out/weekly.lua ]; then
		put $out/weekly.lua lua_modules/vf_weekly_events.lua && put $out/weekly.lua quests/lua_modules/vf_weekly_events.lua || return 1
	fi
	m=$(sum5 $out/veeshan_chr.txt) s=$(stat -c %s $out/veeshan_chr.txt)
	mkdir -p $out/patch/objects/${m:0:2} && cp $out/veeshan_chr.txt $out/patch/objects/${m:0:2}/$m || return 1
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v m=$m -v s=$s -v text="${PATCH_LINES//$'\n'/|}" '
		$1=="version" { print "version", new; next }
		$1=="F" && $4=="veeshan_chr.txt" { print "F", m, s, $4; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", "CLIENT PATCH REQUIRED: run the patcher before you log in."
			n = split(text, l, "|"); for (i = 1; i <= n; i++) print "message", l[i]
			print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > $out/patch/manifest.txt
	expect "manifest lines changed besides version and notes" "$(diff <(grep -vE $'^(version|message)\t' $VF/patch/manifest.txt) \
		<(grep -vE $'^(version|message)\t' $out/patch/manifest.txt) | grep -c '^[<>]')" 2 || return 1
	[ "$DRY" = 1 ] || echo "$old" > $D/old_version.txt
	publish_patch $out/patch
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "npc_types" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211100 AND 1211107;')" 8 &&
	expect "npc NULL text" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1211100 AND 1211107 AND (name IS NULL OR lastname IS NULL OR special_abilities IS NULL);')" 0 &&
	expect "titles" "$(db_value 'SELECT COUNT(*) FROM titles WHERE title_set BETWEEN 300720 AND 300721;')" 2 &&
	expect "zone row v66" "$(db_value "SELECT COUNT(*) FROM zone WHERE short_name='veeshan' AND version=66;")" 1 &&
	expect "GM-only" "$(grep -c 'gm_only = true' $RT/lua_modules/chestday_config.lua)" 1 &&
	expect "Herald has Chest Day" "$(grep -c 'cdhub.host(e)' $RT/$HERALD)" 1 &&
	expect "manifest veeshan_chr.txt" "$(live_f veeshan_chr.txt)" "$(sum5 $D/build/veeshan_chr.txt)" &&
	files_verify
}

undo() {
	take_back
	if [ "$SQL_DONE" = 1 ]; then apply_sql ${SQL}_undo.sql; fi
	[ -s $D/old_version.txt ] && unpublish_patch "$(cat $D/old_version.txt)"
	return 0
}
