# Sunday step (01-03 or later; waits in hold/ until the 12-27 run is over): the patcher stops supplying the EverQuest
# client (user go 2026-12-24). The live list is rewritten by slim_manifest.py: untouched client files become V lines
# (checked, never downloaded), S becomes T, and VoidPatcher 1.6.0 goes out as the self-update in the same patch.
# Runs last, so files published by earlier steps are in the list it rewrites. The objects no longer needed stay on the
# host for now (undo needs them); taking them off is a separate job with its own go:
#   python3 slim_manifest.py orphans ~/voidforged/patch/manifest.txt ~/voidforged/patch/objects
# VoidPatcher.exe and base.tsv are not in git (md5s in files.md5). Hold the Line effect: none.
RUN_AFTER_FAILURE=1
NOT_BEFORE=2027-01-03

ready() {
	local today; today=$(TZ=America/Chicago date +%F)
	if [[ $today < $NOT_BEFORE ]]; then
		[ "$DRY" = 1 ] || { echo "  TOO EARLY: not before $NOT_BEFORE"; return 1; }
		echo "  (dry run: the real run refuses before $NOT_BEFORE)"
	fi
	(cd $D && md5sum -c --quiet files.md5) || { echo "  files do not match files.md5"; return 1; }
	expect "list is already slim (V or T lines)" "$(grep -cE $'^[VT]\t' $VF/patch/manifest.txt)" 0 &&
	expect_at_least "client files in base.tsv" "$(wc -l < $D/base.tsv)" 16000
}

apply() {
	local out=$D/build live=$VF/patch/manifest.txt old new day m
	rm -rf $out && mkdir -p $out
	old=$(grep -m1 $'^version\t' $live | cut -f2)
	echo "$old" > $D/old_version.txt
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	python3 $D/slim_manifest.py slim $live $D/base.tsv $out/slim.txt --patcher $D/VoidPatcher.exe || return 1
	awk -F'\t' -v OFS='\t' -v new=$new '
		$1=="version" { print "version", new; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"
			print "message", " - New patcher version. It updates Voidforged files and checks your own EverQuest client"
			print "message", ""; done=1; next }
		{ print }' $out/slim.txt > $out/manifest.txt
	check_slim $live $out/manifest.txt || return 1
	m=$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1)
	mkdir -p $out/objects/${m:0:2} && cp $D/VoidPatcher.exe $out/objects/${m:0:2}/$m
	publish_patch $out
}

# Nothing may be lost: the same files are listed as before, and only untouched client files stopped shipping
check_slim() {
	local a=$1 b=$2 n
	expect "files listed before and after" "$(grep -E $'^[FV]\t' $b | cut -f2- | sort | md5sum)" "$(grep $'^F\t' $a | cut -f2- | sort | md5sum)" &&
	expect "Hailstone, delete lines" "$(grep -E $'^[HLD]\t' $b | md5sum)" "$(grep -E $'^[HLD]\t' $a | md5sum)" &&
	expect "S lines left" "$(grep -c $'^S\t' $b)" 0 &&
	expect "move-aside rules" "$(grep $'^T\t' $b | cut -f2 | md5sum)" "$(grep $'^S\t' $a | cut -f2 | md5sum)" &&
	expect "eqgame.exe is checked, not shipped" "$(grep -cE $'^V\t.*\teqgame\\.exe$' $b)" 1 &&
	expect "patcher line" "$(grep $'^patcher\t' $b | cut -f2)" "$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1)" &&
	expect_at_least "files only checked" "$(grep -c $'^V\t' $b)" 16000 || return 1
	n=$(grep -E $'^[FHLI]\t' $b | awk -F'\t' '{s+=$3} END {print int(s/1048576)}')
	expect_at_least "room under 500 MB shipped (now $n MB)" $((500 - n)) 1
}

verify() {
	[ "$DRY" = 1 ] && return 0
	check_slim $VF/patch/manifest_$(cat $D/old_version.txt).bak $VF/patch/manifest.txt
}

undo() {
	[ -s $D/old_version.txt ] || return 0
	unpublish_patch "$(cat $D/old_version.txt)"
}
