# Sunday step (12-27): Hold the Line food and drink = what players carry now + 50%, heroics too (user go 2026-12-24).
#  1. Feast of the Line (810012): click buff -> real food, Legends' Blessing (25866) + 50%. Keeps its old 200 HP / 20 mana
#     regen as item regen. Feasts already in bags change too. (Heroic stats can't come from a spell buff.)
#  2. NEW Toast of the Line (810018): real drink, Heroes' Blessing (25865) + 50%.
#  3. The Toast joins the Best Line of the Week chest pool at weight 20, same as the Feast (pool total 100 -> 120).
#  4. The nine weekly chest rewards (810010-810018) each get their own icon; eight of them shared icon 2045.
# Runs after 72_weekly_events and 82_ideas_1224 and adds one line to the live laststand_config.lua, so their edits stay.
# No C++, no client files; publishes patch note lines only (the last one is for the bonuses.cpp fix in the Sat 12-26 build:
# make_note drops it when no newer image exists, i.e. that build failed). Items load from shared memory at boot.
# HtL and rift effect: both work in both. One food + one drink count, so they stack with each other, not with other food/drink.
RUN_AFTER_FAILURE=1

CFG=lua_modules/laststand_config.lua
DEPLOYED=0 SQL_DONE=0
PATCH_LINES=' - Hold the Line: Feast of the Line is now a food, and the new Toast of the Line is a drink. Both are 50% stronger than the Blessing food and drink
 - Hold the Line: weekly chest rewards have their own icons
 - Heroic stats on food and drink now fully count'

make_note() {  # make_note <out dir>: the live manifest with a new version and the note lines
	local old new day built
	built=$(docker image inspect -f '{{.Created}}' voidforged-server:latest)
	if [[ ! $built > 2026-12-25 ]]; then   # the bonuses.cpp fix went into src on 12-24, after that day's build
		echo "  note: image is from $built, without the food fix: its patch line is left out"
		PATCH_LINES=${PATCH_LINES%$'\n'*}
	fi
	rm -rf "$1"; mkdir -p "$1/objects"
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v text="${PATCH_LINES//$'\n'/|}" '
		$1=="version" { print "version", new; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"
			n = split(text, l, "|"); for (i = 1; i <= n; i++) print "message", l[i]
			print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > "$1/manifest.txt"
	[ "$(grep -c 'Toast of the Line is a drink' "$1/manifest.txt")" = 1 ]
}

edit_cfg() {  # edit_cfg <out file>: the live config plus the Toast line after the Feast line; fails unless exactly one spot fits
	python3 - "$RT/$CFG" "$1" <<'PY'
import re, sys
s = open(sys.argv[1], 'rb').read().decode('utf-8')
if '810018' in s: sys.exit('  config already has 810018')
new, n = re.subn(r'(?m)^([ \t]*)(\{ item = 810012, weight = )20(, name = "Feast of the Line" \},[^\r\n]*)(\r?\n)',
    lambda m: m.group(0) + m.group(1) + '{ item = 810018, weight = 20, name = "Toast of the Line" },             -- super stat drink' + m.group(4), s)
if n != 1: sys.exit('  Feast line found %d times, wanted 1' % n)
open(sys.argv[2], 'wb').write(new.encode('utf-8'))
PY
}

ready() {
	have_file $D/change.sql && have_file $D/revert.sql &&
	expect "Feast is still the click version" "$(db_value "SELECT COUNT(*) FROM items WHERE id = 810012 AND itemtype = 21 AND clickeffect = 44860;")" 1 &&
	expect "chest rewards on the shared icon" "$(db_value "SELECT COUNT(*) FROM items WHERE id BETWEEN 810010 AND 810017 AND icon = 2045;")" 8 &&
	expect "item 810018 is free" "$(db_value "SELECT COUNT(*) FROM items WHERE id = 810018;")" 0 &&
	expect "Legends' Blessing as planned" "$(db_value "SELECT CONCAT_WS('/', itemtype, astr, heroic_str, hp, mana, ac, mr, heroic_mr) FROM items WHERE id = 25866;")" "14/35/15/250/150/25/25/15" &&
	expect "Heroes' Blessing as planned" "$(db_value "SELECT CONCAT_WS('/', itemtype, astr, heroic_str, hp, mana, ac, mr, attack, healamt, spelldmg) FROM items WHERE id = 25865;")" "15/35/15/250/250/25/15/15/15/15" &&
	edit_cfg /tmp/toast_config.lua && echo "  ok: chest line fits the live config" &&
	make_note /tmp/toast_note && echo "  ok: patch note builds"
}

apply() {
	[ "$DRY" = 1 ] && { echo "  dry: would change 810012, add 810018, set 9 reward icons and add the chest line"; return 0; }
	edit_cfg /tmp/toast_config.lua || return 1
	apply_sql $D/change.sql || return 1
	SQL_DONE=1
	deploy /tmp/toast_config.lua $CFG || return 1
	DEPLOYED=1
	make_note $D/build/patch && publish_patch $D/build/patch
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "Feast food stats" "$(db_value "SELECT CONCAT_WS('/', itemtype, clickeffect, astr, heroic_str, hp, mana, endur, ac, mr, heroic_mr, regen, manaregen, enduranceregen) FROM items WHERE id = 810012;")" "14/-1/53/23/375/225/225/38/38/23/200/20/8" &&
	expect "Toast drink stats" "$(db_value "SELECT CONCAT_WS('/', itemtype, astr, heroic_str, hp, mana, endur, ac, mr, heroic_mr, svcorruption, attack, healamt, spelldmg, nodrop) FROM items WHERE id = 810018;")" "15/53/23/375/375/375/38/23/23/8/23/23/23/0" &&
	expect "different reward icons" "$(db_value "SELECT COUNT(DISTINCT icon) FROM items WHERE id BETWEEN 810010 AND 810018;")" 9 &&
	expect "Toast in the chest pool" "$(grep -c 'item = 810018, weight = 20' $RT/$CFG)" 1
}

undo() {
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q 'Toast of the Line is a drink' $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
	[ $DEPLOYED = 1 ] && undeploy $CFG
	[ $SQL_DONE = 1 ] && dbq < $D/revert.sql
}
