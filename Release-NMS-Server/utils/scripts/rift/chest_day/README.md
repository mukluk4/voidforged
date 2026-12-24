# Chest Day

By Vonova. **Voidforged changes 2026-12-24:** `marks_scale` 0.02 and `marks_max` 400 (the 40 marks a minute event rule; the pay
tables below are for 0.08 / 2,000), the real mimic model, Vonova's credit in the Herald text. Installed by Sunday step 85.

A 10 minute mimic hunt for 1 to 6 players in a private copy of a Veeshan's Peak dragon hoard (Xygoz, Nexona or
Druushk, picked at random). Hosted by the Herald of Events. Pays Chronal Marks. No C++ changes.

**State:** written 2026-12-24 against the 12-23 server files. Tested in a simulator only (`tests/`); it has never run on
a live server. It ships GM-only (`gm_only = true`). Install and first-test steps: `INSTALL.md`.

## How it plays

- A portal opens and mimics pour out: three at once, then one every 5 seconds per open portal.
- **Ravenous Mimics** (1 point) fight. **Skittish Mimics** (2 points) steal. Both leave after 45 seconds, 20 more if hurt.
- **Loot piles:** ten sit around the hoard. A Skittish Mimic runs to one, stops 4 seconds to grab it, turns into a
  **Loot Thief** and bolts. Kill it and the loot goes back. If it gets away, that pile is gone. Each pile still in place
  when time runs out is worth 10 points; one in a thief's hands does not count.
- **Every minute** the points of that minute are checked: 10 per open portal opens another, up to 6. Once all 6 are open,
  meeting the check is worth 10 bonus points instead. Missing it costs nothing.
- **Baby Mimics** (2 points) run too. Killing one has a 50% chance to bring mama, **Twin Peaks** (25 points, always comes
  after two misses). At half health she calls two **Lil Peaks** (3 points each). She leaves after 90 seconds.
- Mimics start at 40% of the group's weakest rift record and climb by 6% of it a minute. Extra players add 35% HP each.
- Dying sends you back to the entrance with full health. Leaving the zone ends your run without pay.
- Pay follows Hold the Line (below), 2,000 marks at most for each player. Titles: Chest Inspector (kill Twin Peaks), Mimic Exterminator (500 points
  with all six portals open). Best solo and group scores are kept. 100 points count as a weekly event finish.

Herald words: `mimic`, `mimic start`, `mimic return`, `mimic records`. GM: `mimic test xygoz|nexona|druushk` (no rewards).

All numbers are in `quests/lua_modules/chestday_config.lua`.

## Pay

Each point is worth `marks_scale` x (1 + tier / 10) marks: Hold the Line's wave formula, at the tier the mimics have at that
moment. So pay follows the group's rift record, and later minutes pay more. Everyone in the group gets the full amount.

`marks_scale = 0.08` was set from one player's log, 50 Hold the Line runs from Dec 19 to 23, starting at tier 200 to 250, with
the daily double bonus taken out:

| Hold the Line | Runs | Marks a minute |
| --- | --- | --- |
| Group, under 45 waves (mostly two players) | 33 | 124 |
| Group, 45 waves or more (mostly bigger groups) | 8 | 194 |
| Group, all | 41 | 149 |
| Raid, runs that banked marks | 4 | 112 |

**This is well above the 40 marks a minute the other Herald events are set to** (the 12-22 event rule). Whoever runs the
server should decide whether that is wanted. `marks_scale = 0.02` and `marks_max = 500` bring it back near 40 to 50.

## Simulated scores

Averages of 12 runs. "Seconds" is the time to kill a first-minute fighter. A run takes about 10.6 minutes with the wait at each
end. These show how the rules scale, not what real characters will do; that has to come from the GM test.

| Rift record | Players | Seconds per kill | Hits at once | Score | Marks each | Marks a minute |
| --- | --- | --- | --- | --- | --- | --- |
| 500 | 1 | 2 | 1 | 179 | 460 | 43 |
| 500 | 1 | 1 | 4 | 508 | 1,451 | 137 |
| 500 | 2 | 2 | 4 | 513 | 1,472 | 139 |
| 500 | 2 | 1 | 8 | 714 | 1,952 | 184 |
| 500 | 4 | 1 | 4 | 841 | 2,000 (cap) | 189 |
| 500 | 6 | 1 | 8 | 911 | 2,000 (cap) | 189 |
| 250 | 2 | 1 | 8 | 716 | 1,078 | 102 |
| 100 | 2 | 1 | 8 | 757 | 492 | 46 |
