# The Wandering Girplan: a level 80 Girplan ("Top Ten Tank" or "World's Best Wizard") that roams one
# random open Classic-PoP zone each week. Hail him: "Bruh", and he teleports away. Fight him: a form-swap
# fight, 100 Chronal Prisms each on the kill. Any interaction locks him out for everyone until the weekly
# reset (the Sunday reboot). Hand him a SunnyD (810107) and he sends you alone to Toybox Meadow (916);
# that does not lock him out for anyone else.
#
# State lives in data buckets so restarts don't bring him back mid-week:
#   girplan_week  "<zone>|<npc id>"  this week's zone and form, expires at the weekly reset
#   girplan_done  "1"                someone interacted with him this week, expires at the weekly reset

my @GIRPLAN_IDS      = (1200130, 1200131);   # Top_Ten_Tank, World`s_Best_Wizard
my $GIRPLAN_PRISMS   = 100;
my $GIRPLAN_CURRENCY = 3;                    # Chronal Prisms (item 800005)
my $GIRPLAN_SWAP_SEC = 20;                   # form swap interval in combat
my %GIRPLAN_SPELLS   = (nuke => 3332, pbae => 733);   # Tears of Marr, Supernova (wizard form)

# Open zones he can roam (expansion 0-4, version 0, with wander paths). No cities, hubs, the Bazaar,
# PoK, PoTranquility, tutorial, Shadowrest, Time or the Void. Edit freely; the next weekly pick uses it.
my @GIRPLAN_ZONES = qw(
	airplane beholder blackburrow butcher cauldron cazicthule commons crushbone eastkarana ecommons erudsxing
	everfrost fearplane feerrott gfaydark gukbottom guktop hateplane hateplaneb highkeep hole innothule
	jaggedpine kedge kithicor lakerathe lavastorm lfaydark misty nedaria northkarana nro oasis oot
	qcat qey2hh1 qeytoqrg rathemtn runnyeye soldunga soldungb southkarana sro steamfont tox unrest
	burningwood charasis citymist dalnir dreadlands droga emeraldjungle fieldofbone firiona frontiermtns
	kaesora karnor kurn lakeofillomen nektulos nurga overthere sebilis skyfire swampofnohope timorous
	trakanon veeshan warslikswood
	cobaltscar crystal eastwastes frozenshadow greatdivide growthplane iceclad kael mischiefplane necropolis
	sirens skyshrine sleeper stonebrunt templeveeshan veksar wakening warrens westwastes
	acrylia akheva dawnshroud fungusgrove griegsend grimling hollowshade letalis maiden mseru
	netherbian paludal scarlet shadeweaver sseru tenebrous thegrey twilight umbral vexthal
	bothunder codecay hohonora pojustice poair podisease poeartha pofire poinnovation ponightmare postorms
	potactics povalor powater solrotower
);

# Seconds until the weekly reset: Sunday 12:00 UTC (the 06:00 Central reboot, CST; an hour after it in CDT).
sub GirplanUntilReset {
	my $now = time;
	my @t = gmtime($now);
	my $days = (7 - $t[6]) % 7;                       # days until Sunday
	my $reset = $now - ($t[2] * 3600 + $t[1] * 60 + $t[0]) + $days * 86400 + 12 * 3600;
	$reset += 7 * 86400 if $reset <= $now;
	return $reset - $now;
}

# This week's "zone|npc id", picking one if the week has none yet.
sub GirplanWeek {
	my $week = quest::get_data("girplan_week");
	return $week if $week;
	my $zone = $GIRPLAN_ZONES[int(rand(@GIRPLAN_ZONES))];
	my $id   = $GIRPLAN_IDS[int(rand(@GIRPLAN_IDS))];
	$week = "$zone|$id";
	quest::set_data("girplan_week", $week, GirplanUntilReset() . "s");
	return $week;
}

# Clients on his hate list (GetHateListClients hands back HateEntry objects, not clients).
sub GirplanFoes {
	my $npc = shift;
	return grep { $_ } map { my $e = $_->GetEnt(); $e ? $e->CastToClient() : undef } $npc->GetHateListClients();
}

sub GirplanLock {
	quest::set_data("girplan_done", "1", GirplanUntilReset() . "s");
}

# global_player EVENT_ENTERZONE: spawn him on a random wander path if this is his zone this week.
sub GirplanCheck {
	my $client = shift;
	my $zonesn     = plugin::val('$zonesn');
	my $instanceid = plugin::val('$instanceid');
	my $zonever    = plugin::val('$instanceversion') || 0;
	return if $instanceid || $zonever;                     # open zones only
	return if quest::get_data("girplan_done");
	my ($zone, $id) = split(/\|/, GirplanWeek());
	return unless $zone eq $zonesn;
	my $entity_list = plugin::val('$entity_list');
	foreach my $gid (@GIRPLAN_IDS) {
		return if $entity_list->GetNPCByNPCTypeID($gid);   # already up
	}
	my @walkers = grep { $_->GetGrid() > 0 && !$_->IsPet() } $entity_list->GetNPCList();
	return unless @walkers;                                # zone not populated yet; next entry tries again
	my $w = $walkers[int(rand(@walkers))];
	quest::spawn2($id, $w->GetGrid(), 0, $w->GetX(), $w->GetY(), $w->GetZ(), $w->GetHeading());
}

sub GirplanForm {
	my ($npc, $form) = @_;
	$npc->SetEntityVariable("girplan_form", $form);
	if ($form eq "tank") {
		$npc->SetSpecialAbility(19, 1);    # immune to melee: spells only
		$npc->SetSpecialAbility(20, 0);
		$npc->SetSpecialAbility(3, 1);     # rampage
		$npc->SetSpecialAbility(4, 1);     # area rampage
		$npc->Emote("plants his feet and flexes. Weapons bounce off him. Only magic will do now!");
	} else {
		$npc->SetSpecialAbility(19, 0);
		$npc->SetSpecialAbility(20, 1);    # immune to magic: melee only
		$npc->SetSpecialAbility(3, 0);
		$npc->SetSpecialAbility(4, 0);
		$npc->Emote("pulls out a pointy hat. Spells fizzle around him. Hit him with something!");
	}
}

sub GirplanSpawn {
	my $npc = plugin::val('$npc');
	GirplanForm($npc, $npc->GetNPCTypeID() == $GIRPLAN_IDS[0] ? "tank" : "wizard");
}

sub GirplanSay {
	my $npc  = plugin::val('$npc');
	my $text = plugin::val('$text');
	return unless $text =~ /hail/i && !$npc->IsEngaged();
	quest::say("Bruh.");
	$npc->Emote("vanishes in a flash of light.");
	GirplanLock();
	quest::depop();
}

sub GirplanCombat {
	my $npc = plugin::val('$npc');
	if (plugin::val('$combat_state')) {
		GirplanLock();                     # engaged: gone for the week whatever happens
		quest::settimer("girplan_swap", $GIRPLAN_SWAP_SEC);
		quest::settimer("girplan_cast", 6);
		quest::settimer("girplan_destroy", 2);
		quest::shout("Bruh. You really want to do this?");
	} else {
		quest::stoptimer("girplan_swap");
		quest::stoptimer("girplan_cast");
		quest::stoptimer("girplan_destroy");
		$npc->Emote("shrugs, says 'Bruh', and teleports away.");
		quest::depop();
	}
}

sub GirplanTimer {
	my $npc   = plugin::val('$npc');
	my $timer = plugin::val('$timer');
	return unless $npc->IsEngaged();
	if ($timer eq "girplan_destroy") {       # nobody beats him: 2 seconds in, everyone fighting him dies
		quest::stoptimer("girplan_destroy");
		quest::shout("BRUH.");
		$npc->Emote("snaps his fingers. Reality folds in on everyone who dared.");
		$_->Kill() foreach GirplanFoes($npc);
		return;
	}
	my $form = $npc->GetEntityVariable("girplan_form");
	if ($npc->GetHPRatio() < 25 && !$npc->GetEntityVariable("girplan_enraged")) {
		$npc->SetEntityVariable("girplan_enraged", "1");
		quest::settimer("girplan_swap", 8);
		$npc->Emote("stops holding back. Bruh.");
	}
	if ($timer eq "girplan_swap") {
		GirplanForm($npc, $form eq "tank" ? "wizard" : "tank");
	} elsif ($timer eq "girplan_cast" && $form eq "wizard") {
		my @targets = GirplanFoes($npc);
		for (1 .. 3) {
			last unless @targets;
			my $t = splice(@targets, int(rand(@targets)), 1);
			$npc->SpellFinished($GIRPLAN_SPELLS{nuke}, $t);
		}
		$npc->SpellFinished($GIRPLAN_SPELLS{pbae}, $npc);
	}
}

sub GirplanDeath {
	my $npc = plugin::val('$npc');
	foreach my $c (GirplanFoes($npc)) {
		$c->AddAlternateCurrencyValue($GIRPLAN_CURRENCY, $GIRPLAN_PRISMS);
		$c->Message(15, "You defeated the Wandering Girplan and earned $GIRPLAN_PRISMS Chronal Prisms.");
	}
	quest::we(15, "The Wandering Girplan has been defeated! Bruh.");
}

return 1;

# SunnyD hand-in: a fresh solo instance of Toybox Meadow for the giver, at a random start point.
my $GIRPLAN_SUNNYD      = 810107;
my $GIRPLAN_TOYBOX      = 'toybox';
my $GIRPLAN_TOYBOX_ID   = 916;
my $GIRPLAN_TOYBOX_SECS = 7200;   # 2 hours
my @GIRPLAN_TOYBOX_STARTS = ([309.5, -1003.3, 3.0], [-1023.7, 233.6, 2.4], [714.2, 769.7, 4.8]);

sub GirplanItem {
	my $npc       = plugin::val('$npc');
	my $client    = plugin::val('$client');
	my $itemcount = shift;
	if (plugin::check_handin($itemcount, $GIRPLAN_SUNNYD => 1)) {
		# Toybox Meadow is a Hailstone-only zone: RoF2 can't load it, so keep the drink (bucket set by
		# Hailstone's add-on hello, same check as hailstone_gate.lua; GMs pass)
		if ($client->Admin() < 80 && ($client->GetBucket("nms_hailstone") // '') ne '1') {
			quest::say("Bruh, your eyes can't even SEE rainbows that bright. Come back with the Hailstone client.");
			quest::summonitem($GIRPLAN_SUNNYD);
			return;
		}
		quest::say("Bruh. BRUH. Is that... SunnyD? Hold still, this might tickle.");
		$npc->Emote("chugs the SunnyD and tears a rainbow-coloured hole in the air.");
		my $inst = quest::CreateInstance($GIRPLAN_TOYBOX, 0, $GIRPLAN_TOYBOX_SECS);
		if ($inst) {
			$client->AssignToInstance($inst);
			my $s = $GIRPLAN_TOYBOX_STARTS[int(rand(@GIRPLAN_TOYBOX_STARTS))];
			$client->MovePCInstance($GIRPLAN_TOYBOX_ID, $inst, $s->[0], $s->[1], $s->[2], 0);
		} else {
			quest::say("Huh. The rainbow's broken. Keep your drink.");
			quest::summonitem($GIRPLAN_SUNNYD);
		}
		return;
	}
	plugin::return_items($itemcount);
}

1;
