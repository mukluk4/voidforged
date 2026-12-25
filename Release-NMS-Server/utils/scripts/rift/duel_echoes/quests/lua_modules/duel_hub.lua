-- lua_modules/duel_hub.lua: Duel of Echoes on the Herald of Events (thevoida 1210100), no NPC of its own (user 2026-12-20).
-- The Herald loads this with pcall like exodus_hub: menu_link() adds [Duel of Echoes] to his hail menu, on_say()
-- takes every line that starts with "duel", on_spawn()/on_timer() run the leaderboard collector.
local C=require("duel_echoes_config")
local D=require("echo_records")
local R=require("echo_rules")
local E=C.entry
local H={}
H.TIMER="duel_board"

local function open_to(c) return C.enabled and C.verified and (not C.gm_only or c:Admin()>=C.gm_min_status) end

function H.menu_link(c)
    if not open_to(c) then return nil end
    return "["..eq.say_link("duel of echoes",true,"Duel of Echoes").."]"
end
function H.on_spawn(npc) if C.enabled then eq.set_timer(H.TIMER,15000) end end
function H.on_timer(npc,timer) if timer~=H.TIMER then return false end D.collect() return true end

-- text: what follows "duel" ("enter", "board", anything else = the rules line)
function H.say(c,text)
    local function msg(s) c:Message(15,s) end
    if not C.enabled or not C.verified or E.keeper_npc_id<=0 or eq.get_zone_instance_id()~=0 then return msg("The mirror is dark.") end
    if C.gm_only and c:Admin()<C.gm_min_status then return msg("The mirror is not ready yet.") end
    D.claim(c)
    if text=="board" then return D.board(c) end
    if text~="enter" then
        return msg("Solo combat. Each win strengthens your Echo. Changing equipment, level or gems voids the run. Best: "..
            (tonumber(c:GetBucket("de_best")) or 0).." | "..eq.say_link("duel enter",true,"Enter").." | "..eq.say_link("duel board",true,"Board"))
    end
    if c:GetLevel()<E.min_level or c:IsGrouped() or c:IsRaidGrouped() or c:IsDead() or c:IsLD() then
        return msg("Level "..E.min_level.."+ only. Leave your group and raid and dismiss mercenaries.")
    end
    if D.read("account_"..c:AccountID()) then return msg("A duel or cooldown is active.") end
    local now=os.time()
    local id=eq.create_instance(E.arena_zone,E.arena_version,E.duration)
    if not id or id<=0 then return msg("Arena unavailable.") end
    eq.assign_to_instance_by_char_id(id,c:CharacterID())
    if not eq.check_instance_by_char_id(id,c:CharacterID()) then eq.destroy_instance(id) return msg("Assignment failed.") end
    local r={id=id,uid=now.."_"..id.."_"..c:CharacterID(),account=c:AccountID(),char=c:CharacterID(),name=c:GetCleanName(),
        level=c:GetLevel(),combo=R.combo(c:GetClassesBitmask(),c:GetClass()),hp=c:GetMaxHP(),signature=R.signature(c),
        gm=c:Admin()>=C.gm_min_status or c:GetGM(),week=R.week(now),date=now,wins=0,seconds=0,
        home={eq.get_zone_id(),c:GetX(),c:GetY(),c:GetZ(),c:GetHeading()}}
    D.register(r)
    D.write("entry_"..id,r,E.duration)
    D.write("account_"..r.account,r.uid,E.idle_close_s)
    c:MovePCInstance(eq.get_zone_id_by_name(E.arena_zone),id,unpack(E.start))
end

function H.on_say(npc,c,message)
    local sub=message:lower():match("^%s*duel%s*(.-)%s*$")
    if not sub then return false end
    H.say(c,sub)
    return true
end

return H
