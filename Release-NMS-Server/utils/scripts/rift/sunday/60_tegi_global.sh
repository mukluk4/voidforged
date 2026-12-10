# Sunday step: load the Tegi model (TEG, race 215: rift "Umbrous Toiler") in every zone. Adds "teg,akheva_chr" to
# Resources/GlobalLoad_chr.txt (code,file: only TEG is taken from akheva_chr.s3d, which every client already has).
# Before this the Toiler was a Doug outside the dozen zones whose own _chr files hold TEG. Hailstone reads the same list.
RUN_AFTER_FAILURE=1

PATCH_LINE=' - Fixed rift creatures that showed up with the wrong model'
GL='Resources/GlobalLoad_chr.txt'

gl_md5() { awk -F'\t' -v p="$GL" '$1=="F" && $4==p {print $2}' $VF/patch/manifest.txt; }

ready() {
	local m; m=$(gl_md5)
	[ -n "$m" ] && have_file $VF/patch/objects/${m:0:2}/$m &&
	have_file $VF/patch/objects/$(awk -F'\t' '$1=="F" && $4=="akheva_chr.s3d"{print substr($2,1,2)"/"$2}' $VF/patch/manifest.txt) &&
	if tr -d '\r' < $VF/patch/objects/${m:0:2}/$m | grep -qi '^teg,'; then echo "  NOTE: TEG already in $GL"; fi
}

apply() {
	local out=$D/build m old new day nm ns
	rm -rf $out && mkdir -p $out
	m=$(gl_md5)
	# count line + 1, then the old lines, then the new one (CRLF like the original)
	tr -d '\r' < $VF/patch/objects/${m:0:2}/$m | awk 'NR==1{print $1+1; next} NF{print} END{print "teg,akheva_chr"}' | sed 's/$/\r/' > $out/gl.txt
	nm=$(md5sum < $out/gl.txt | cut -d' ' -f1); ns=$(stat -c %s $out/gl.txt)
	mkdir -p $out/objects/${nm:0:2} && cp $out/gl.txt $out/objects/${nm:0:2}/$nm
	old=$(grep -m1 $'^version\t' $VF/patch/manifest.txt | cut -f2)
	day=$(TZ=America/Chicago date +%Y.%m.%d)
	if [[ $old == $day.* ]]; then new=$day.$(( ${old##*.} + 1 )); else new=$day.1; fi
	awk -F'\t' -v OFS='\t' -v new=$new -v line="$PATCH_LINE" -v p="$GL" -v m=$nm -v s=$ns '
		$1=="version" { print "version", new; next }
		$1=="F" && $4==p { print "F", m, s, p; next }
		$1=="message" && !done && $2 ~ /^Welcome/ {
			print; print "message", "Patch " new ":"; print "message", line; print "message", ""; done=1; next }
		{ print }' $VF/patch/manifest.txt > $out/manifest.txt
	publish_patch $out
}

verify() {
	[ "$DRY" = 1 ] && return 0
	local m; m=$(gl_md5)
	expect "TEG in $GL" "$(tr -d '\r' < $VF/patch/objects/${m:0:2}/$m | grep -ci '^teg,akheva_chr$')" 1
}

undo() {
	local old
	old=$(ls -t $VF/patch/manifest_*.bak 2>/dev/null | head -1)
	[ -n "$old" ] && grep -q "Umbrous Toiler" $VF/patch/manifest.txt && cp "$old" $VF/patch/manifest.txt && echo "  manifest restored from $(basename $old)"
}
