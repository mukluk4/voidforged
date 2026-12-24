-- ============================================================================
-- THE ESSENCE OF DI`ZOK (dizok_hub.lua): the event at the Herald of Events (npc 1210100, The Void)
-- Deploy to: lua_modules/dizok_hub.lua
-- The Herald's script (quests/thevoida/1210100.lua) calls hub.on_say, hub.claim and hub.menu_link. Links say
-- "dizok <word>", so they never clash with the other events' words.
-- ============================================================================

local dz  = require("dizok_core")
local T   = require("dizok_text")
local cfg = dz.cfg
local hub = {}

local function link(word, shown) return "[" .. eq.say_link(word == "" and "dizok" or "dizok " .. word, true, shown or word) .. "]" end
-- The Herald answers the one who asked, so The Void isn't spammed. Text may hold links; % must not be in it
local function say(npc, client, text) client:Message(257, string.format("%s tells you, '%s'", npc:GetCleanName(), text)) end

local function mode()
    local m = eq.get_data(dz.key_mode)
    return (m == "on" or m == "off") and m or "gm"
end
local function is_gm(client) return client:Admin() >= cfg.gm_status end

-- The run a character is in, or nil. A run whose copy has closed is cleared up here
local function active_run(client)
    local char = client:CharacterID()
    local inst = tonumber(eq.get_data(dz.key_active(char)))
    local run = inst and dz.load(inst)
    if run and run.phase ~= "over" and run.members[tostring(char)] then
        local copy = run.arena ~= 0 and run.arena or run.inst
        if eq.get_instance_timer_by_id(copy) > 0 then return run, copy end
        if run.arena ~= 0 then dz.settle(run) end        -- the arena closed before the end: a win still pays
    end
    if inst then eq.delete_data(dz.key_active(char)) end
end

local function may_use(client)
    local m = mode()
    return m == "on" or (m == "gm" and is_gm(client)) or active_run(client) ~= nil
end

local function lock_left(char)
    local t = tonumber(eq.get_data(dz.key_lock(char)))
    return t and t > os.time() and t - os.time() or nil
end
local function hours(secs)
    local m = math.ceil(secs / 60)
    return m >= 60 and string.format("%d h %d min", math.floor(m / 60), m % 60) or m .. " min"
end

local function is_leader(client)
    if client:IsRaidGrouped() then
        local raid = client:GetRaid()
        return not raid.valid or raid:IsLeader(client)
    elseif client:IsGrouped() then
        local group = client:GetGroup()
        return not group.valid or group:IsLeader(client)
    end
    return true
end

-- The leader, and the members of the group or raid beside the Herald who are free to go. Also who stays, and why
local function party_of(npc, client)
    local party, stay, seen = { client }, {}, { [client:CharacterID()] = true }
    local function add(m)
        if not (m and m.valid) or seen[m:CharacterID()] then return end
        seen[m:CharacterID()] = true
        local lock = lock_left(m:CharacterID())
        if m:CalculateDistance(npc) > cfg.party_range then stay[#stay + 1] = m:GetCleanName() .. " (too far away)"
        elseif active_run(m) then stay[#stay + 1] = m:GetCleanName() .. " (already hunting)"
        elseif lock then stay[#stay + 1] = m:GetCleanName() .. " (free in " .. hours(lock) .. ")"
        else party[#party + 1] = m end
    end
    if client:IsRaidGrouped() then
        local raid = client:GetRaid()
        if raid.valid then for i = 0, 71 do add(raid:GetMember(i)) end end
    elseif client:IsGrouped() then
        local group = client:GetGroup()
        if group.valid then
            for i = 0, 5 do
                local m = group:GetMember(i)
                if m.valid and m:IsClient() then add(m:CastToClient()) end
            end
        end
    end
    return party, stay
end

local function begin(npc, client)
    if mode() ~= "on" and not is_gm(client) then say(npc, client, "Only a GM can start this one for now."); return end
    if active_run(client) then say(npc, client, "The gnome is still waiting for you. " .. link("return") .. " to him."); return end
    local lock = lock_left(client:CharacterID())
    if lock then say(npc, client, "The gnome needs time to find new bones. Come back in " .. hours(lock) .. "."); return end
    if not is_leader(client) then say(npc, client, "Only your leader can take your party to Chardok."); return end
    local z = cfg.chardok
    local seconds = cfg.story_seconds + cfg.time_limit + cfg.spare_seconds
    local inst = eq.create_instance(z.short_name, z.version, seconds)
    if inst <= 0 then say(npc, client, "The way to Chardok won't open. Try again in a moment."); return end
    local party, stay = party_of(npc, client)
    local members = {}
    for _, m in ipairs(party) do members[tostring(m:CharacterID())] = m:GetCleanName() end
    eq.delete_data(dz.key_close(inst))                  -- instance ids are used again
    dz.store(dz.new_run(inst, client:CharacterID(), members))
    eq.set_data(dz.key_inst(inst), "chardok|" .. inst, tostring(seconds))
    eq.set_data("nozone_" .. inst, "1", tostring(seconds))        -- no #zone out for players (C++ check)
    say(npc, client, string.format("%d of you, then. Look for the gnome.", #party))
    if #stay > 0 then say(npc, client, "Staying behind: " .. table.concat(stay, ", ") .. ".") end
    dz.log(string.format("begin run=%d leader=%s players=%d", inst, client:GetCleanName(), #party))
    local s = cfg.start
    for _, m in ipairs(party) do
        eq.assign_to_instance_by_char_id(inst, m:CharacterID())
        eq.set_data(dz.key_active(m:CharacterID()), tostring(inst), tostring(seconds))
        m:MovePCInstance(z.zone_id, inst, s[1], s[2], s[3], s[4])
    end
end

local function go_back(npc, client)
    local run, copy = active_run(client)
    if not run then say(npc, client, "You have nothing to return to."); return end
    local there = run.arena ~= 0
    local z, s = there and cfg.arena or cfg.chardok, there and cfg.arena_start or cfg.start
    eq.assign_to_instance_by_char_id(copy, client:CharacterID())
    client:MovePCInstance(z.zone_id, copy, s[1], s[2], s[3], s[4])
end

-- Ends a run for everyone: those inside come back to The Void
local function close(run)
    eq.set_data(dz.key_close(run.inst), "1", "600")
    for _, id in ipairs(dz.member_ids(run)) do dz.forget(id, run.inst) end
    dz.log("close run=" .. run.inst)
end

local function abandon(npc, client)
    local run = active_run(client)
    if not run then say(npc, client, "You have no hunt going."); return end
    if run.arena ~= 0 then say(npc, client, "The Gods have seen your golem. It's too late to back out! " .. link("return")); return end
    if client:CharacterID() == run.leader then
        close(run)
        say(npc, client, "The hunt is called off. Anyone still inside comes back here.")
    else
        eq.delete_data(dz.key_active(client:CharacterID()))
        say(npc, client, "Then the others hunt on without you.")
    end
end

local function how(client)
    local p, f = cfg.pay, cfg.fight
    local lines = {
        string.format("Sirablo needs %d body parts from Chardok's nameds, one at a time. He tells you who is next. You have %d minutes.", #cfg.parts, math.floor(cfg.time_limit / 60)),
        "Every other named you kill gives Essence. The more Essence your golem holds, the better its odds in the arena.",
        "But every named that dies makes the rest stronger, a little at first and a lot later on. None of them come back.",
        "With all six parts, tell Sirablo you are ready to leave whenever you like. Then your golem fights in front of the Gods.",
        string.format("Pay in %s: %d per part, %d for the golem, %d for every %d minutes left, %d per Essence, and %s or more if the golem wins.",
            p.currency, p.part, p.golem, p.speed, p.speed_step / 60, p.essence, dz.commas(p.win)),
        string.format("Once the hunt starts, win or lose, you can hunt again after %d hours. Sirablo's pet sizes up your party first: hit it hard.", cfg.lockout / 3600),
    }
    for _, l in ipairs(lines) do dz.tell(client, l) end
end

-- Any hail at the Herald pays what is kept for a character
function hub.claim(client)
    active_run(client)                                   -- settles a run whose arena closed early
    return dz.claim(client)
end

function hub.menu_link(client)
    if may_use(client) then return link("", cfg.name) end
    return nil
end

local function gm(npc, client, cmd)
    local a, b = cmd:match("^dizok gm%s*(%S*)%s*(%S*)")
    if a == "mode" and (b == "on" or b == "gm" or b == "off") then
        eq.set_data(dz.key_mode, b)
    elseif a == "unlock" then
        -- "unlock": you. "unlock <name>": that player. "unlock all": everyone beside the Herald
        local freed = {}
        for _, c in ipairs(dz.clients()) do
            if (b == "" and c:CharacterID() == client:CharacterID()) or c:GetCleanName():lower() == b
                or (b == "all" and c:CalculateDistance(npc) <= cfg.party_range) then
                eq.delete_data(dz.key_lock(c:CharacterID()))
                freed[#freed + 1] = c:GetCleanName()
            end
        end
        dz.tell(client, #freed > 0 and "Lockout cleared for " .. table.concat(freed, ", ") .. "." or "Nobody called " .. b .. " is in The Void.")
        return
    elseif a == "close" and tonumber(b) then
        local run = dz.load(tonumber(b))
        if run then close(run); dz.tell(client, "Closing run " .. b .. ".") else dz.tell(client, "No run " .. b .. ".") end
        return
    end
    local m = mode()
    dz.tell(client, "The Essence of Di`zok is " .. (m == "on" and "OPEN to everyone" or m == "off" and "OFF"
        or "GM ONLY (a GM starts it and brings their group or raid)") .. ". GM: dizok gm mode on / gm / off, dizok gm unlock [name or all], dizok gm close <run>.")
end

-- True when the words were this event's
function hub.on_say(npc, client, message)
    local cmd = message:lower():match("^%s*(.-)%s*$")
    local word = cmd == "dizok" and "" or cmd:match("^dizok%s+(.*)$")
    if not word then return false end
    if word:find("^gm") and is_gm(client) then gm(npc, client, cmd); return true end
    if not may_use(client) then say(npc, client, "I know of no such thing. Not today."); return true end
    if word == "" then
        say(npc, client, T.herald)
        local run = active_run(client)
        if run then say(npc, client, "He is still waiting for you. " .. link("return") .. " to him, or " .. link("abandon") .. " him?")
        else say(npc, client, "Will you " .. link("begin", "meet him") .. "? I can also tell you " .. link("how", "how it works") .. ".") end
    elseif word == "begin" then begin(npc, client)
    elseif word == "return" then go_back(npc, client)
    elseif word == "abandon" then abandon(npc, client)
    elseif word == "how" then how(client) end
    return true
end

return hub
