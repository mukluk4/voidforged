# Sunday step: clear The Void's saved spawn state so the reordered tier vendors (2026-11-30 spawn2 change)
# come up in their new spots. DB only, no patch line (vendor moves are a server change).
RUN_AFTER_FAILURE=1

ready() {
	have_file $D/change.sql
}

apply() {
	apply_sql $D/change.sql
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "thevoida saved spawns" "$(db_value "SELECT COUNT(*) FROM zone_state_spawns WHERE zone_id = (SELECT zoneidnumber FROM zone WHERE short_name = 'thevoida' LIMIT 1);")" 0
}

undo() {
	echo "  nothing to undo (saved state is rebuilt by the zone)"
}
