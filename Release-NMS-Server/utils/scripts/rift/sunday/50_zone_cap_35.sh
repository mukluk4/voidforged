# Sunday step: launcher 'zone' dynamic zone processes 30 -> 35 (docker-compose + start.sh ports 7001-7035, baked in by the Saturday build). DB only, read by
# eqlaunch when the server starts after the reboot. No patch line (server change).
RUN_AFTER_FAILURE=1

ready() {
	have_file $D/change.sql && have_file $D/revert.sql &&
	expect "zone launcher at 30" "$(db_value "SELECT dynamics FROM launcher WHERE name = 'zone';")" 30
}

apply() {
	apply_sql $D/change.sql
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "zone launcher dynamics" "$(db_value "SELECT dynamics FROM launcher WHERE name = 'zone';")" 35
}

undo() {
	apply_sql $D/revert.sql
}
