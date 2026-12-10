-- ============================================================================
-- SEB: reverse camp-hold (seb_config.lua)
-- Deploy to: lua_modules/seb_config.lua
-- Concept: TaurusEQ (credit at go-live).
--
-- A private copy of Sebilis, fully populated. A Battlefield flag appears at a random classic camp; the party
-- fights there, clears the camp, holds it through waves, and the flag moves on. After enough camps Trakanon
-- wakes. Kill him before the clock runs out. Every number is here; edit, then #reload quest.
-- ============================================================================

return {
    -- Sebilis at instance version 61 (rifts 1, raid portal 50, Hold the Line uses anguish 60)
    zone = { short_name = "sebilis", zone_id = 89, version = 61 },
    instance_seconds = 3600,        -- the instance outlives the run; the run itself is time_limit
    time_limit = 50 * 60,           -- seconds from the first player's arrival to kill Trakanon
    warn_at = { 30 * 60, 15 * 60, 5 * 60, 60 },   -- remaining-time warnings

    -- Players arrive at the zone-in (x, y, z, heading)
    start = { 0, 250, 44, 256 },
    -- Where players go when the run is over: The Void, beside the Herald
    hub = { zone_id = 459, x = 272.0, y = -195.95, z = -62.03, h = 457.75 },
    return_after = 60,              -- seconds after the end before everyone is sent to the hub

    npc = {
        herald     = 1210100,  -- The Void: starts runs
        controller = 1210101,  -- invisible, runs the event (spawn2 at sebilis version 61)
        flag       = 1210102,  -- the Battlefield flag
        trakanon   = 1210120,  -- copy of Trakanon 89154 (no loot)
        raiders    = { 1210110, 1210111, 1210112, 1210113, 1210114 }, -- melee, caster, disruptor, elite, defender
        -- the zone's own Trakanon spawns are removed from the instance
        zone_trak  = { 89154, 89181 },
    },
    raider_weights = { 45, 25, 15, 5, 10 },

    -- Classic camps (named spawn points). The flag never lands on the same camp twice in a row,
    -- and each camp is used at most once per run while unused ones remain.
    camps = {
        { name = "Emperor Chottal's crypt",   loc = { 225, -1913, -120, 0 } },
        { name = "Baron Yosig's tomb",        loc = { 27, -1425, -102, 0 } },
        { name = "Arch Duke Iatol's tomb",    loc = { 243, -1310, -102, 0 } },
        { name = "the Brogg camp",            loc = { -727, -1109, -112, 0 } },
        { name = "Gruplinort's shrine",       loc = { -386, -977, -100, 0 } },
        { name = "the golem bridge",          loc = { 133, -888, -6, 0 } },
        { name = "the froglok commander",     loc = { -333, -1198, -104, 0 } },
        { name = "Froggy's hideout",          loc = { 873, -913, -50, 0 } },
    },
    trak_lair = { name = "Trakanon's lair", loc = { -679, -2133, -131, 128 } },

    -- Capture: a living player within capture_radius of the flag, and no zone mob within clear_radius,
    -- for capture_seconds. Then the hold starts.
    capture_radius  = 40,
    clear_radius    = 70,
    capture_seconds = 3,

    -- Hold: waves_per_camp waves; a wave is cleared when all its raiders are dead.
    waves_per_camp = 3,
    wave_base      = 4,     -- raiders per wave = wave_base + wave_per_player * players, capped
    wave_per_player = 1,
    wave_cap       = 20,
    spawn_spread   = 25,    -- raiders appear within this many units of the flag
    spawn_per_tick = 4,
    break_seconds  = 6,     -- between waves
    -- Leaving or wiping: nobody alive within hold_radius for leave_seconds = this camp's waves reset
    -- (raiders vanish, the flag waits to be captured again). Only the clock ends a run.
    hold_radius    = 100,
    leave_seconds  = 30,

    camps_to_win = 4,       -- camp wins before Trakanon wakes

    -- Difficulty: everything in the instance (zone mobs, raiders, Trakanon) is scaled as a rift tier
    -- (rift_core.apply_tier_scaling). tier = tier_pct of the party's WEAKEST rift record, rounded down to
    -- tier_step, at least tier_min. Zone mobs scale as trash, raiders as trash, Trakanon as a boss.
    tier_pct  = 75,
    tier_step = 10,
    tier_min  = 10,

    party_range = 150,      -- members this close to the Herald go in with the leader

    -- Reward on killing Trakanon in time: a rift clear's shards and platinum at the run's tier, times
    -- reward_mult (rift_core.grant_rewards), for every player in the instance. Nothing in Seb drops loot.
    reward_mult = 2,
    announce = true,        -- server-wide message on a clear
}
