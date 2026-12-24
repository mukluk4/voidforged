-- ============================================================================
-- THE ESSENCE OF DI`ZOK (dizok_text.lua): every spoken line
-- Deploy to: lua_modules/dizok_text.lua
-- xereau's script. Our own small edits are listed in INSTALL.md. {x} is filled in by the scripts, [x] is a link.
-- Dashes and quotes are plain ASCII (the client shows anything else as garbage).
-- ============================================================================

local T = {}

-- The story at the zone-in: what he answers to each word
T.story = {
    hail = "Travellers, in HERE of all places, I mean I haven't seen anyone on this blasted continent since the Skyfire portal!? "
        .. "Myself and a wizard journeyed there in search of wurms, he for spells and glory, myself for the bones - and when I ran "
        .. "out of the latter, he bloody well [ditched] me!",
    ditched = "Running out of bones isn't as much of a problem as most imagine, for I can salvage some from any old chunk of [flesh], "
        .. "and when I asked him for just a little piece from his person his eyes grew as big as Size Nine sprockets. Before I could "
        .. "explain myself he GATED on me!",
    flesh = "Don't look so horrified, for I can heal wounds with the best of 'em, and besides - I've no need for yours when these "
        .. "Sarnaks're so filled with [power]. I mean not only do their younglings teem with arcane energy, but more mature.. uh, "
        .. "specimens.. positively crackle!",
    power = "You REALLY can't feel it?!? The denizens before us're rife with power, as is the bedrock from which this settlement's "
        .. "carved, and if the pattern continues to grow - as I suspect it will - those in the deepest corridors'll contain enough "
        .. "to challenge the [Gods] themselves!",
    gods = "Well, not them directly, but their champions, I mean surely you've heard of their dirty little fight club? The greatest "
        .. "of fortunes're both won and lost on a daily basis as a regular lineup of champions satiate their bloodlust, all for "
        .. "their twisted pleasure. With that said should one of them become incapacitated before their evening's over, [we] could "
        .. "step up and offer to fill the gap!",
    we = "Aye, WE, for I've the brains and you've clearly the brawn to pull off the heist of the century, I mean they'll never see "
        .. "it coming! Arrogance has always been their downfall, and if my suspicions prove right - we'll secure a king's ransom "
        .. "before they're any the wiser! All I need is a small piece of their flesh and we're in business. What do you say friend, "
        .. "do we have a [deal]?",
    deal = "Splendid! Just tell me when you're [ready to hunt] and I'll divine the first target.",
}
T.story_order = { "ditched", "flesh", "power", "gods", "we", "deal" }

-- The strength test: seconds after [ready to hunt]. The last three wait for the 20 seconds from the first hit.
T.test = {
    { at = 2,  zone = "The necromancer's pet turns and attacks you.", turn = true },
    { at = 4,  say = "No No NOOOO, not YOU idiot!!" },
    { at = 9,  say = "Oh this is a bloody disaster, just like LAST time!" },
    { at = 14, say = "Get off them dammit, they've come to help!" },
}
T.test_sigh = "The necromancer deeply sighs."
T.test_lost = "Pet get lost!"
T.test_hit  = "I'm so sorry about that, but this is EXACTLY what comes of old bones - weak of body and mind! Seeing as nothing came of "
    .. "it, are you ready [now]?"
T.test_none = "So you COULD sense his weakness after all, and I applaud your restraint! With that said time's wasting, so are you "
    .. "ready [now]?"

T.clock = "You have {minutes} minutes remaining to coalesce the Di`zok Essence."
T.first = "Quickly now, dispatch {next} and return to me with a pound of its flesh!"
-- When a target of cluster n dies: {part} it gave, {next} the next target
T.target = {
    "Ahhh yes, this is an exquisite specimen from head to tail - the {part} most of all! Perhaps I've been thinking too small with "
        .. "bones, for if the rest of the bodies're like this we can fashion a golem of epic proportions. Go, slay {next} to confirm "
        .. "my hypothesis!",
    "Oh yes, we're REALLY onto something here, I mean I couldn't ask for this {part} to be any more perfect! Let's hope that {next} "
        .. "is even stronger, aye?",
    "Though this {part} is interfering with my divination, I can feel {next} from here. You know what to do!",
    "We make a great team, for I never could've done this on my own and you never could've harnessed such power alone! Like this "
        .. "{part} in combination with the other body parts, we too're FAR greater than the sum of our parts, and as such I've no "
        .. "doubt that you'll be able to dispatch {next} in time.",
    "I was almost afraid to touch this {part}, for it's absolutely screaming with energy, but it's perfectly in line with the "
        .. "others. I really don't understand how you're unable to feel it, but the results'll speak for themselves when {next} dies.",
    "Though this {part} is EXACTLY what we needed, I'm afraid to assemble the golem here, for I don't know if I'll be able to "
        .. "contain it. With that said there may still be some time to extract more essence before the Gods wrap up their evening's "
        .. "festivities. Either way let me know when you're [ready to leave].",
}
T.stronger  = "The power of Di`zok strengthens."
T.time_up   = "Blast it, we're out of time! Half a golem's no golem at all, so off with you, and we'll try again another night."
T.time_golem = "That's all the time we have, for the Gods won't wait on the likes of us. Hold on tight!"
T.herald    = "A gnome in Chardok is hiring strong arms, and he'd rather you didn't ask what for."

-- ---------------------------------------------------------------- the arena
-- Steps: { seconds after the step before, who, text }. who = zone (announcement), sirablo (says), or a god (shouts).
-- act = what happens with it. {hurt} the injured pit boss, {boss} the opponent.
T.arena_hail = "You made it, and perhaps just in [time]!"
T.scene = {
    { 10, "rallos", "Speak up when you're addressing the God of War assling! He's taken a WHAT to the bloody WHAT?" },
    { 5,  "zone", "With a huff Bristlebane steps back to cross his arms." },
    { 10, "bristlebane", "{hurt} sir, they were just struck by an arrow in the staging room. We've no idea who'd be so insolent as "
        .. "to interrupt the Gods at play, for the perpetrator gated before The Guardsman could apprehend them." },
    { 0,  "zone", "Murmurs echo throughout the Arena as several of the Gods engage in a heated albeit whispered conversation." },
    { 5,  "sirablo", "He did it, I mean my brother promised me that he'd arrange for an opening in the docket, and has he EVER! I've "
        .. "always wanted to test my mettle against the Gods' finest, which if they can be felled by a single arrow, aren't all that "
        .. "fine are they?" },
    { 5,  "zone", "Amusement glimmers in the necromancer's eyes." },
    { 2,  "bristlebane", "As for the assling moniker, I thought we'd talked about..?" },
    { 5,  "zone", "The King of Thieves was cut short by a telltale creak of an enormous black gauntlet, and before the Warlord was "
        .. "able to whip himself into another of his infamous rages he wisely steps into the shadows.", act = "bristlebane_hides" },
    { 5,  "zone", "Quellious takes Rallos' hand as he menacingly peers around the Arena." },
    { 5,  "quellious", "Now now brother, there's no need for that, for despite our furry-footed friend's reputation I'm certain that "
        .. "he's not behind this unfortunate incident. He's been with us all day, one in which we've seen plenty of blood, and if "
        .. "it's all the same to you - it wouldn't be the end of the world if we were all on our way." },
    { 5,  "zone", "As several agreeable murmurs added to the din the Warlord's fiery temper, as intended, was effortlessly quenched." },
    { 5,  "quellious", "Now unless anyone else has a surrogate champion to put forth, we can meet here on the morrow, to the same "
        .. "ends, as we always have." },
    { 5,  "sirablo_shout", "Me! I've a champion the likes of which neither Norrath nor its Gods've EVER seen!" },
    { 5,  "zone", "The Goddess' head tilts to one side and then the other when a diminutive voice rings out." },
    { 5,  "sirablo", "Wait here!" },
    { 3,  "zone", "Sirablo vanishes into thin air.", act = "golem_appears" },
    { 5,  "zone", "With a derisive laugh Innoruuk slaps Bertoxxulous' back." },
    { 3,  "innoruuk", "Look brother, one of your pathetic pets has a pet, and he thinks it can fight! HAH!" },
    { 3,  "zone", "Several Gods erupt in laughter, Bertoxxulous the loudest of all." },
    { 3,  "sirablo_shout", "He sure can, and it won't even be close! I mean I'm so confident in his ability that I'd wager my finest "
        .. "Chronal Shards and Marks on him, as should you if you're still intent upon following us mere mortals into the Rifts! "
        .. "That is unless you're afraid of them." },
    { 5,  "zone", "As intended the Pantheon fell silent, for unlike the heroic mortals, the Gods had so far been unwilling to "
        .. "investigate the temporal anomalies that continued to plague Norrath." },
    { 5,  "rallos", "It appears as if we can have it both ways sister, for this mortal's abomination is weak, THIS I can feel. After "
        .. "what little blood it harbors has been shed we can be on our way - and as he aptly stated, to greater power in these "
        .. "so-called rifts." },
    { 5,  "zone", "An amused smirk stretched into the Warlord's cheek when not a single God dared to interject." },
    { 10, "rallos", "As I thought, followers all. War awaits us whether we want it or not, on this side and the other, but should we "
        .. "bring it to them victory's all but assured." },
    { 5,  "zone", "Afraid to spark his infamous rage to life the Gods remained silent." },
    { 5,  "rallos", "Let it be shown in the ledger, that today convention has been broken. In place of {hurt} appears newcomer "
        .. "Greuel, a Bone Golem that shall be turned to dust when it fights the mighty {boss}." },
    { 5,  "zone", "The Arena remains dead silent as {boss} appears.", act = "boss_appears" },
    { 10, "rallos", "Now, unless there's any objections, the match shall start in..!" },
    { 5,  "zone", "Silence continues to reign." },
    { 0,  "rallos", "FIVE!" },
    { 2,  "rallos", "FOUR!" },
    { 2,  "rallos", "THREE!" },
    { 2,  "rallos", "TWO!" },
    { 2,  "rallos", "ONE!" },
    { 2,  "rallos", "FIGHT!", act = "fight" },
}
T.lost = {
    { 2, "rallos", "As I thought you pathetic little gnome, MY arena's been defiled by weakness! Now get out of here before I paint "
        .. "the sand with your blood as well!" },
    { 5, "zone", "Sirablo sighs before he steps through a Gate.", act = "sirablo_leaves" },
    { 1, "zone", "A portal opens nearby. Hail it to leave.", act = "over" },
}
T.won = {
    { 2, "rallos", "This has to be Bristlebane's doing, for not only am I never wrong about a foe, but that golem's just a pile of "
        .. "bloody.. ..BONES! Which is FAR less than what'll be left when I'm done with you gnome! Brothers and sisters, to ARMS!" },
    { 5, "zone", "As the Warlord's prolonged bellow shakes the Arena's foundation Quellious places a protective ward around Sirablo.",
        act = "shake" },
    { 5, "quellious", "We've a deal in place with the mortal, and I'll not have my good name once again besmirched by your bloody "
        .. "temper! Control yourself or begone!" },
    { 5, "zone", "Rallos Zek's roar was finally cut short when a portal to the Plane of War closed behind him.", act = "rallos_leaves" },
    { 5, "quellious", "Now, where were we? Ah yes, the fight - a most impressive display to say the least. Take your winnings and run "
        .. "friend, I mean fair is fair, but perhaps you should avoid showing yourself around here until the Warlord's had some time "
        .. "to cool down, aye?" },
    { 5, "zone", "With a nod Sirablo steps through a Gate of his own.", act = "sirablo_returns" },
    { 1, "zone", "Sirablo has your share of the bounty. Hail him to collect it.", act = "over" },
}
T.bounty = "Did I not promise you a king's ransom? Take your share, friend, and let's be gone before the Warlord comes looking!"

-- {x} from vars
function T.fill(text, vars)
    return (text:gsub("{(%w+)}", function(k) return tostring((vars or {})[k] or k) end))
end

return T
