-- Rift Skip Ticket (Hold the Line chest): arms a skip; Zebuxoruk then offers rifts up to 25 tiers past your normal
-- reach, and clearing one moves your deepest straight there (rift_core.lua, used up on that clear)
function event_item_click(e)
    local id = e.owner:CharacterID()
    if (eq.get_data("htl_skip_" .. id) or "") ~= "" then
        e.owner:SummonItem(810015, 1)
        e.owner:Message(13, "You already hold an armed skip. Clear a skipped rift first.")
        return
    end
    eq.set_data("htl_skip_" .. id, tostring(os.time()))
    e.owner:Message(15, "The ticket burns away: your next rift can open up to 25 tiers past your reach. Clear it to keep the leap.")
end
