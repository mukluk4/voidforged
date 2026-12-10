-- Call of Heroes (Hold the Line vendor): calls your group in this zone to you
function event_item_click(e) require("htl_call").call(e.owner, false) end
