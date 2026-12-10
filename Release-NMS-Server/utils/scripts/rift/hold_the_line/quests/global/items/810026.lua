-- Avengers, Assemble (Hold the Line vendor): calls your raid in this zone to you
function event_item_click(e) require("htl_call").call(e.owner, true) end
