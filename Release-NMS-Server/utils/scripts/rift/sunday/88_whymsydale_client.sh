# Sunday step (12-27, after 87_whymsydale): client files for Whymsydale, zone 916 toybox (candy version; user go 2026-12-24:
# "push the zone as long as it's GM only"). toybox.eqg + toybox.zon, the same build as 87's maps/base/toybox.map. Scenery
# is CC BY (credited in voidforged-creatures-credits.txt, step 86) plus our own candy canes and gumdrops.
# Not published unless 87 went in and the zone is still GM-only (min_status 255). Zone files are not in git (md5s in
# files.md5). Hold the Line effect: none (client files only).
RUN_AFTER_FAILURE=1

PATCH_LINE=' - New zone files (Hailstone players; nothing to do yet)'

ready() {
	have_file $D/files.md5 || return 1
	(cd $D/files && md5sum -c --quiet ../files.md5) || { echo "  files/ does not match files.md5"; return 1; }
	expect "zone 916 is toybox and GM-only" "$(db_value "SELECT COUNT(*) FROM zone WHERE zoneidnumber=916 AND short_name='toybox' AND version=0 AND min_status=255;")" 1 || return 1
	if [ "$DRY" = 1 ] && [ -e $SUNDAY/queue/87_whymsydale.sh ]; then
		echo "  ok: the new layout comes from 87_whymsydale (queued; dry run)"
	else
		expect "87's new layout is in" "$(db_value "SELECT COUNT(*) FROM zone WHERE zoneidnumber=916 AND long_name='Whymsydale';")" 1 || return 1
	fi
	expect "zone files not yet in the manifest" "$(grep -cE $'^F\t[0-9a-f]+\t[0-9]+\ttoybox\\.(eqg|zon)$' $VF/patch/manifest.txt)" 0 &&
	echo "  ok: $(ls $D/files | wc -l) files, $(du -sh $D/files | cut -f1)"
}

apply() {
	local out=$D/build f m s old new day
	rm -rf $out && mkdir -p $out
	: > $D/flines.txt
	for f in $D/files/*; do
		m=$(md5sum < "$f" | cut -d' ' -f1); s=$(stat -c %s "$f")
		mkdir -p $out/objects/${m:0:2} && cp "$f" $out/objects/${m:0:2}/$m
		printf 'F\t%s\t%s\t%s\n' "$m" "$s" "$(basename "$f")" >> $D/flines.txt
	done
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	echo "$old" > $D/old_version.txt
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v ff="$D/flines.txt" '
		BEGIN { while ((getline fl < ff) > 0) { split(fl, a, "\t"); ship[a[4]] = fl } }
		$1=="version" { print "version", new; next }
		$1=="F" && ($4 in ship) { next }   # rerun: drop any older line for the same file
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", line; print "message", ""; done=1; next }
		{ print }
		END { for (p in ship) print ship[p] }' $VF/patch/manifest.txt > $out/manifest.txt
	publish_patch $out
}

verify() {
	[ "$DRY" = 1 ] && return 0
	local f m n=0
	for f in $D/files/*; do
		m=$(md5sum < "$f" | cut -d' ' -f1)
		awk -F'\t' -v m=$m -v p="$(basename "$f")" '$1=="F" && $2==m && $4==p {found=1} END {exit !found}' $VF/patch/manifest.txt \
			|| { echo "  NOT IN MANIFEST: $(basename "$f")"; return 1; }
		[ -e $VF/patch/objects/${m:0:2}/$m ] || { echo "  OBJECT MISSING: $(basename "$f")"; return 1; }
		n=$((n + 1))
	done
	echo "  ok: $n files in the manifest with their objects"
}

undo() {
	[ -s $D/old_version.txt ] || return 0
	unpublish_patch "$(cat $D/old_version.txt)"
}
