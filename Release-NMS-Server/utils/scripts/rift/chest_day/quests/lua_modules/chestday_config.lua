-- Chest Day settings (rift/chest_day). Every number of the event is here.
-- After a change: copy to both lua_modules folders, then #reload quest.
return {
  -- access ------------------------------------------------------------------------------------------------------
  enabled = true,
  verified = true,
  gm_only = true,          -- true: only status gm_min_status+ sees [Chest Day] and can start it (their group comes along)
  gm_min_status = 80,      -- also the status for "mimic test <hoard>" (no rewards, no records)
  min_level = 65,
  min_group = 1,
  max_group = 6,
  party_range = 150,       -- the group must stand this close to the Herald

  -- ids ---------------------------------------------------------------------------------------------------------
  instance_version = 66,   -- veeshan version 66
  first_npc = 1211100,     -- +0 Chest_Day_Timer, +1 Mimic_Portal, +2 Ravenous_Mimic, +3 Skittish_Mimic, +4 Baby_Mimic,
                           -- +5 Twin_Peaks, +6 Lil_Peak, +7 Loot_Pile
  first_title = 300720,    -- +0 Chest Inspector, +1 Mimic Exterminator
  first_item = 985200,     -- no items yet: reserved, the shared contract check wants a number above 0
  first_spell = 44992,     -- no spells yet: reserved, same reason
  titles = { "Chest Inspector", "Mimic Exterminator" },

  -- maps --------------------------------------------------------------------------------------------------------
  hoards = { "xygoz", "nexona", "druushk" },   -- one is picked at random each run; remove a name to retire it

  -- clock -------------------------------------------------------------------------------------------------------
  prep_sec = 15,           -- from the first player arriving to the first portal
  event_min = 10,
  closing_sec = 20,        -- after time is called, before everyone goes home
  run_length_min = 13,     -- how long the private zone is booked for: event_min + room for loading screens

  -- portals -----------------------------------------------------------------------------------------------------
  max_portals = 6,         -- at most 6 (each hoard has 6 portal places)
  spawn_every_sec = 5,     -- each open portal lets one mimic out this often
  opening_burst = 3,       -- mimics that pour out the moment a portal opens
  live_cap = 36,           -- portals wait while this many mimics are loose
  quota_per_portal = 10,   -- minute check: points needed in that minute, times the portals open, to open another
  full_quota_bonus = 10,   -- points for meeting the check when every portal is already open

  -- mimics ------------------------------------------------------------------------------------------------------
  runner_pct = 25,         -- share of spawns that grab the loot and run
  baby_pct = 6,            -- share of spawns that are babies...
  baby_gap_sec = 40,       -- ...but never two within this many seconds
  escape_sec = 45,         -- an uncaught mimic is gone after this
  hurt_grace_sec = 20,     -- a mimic that has been hit stays this much longer
  runner_speed = 1.3,      -- NPC run speed (normal event mobs use 1.4)
  runner_rest_sec = 2,     -- pause at each hiding place before running on
  respawn_grace_sec = 5,   -- mimics leave a player alone this long after a death

  -- loot piles --------------------------------------------------------------------------------------------------
  piles = 10,              -- how many sit around the hoard (0 to 10; 0 switches the stealing off)
  pile_points = 10,        -- bonus for each one still in place when time runs out
  grab_sec = 4,            -- a runner stops this long at a pile before it bolts with it
  thief_run_sec = 30,      -- and then has to stay free at least this long to get away
  pile_look = { race = 376, gender = 2, size = 5 },   -- the box model Veeshan's Peak loads. Used by the SQL

  -- mama --------------------------------------------------------------------------------------------------------
  mama_pct = 50,           -- chance that killing a baby brings Twin Peaks
  mama_after_misses = 2,   -- after this many babies in a row without her, the next one always does
  mama_delay_sec = 3,
  mama_stay_sec = 90,      -- she leaves after this
  twins_at_hp_pct = 50,    -- she calls two Lil Peaks at this health

  -- points ------------------------------------------------------------------------------------------------------
  points = { mimic = 1, runner = 2, baby = 2, twin = 3, mama = 25 },

  -- difficulty: rift tiers, set by the weakest rift record in the group (Hold the Line does the same) --------------
  start_pct = 40,          -- first minute: this % of that record...
  start_min = 10,          -- ...but at least this tier
  step_pct = 6,            -- each minute adds this % of the record...
  step_min = 1,            -- ...but at least this many tiers
  hp_mult = { mimic = 0.5, runner = 0.35, baby = 0.35, twin = 1.0, mama = 3.0 },   -- on top of the tier
  hp_per_extra_player = 0.35,

  -- looks (race, gender): change without SQL. The real mimic model is 52/0, but Veeshan's Peak only shows it once the
  -- client file in client/ is patched out. 378/2 is the treasure chest every client already loads.
  look = { race = 52, gender = 0 },   -- VF 12-24: Sunday step 85 patches the client file out with it
  size = { mimic = 6, runner = 5, baby = 2, twin = 7, mama = 14 },

  -- rewards -----------------------------------------------------------------------------------------------------
  -- Paid like a Hold the Line wave: each point is worth marks_scale x (marks_base + marks_per_tier x tier), at the tier the
  -- mimics have at that moment. So pay follows the rift record, and later minutes pay more. marks_scale is the one to tune.
  marks_scale = 0.02,      -- VF 12-24, user: about 40 marks a minute like the other events (Vonova's was 0.08)
  marks_base = 1,          -- Hold the Line: reward.shards_base
  marks_per_tier = 0.1,    -- Hold the Line: reward.shards_per_tier
  marks_max = 400,         -- cap per run for each player
  finish_min_score = 100,  -- score that counts as a finish for Hold the Line's weekly chest
  exterminator_score = 500, -- with every portal open: the Mimic Exterminator title
}
