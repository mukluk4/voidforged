-- Chronal Ascension (Hold the Line vendor): one click takes a character under level 10 to level 65 and grants
-- 1,000 AA points. Tradeable, so it can be bought for a new character. Used up on success only.
local TARGET_LEVEL, AA_POINTS, MAX_LEVEL = 65, 1000, 9

function event_item_click(e)
    local c = e.owner
    if c:GetLevel() > MAX_LEVEL then
        c:SummonItem(810020, 1)
        c:Message(13, "The Ascension only takes hold of a character under level 10.")
        return
    end
    c:SetLevel(TARGET_LEVEL)
    c:AddAAPoints(AA_POINTS)
    c:Message(15, string.format("Time folds around you: you are level %d, with %d AA points to spend.", TARGET_LEVEL, AA_POINTS))
end
