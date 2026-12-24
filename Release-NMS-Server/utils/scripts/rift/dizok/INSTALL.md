# The Essence of Di`zok: install and GM guide

Event by Xereau and Bonehead.
Installed by Sunday step 89 (12-27, GM-only). Pay cut from the submitted numbers to the event rule of about 40 marks a minute. Built and tested on a local copy of live (`cdac2cf9`, 2026-12-24). Off for players until a GM opens it.
Checked again against live `a62abf72`: no id clashes, no engine change needed, no client patch needed.
Needs these scripts, all already on live: `champion_affixes`, `rift_config`, `arena_config` (Pit Fights), `json`, and the Herald of Events (npc 1210100).

## Install
1. Copy `lua_modules/dizok_*.lua` to `lua_modules/`, and `quests/chardok/v66/` and `quests/arena2/v66/` to `quests/` (new folders, nothing is overwritten).
2. Add our lines to four live files with `patches/edit_live.py <kind> <live file> <new file>`, then put the new file in place of the live one.
   It finds its place by text, and stops without writing if the file doesn't fit or already has the lines. Keep a copy of each original.
   | kind | live file | what it adds |
   |---|---|---|
   | `herald` | `quests/thevoida/1210100.lua` | the Herald's menu entry. Fits before or after the Contracts and Chest Day steps |
   | `player` | `quests/global/global_player.pl` | `InGreaterRift` also accepts our copies (`dz_inst_<instance>`) |
   | `44892` | `quests/global/spells/44892.pl` | blocked in Chardok and Arena Two version 66 |
   | `5824` | `quests/global/spells/5824.pl` | the same |
3. Run the pre-check in the head of `sql/2026_12_24_01_dizok.sql` (four zeros), then the file. It ends with a count: 48 npcs, 2 zones, 329 spawns, 2 controllers.
4. Restart the server (new zone rows and npcs).
5. Add to `CUSTOM_REGISTRY.md`: npc_types and spawngroups 1211200-1211299; `chardok` v66 and `arena2` v66; data buckets `dz_*`.

6. Optional: add `dizok = "The Essence of Di`zok"` to `NAMES` in `vf_weekly_events.lua` (without it the Warden shows "dizok").
   A party that leaves Chardok with a finished golem counts as an event finish: +1 prize roll in the weekly Hold the Line chest.
   To switch that off, take the `mark_finish` line out of `dz.leave_with_golem` in `dizok_core.lua`.

First check after installing: a GM hails the Herald and sees the event, a player does not; the other events are still in the menu.

Undo: `sql/2026_12_24_01_dizok_undo.sql`, remove the Lua files, put the four originals back, restart. Marks still owed to players (`dz_claim_*`) are kept.

## Opening it
Say to the Herald: `dizok gm mode on` (everyone), `gm` (default: a GM starts it), `off`.
Also `dizok gm unlock` (your lockout), `dizok gm unlock <name>`, `dizok gm unlock all` (everyone beside the Herald) and `dizok gm close <run>`.

## GM commands in a run (say them anywhere in the copy)
Chardok: `dz status`, `list`, `test`, `hunt [dps] [hp]` (skips the strength test), `goto <#|target>`, `kill <#|target>`, `essence N`,
`kills N`, `parts`, `clock <min>`, `win`, `lose`, `fair`, `pay off|on`, `leave`, `close`.
Arena: `dz status`, `time`, `skip`, `win`, `lose`, `boss <key>`, `pay off|on`.
Log: `logs/dizok.log` (starts, strength, kills, pay, result).

## Tuning
Every number is in `lua_modules/dizok_config.lua`. `#reload quest` in the zone applies it.
- `cfg.cap = { dps, hp }`: the strongest party the event scales up to. **Starting guess; set it from real tier 500 parses.**
- `cfg.fight`: seconds per trash mob and per named, and growth per kill. `cfg.odds`: win chance by Essence. `cfg.pay`: marks.

## Tests
Offline: `python test/run.py` (needs lupa): 467 checks. It builds the Herald from `../contracts/herald` with `edit_live.py`
(`HERALD=<file>` tests another one). Passed in a copy of live `8e7f660b` with the caravan, contracts and heist Heralds, and with the
contracts Herald after Chest Day's step. The SQL was installed, installed again and undone on a copy of the database: the undo left all seven tables as before.
In game, local server, 2026-12-24: solo runs, a group of six and an 18-player raid (scripted members), with wins and a loss watched to the end.
Really fought: 14 nameds in one run with up to 11 on one (invulnerable) character, and the first named or two of the others; the rest used `dz kill`.
Also checked: strength test, parts, pay, bounty, lockout, running out of time, death and return, joining the arena late, a new run while the
old arena is still open, and crashes in the middle of the hunt and of the bout (both carried on where they were).
Not tested: real players, so fight length, difficulty and the tier 500 cap; 25 Essence without GM commands.

## An engine problem to know about (not only this event)
`for x in eq.get_entity_list():GetNPCList().entries do` can crash the zone. The loop keeps raw pointers into the list and nothing holds the
list, so Lua's garbage collector can free it half way (`libs/luabind/luabind/iterator_policy.hpp`, `zone/lua_entity_list.cpp`).
It crashed our Chardok copy with 330 mobs. This event copies the list first (`entries()` in `dizok_core.lua`).
The same pattern is in other scripts, among them Rift_Ember, Rift_Pylon, chestday, seb_core, laststand_core, exodus_core, and
`hated_players` in `champion_affixes.lua` (with a hate list). Keeping the list in a local variable for the whole loop avoids it.

Mobs spawned with `eq.spawn2` have no guard point and stay where a fight ended. This event calls `SaveGuardSpot`.
