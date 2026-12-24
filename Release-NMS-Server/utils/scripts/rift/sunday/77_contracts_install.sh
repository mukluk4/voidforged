# Sunday step 77 (12-27): Paradox Hunt + Salvage Run, GM-only test install (utils/scripts/rift/contracts INSTALL.md,
# sections 0, A and B). Paradox Hunt: a group tracks and fights a beast in a private copy (version 64) of Dreadlands,
# Swamp of No Hope, Burning Woods, Eastern Wastes, Firiona Vie or The Overthere. Salvage Run: grab salvage and get
# out of a collapsing South Qeynos or West Freeport (version 65). Both hosted by the Herald of Events (his hunk goes
# in with step 78, only if this step worked).
# What it changes: two SQL files, each one transaction with the package's own clash guard. Paradox: npc_types
# 1210800-1210811, items 985000-985055, spells 44980-44989, title sets 300700-300708, 6 zone rows v64. Salvage:
# npc_types 1210900-1210909, items 985100-985102, spells 44990-44991, title sets 300710-300713, 2 zone rows v65. All
# stock races: no custom looks. A dry run uses the packages' own rehearsal files (same SQL, ends in ROLLBACK).
# Files: vf_contract.lua + paradoxhunt*.lua + hunt_guide.lua + salvage*.lua in both lua_modules folders; the v64
# quest folders of the six hunt zones and the v65 folders of qeynos and freportw (new folders).
# Spells 44980-44991 load at boot (shared memory): verify checks none has a NULL text column (the 12-20 boot crash).
# They are not in the players' spells_us.txt yet: buff/cast names show blank in the GM test; add them to a client
# patch before opening to players. If either SQL fails, both are reverted and every file taken back.
# GM-only as shipped: paradoxhunt_config and salvage_config gm_only = true (gm_min_status 80), enabled = true.
# Hold the Line effect: none on Anguish v60, the Warden, its shop, titles or waves. Both pay Chronal Marks (read from
# laststand_config.reward.currency_id; Paradox ~1000 a full hunt, Salvage ~890 a good run), and a paid finish adds one
# roll to that week's HtL chest via vf_weekly_events (step 72, pcall). Suggestions: retune pay after timing real runs
# (INSTALL.md has the formulas); if events become the main mark source, prices or a weekly cap are an economy call.
RUN_AFTER_FAILURE=1

PH=$D/sql/2026_12_22_01_paradox_hunt
SR=$D/sql/2026_12_22_02_salvage_run
DEPLOYED="" NEWDIRS="" PH_DONE=0 SR_DONE=0

# ---- shared helpers (same block in steps 73, 75, 76, 77) ----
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

SPELL_NULLS='SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44980 AND 44991 AND (name IS NULL OR player_1 IS NULL OR teleport_zone IS NULL OR you_cast IS NULL OR other_casts IS NULL OR cast_on_you IS NULL OR cast_on_other IS NULL OR spell_fades IS NULL);'

rehearse() {  # rehearse <name>: the package's rehearsal file must be the install file without its COMMIT
	have_file $1.sql >/dev/null && have_file ${1}_rehearsal.sql >/dev/null && have_file ${1}_undo.sql >/dev/null ||
		{ echo "  MISSING: $(basename $1) sql"; return 1; }
	cmp -s <(grep -v '^COMMIT;' $1.sql) <(grep -v '^ROLLBACK;' ${1}_rehearsal.sql) &&
		echo "  ok: $(basename $1) sql, install + rehearsal + undo" || { echo "  rehearsal differs from install: $(basename $1)"; return 1; }
}

ready() {
	rehearse $PH && rehearse $SR && have_file $D/deploy.tsv && files_ready || return 1
	# INSTALL step 1 read-only check (the guards re-check inside the transactions)
	expect "npc_types 1210800-19 / 1210900-19 free" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1210800 AND 1210819 OR id BETWEEN 1210900 AND 1210919;')" 0 &&
	expect "items 985000-985102 free" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 985000 AND 985102;')" 0 &&
	expect "spells 44980-44991 free" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44980 AND 44991;')" 0 &&
	expect "title sets 300700-300713 free" "$(db_value 'SELECT COUNT(*) FROM titles WHERE title_set BETWEEN 300700 AND 300713;')" 0 &&
	expect "zone rows v64/v65 free" "$(db_value "SELECT COUNT(*) FROM zone WHERE (version=64 AND short_name IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere')) OR (version=65 AND short_name IN ('qeynos','freportw'));")" 0 &&
	expect "no spawn2 at those versions" "$(db_value "SELECT COUNT(*) FROM spawn2 WHERE (version IN (-1,64) AND zone IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere')) OR (version IN (-1,65) AND zone IN ('qeynos','freportw'));")" 0 &&
	expect "v0 zone rows to copy" "$(db_value "SELECT COUNT(*) FROM zone WHERE version=0 AND short_name IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere','qeynos','freportw');")" 8 &&
	have_file $RT/lua_modules/json.lua && have_file $RT/lua_modules/items.lua && have_file $RT/lua_modules/string_ext.lua &&
	have_file $RT/lua_modules/laststand_config.lua
}

apply() {
	if [ "$DRY" = 1 ]; then
		dbq < ${PH}_rehearsal.sql >/dev/null && echo "  ok: rehearsal $(basename $PH) (rolled back)" || { echo "  REHEARSAL FAILED: $(basename $PH)"; return 1; }
		dbq < ${SR}_rehearsal.sql >/dev/null && echo "  ok: rehearsal $(basename $SR) (rolled back)" || { echo "  REHEARSAL FAILED: $(basename $SR)"; return 1; }
		files_apply
		return
	fi
	sql_tx $PH.sql || return 1
	PH_DONE=1
	sql_tx $SR.sql || return 1
	SR_DONE=1
	files_apply
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "spells 44980-44991: NULL text columns" "$(db_value "$SPELL_NULLS")" 0 &&
	expect "Paradox npc_types" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1210800 AND 1210811;')" 12 &&
	expect "Paradox items" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 985000 AND 985055;')" 56 &&
	expect "Paradox spells" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44980 AND 44989;')" 10 &&
	expect "Paradox titles" "$(db_value 'SELECT COUNT(*) FROM titles WHERE title_set BETWEEN 300700 AND 300708;')" 9 &&
	expect "Paradox zone rows v64" "$(db_value "SELECT COUNT(*) FROM zone WHERE version=64 AND short_name IN ('dreadlands','swampofnohope','burningwood','eastwastes','firiona','overthere');")" 6 &&
	expect "Salvage npc_types" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE id BETWEEN 1210900 AND 1210909;')" 10 &&
	expect "Salvage items" "$(db_value 'SELECT COUNT(*) FROM items WHERE id BETWEEN 985100 AND 985102;')" 3 &&
	expect "Salvage spells" "$(db_value 'SELECT COUNT(*) FROM spells_new WHERE id BETWEEN 44990 AND 44991;')" 2 &&
	expect "Salvage titles" "$(db_value 'SELECT COUNT(*) FROM titles WHERE title_set BETWEEN 300710 AND 300713;')" 4 &&
	expect "Salvage zone rows v65" "$(db_value "SELECT COUNT(*) FROM zone WHERE version=65 AND short_name IN ('qeynos','freportw');")" 2 &&
	expect "npc NULL name/lastname/special_abilities" "$(db_value 'SELECT COUNT(*) FROM npc_types WHERE (id BETWEEN 1210800 AND 1210811 OR id BETWEEN 1210900 AND 1210909) AND (name IS NULL OR lastname IS NULL OR special_abilities IS NULL);')" 0 &&
	files_verify
}

undo() {
	take_back
	if [ "$SR_DONE" = 1 ]; then apply_sql ${SR}_undo.sql; fi
	if [ "$PH_DONE" = 1 ]; then apply_sql ${PH}_undo.sql; fi
	[ "$PH_DONE$SR_DONE" = 00 ] && echo "  SQL was not committed: no revert needed"
	return 0
}
