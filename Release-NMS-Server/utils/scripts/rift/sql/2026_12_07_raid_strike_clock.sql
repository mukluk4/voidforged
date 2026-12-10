-- Raid big strikes move off the boss spell lists onto the raid_portal.lua strike clock
-- (shout at 2:00, strike at 3:00, then every 90 s). Each list below is used by that one boss only.
DELETE FROM npc_spells_entries WHERE npc_spells_id = 460 AND spellid = 3762; -- Rallos Zek: Vindictive Strike
DELETE FROM npc_spells_entries WHERE npc_spells_id = 466 AND spellid = 2443; -- Vallon Zek: Blade of Vallon
DELETE FROM npc_spells_entries WHERE npc_spells_id = 343 AND spellid = 4722; -- Zun`Muram Votal: Touch of the Muramite
DELETE FROM npc_spells_entries WHERE npc_spells_id = 479 AND spellid = 3055; -- Fennin Ro: Cataclysm of Ro
