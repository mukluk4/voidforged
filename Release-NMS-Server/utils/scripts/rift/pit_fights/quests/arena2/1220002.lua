-- ============================================================================
-- PIT FIGHTS: the Pit Usher (npc_types 1220002), The Arena Two (arena2)
-- Deploy to: quests/arena2/1220002.lua
-- Sends spectators back to The Void and says when the next fight is.
-- ============================================================================

local ab  = require("arena_core")
local cfg = ab.cfg

local function link(text) return "[" .. eq.say_link(text, true, text) .. "]" end

-- Never hidden: The Arena Two itself is closed to players (zone min_status) until Pit Fights goes live.

function event_say(e)
    local npc, client, msg = e.self, e.other, e.message:lower()
    if not ab.open_to(client) then return end
    if msg:find("hail") then
        local at = ab.next_fight_at()
        local m = at and ab.match(at)
        if m then
            npc:Say(ab.esc(string.format("Next fight in %s: %s. Bets are taken by the Pit Bookie in The Void.",
                ab.duration(at - os.time()), ab.matchup_text(m))))
        end
        npc:Say(ab.esc("Shall I take you back to " .. link("The Void") .. "?"))
    elseif msg:find("the void") then
        local h = cfg.hub
        client:MovePC(h.zone_id, h.x, h.y, h.z, h.h)
    end
end

function event_trade(e)
    local item_lib = require("items")
    item_lib.return_items(e.self, e.other, e.trade)
end
