-- ============================================================================
-- THE ESSENCE OF DI`ZOK (dizok_config.lua): every number and spot in one place
-- Deploy to: lua_modules/dizok_config.lua. After editing: #reload quest in the zone (or start a new run).
-- Event and script: xereau. A party hunts nameds in a private Chardok for six golem parts and Essence, then
-- watches their golem Greuel fight in a private Arena Two. The more Essence, the better its odds.
-- ============================================================================

local cfg = {}

cfg.name = "The Essence of Di`zok"
cfg.gm_status = 100          -- account status for GM commands, and to start a run while the event is GM-only
-- Who can start it: data bucket dz_mode, set by a GM at the Herald of Events ("dizok gm mode on" / "gm" / "off").
-- Unset = "gm": only a GM starts a run, and brings anyone in their group or raid.

-- Zones (instance versions of their own: Chardok 1 is the rifts', Arena Two 0 is Pit Fights')
cfg.chardok = { short_name = "chardok", zone_id = 103, version = 66 }
cfg.arena   = { short_name = "arena2",  zone_id = 180, version = 66 }
cfg.hub     = { zone_id = 459, x = 214.28, y = -72.35, z = -59.19, h = 240.75 }   -- beside the Herald of Events
cfg.party_range = 150        -- members this close to the Herald go in with the leader

cfg.story_seconds  = 45 * 60 -- longest wait at the zone-in before the hunt starts (then the run closes)
cfg.time_limit     = 50 * 60 -- the hunt
cfg.spare_seconds  = 15 * 60 -- the Chardok copy outlives the clock by this much
cfg.arena_seconds  = 60 * 60 -- length of the arena copy
cfg.lockout        = 6 * 3600 -- per character, from the moment the clock starts, win or lose
cfg.warn_at        = { 30 * 60, 15 * 60, 10 * 60, 5 * 60, 60 }
cfg.remind_every   = 180     -- seconds between reminders of the current target
cfg.return_after   = 180     -- after the end, anyone left is sent to The Void

cfg.npc = {
    controller = 1211200, sirablo = 1211201, pet = 1211202, way_home = 1211203,
    arena_controller = 1211204, golem = 1211205, opponent = 1211206,
    rallos = 1211207, innoruuk = 1211208, bertoxxulous = 1211209, bristlebane = 1211210, quellious = 1211211,
    ember = 1200025,         -- Rift_Ember: a dead Molten named's delayed blast (champion_affixes)
}

-- ---------------------------------------------------------------- Chardok
cfg.start    = { 859, 119, 106, 384 }        -- where the party arrives (x, y, z, heading)
cfg.sirablo  = { 803, 115, 102, 128 }        -- facing the party (script: 803 115 102)
cfg.pet      = { 803, 127, 102, 128 }        -- his pet, beside him
cfg.exit     = { 872, 128, 106, 384 }        -- Way Home portal at the zone-in
cfg.leash    = 130                           -- nobody goes farther than this from the zone-in before the clock starts

-- The 36 nameds. npc = the event's own copy; stand_in = the plain mob at the spot while a named is a hidden target.
-- loc = x, y, z, heading. Spots and facings: xereau's sheet, except the four marked (picked 2026-12-24).
cfg.named = {
    { npc = 1211220, cluster = 1, name = "Captain Di`ouz",            loc = { 378, 167, 76, 128 },      stand_in = 103000 },
    { npc = 1211221, cluster = 1, name = "Watch Sergeant Riz`oul",    loc = { -165, 0, 4, 128 },        stand_in = 103000 },
    { npc = 1211222, cluster = 1, name = "Korucust`s Courier",        loc = { -116, 2, -95, 128 },      stand_in = 103057 },
    { npc = 1211223, cluster = 1, name = "Observer Aq`touz",          loc = { -307, -30, -12, 128 },    stand_in = 103142 },
    { npc = 1211224, cluster = 1, name = "Grand Advisor Zum`uul",     loc = { 602, 262, 93, 0 },        stand_in = 103033 },   -- picked
    { npc = 1211225, cluster = 1, name = "Ancient Guardian",          loc = { 498, -84, 62, 2 },        stand_in = 103032 },   -- picked
    { npc = 1211226, cluster = 2, name = "Grave Master Zo`lun",       loc = { 429, -622, -134, 0 },     stand_in = 103092 },
    { npc = 1211227, cluster = 2, name = "Watch Captain Hir`roul",    loc = { -15, -202, -133, 384 },   stand_in = 103017 },
    { npc = 1211228, cluster = 2, name = "Korucust",                  loc = { -373, -559, -135, 128 },  stand_in = 103131 },
    { npc = 1211229, cluster = 2, name = "Arch Inspector Nibi`zi",    loc = { -367, -589, -133, 128 },  stand_in = 103133 },
    { npc = 1211230, cluster = 2, name = "Battle Master Ska`tu",      loc = { 395, -459, -144, 97 },    stand_in = 103093 },
    { npc = 1211231, cluster = 2, name = "Interrogator Gi`mok",       loc = { -364, -527, -134, 128 },  stand_in = 103131 },
    { npc = 1211232, cluster = 2, name = "The Bridge Keeper",         loc = { -98, -299, -114, 128 },   stand_in = 103061 },
    { npc = 1211233, cluster = 3, name = "Foreman Ku`lul",            loc = { -123, -231, -273, 0 },    stand_in = 103116 },
    { npc = 1211234, cluster = 3, name = "Grand Herbalist Mak`ha",    loc = { 31, 161, -284, 256 },     stand_in = 103009 },
    { npc = 1211235, cluster = 3, name = "Sarnak Collective Auditor", loc = { -104, -56, -254, 128 },   stand_in = 103113 },
    { npc = 1211236, cluster = 3, name = "Drill Master Dih`roul",     loc = { -97, -207, -273, 256 },   stand_in = 103028 },
    { npc = 1211237, cluster = 4, name = "Overseer Dal`guur",         loc = { 166, 415, -305, 128 },    stand_in = 103011 },
    { npc = 1211238, cluster = 4, name = "Underboss Myli`ki",         loc = { 388, 283, -297, 256 },    stand_in = 103005 },
    { npc = 1211239, cluster = 4, name = "Kennel Master Al`ele",      loc = { 581, -60, -293, 0 },      stand_in = 103107 },
    { npc = 1211240, cluster = 4, name = "Deathfang",                 loc = { 500, 10, -317, 128 },     stand_in = 103110 },
    { npc = 1211241, cluster = 4, name = "Foreman Mirt`akk",          loc = { -391, 435, -284, 256 },   stand_in = 103010 },
    { npc = 1211242, cluster = 4, name = "Historian Silren Di`zok",   loc = { 128, -35, -292, 254 },    stand_in = 103038 },   -- picked
    { npc = 1211243, cluster = 4, name = "Loremaster Piza`tak",       loc = { 337, -119, -274, 154 },   stand_in = 103118 },   -- picked
    { npc = 1211244, cluster = 5, name = "Prince Selrach Di`zok",     loc = { 1360, -560, -142, 384 },  stand_in = 103063 },
    { npc = 1211245, cluster = 5, name = "Councilman Buzdarloan III", loc = { 975, -504, -153, 384 },   stand_in = 103063 },
    { npc = 1211246, cluster = 5, name = "Councilman Ysabrial III",   loc = { 934, -535, -153, 128 },   stand_in = 103063 },
    { npc = 1211247, cluster = 5, name = "Councilman Laanari III",    loc = { 936, -504, -153, 128 },   stand_in = 103063 },
    { npc = 1211248, cluster = 5, name = "Councilman Garkerok III",   loc = { 974, -535, -153, 384 },   stand_in = 103063 },
    { npc = 1211249, cluster = 5, name = "Councilman Gwalnax III",    loc = { 971, -404, -133, 256 },   stand_in = 103063 },
    { npc = 1211250, cluster = 5, name = "Councilman Caroeth III",    loc = { 944, -416, -133, 128 },   stand_in = 103063 },
    { npc = 1211251, cluster = 5, name = "Councilman Neyir III",      loc = { 995, -411, -133, 384 },   stand_in = 103063 },
    { npc = 1211252, cluster = 5, name = "Councilman Noloriel III",   loc = { 928, -610, -133, 128 },   stand_in = 103063 },
    { npc = 1211253, cluster = 5, name = "Grand Lorekeeper Kino Shai`din", loc = { 975, -819, -214, 256 }, stand_in = 103073 },
    { npc = 1211254, cluster = 6, name = "Overking Bathezid",         loc = { 960, -839, -272, 256 },   stand_in = 103063 },
    { npc = 1211255, cluster = 6, name = "Queen Velazul Di`zok",      loc = { 990, -1081, -260, 0 },    stand_in = 103063 },
}
cfg.clusters = 6
cfg.parts = { "head", "torso", "left arm", "right arm", "left leg", "right leg" }

-- ---------------------------------------------------------------- the strength test (Seb's Captain Cuddles)
-- Sirablo's pet turns on the party. It can't die and does no damage. Each member's own damage over window seconds
-- from the party's first hit (in bins; the middle ones averaged) gives D, damage per second per player. A member
-- under idle_pct of the best one counts as the best one. H is the party's median max health.
cfg.test = {
    window = 20, bins = 4, pet_hp = 1000000000000000, idle_pct = 25,
    floor_dps = 100000,      -- D is never under this
}
-- Room to grow (xereau): a party never counts as stronger than a good tier 500 party of today, in damage (dps) or
-- in health (hp). STARTING NUMBERS from one good tier 500 character on 2026-12; confirm with several parses.
cfg.cap = { dps = 2000000, hp = 95000 }

-- ---------------------------------------------------------------- fights
cfg.fight = {
    level          = 75,
    trash_seconds  = 4,      -- a plain mob dies in this long at D x players inside
    named_seconds  = 25,     -- the first named; +hp_step per named already dead
    hp_step        = 0.04,
    dmg_step       = 0.02,   -- named damage: +2% per named dead for the first dmg_gentle kills,
    dmg_gentle     = 19,
    dmg_wall       = 0.10,   -- then +10% per kill: 1.4x at 14 Essence, 2.0x at 20, 2.5x at 25, 3.0x at 30
    min_hp         = 20000,
    -- D corrected by real fights: a named that dies faster than planned raises D (to share x the measured rate, at
    -- most max_step x at once, never past cap.dps); one that took over slow_mult x its time lowers it, never under
    -- floor_of_peak x the best D measured. A party nobody measured (no hit on the pet) starts at the cap.
    share = 0.9, max_step = 2, slow_mult = 1.25, floor_of_peak = 0.75, min_seconds = 8,
    home_range = 120,        -- a named left this far from its spot, with nobody this close to it, goes straight home
    gm_kill_pct    = 60,     -- a mob losing more than this share of its health in one second (a GM #kill) isn't measured
}
-- A landed hit takes this share (percent) of the victim's max health, or of cap.hp if that is lower. Named shares
-- grow with every named dead (above). No single hit goes over ceiling percent of the victim's own max health.
cfg.damage = {
    trash = { 2, 4 }, named = { 7, 11 },
    trash_spell = { 3, 5 }, spell = { 7, 11 }, dot = { 1, 2 },
    ceiling = 60, ref_nuke = 2000,
    penetration = 3000,      -- how much harder their spells are to resist (a tier 500 rift mob's)
}
cfg.affixes = {
    count = 6, tier = 500,
    exclude = { Summoner = true, Splitter = true, Warded = true },   -- see PLAN: rift adds, a second "named", off at 500
}

-- ---------------------------------------------------------------- pay (Chronal Marks)
-- Cut to the event rule of about 40 marks a minute (2026-12-24; as submitted: 150, 600, 100, 50, 2250, 15)
cfg.pay = {
    currency_id = 4, currency = "Chronal Marks",
    part = 50, golem = 200, speed_step = 300, speed = 30, essence = 15,
    win = 700, win_per_pct = 5,
}
cfg.weekly_key = "dizok"     -- vf_weekly_events (only used where that module is installed)

-- ---------------------------------------------------------------- the bout
-- Win chance by Essence: 0 at 0, 50 at 14, 95 at 25 and never more
cfg.odds = { { 0, 0 }, { 14, 50 }, { 25, 95 } }
-- Health the golem has left when it wins (percent), and the opponent when it loses; +-spread
cfg.win_left  = { { 0, 5 }, { 14, 15 }, { 20, 55 }, { 25, 80 }, { 30, 90 } }
cfg.lose_left = { { 0, 85 }, { 14, 12 }, { 25, 6 } }
cfg.left_spread = 5
cfg.bout_seconds, cfg.beat_seconds = 75, 5
cfg.never_opponent = { rallos = true, innoruuk = true, bertox = true }   -- they speak in the scene

cfg.arena_start   = { -112, 57, -5.8, 76 }   -- where the party arrives: beside the fight circle
cfg.arena_sirablo = { -100, 70, -5.8, 369 }
cfg.arena_exit    = { -125, 45, -5.8, 113 }
cfg.arena_gods = {                           -- beside the circle, facing it: straight across, the mound hides the small ones
    bertoxxulous = { 61, 196, -5.8, 293 }, innoruuk = { 33, 206, -5.8, 274 }, rallos = { 4, 210, -5.8, 256 },
    quellious = { -16, 204, -5.8, 243 }, bristlebane = { -43, 201, -5.8, 226 },
}
cfg.sirablo_gods  = { 0, 184, -5.8, 0 }      -- "Sirablo also appears in front of the Gods"
cfg.golem_spot    = { -0.4, 62, 4.87, 0 }
cfg.boss_spot     = { -0.4, 101, 4.85, 256 }
cfg.pit           = { x = 3.8, y = 79.5, radius = 86, top_z = 30 }   -- nobody but a GM stands inside during the fight

return cfg
