# Duel of Echoes

Open to players for public testing since 2026-12-25. The Herald of Events offers it in The Void. The design document remains unchanged.

## Player rules

Enter solo at level 65 or higher. Leave groups and raids, dismiss mercenaries and keep the same level, classes, worn gear, augments and spell gems. Your pet and existing buffs can come along. Changing the snapshot voids the entire attempt. Bots, mercenaries and other players detected inside invalidate the attempt.

The 10-second countdown leads into a 180-second fight. A win restores HP, mana and endurance, clears detrimental effects and starts a 30-second rest. Each new Echo gains 10% compounded strength. AC, ATK and resists gain half the increase. Winning round 10 completes the run. Death, timeout or leaving ends the streak. A simultaneous death loses by default. Feigning does not pause the clock. Link-dead characters have 60 seconds to reconnect while combat continues if their entity remains present.

Chronal Marks are granted at the end: a flat **50 for every round won**, 50 for a new overall best, and streak bonuses at 5 and 10 rounds. There is no weekly cap. GM and void attempts pay nothing and stay off the boards. There is a 60-second account cooldown. A disconnected player can collect a pending finish by speaking to the Herald.

The board shows overall, alphabetical class combo and current week. Wins rank first, then total seconds in won rounds, then earliest run start. Each list holds one best per character. Personal records persist independently of the top ten.

## Staging checklist

1. Reserve three contiguous NPC IDs starting at entry.keeper_npc_id in `quests/lua_modules/duel_echoes_config.lua`. The order is Keeper_of_Echoes, Mirror_Warden, Duel_Echo. Confirm that Arena version 63 is free and inherits no parse dummies, static spawns, PvP hazards or incompatible scripts. The versioned handlers are under `quests/arena/v63`.
2. Review `luajit content.lua --preview` and then `luajit content.lua` with the reserved range. Both emit SQL ending in ROLLBACK. Check the cloned zone, spawn guard and NPC rows against a disposable database, stopping on errors. Verify zero XP, loot, faction and task credit for killing an Echo. Place exactly one Keeper in static thevoida. It is the single writer of board records.
3. Merge the quests tree into staging with the existing json and laststand_config modules. Review the stock arena map at (-25,-210,-7.5) and (25,-210,-7.5), boundary checks, Keeper placement, pet AI and instance shutdown. Set enabled and verified only in a controlled test environment. Neither switch has been enabled here.
4. Use expendable characters to test lethal melee, spells, DoTs, simultaneous kills, a disconnected death, gate, camp and reconnect. The player death handler restores HP and returns 1 before the normal NMS death path. **Verify no corpse, XP loss or stray hate in game before public access.** Test gear and gem changes during countdown, combat and rest. Confirm no GM payout, exactly one ordinary payout and no duplicate claim after zoning.
5. Validate melee and caster builds, spell targeting and mana use, copied buff duration, crowd control, Echo Bolt, pet ownership, name and armor. Check instance version dispatch, timer continuity and data-bucket propagation across world processes. The lock expires after five minutes without a heartbeat. A restarted zone invalidates an existing attempt. Retain a database audit trail for interrupted payments. Record and claim updates span separate bucket writes.

## Combat fidelity

The Echo uses CloneAppearance, a ghost tint, buffed player pools and defenses, weapon damage and delay, double attack and dual wield skills. The Lua model approximates damage, extra swings and per-hit procs. It cannot reproduce the full player combat engine. The NPC uses spell stand-ins for eligible disciplines, pet summons, procs and equipped clicks. AAs require a reviewed list in aa_spells with ability ID, rank, effect spell and reuse seconds. That list is empty. No automatic AA discovery or guarantee of exact shared cooldowns, charge use, permanent pet fidelity or universal instant-kill immunity is included.

The AI prioritizes an emergency heal, a pet and missing buffs, then control, DoTs and damage. It mirrors beneficial gains and shortens repeated roots and mezzes. Echo Bolt uses direct damage. Validate player-only spells and custom effects before enabling them. Use spells.blocked_ids and blocked_items for exclusions. The alternative group, consumable restriction, season, title and buff-stripping modes remain design options. The supported mode is solo with buffs, own pet and consumables allowed.

## Fight log

Every measured sample, round, finish, voided run and Echo script error is one JSON line in `/data/logs/duel.log` (config `stats.log_path`). `python duel_watch.py < duel.log` prints a summary by class combination and what looks off; `-f` follows the log live. A player who loses a round is told what hurt them (config `stats.feedback`).

## Offline tests and reports

Run `luajit tests/run.lua` with an optional server lua_modules path and `python3.14 -B tests/report_test.py`. The Lua suite uses simulated EQ entities and the server JSON module.

Finished attempts are in de_run_<uid> and round samples in de_round_<uid>_<round> global data buckets. No additional database table is required. Records include damage split by melee, spell and pet, damage received, elapsed time, scale, starting Echo HP and net resource use. Healing, overheal and interrupted casts need additional server telemetry. Retain or archive historical buckets according to server storage policy.

Export the following query as raw tab-separated text without headers, then run `python3.14 -B report.py duel.tsv parse_dummy.log`. The CSV compares level 65 attempts with tier 500 dummy samples lasting at least five minutes. Rows are grouped by class combination and round. Mean best uses each character once per combo. GM, void and unfinished runs are excluded.

```sql
SELECT `key`, value FROM data_buckets
WHERE `key` REGEXP '^de_(run|round)_';
```
