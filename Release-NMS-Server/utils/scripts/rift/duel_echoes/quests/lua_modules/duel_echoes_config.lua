-- lua_modules/duel_echoes_config.lua (staging)
local cfg = {
  enabled = true,   -- live 12-20 for GMs, open to players for public testing 12-25
  -- gm_only = true: only status gm_min_status+ may enter. gm_min_status is also the status that counts as GM
  -- (GM runs are unranked and unpaid). Players here can sit at status 1, so never use Admin() > 0.
  gm_only = false,
  gm_min_status = 80,

  entry = {
    keeper_npc_id   = 1210400,    -- id base (no Keeper NPC: Herald_of_Events hosts); +1 Mirror_Warden, +2 Duel_Echo
    hub_zone        = "thevoida", -- near the Warden of the Line
    arena_zone      = "arena",         -- provisional private map
    arena_version   = 63,          -- placeholder instance version
    min_level       = 65,         -- The Void's own entry level
    allow_grouped   = false,      -- false: must be ungrouped to enter
    cooldown_s      = 60,         -- wait between runs
    idle_close_s    = 300,        -- close an empty instance after this
    strip_others_buffs = false,   -- the Echo copies them, so they stay
    allow_own_pet   = true,
    allow_consumables = true,
  },

  -- VF 12-20 (user): Seb's Captain Cuddles takes the player's measure before round 1. D = the player's damage per
  -- second on him (window seconds from the first hit, split in bins, middle two averaged; pets count). Round N's
  -- Echo HP = D x first_round_s x the round scale (1.1^(N-1)). After every win the round's own rate raises D when it
  -- beats D by more than ratchet_share (at most max_step x per round), so holding back on Cuddles doesn't pay.
  -- No hit in no_hit_s: the run is void and you are sent back (user 12-25). A rate under floor_dps -> floor_dps. enabled = false: old model (hp_mult x your max HP).
  sample = {
    enabled = true,
    npc = 1210104,           -- Captain Cuddles (Toybox teddy), the Seb sample NPC
    window = 20, bins = 4,
    floor_dps = 5000,
    no_hit_s = 60,
    first_round_s = 30,      -- round 1's Echo dies in about this many seconds at your measured rate
    ratchet_share = 1.1, max_step = 2,
    hp_share = 1.0,          -- 12-21: round 1 HP = 100% of the Cuddles parse x first_round_s (0.4 was too low once invuln/resists were fixed)
  },

  -- VF 12-20 (user): Seb's damage model. Every Echo hit that LANDS on you costs a share of your own max HP (rolled
  -- in the band, percent) times the round scale: melee, spell (direct), dot (per tick). Misses, dodges, blocks and
  -- fully absorbed hits stay avoided. No single hit takes more than ceiling percent. The Echo's own min/max hit are
  -- set from the melee band so its swings land with weight. enabled = false: the old weapon-copy damage.
  hits = {
    enabled = true,
    melee = { 6, 10 },   -- 12-20 doubled from 3-5 (265 incoming DPS at round 4)
    spell = { 12, 18 },
    dot   = { 2, 4 },
    ceiling = 40,
    accuracy    = 1000,  -- Echo melee accuracy bonus (12-20 test: every swing was avoided)
    strikethrough = 1000, -- heroic strikethrough: strips your heroic DEX/AGI avoidance bonus vs its swings
    min_attacks = 3,     -- at least this many swings per round
    max_delay   = 20,    -- swing at least every 2.0 s (tenths of a second)
    crit_chance = 0.2,   -- 12-20 mirror crits: share of the Echo's own strikes that land at crit_mult size
    crit_mult   = 2,
    -- 12-20 mirror burst: the Echo copies your burst (berserker Frenzy, rogue Backstab, ...) as one big telegraphed
    -- hit every 'every' seconds: pct of your max HP x the round scale, capped at ceiling
    burst = { enabled = true, every = { 10, 15 }, warn_s = 2, pct = { 25, 35 }, ceiling = 60 },
    strike_s = 1.5,  -- the Echo's own strike lands every this many seconds (on top of engine swings)
    miss    = 0.15, -- share of those strikes that miss
  },

  rounds = {
    countdown_s = 10,
    timer_s     = 180,
    rest_s      = 10,   -- user 12-20 (was 30)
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
    resist_share = 0.25,        -- 12-21: the Echo copies a quarter of your resists
    max_rounds   = 10,   -- user 12-25 (was 100): winning round 10 completes the run
  },

  board = {
    top_n          = 10,
    weekly_reset   = "monday 00:00",
    season_reset   = false,
    tiebreak       = "fight_time",
  },

  rewards = {
    token_item_id    = 810000,   -- backing item for Chronal Marks
    -- user 2026-12-25: a flat 50 for every round won (was 2 x N), uncapped; streak and new best bonuses on top
    per_round_won    = 50,
    per_round_scales = false,  -- true: round N pays per_round_won x N
    streak_bonus     = { [5] = 25, [10] = 50, [20] = 100, [30] = 150, [50] = 250, [100] = 500 },
    new_best_bonus   = 50,
    weekly_token_cap = 0,    -- 0 = no cap (user 2026-12-20)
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
    log_path = "/data/logs/duel.log",  -- one JSON line per event, read by duel_watch.py; nil = off
    feedback = true,       -- tell the player what hurt them when a round is lost
  },

  alerts = {
    min_kill_s = 10,  -- log a warning if round 1 ends faster than this
  },
}

cfg.verified=true  -- 12-20: ids reserved, SQL rehearsed on live
cfg.entry.duration=24000
-- VF 12-20: spot picked by the user in game (/loc 491.05,-45.41,22.19 standing; Best Z -9.57 is a lower surface, facing 386.75); Echo 50 units ahead.
cfg.entry.center={491.05,-45.41,22.19}   -- fight area centre: controller spawn + leash box centre
cfg.entry.leash={80,85,35}         -- user 12-20: the original box; past it you are pulled back to the Echo (not ended)
cfg.entry.start={491.05,-45.41,22.5,386.75}
cfg.entry.enemy={491.05,-45.41,22.5,130.75}   -- user 12-20: Cuddles and the Echo appear where you zone in
cfg.aa_spells={} -- reviewed entries {id=ability_id,rank=1,spell=spell_id,recast=seconds}
cfg.blocked_items={}
return cfg

