-- Terris Thule (223075): leash removed (special ability 32, range 200). Her leash fought her teleport mechanic in the
-- raid portal fight (player report 2026-11-29). Applied live 2026-11-30, backup npc_types_bak_2026_11_30_terris.
UPDATE npc_types SET special_abilities = '1,1^2,1^3,1^6,1^7,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1'
 WHERE id = 223075 AND special_abilities = '1,1^2,1^3,1^6,1^7,1^12,1^13,1^14,1^15,1^16,1^17,1^21,1^31,1^32,1,200';
