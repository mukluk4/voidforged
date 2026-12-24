# Chest Day: install for a GM-only test

For whoever runs the server. Drop this folder at `utils/scripts/rift/chest_day/`. `$RT` is the live runtime folder.
Players see no change while `gm_only = true`.

## 1. Before you start

- **Pay is set near Hold the Line's pace, several times the 40 marks a minute of the other Herald events.** See Pay in README.md
  and change `marks_scale` and `marks_max` if you do not want that.
- It needs `json.lua`, `rift_core.lua` and `laststand_config.lua` in lua_modules (all part of your current setup).
- `vf_contract.lua` is an unchanged copy of the one in `contracts/`. Skip it if that is already installed.
- Ids were free in the 12-23 `CUSTOM_REGISTRY.md` and scripts: npc 1211100-1211107, title sets 300720-300721, veeshan
  version 66. The live database was not available to check, so the SQL checks again and stops if one is taken.

## 2. Files

| File | Goes to | md5 |
| --- | --- | --- |
| quests/lua_modules/chestday.lua | $RT/lua_modules/ **and** $RT/quests/lua_modules/ | 8946fa28fb0c0670cd8324d3f5c5705f |
| quests/lua_modules/chestday_config.lua | $RT/lua_modules/ **and** $RT/quests/lua_modules/ | 0479a9a08aba14c88d53e108b1fc7135 |
| quests/lua_modules/chestday_maps.lua | $RT/lua_modules/ **and** $RT/quests/lua_modules/ | 1ac36e4c090636939055da80c5491899 |
| quests/lua_modules/vf_contract.lua | $RT/lua_modules/ **and** $RT/quests/lua_modules/ | b4081bbe3053c967afe87fbeb12bf8ed |
| quests/veeshan/v66/Baby_Mimic.lua | $RT/quests/veeshan/v66/Baby_Mimic.lua | 4493158a596ffede46e8fecc6058eb62 |
| quests/veeshan/v66/Chest_Day_Timer.lua | $RT/quests/veeshan/v66/Chest_Day_Timer.lua | 85d9bb6e212442e2ff5cc0bfb6cff063 |
| quests/veeshan/v66/Lil_Peak.lua | $RT/quests/veeshan/v66/Lil_Peak.lua | 4493158a596ffede46e8fecc6058eb62 |
| quests/veeshan/v66/Ravenous_Mimic.lua | $RT/quests/veeshan/v66/Ravenous_Mimic.lua | 4493158a596ffede46e8fecc6058eb62 |
| quests/veeshan/v66/Skittish_Mimic.lua | $RT/quests/veeshan/v66/Skittish_Mimic.lua | 4493158a596ffede46e8fecc6058eb62 |
| quests/veeshan/v66/Twin_Peaks.lua | $RT/quests/veeshan/v66/Twin_Peaks.lua | 4493158a596ffede46e8fecc6058eb62 |
| quests/veeshan/v66/player.lua | $RT/quests/veeshan/v66/player.lua | a0c63fb51e5fa75deab7fd2b7b940cfc |

**Herald.** Add the three pieces of `herald/herald_chestday.diff` to the live `quests/thevoida/1210100.lua` by hand. The diff
was made against `contracts/herald/1210100.lua` (the version with Paradox Hunt and Salvage Run). On a Herald without those two:
the `pcall` goes with the others at the top, the `cdhub.host(e)` line goes before the Seb lines in `event_say`, and the
`menu_link` pair goes just before `if #links == 0`.

**Weekly chest name (optional).** In `vf_weekly_events.lua`, add `mimic = "Chest Day",` to `W.NAMES`.

## 3. Database

Back up first. Use the `mysql` client, which stops at the first error (do not use `--force`).

1. `sql/2026_12_24_01_chest_day_rehearsal.sql`: does everything and rolls back. It should print 8, 1, 2.
2. `sql/2026_12_24_01_chest_day.sql`: the same, committed.
3. Restart, because zone rows and titles load at start.

`Duplicate entry '1'` means a check failed and nothing was changed: an id is taken or a template NPC is missing.
Afterwards, setting changes only need the config copied to both folders and `#reload quest`. Sizes, looks of the piles and ids
come from the SQL.

## 4. The real mimic model (optional)

Veeshan's Peak does not load the mimic model, so mimics start out as treasure chests that glide around. Clients already
have the model file (`mim_chr.s3d`).

1. Patch out `client/veeshan_chr.txt`. It is the current client file plus one line, `mim,mim_chr`, with the count raised
   from 22 to 23. If yours differs, add the line to yours instead.
2. Set `look = { race = 52, gender = 0 }` in `chestday_config.lua` and `#reload quest`.

Do step 2 only once clients have the file; without it mimics would show as the wrong model.

## 5. GM test

1. Hail the Herald: a GM sees [Chest Day], a player does not.
2. `mimic test xygoz`, then `nexona`, then `druushk`. In each: portals and loot piles sit on the floor, not in walls, and
   mimics reach every pile. Do not click through the Skyfire exit near Xygoz or the teleport pad near Nexona: that ends
   the run.
3. Models: portal (race 329), chests (378), loot piles as boxes (376), and size (`size` in the config).
4. Skittish Mimics keep running when hit, and root or snare holds them. If they are too fast or slow: `runner_speed`.
5. Let a thief go, and catch one: the pile is gone, or comes back.
6. Kill babies until Twin Peaks comes, then take her below half for the Lil Peaks.
7. Die once (back at the entrance, no corpse, no XP loss). Go linkdead at the end (marks wait at the Herald).
8. `#reload quest` mid-run: portals, piles and score come back.
9. `mimic start` for a paid run. Compare the score with the table in README.md, then tune `hp_mult`, `quota_per_portal` and
   `marks_scale`. The target is Hold the Line's pace: about 125 to 150 marks a minute for a good two-player run at record 500.
10. Watch zone load with six portals open: up to 36 mimics at once plus portals and piles.

Open to players: `gm_only = false`, `#reload quest`.

## 6. Known limits

- A character whose expansion progress does not allow Veeshan's Peak is sent to the Bazaar by `global_player.pl`, as in the
  other events that use expansion zones.
- If the zone crashes, the run ends. Players are paid for the score so far when they use `mimic return`.
- Bots and mercenaries are refused (shared contract rule).

## 7. Undo

Run `sql/2026_12_24_01_chest_day_undo.sql`, remove the files above (keep `vf_contract.lua` if Paradox Hunt or Salvage Run
uses it) and the Herald pieces, then restart. To only close it: `enabled = false` and `#reload quest`.
