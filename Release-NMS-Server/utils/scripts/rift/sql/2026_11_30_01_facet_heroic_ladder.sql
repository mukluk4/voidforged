-- Facet I/II heroic stats ladder by gear tier (2026-11-30, bug report "T2 to T3 Aug No HStat Increase"):
-- Chronal +1, Tempered +2, Exalted +3, Eternal +4, Timeless +5 on all seven heroic stats.
-- Tier = FLOOR(id / 5000): 188 Chronal .. 192 Timeless. Applied live 2026-11-30 (backup items_bak_2026_11_30_facets).
UPDATE items SET heroic_str = FLOOR(id / 5000) - 187
 WHERE id IN (941800,941801,946800,946801,951800,951801,956800,956801,961800,961801);
UPDATE items SET heroic_sta = heroic_str, heroic_int = heroic_str, heroic_wis = heroic_str, heroic_agi = heroic_str,
                 heroic_dex = heroic_str, heroic_cha = heroic_str
 WHERE id IN (941800,941801,946800,946801,951800,951801,956800,956801,961800,961801);
