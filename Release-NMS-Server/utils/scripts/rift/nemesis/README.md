# Nemesis: rift mobs that kill players can escape with a name and a bounty

When a Greater Rift (Fracture) mob kills a player, there is a 1% chance it escapes with a generated name. It then
turns up in other players' rifts, grows with every kill, and carries a bounty that grows too. Whoever kills it
splits the bounty, and the whole server hears who it had killed along the way. Lua, data buckets and one
`npc_types` row: no C++, no zone rows, no client files. Tested on the local server 2026-12-06: birth, arrival,
growth, the per-rift cap, the tier rule, victims excluded, payout and the GM commands.

## Files

| Here | Live location |
|---|---|
| `lua_modules/nemesis_config.lua` (every number) | `lua_modules/` |
| `lua_modules/nemesis.lua` (records, birth, growth, hosting, payout, list, GM commands) | `lua_modules/` |
| `lua_modules/rift_core.lua` (**modified rift file**: Nemesis hosting, crash resume, saved state) | `lua_modules/` |
| `quests/global/Rift_Anachronism.lua` (**modified rift file**: `event_slay`, the Nemesis body, payout on death) | `quests/global/` |
| `quests/thevoida/459000.lua` (**modified rift file**: Zebuxoruk's [nemeses] list and GM commands) | `quests/thevoida/` |
| `sql/2026_12_06_02_nemesis.sql` (npc 1200026, a copy of the rift Executioner; rerunnable) | apply once |
| `test/sim.lua`, `test/run_sim.py` (offline simulation with a mock server; needs `pip install lupa`) | not deployed |
| `Nemesis_Guide.pdf` (player guide, in the zip) | for players |

The three modified rift files are the server's current copies (2026-12-06) with the Nemesis hooks added; search them
for "nemesis" to see every change. If the live copies changed since, merge those lines in rather than overwriting.

## Install

1. Back up the database.
2. Apply the SQL. Its last line prints `1200026 | Rift_Anachronism | 67`.
3. Copy `lua_modules/` and `quests/` into the live server folder.
4. Restart the server (or `#reload quest` in The Void; rifts that are already open keep the old scripts until they end).

## How it works

- **Birth:** a rift trash or Executioner mob kills a player: 1% chance (one roll per player death, never per mob).
  Not from champion adds or Splitter copies, and not from the Guardian. At most 3 alive at once, one per character
  per day, one per rift. The mob says it escapes and vanishes a moment later (its spawn point refills normally), and the
  server hears "A Nemesis is born: <name> slew <player> in <zone> (Tier N)". Feign death can't trigger it.
- **Names:** "<title> of <first victim>", e.g. "Bane of Bob", "Last Breath of Bob" (18 titles in the config; the victim's
  name is never merged into another word). `victim_names = false` gives generated names like "Vorthak the Hollow". It keeps the champion affixes it had (except Splitter).
- **Hunting other rifts:** when a fresh rift starts, 20% chance it hosts a free Nemesis (one not already in another
  rift) whose bounty was fed no deeper than twice this rift's tier (fed at Tier 400: hunts Tier 200 and up), so a
  deep bounty can't be cashed in at Tier 1. It arrives when the rift's progress reaches a random 30-60%, where the last mob died. Fighting it is optional
  and adds no time. If the rift ends with it alive, it is free again once that instance expires.
- **Strength:** a percent of the same-tier Rift Guardian, scaled to the rift it visits, not the one it was born in:
  HP 80% + 10% per kill, hits 80% + 5% per kill, capped at 10 kills (an Executioner body converted with
  guardian_hp_ratio / guardian_hit_ratio). A new Nemesis (1 kill) is 90% HP / 85% hits; 3 kills 110% / 95%; 10 kills
  180% / 130%. Champion affixes: the ones it was born with, topped up to one more than a normal champion of that tier,
  plus one per 3 kills (max +3).
- **Growth:** each player it kills goes on its victim list. At most 2 kills per rift count for strength and bounty
  (a wipe can't feed it 6), and nothing past 10 counted kills.
- **Bounty:** house-funded. Each counted kill adds 15% of one rift clear at that kill's tier: shards (5 + 2 x tier) and
  platinum (1,000 x tier). Low-tier deaths make small bounties, so feeding it at Tier 1 is worthless.
- **The kill:** the bounty is split evenly between the players in the zone who are **not** on its victim list (their
  alts can collect). If everyone there is a victim, nobody is paid. Nobody outside the zone is ever paid. Server message:
  who killed it, where, the bounty, and its victims (as many names as fit).
- **Fading:** a Nemesis that kills no one for 7 days fades (announced, bounty lost).
- **List:** hail Zebuxoruk, click [nemeses]: every living Nemesis, its kills, bounty and whether it is in a rift now.

Every Nemesis hook in the rift scripts is wrapped so an error in it is logged and skipped: it can never stop a rift.
A zone restored from its saved state (Zone:StateSavingOnShutdown) brings the Nemesis back with it.

State is data buckets only (`nem_index`, `nem_<id>`, `nem_victims_<id>`, `nem_cd_<char>`, `nem_born_<instance>`); the
rift's own `gr_state_<instance>` also records the visit, so a zone crash brings the Nemesis back where it was.

## GM commands (say to Zebuxoruk, account status 80+)

| Say | Does |
|---|---|
| `gm nemesis odds 100` | every player death in a rift creates a Nemesis for the next hour (skips the per-character and per-rift limits; the 3-alive cap still applies). `odds 0` turns it off |
| `gm nemesis birth [tier]` | creates one now (default tier: your deepest clear), with a made-up victim so you can collect its bounty |
| `gm nemesis host` | the next rift anyone opens hosts a free Nemesis, arriving after its first kill |
| `gm nemesis list` | ids, counted kills, affixes, origin, which instance holds it |
| `gm nemesis clear` | removes every Nemesis and the test switches |

## Testing alone (about 15 minutes)

1. Zebuxoruk: `gm nemesis clear`, then `gm nemesis odds 100`.
2. Open a Tier 10 rift, let a mob kill you. Expect the escape message and the server message. Release and return.
3. `gm nemesis host`, open a rift of Tier 5 or higher, kill one mob: the Nemesis arrives. Kill it. **You are its victim, so you get
   nothing** ("everyone here fell to it once"). That checks the victim rule.
4. `gm nemesis birth 10`, `gm nemesis host`, open a rift of Tier 5 or higher, kill one mob, then the Nemesis: you get the whole bounty and
   the server message names "a test victim".
5. `gm nemesis odds 0`, `gm nemesis clear`.

Tuning is `nemesis_config.lua` only, then `#reload quest`.
