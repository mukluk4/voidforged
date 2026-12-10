-- Potion of Chronal Fortune (Hold the Line chest): rift clear shards and platinum +50% for 1 hour (rift_core.lua)
function event_item_click(e)
    eq.set_data("htl_fortune_" .. e.owner:CharacterID(), tostring(os.time()), "3600")
    e.owner:Message(15, "Chronal fortune favors you: rift clears pay 50% more for the next hour.")
end
