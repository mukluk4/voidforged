# Last Stand: endless wave survival

A wave-survival mode in a private copy of Anguish, started from a Warden in The Void. Waves scale like
Greater Rifts (it reuses `rift_core.apply_tier_scaling` and the rift NPC types), start at half the party's
weakest rift record, and climb every wave. Every 10th wave a champion banks each player's pot of Chronal
Shards and platinum. Records per bracket (solo, group, raid) rank by highest tier cleared. Lua and SQL only:
no C++ changes, no client files.

Player-facing rules: `Last_Stand_Guide.pdf` (shipped alongside this folder).

## Files

| Here | Live location |
|---|---|
| `lua_modules/laststand_config.lua` (every number: zone, spots, tiers, wave sizes, rewards, rules) | `lua_modules/` |
| `lua_modules/laststand_core.lua` (run state, waves, pots, records, anti-kite rules) | `lua_modules/` |
| `quests/global/Last_Stand_Controller.lua` (invisible controller: boots the run, 1 s tick) | `quests/global/` |
| `quests/thevoida/1210000.lua` (the Warden: begin, return, abandon, records, how it works) | `quests/thevoida/` |
| `quests/thevoida/player.lua` (after dying in a stand: wake beside the Warden, see the result) | `quests/thevoida/` |
| `quests/anguish/v60/player.lua` (death in the stand instance only) | `quests/anguish/v60/` |
| `sql/2026_12_05_01_laststand.sql` (npc types, zone row, spawns; rerunnable) | apply once |
| `patches/global_player.pl.patch` (lets players into the stand without the OoW progression flag) | apply to `quests/global/global_player.pl` |

## Install

1. Back up the database.
2. Apply `sql/2026_12_05_01_laststand.sql`. The last statement prints a check row: expect `8, 1, 1, 1`. A 0
   means a source row it copies from is missing (see Dependencies).
3. Apply `patches/global_player.pl.patch` (one line in `InGreaterRift`). Without it, a player without the
   Omens of War progression flag is sent to the Bazaar on entering the stand, like a rift would without
   its own exemption.
4. Copy `lua_modules/` and `quests/` into the live runtime folder.
5. Restart the server (the new zone row is read at world start).
6. In The Void: the Warden of the Line stands at 257.51, -195.95, -62.03 (move it in the SQL's `spawn2` row if
   you want it elsewhere; also update `hub` in the config, where players who die are placed).

After that, tuning is config only: edit `laststand_config.lua`, then `#reload quest`.

## IDs and buckets

- npc_types `1210000-1210099` (in use: 1210000 Warden, 1210001 controller, 1210010 champion,
  1210020-1210024 raiders). spawngroups `1210000-1210001`.
- Zone row: `anguish` **instance version 60**. Rifts use version 1 and the raid portal version 50; 60 keeps
  clear of both (`raid_portal.lua` hooks every version-50 NPC).
- Data buckets, all prefixed `ls_`: `ls_run_<inst>`, `ls_state_<inst>`, `ls_active_<char>`,
  `ls_best_<bracket>`, `ls_deepest_<bracket>_<char>`, `ls_daily_<char>`, `ls_home_<char>`, `ls_last_<char>`,
  `ls_last_at_<char>`. The first two expire with the instance (4 h), daily after 24 h, home after 1 h.
- Reads the rift's `gr_deepest_<char>` (start tier) and pays alternate currency 2 (Chronal Shards).

## Dependencies

- Lua modules: `rift_core`, `rift_config`, `rift_appearances` (scaling and looks), `string_ext` (`findi`),
  and `items` (returns anything handed to the Warden).
- The SQL copies npc_types `1200000` (rift controller), `1200001` (Rift Guardian), `1200020-1200024` (rift
  archetypes) and `1200050` (Chronal Artificer), and the zone row `anguish` version 1 (the rift copy).
- The copies are renamed, so the rift's name-bound scripts (`Rift_Guardian.lua`, `Rift_Anachronism.lua`,
  champion affixes) do **not** run on them. Last Stand mobs are scaled rift archetypes without rift mechanics.

## How a stand runs

1. The Warden (`begin`): solo, or the group/raid leader. Party = the leader plus members in The Void within
   `party_range` (150) of the Warden; members who already have a stand going stay behind. It creates the
   instance (4 h), writes `ls_run_<inst>` = `bracket|players|start tier`, assigns and moves everyone.
2. The controller spawns with the instance, reads `ls_run`, and ticks every second: 15 s prep, waves, 8 s
   breaks. Wave mobs spawn at the gate and are put on every living player's hate list.
3. A wave is cleared when every mob of it is dead. Each player alive at that moment adds the wave's reward
   (at its tier) to **their own** pot. Every 10th wave is a champion with a half-size escort; clearing it pays
   every living player their pot (x2 for the rest of the stand in which they first bank in 24 h).
4. Progress (cleared wave, pots, paid, bonus, record) is saved to `ls_state_<inst>` after every cleared wave.
   A `#reload quest` or zone crash resumes it: the wave in progress restarts.
5. Dying puts a player out of the stand (no corpses to rez here, and `return` is refused). The stand ends 5 s
   after nobody is left alive inside, or 2 minutes before the instance expires. The end writes each player's
   result to `ls_last_<char>`, shows it, and announces a new bracket record server-wide (once per stand).

## Anti-exploit rules (all in the config)

- **Leash:** a band of 150 units around the start-to-gate line. Outside it: a warning, then 5% max HP a second
  after 3 s, then a teleport back at 6 s. Time outside only resets after 5 s back inside.
- **Blink:** a mob that makes no progress toward its target for 8 s appears beside it.
- **Enrage:** a wave alive after 90 s (champion waves 180 s) hits 10% harder every 15 s, later spawns included.
- **See invisible**, and idle mobs are re-aggroed every 5 s.
- **Per-player pots:** leaving and coming back never collects waves someone else cleared.
- **Leader-only begin, range check,** and a stand can't be started over a member's running stand.

## Things to know

- **Kill side effects:** wave mobs give normal kill XP, slayer credit and `global_npc.pl` global drops, like
  rift mobs. If you don't want XP or global drops from them, set `exp_mod` / drop rules on 1210010-1210024.
- **Weak-character start:** the start tier follows the weakest member, so a main with a fresh alt starts at
  tier 10 and climbs +2 a wave. That's slow money: about 2.7 h to reach tier 475, paying less per hour than
  rifts at the main's level. It never helps the records (they count tier cleared, not waves).
- **Daily bonus is per character,** like the rest of the progression here.
- **`#reload quest_timer_reset`** clears the controller's timer and stalls running stands. A plain
  `#reload quest` (or a repop) is fine.
- Tested locally on the NMS release built from this repo (2026-11-25), solo, with a GM character.
  Groups and raids were not tested live.

## Hold the Line additions (2026-12-06)
- SQL order: `sql/2026_12_05_01_laststand.sql`, then `sql/2026_12_06_01_htl_spells.sql` (spells 44850-44863, generated
  by `spells/gen_htl_spells.py` from `spells/htl_spells.json`), then `sql/2026_12_06_02_htl_vendor.sql` (Warden shop).
- Client: the same 14 spells must be in players' spells_us.txt (Sunday patch):
  `python spells/gen_htl_spells.py <reference client>/spells_us.txt`.
- Lua: `lua_modules/htl_call.lua` and `quests/global/items/810020.lua, 810025.lua, 810026.lua` go with the rest.
- C++ (box build): `#reroll` (zone/gm_commands/reroll.cpp) and Client:AddTributePoints for the Lua.

## GM-only switch (2026-12-10)
- Data bucket `htl_mode`: anything but `on` (including unset, the default after install) = GM ONLY. Only accounts
  with status >= 100 can use the Warden or be taken into a stand; everyone else hears "The line is not yet drawn".
- GMs say to the Warden: `htl status`, `htl open` (everyone), `htl gm` (back to GM only).
- So the SQL + Lua can be installed live for testing; open it only after a client patch carries spells 44850-44863.
