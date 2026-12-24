# Sunday step (12-27): Nimbus of Ball Lightning, original art and effect by Vonova (user go 12-24, "add this to the
# Wizard nimbus set bonus for T5. Credit Vonova").
#  1. Client patch: spellsnew.edd/.eff with effect 675 (emitters 2577-2580) added at the end, everything before it byte
#     for byte the live files; three new SpellEffects/balllightning_*.dds.
#  2. Wizard tier 5 set nimbus 644 (Nimbus of Frost) -> 675. The staged tier 6/7 gear copies the live tier 5 nimbus.
# The client files must come from the versions they were built on: if anything else changes spellsnew.* first, ready
# fails; rebuild with the package's tools/make_effect.py (it prints the new effect number).
# No C++. Rifts and Hold the Line: look only. Client files are not in git: queue/84_ball_lightning_nimbus.d/pack/.
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Wizards: new look for the full tier 5 set, the Nimbus of Ball Lightning (thanks to Vonova)'
BASE='
spellsnew.edd eea21a350c7012a20bba50be077ad26a
spellsnew.eff 5ee9e0756329adfd1dd906b715303627
'
FILES='
spellsnew.edd 49a931f2d7e678209f7bddbcf500da28
spellsnew.eff b7a47b55282a41b28f51c7d4460071e0
SpellEffects/balllightning_arc.dds cb41d6fa2e9447bfb722f0c315796dd6
SpellEffects/balllightning_halo.dds 0f439427c9d3d2f5ee8ba1baa160e0ba
SpellEffects/balllightning_orb.dds 6f2508e5c7798ece8c5585555faddc8a
'

live_f() { awk -F'\t' -v p="$1" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt; }
wiz5() { db_value 'SELECT nimbus_effect FROM armor_set_nimbus WHERE class_id = 12 AND gear_tier = 5;'; }

ready() {
	local f m
	have_file $D/change.sql && have_file $D/revert.sql || return 1
	while read -r f m; do
		[ -n "$f" ] || continue
		expect "pack $f" "$(md5sum < $D/pack/$f | cut -d' ' -f1)" $m || return 1
	done <<< "$FILES"
	while read -r f m; do
		[ -n "$f" ] || continue
		expect "live $f is the version this was built on" "$(live_f $f)" $m || return 1
	done <<< "$BASE"
	expect "new textures already in the manifest" "$(grep -c 'SpellEffects/balllightning_' $VF/patch/manifest.txt)" 0 &&
	expect "wizard tier 5 nimbus" "$(wiz5)" 644
}

apply() {
	local out=$D/build old new day f m
	rm -rf $out && mkdir -p $out && : > $out/lines
	while read -r f m; do
		[ -n "$f" ] || continue
		mkdir -p $out/objects/${m:0:2} && cp $D/pack/$f $out/objects/${m:0:2}/$m || return 1
		printf 'F\t%s\t%s\t%s\n' $m $(stat -c %s $D/pack/$f) $f >> $out/lines
	done <<< "$FILES"
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" '
		NR==FNR { l[$4]=$0; next }
		$1=="version" { print "version", new; next }
		$1=="F" && ($4 in l) { print l[$4]; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", "CLIENT PATCH REQUIRED: run the patcher before you log in."
			print "message", line; print "message", ""; done=1; next }
		{ print }' $out/lines $VF/patch/manifest.txt > $out/manifest.txt
	grep SpellEffects/ $out/lines >> $out/manifest.txt
	expect "manifest lines changed besides version and notes" "$(diff <(grep -vE $'^(version|message)\t' $VF/patch/manifest.txt | sort) \
		<(grep -vE $'^(version|message)\t' $out/manifest.txt | sort) | grep -c '^[<>]')" 7 || return 1
	[ "$DRY" = 1 ] || echo "$old" > $D/old_version.txt
	publish_patch $out && apply_sql $D/change.sql
}

verify() {
	local f m
	[ "$DRY" = 1 ] && return 0
	while read -r f m; do
		[ -n "$f" ] || continue
		expect "manifest $f" "$(live_f $f)" $m || return 1
	done <<< "$FILES"
	expect "wizard tier 5 nimbus" "$(wiz5)" 675
}

undo() {
	apply_sql $D/revert.sql
	[ -s $D/old_version.txt ] && unpublish_patch "$(cat $D/old_version.txt)"
	return 0
}
