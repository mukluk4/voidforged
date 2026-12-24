# Sunday step (12-27): resist cap base 500 -> 1500 (user go 2026-12-22, "500 -> 1500").
# The C++ (rule Character:ResistCapBase, default 500, used by Client::GetMaxResist) is in the Wed 12-23 / Sat 12-26
# image. This sets the rule to 1500 on ruleset 1. Heroic resist and cap bonuses still add on top; +5/level above 65.
# HtL effect: HtL waves use rift spell penetration, so players resist their spells up to ~tier 300 instead of ~140.
# Undo deletes the row, so the cap falls back to the code default (500).
RUN_AFTER_FAILURE=1

ready() {
	image_has ResistCapBase &&
	expect "rule not set yet" "$(db_value "SELECT COUNT(*) FROM rule_values WHERE ruleset_id = 1 AND rule_name = 'Character:ResistCapBase' AND rule_value = '1500';")" 0
}

apply() {
	[ "$DRY" = 1 ] && { echo "  dry: would set Character:ResistCapBase = 1500"; return 0; }
	dbq "REPLACE INTO rule_values (ruleset_id, rule_name, rule_value, notes) VALUES (1, 'Character:ResistCapBase', '1500', 'NMS 12-22: resist cap base before heroic resist (was 500)');" || return 1
}

verify() {
	[ "$DRY" = 1 ] && return 0
	expect "resist cap rule" "$(db_value "SELECT rule_value FROM rule_values WHERE ruleset_id = 1 AND rule_name = 'Character:ResistCapBase';")" 1500
}

undo() {
	dbq "DELETE FROM rule_values WHERE ruleset_id = 1 AND rule_name = 'Character:ResistCapBase';"
}
