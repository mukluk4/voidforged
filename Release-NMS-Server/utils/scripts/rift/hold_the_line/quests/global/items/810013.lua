-- Potion of Chronal Momentum (Hold the Line chest): rift kills give 50% more progress for 1 hour, for the whole rift
-- while you are in it (rift_core.lua add_progress)
function event_item_click(e)
    eq.set_data("htl_momentum_" .. e.owner:CharacterID(), tostring(os.time()), "3600")
    e.owner:Message(15, "Time quickens around you: rift kills count 50% more toward the Guardian for the next hour.")
end
