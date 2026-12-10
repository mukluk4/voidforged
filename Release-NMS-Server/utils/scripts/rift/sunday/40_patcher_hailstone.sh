# Sunday step: offer VoidPatcher 1.3.0 as the patcher self-update. 1.3.0 adds a Play Hailstone button and a
# "Hailstone folder" link (saved as hailstone= in VoidPatcher.ini; launches hailstone.exe --game-dir <client folder>)
# and a selfupdate=0 ini switch for testing a new patcher. Tested by the user 2026-12-02.
# Install as ~/voidforged/sunday/queue/40_patcher_hailstone.sh with its .d/ (VoidPatcher.exe).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Patcher: new Play Hailstone button (choose your Hailstone folder once)'
PATCH_LINE2=' - Tier 1 armor and jewelry for every class: new item icons'

ready() {
	have_file $D/VoidPatcher.exe &&
	if [ "$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1)" = "$(awk -F'\t' '$1=="patcher"{print $2}' $VF/patch/manifest.txt)" ]; then
		echo "  NOTE: this patcher is already live"; fi
}

apply() {
	local out=$D/build m s old new day
	rm -rf $out && mkdir -p $out
	m=$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1); s=$(stat -c %s $D/VoidPatcher.exe)
	mkdir -p $out/objects/${m:0:2} && cp $D/VoidPatcher.exe $out/objects/${m:0:2}/$m
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v line2="$PATCH_LINE2" -v xf="$D/extra_notes.txt" -v m=$m -v s=$s '
		$1=="version" { print "version", new; next }
		$1=="patcher" { print "patcher", m, s; done_p=1; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", line; print "message", line2; while ((getline xl < xf) > 0) if (xl != "") print "message", xl; print "message", ""; done=1; next }
		{ print }
		END { if (!done_p) print "patcher", m, s }' $VF/patch/manifest.txt > $out/manifest.txt
	publish_patch $out
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "patcher in manifest" "$(awk -F'\t' '$1=="patcher"{print $2}' $VF/patch/manifest.txt)" "$(md5sum < $D/VoidPatcher.exe | cut -d' ' -f1)"
}

undo() {
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "Play Hailstone button" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
