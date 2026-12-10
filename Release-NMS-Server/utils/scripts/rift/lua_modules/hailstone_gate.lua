-- Hailstone-only zones: a RoF2 client that zones in is sent to the Void hub.
-- The server sets the "nms_hailstone" bucket when Hailstone's add-on says hello after a zone-in (nms_loot_offers.cpp)
-- and clears it on every zone-in, so we wait a few seconds before checking. GMs (status >= 80) pass.
local rift = require("rift_core")
local gate = {}

gate.WAIT_MS = 8000        -- time for the add-on hello
gate.TRIES = 3             -- re-checks before sending the player home
gate.TIMER = "hailstone_gate"

function gate.enter(e)
    local c = e.self
    if c:Admin() >= 80 then return end
    c:SetEntityVariable("hailstone_gate_tries", "0")
    eq.set_timer(gate.TIMER, gate.WAIT_MS, c)
end

function gate.timer(e)
    if e.timer ~= gate.TIMER then return false end
    local c = e.self
    if c:GetBucket("nms_hailstone") == "1" then
        eq.stop_timer(gate.TIMER, c)
        return true
    end
    local tries = (tonumber(c:GetEntityVariable("hailstone_gate_tries")) or 0) + 1
    c:SetEntityVariable("hailstone_gate_tries", tostring(tries))
    if tries < gate.TRIES then return true end
    eq.stop_timer(gate.TIMER, c)
    c:Message(13, "The Loom will not hold your form here. Atys can only be reached with the Hailstone client.")
    c:MovePC(rift.HUB_ZONE_ID, rift.HUB_X, rift.HUB_Y, rift.HUB_Z, rift.HUB_H)   -- the Void hub
    return true
end

return gate
