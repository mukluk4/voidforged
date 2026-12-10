-- ============================================================================
-- MOLTEN EMBER (Rift_Ember.lua)
-- Deploy to: quests/global/Rift_Ember.lua   (npc_types.name Rift_Ember, 1200025)
--
-- Left where a Molten champion dies (champion_affixes.on_death). Invisible and
-- untargetable; after its delay it casts the champion's death blast (Supernova)
-- around itself, then goes away.
-- ============================================================================

function event_spawn(e)
    -- on_death sets the spell and delay right after spawning; read them when the timer fires
    eq.set_timer("ember_wait", 100)
end

function event_timer(e)
    local npc = e.self
    if e.timer == "ember_wait" then
        eq.stop_timer(e.timer)
        local delay = tonumber(npc:GetEntityVariable("ember_delay")) or 3000
        eq.set_timer("ember_warn", math.max(100, delay - 1100))
        eq.set_timer("ember_burst", math.max(200, delay - 100))
    elseif e.timer == "ember_warn" then
        eq.stop_timer(e.timer)
        npc:Emote(" flares blindingly bright!")
    elseif e.timer == "ember_burst" then
        eq.stop_timer(e.timer)
        local spell = tonumber(npc:GetEntityVariable("ember_spell"))
        if spell then npc:SpellFinished(spell, npc) end
        eq.set_timer("ember_gone", 1000)
    elseif e.timer == "ember_gone" then
        eq.stop_timer(e.timer)
        npc:Depop(false)
    end
end
