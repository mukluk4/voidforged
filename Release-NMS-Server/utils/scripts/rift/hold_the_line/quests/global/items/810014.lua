-- Tribute Token (Hold the Line chest): 50,000 tribute favor. AddTributePoints is new in the Hold the Line server build.
function event_item_click(e)
    local ok = pcall(function() e.owner:AddTributePoints(50000) end)
    if ok then
        e.owner:Message(15, "The token dissolves into 50,000 tribute favor.")
    else
        e.owner:SummonItem(810014, 1)   -- old server build: give it back
        e.owner:Message(13, "The token resists you. Try again after the next server update.")
    end
end
