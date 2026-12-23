# Sunday step (12-27): Ryzom people textures for Hailstone players. User report 12-22: Nomis Merclao (npc 1230989,
# Silan Breach) had dark hair with red/yellow/green speckles, and a black, speckled chest and bracer.
# Cause (zonekit): Pillow resizes RGBA images premultiplied by alpha. Ryzom keeps a tint/shine MASK in alpha (mostly
# 0-30, never see-through), and our M2 materials are opaque (Hailstone ignores alpha), so every resize of a masked
# texture blackened the colour where the mask is 0 and sprinkled bright texels where it is 1-5. It happened twice:
# texture -> 512 atlas tile (ryzom_auto._tile) and atlas -> 1024 BLP (ryzom_m2.blp_bytes). Both now resize colour and
# mask apart; fully opaque textures keep the old path (byte-identical). The 12-15 black helmet and 12-20 dark faces
# were the same bug (worked around then by forcing alpha to 255).
#
# Replaces ONE H line: archives/patch-voidforged-peoplefaces.MPQ (added by 49_people_faces the same Sunday) with a
# rebuilt copy: the same 13 files (12 homin textures redone, Karavan Envoy's .m2/.skin/.blp byte-identical) plus the
# two Fyros Rangers' textures (15 files). Every homin .m2/.skin is unchanged; patch-voidforged-people.MPQ, tables, race
# list, credits, other archives, patcher, F/I/S/D lines untouched. Built with zonekit make_override_archive.py
# against 46's people archive (22647e10...). Must run after 49_people_faces. Hold the Line effect: none.
# Install as ~/voidforged/sunday/queue/69_people_textures.sh with 69_people_textures.d/ (pack/ = ships).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Creature texture fix'
F=archives/patch-voidforged-peoplefaces.MPQ
SHIPPED=5ff05450691de0c44b95d821cab59d3f   # 49_people_faces' archive (published earlier the same run)
FIXED=44eab59e4bda1a8447aa44ed1acd1ab9   # 15 files, 4,492,285 bytes
PEOPLE=archives/patch-voidforged-people.MPQ
PEOPLE_MD5=22647e102830c85e0e639e926acc4bf7

live_h() { awk -F'\t' -v p="$1" '$1=="H" && $4==p {print $2}' $VF/patch/manifest.txt; }
md5() { md5sum < "$1" | cut -d' ' -f1; }

ready() {
	local live
	have_file $D/pack/$F || return 1
	[ "$(md5 $D/pack/$F)" = $FIXED ] || { echo "  pack archive is not the checked build"; return 1; }
	[ "$(live_h $PEOPLE)" = $PEOPLE_MD5 ] || { echo "  live $PEOPLE is not 46's: the fix was built against 46's"; return 1; }
	live=$(live_h $F)
	[ "$live" = $SHIPPED ] || [ "$live" = $FIXED ] || { echo "  live $F is '$live', not 49_people_faces' ($SHIPPED): run 49 first"; return 1; }
}

apply() {
	local out=$D/build old new day m2 s2
	rm -rf $out && mkdir -p $out
	m2=$(md5 $D/pack/$F); s2=$(stat -c %s $D/pack/$F)
	mkdir -p $out/objects/${m2:0:2} && cp $D/pack/$F $out/objects/${m2:0:2}/$m2
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2); echo "$old" > $D/old_version.txt
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v f="$F" -v m="$m2" -v s="$s2" '
		$1=="version" { print "version", new; next }
		$1=="H" && $4==f { print "H", m, s, f; next }
		$1=="message" && !done && $2 ~ /^Welcome/ { print; print "message", "Patch " new ":"; print "message", line; print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > $out/manifest.txt
	# only our H line may differ
	diff <(grep -vE $'^(version|message)\t' $VF/patch/manifest.txt | grep -v "	$F\$") <(grep -vE $'^(version|message)\t' $out/manifest.txt | grep -v "	$F\$") >/dev/null || { echo "  manifest changed beyond $F"; return 1; }
	[ "$(grep -c "	$F\$" $out/manifest.txt)" = 1 ] || { echo "  expected exactly one H line for $F"; return 1; }
	publish_patch $out || return 1
	[ "$DRY" = 1 ] || [ -e $VF/patch/objects/${m2:0:2}/$m2 ] || { echo "  MISSING object for $F"; return 1; }
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "H $F" "$(live_h $F)" $FIXED || return 1
	expect "H $PEOPLE unchanged" "$(live_h $PEOPLE)" $PEOPLE_MD5
}

undo() {
	[ -s $D/old_version.txt ] || return 0
	unpublish_patch "$(cat $D/old_version.txt)" && expect "H $F back" "$(live_h $F)" $SHIPPED
}
