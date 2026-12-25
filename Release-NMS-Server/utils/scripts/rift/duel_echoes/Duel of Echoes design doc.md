# Duel of Echoes: design doc

Dec 12, 2026 · @Eric

## Overview and goals

Duel of Echoes is a solo combat event where you fight an Echo: a copy of your own character, built from your class mix, your gear, your memorized spells and your buffs. Each win makes the next Echo 10% stronger, and your best streak goes on a board.

Implementation notes in this doc are proposals. Eric's server repo hasn't been read for this draft, so server checks are in a build-time checklist at the end.

**Goals**

- Test a class combo against itself: the fight is only as good as your build, your spells and how you play them.
- Give a repeatable solo challenge with a clear score (best streak) and no gear inflation.
- Produce fight data under pressure that sits next to the parse dummy numbers.
- Make the board readable by class combo, so players can compare combos fairly.

**Non-goals**

- No reward that outpaces Hold the Line: it pays the same tokens, with caps so it can't be farmed faster.
- No group mode in the first version. It can come later as a config switch.

**A run, start to finish**

1. Talk to the Keeper of Echoes and enter your private arena.
2. The server takes a snapshot of your character and builds the Echo from it.
3. Round 1 starts after a short countdown. Kill the Echo before the round timer ends.
4. On a win, you are fully restored, rest briefly, and the next Echo spawns 10% stronger.
5. The run ends when you die, time out, leave or log out. Your streak is the number of rounds you won.

## Entry and the arena instance

Each run gets its own private arena instance, entered through one NPC, the Keeper of Echoes. Nobody else can zone in, so no outside help reaches the fight.

**The Keeper of Echoes (proposal)**

- Stands in The Void (thevoida), near the Warden of the Line who runs Hold the Line.
- Says the rules, shows your best streak and the top of the board, and offers "enter" and "board" as say links.
- Checks entry rules before sending you in: level 65 or higher (the level The Void needs), not in a group (or the group is ignored), no active run, 60 second cooldown since your last run passed.

**The arena**

- A small, enclosed space with no other NPCs, so line of sight and pulling tricks don't matter.
- Proposed build: a spare instance version of an existing small zone, the same pattern Hold the Line uses with its Anguish instance. The classic arena zone is one candidate.
- One instance per player, created on entry and closed when the run ends or after an idle timeout.
- Death here costs no experience and leaves no corpse (needs a server check).

**What you bring in**

- Your buffs come in with you, whoever cast them. The Echo copies every buff on you, so outside buffs help both sides equally.
- Your own pet can come in. Mercenaries are dismissed and other players' pets can't enter.
- Consumables (potions, clickies) are allowed by default and can be switched off in config.

**Round timing**

- 10 second countdown, then the round starts.
- 3 minute round timer by default. If it runs out, the round counts as a loss.
- 30 seconds of rest between rounds.

## How the Echo is built

The Echo is a complete duplicate of you: your class mix, gear, memorized spells, disciplines, AAs, procs, clickies and buffs. Gear, spells and level come from a snapshot taken when you enter, and buffs are copied fresh at the start of every round. Changing gear, memorized spells or level mid-run voids the run (see Anti-exploit).

| Part | What the Echo copies | How it is built (proposal) |
| --- | --- | --- |
| Classes | Your full class mix | Read your classes from wherever the multiclass system stores them. The Echo uses every class's spells and melee style. |
| Level | Your level | Set to your level at entry. |
| Hit points | Your max HP, gear and buffs | Your max HP at round start, buffs included, times `hp_mult` (default 1.0), times the round scale. |
| Mana and endurance | Your pools | Copied from your max mana and endurance at round start. The Echo spends them like you do. |
| Melee | Your weapons | Min and max hit and attack delay worked out from your primary and secondary weapon damage, delay and skill. Dual wield and double attack if your class mix has them. |
| Defense | Your AC and resists, buffs included | Your AC, ATK and the five resists copied from your computed stats at round start. |
| Buffs | Every buff on you | At each round start, each buff on you is put on the Echo with the same remaining duration. Buffs you gain mid-round are mirrored too. |
| Spells | Your memorized spells | The spells in your gems when you enter (below). |
| Disciplines and AAs | Your disciplines and activated AAs | Used on their real reuse timers. Passive AAs are already in your computed stats. |
| Procs and clickies | Your weapon procs and item clicks | Copied from your equipped items, at your proc rate and the clicks' real recast. |
| Pet | Your pet, if you have one | If your class mix can summon a pet, the Echo summons its own copy of your best pet spell at round start. |
| Look | You | Same race, gender, face, hair and beard, with your weapon and armor models and tints, plus a pale ghost tint so it's easy to tell apart. |
| Name | Your name | "Echo of Name", so combat text stays readable. |

**Spells: your memorized bar**

The Echo uses exactly the spells you have memorized when you enter, so your spell bar is part of the test. A few spells are never used even when memorized: gate, evacuate, resurrect, charm, and any spell on the blocked list (`spells.blocked_ids`).

- Mez and fear are used if you have them memorized. A switch turns each one off (`spells.allow_mez`, `spells.allow_fear`).
- A self buff is cast at round start only if the Echo didn't already copy it from you.
- `spells.source = "book"` switches to picking up to 8 spells from your whole book by role, if memorized spells turn out too narrow.

**Disciplines, AAs, procs and clickies**

- Disciplines and activated AAs are used on their real reuse timers (see How the Echo fights).
- Weapon procs fire at your weapon's proc rate.
- Click effects on your equipped items are used on their real recast, for example a click heal or a damage click.
- Each has its own switch in config, in case one turns out too hard to copy onto an NPC.

## How the Echo fights

The Echo runs a scripted priority list, checked every 1.5 seconds, so it plays your combo with sensible choices instead of casting at random. Proposal: a Lua timer drives the casts, rather than a database spell list, because the spell set is different for every player.

**Priority list (proposal, first match wins)**

1. Round start: use burn disciplines and offensive AAs if you have them, and summon the pet.
2. Below 40% HP: heal itself, or use a defensive discipline, AA or click if it has one.
3. You aren't slowed or debuffed yet and it has one: slow or debuff you.
4. Has a DoT that isn't on you: apply it.
5. Has a snare and you are out of melee range: snare you.
6. Has a nuke or damage click off cooldown and the mana: use it.
7. Otherwise: melee if your combo melees (procs fire as you would), or wait for the next cast.

**Rules the Echo follows**

- Spells use their real cast time and recast timer, plus a global delay between casts (`ai.cast_gap_ms`).
- It can't chain cast. A reaction delay (`ai.reaction_ms`, default 600 ms) keeps it from interrupting you the instant you start a cast.
- Casters keep spell range. Melee combos close to melee range.
- It never flees, never gates and never leaves the arena.
- If you are out of its reach for 6 seconds (root and kite, or out of line of sight), it casts an Echo Bolt, a plain unresistable bolt tuned to round damage. This keeps kiting from being a guaranteed win (`ai.out_of_reach_bolt`).

**What works on the Echo**

- Slows, snares, stuns, debuffs and DoTs work normally, with resist checks against its copied resists.
- Mez and root work with diminishing time: each one lasts half as long as the last in the same round.
- Charm, fear and instant-kill effects don't work.

## Winning and losing

You win a round by killing the Echo before the round timer ends; anything else ends the run. Your pet's damage counts toward the kill.

| What happens | Result |
| --- | --- |
| Echo dies before the timer | Round won, streak +1, next round |
| You die | Run ends. No experience loss, no corpse, you wake at the arena entrance. |
| Round timer runs out | Run ends, counted as a loss |
| You and the Echo die in the same tick | Counted as a loss (`rules.tie_is_win` can flip this) |
| You feign death | The Echo waits. The round timer keeps running. |
| You gate, evacuate or zone out | Run ends, counted as a forfeit |
| You go link dead | The Echo keeps fighting. If you aren't back within 60 seconds, the run ends. |
| You camp or log out | Run ends |
| Your gear, level or memorized spells changed since entry | Run ends and is marked void (not on the board) |

**Between rounds**

- HP, mana and endurance are fully restored, and harmful effects on you are removed.
- Your own buffs stay on you. A round's restore doesn't refresh their duration.
- A config switch (`rules.restore_between_rounds = false`) turns on an attrition mode where nothing is restored, for a harder board later.

## Scaling and streaks

Each win makes the next Echo 10% stronger, and the 10% compounds (1.10 to the power of wins), so streaks end in a readable range instead of running for an hour. Additive scaling (+10% of the base each win) is one config switch away (`scale.mode`).

| Round | Wins so far | Additive scale | Compounding scale |
| --- | --- | --- | --- |
| 1 | 0 | 1.00x | 1.00x |
| 5 | 4 | 1.40x | 1.46x |
| 10 | 9 | 1.90x | 2.36x |
| 20 | 19 | 2.90x | 6.12x |
| 30 | 29 | 3.90x | 15.86x |

**What the scale applies to (proposal)**

- Full scale: HP, melee damage, spell damage and spell healing.
- Half scale (`scale.defense_rate = 0.5`): AC, ATK and resists. Full-scale resists would make spells stop landing after a few rounds, which ends streaks for casters for the wrong reason.
- Mana and endurance scale with HP, so a stronger Echo doesn't run dry sooner.
- Not scaled: cast speed, attack speed, run speed and level.
- Proposed build: spell damage and healing through the NPC's spell and heal scale stats, melee through min and max hit.

**Streak rules**

- Your streak is the number of rounds won in one run. It ends with the run.
- Your best streak is kept per character and per class combo.
- Ties on the board are broken by total fight time for that streak (faster ranks higher), then by the earlier date.
- A safety cap stops a run at round 100 (`scale.max_rounds`), which also guards against a bug that makes the Echo too weak.

## Leaderboard

The board ranks best streaks, overall and per class combo, so a strong combo doesn't bury everyone else. Each character shows once per board, with its best run.

| Board | What it ranks | Resets |
| --- | --- | --- |
| Overall | Best streak of every character | Never (or per season) |
| By class combo | Best streak within one combo, for example Cleric / Monk / Wizard | Never (or per season) |
| Weekly | Best streak set this week | Every Monday (time set in config) |

**Class combo key**

- Your classes are sorted in the standard class order and joined, so Wizard / Cleric and Cleric / Wizard are the same combo.
- A single-class character has a one-class combo and shows on its own board.

**What each board line shows**

Rank, character name, class combo, level, best streak, total fight time for that streak, the HP the Echo was built from, and the date. The HP number gives context, since a run in better gear builds a stronger Echo too.

**Where it lives (proposal)**

- One row per finished run in a new table, `duel_echo_runs`: character id, name, class combo key, level, snapshot HP, streak, total fight time, result (loss, timeout, forfeit, void), round stats for the parse tie-in, and date.
- Your personal best is also kept in a data bucket, so the Keeper can show it without a table query.
- The Keeper's "board" say link opens a popup with the top 10 overall, the top 10 for your combo and your own best.
- Void runs and runs by GM accounts are stored but never ranked.

## Pairing with the parse dummy data

The parse dummy shows what a combo does with nobody hitting back; the duel shows what it does under pressure. Saving the duel's numbers per round, by class combo, lets the two sit side by side. How the parse dummy stores its data isn't known yet, so the shape below is a proposal to match once it's checked.

**Recorded each round (proposal)**

- Your damage per second to the Echo, split into melee, spells and pet.
- Damage per second you took.
- Healing you did, and how much of it was overhealing.
- Time to kill, mana and endurance used, and casts interrupted.
- The round's scale and the Echo's HP.

**What the pairing gives**

- A combo report: dummy DPS next to duel DPS at round 1, and how far duel DPS falls as the rounds climb. A big drop points to a combo that parses well but can't hold up when it's hit.
- A balance check across combos: average best streak per combo, next to that combo's dummy DPS, shows combos that are over or under tuned.
- If the parse dummy saves to its own table, the duel's round rows can use the same column names and the same combo key, so one query can join them.

The build-time checklist covers what's needed from the parse dummy to finish this part.

## Rewards

Duel of Echoes pays the same tokens Hold the Line pays. The token item and the amounts are config values, since the Hold the Line code hasn't been read for this draft; the numbers below are placeholders to show the shape.

| Earned by | Hold the Line tokens (placeholder) | Once or repeat |
| --- | --- | --- |
| Each round won | 1 token | Every round, up to the weekly cap |
| Streak 5 in a run | 5 bonus tokens | Every run that reaches it |
| Streak 10 in a run | 10 bonus tokens | Every run that reaches it |
| Streak 20 in a run | 20 bonus tokens | Every run that reaches it |
| New personal best streak | 10 bonus tokens | Each time you beat your best |

- Tokens are handed out when the run ends, so a run that is voided pays nothing.
- A weekly cap per character (`rewards.weekly_token_cap`) keeps it from out-earning Hold the Line. The cap should match Hold the Line's earn rate once that is checked.
- Titles for milestones are an optional extra, off by default (`rewards.titles_enabled`).

## Anti-exploit notes

The biggest risk is entering weak so the Echo is built weak, then getting stronger mid-run. The snapshot lock below closes that, and the rest keeps the fight one person against their copy.

| Exploit | Guard (proposal) |
| --- | --- |
| Enter in weak gear, swap to strong gear after the snapshot | Equipped items are fingerprinted at entry and checked at every round start. Any change voids the run. |
| Memorize different spells or level up mid-run | Memorized spells and level are part of the fingerprint. |
| Drop buffs before a round, then put them back on mid-fight | Buffs you gain mid-round are mirrored onto the Echo within one AI tick. |
| Group buffs from outside | The Echo copies them too, so they help both sides. Nobody else can zone in, so no heals reach you mid-fight. |
| Another player's pet or a mercenary | Only your own pet enters. Mercenaries are dismissed. |
| Root and kite, or hide behind a wall | Small enclosed arena and the Echo Bolt after 6 seconds out of reach. |
| Charm or fear the Echo | The Echo is immune. |
| Chain mez or root | Diminishing time in the same round. |
| Run several characters at once from one account | One active run per account (`rules.one_run_per_account`). |
| Link dead on purpose to stall the timer | The timer keeps running and the Echo keeps fighting. |
| Farm tokens faster than Hold the Line | Weekly token cap, a 60 second cooldown between runs, and no tokens for void runs. |
| GM tools during a run | GM runs are never ranked and pay no tokens. |
| A build bug makes the Echo too weak | Safety cap at round 100 and a log line when an Echo dies faster than `alerts.min_kill_s` in round 1. |

## Configuration

Every number and switch in this doc lives in one proposed module, `lua_modules/duel_echoes_config.lua`, so the event can be tuned without touching the scripts. The values below are the proposed defaults; zone names and NPC ids are placeholders.

```lua
-- lua_modules/duel_echoes_config.lua (proposal)
return {
  enabled = true,

  entry = {
    keeper_npc_id   = 0,          -- placeholder: Keeper of Echoes
    hub_zone        = "thevoida", -- near the Warden of the Line
    arena_zone      = "",         -- open: which zone becomes the arena
    arena_version   = 0,          -- placeholder instance version
    min_level       = 65,         -- The Void's own entry level
    allow_grouped   = false,      -- false: must be ungrouped to enter
    cooldown_s      = 60,         -- wait between runs
    idle_close_s    = 300,        -- close an empty instance after this
    strip_others_buffs = false,   -- the Echo copies them, so they stay
    allow_own_pet   = true,
    allow_consumables = true,
  },

  rounds = {
    countdown_s = 10,
    timer_s     = 180,
    rest_s      = 30,
  },

  rules = {
    restore_between_rounds = true,  -- false = attrition mode
    tie_is_win          = false,
    ld_grace_s          = 60,
    one_run_per_account = true,
    rank_gm_runs        = false,
  },

  echo = {
    name_format  = "Echo of %s",
    hp_mult      = 1.0,    -- times your max HP, buffs included
    dmg_mult     = 1.0,    -- times damage from your weapons
    ghost_tint   = true,
    copy_pet     = true,
    copy_buffs   = true,   -- every buff on you at round start
    mirror_new_buffs = true, -- buffs you gain mid-round
    use_discs    = true,
    use_aas      = true,
    use_procs    = true,
    use_clickies = true,
  },

  spells = {
    source      = "gems",  -- "gems" (memorized) or "book"
    max_spells  = 8,       -- only used with "book"
    roles       = { "dd", "dot", "heal", "slow", "snare", "stun", "selfbuff", "pet" },
    allow_mez   = true,
    allow_fear  = true,
    blocked_ids = {},      -- spell ids never used, plus gate/evac/rez/charm
  },

  ai = {
    tick_ms        = 1500,
    cast_gap_ms    = 1000,
    reaction_ms    = 600,
    heal_below_pct = 40,
    out_of_reach_bolt = true,
    out_of_reach_s = 6,
    cc_diminish    = 0.5,  -- each mez or root lasts this much of the last
  },

  scale = {
    mode         = "compound",  -- "compound" or "additive"
    per_win      = 0.10,
    defense_rate = 0.5,         -- AC, ATK, resists scale at half
    max_rounds   = 100,
  },

  board = {
    top_n          = 10,
    weekly_reset   = "monday 00:00",
    season_reset   = false,
    tiebreak       = "fight_time",
  },

  rewards = {
    token_item_id    = 0,   -- placeholder: the Hold the Line token
    per_round_won    = 1,
    streak_bonus     = { [5] = 5, [10] = 10, [20] = 20 },
    new_best_bonus   = 10,
    weekly_token_cap = 0,   -- 0 = no cap; match Hold the Line's rate
    titles_enabled   = false,
    titles = {
      { streak = 1,  title = "Echo-Tested" },
      { streak = 5,  title = "Mirror Breaker" },
      { streak = 10, title = "Self-Made" },
      { streak = 20, title = "Beyond the Echo" },
    },
  },

  stats = {
    record_rounds = true,  -- per-round rows for the parse tie-in
  },

  alerts = {
    min_kill_s = 10,  -- log a warning if round 1 ends faster than this
  },
}
```

## Open questions

Eric settled eight design choices on Dec 12. Four are still open. Server checks are in the build-time checklist below.

**Settled (Dec 12)**

- The 10% per win compounds (round 10 is 2.36x).
- The Echo uses your memorized spells.
- The Echo is a complete duplicate: buffs and disciplines, and with them AAs, weapon procs and clickies.
- Full restore between rounds.
- The Keeper of Echoes stands in The Void (thevoida), near the Warden of the Line.
- Rewards are the same tokens Hold the Line pays.
- Minimum level is 65, the level The Void needs.
- 60 second cooldown between runs.

**Still open**

1. Which boards: overall, per class combo and weekly as proposed, or also per level band or by season? (To be decided later.)
2. Which zone becomes the private arena? The Keeper is in The Void, so an instance of a small zone nearby, or a spare instance version like Hold the Line's, are both candidates.
3. Should the Echo use mez and fear when you have them memorized? This draft says yes, as part of a complete duplicate.
4. How many tokens per round and per streak bonus, and what weekly cap, so the rate matches Hold the Line?

## Build-time checklist

These server checks get done when coding starts, against the real repo.

- [ ] How the multiclass system stores a character's classes, and how a Lua script reads them.
- [ ] Whether NPCs can cast every player spell the Echo might use. Some player-only spells may fail on NPCs.
- [ ] Which stats `ModifyNPCStat` accepts in this build (HP, min and max hit, attack delay, AC, ATK, resists, spell and heal scale).
- [ ] How to set the Echo's look to match the player: race, gender, face, hair, beard and each armor and weapon slot with tints.
- [ ] How to make death in the arena cost no experience and leave no corpse.
- [ ] Whether the Hold the Line instance pattern can be reused for a private arena per player.
- [ ] What the parse dummy records, where it stores it, and its combo key, so the round rows can match it.
- [ ] Whether the board fits in data buckets alone or needs the new `duel_echo_runs` table.
- [ ] How to put a player's buffs on an NPC with the same remaining duration, and mirror new ones mid-round.
- [ ] Whether an NPC can use player disciplines, AAs, weapon procs and item clicks directly, or each needs a spell-cast stand-in.
- [ ] The Hold the Line token item id and its earn rate, for the reward config.
