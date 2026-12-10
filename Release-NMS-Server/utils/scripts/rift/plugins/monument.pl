# Chronal Rift Monuments (design: Desktop\VF Ideas, decisions 2026-11-27).
#
# A fresh Respawning Echo copy has a 20% chance to hold a Chronal Monument at a random spot. One full cycle per
# copy, then it's gone:
#   0 Dormant      10 min   intact, quiet
#   1 Flickering    5 min   zone-wide warnings
#   2 Rift open    30 min   waves of rift-touched mobs, then a Rift Anchor boss. Kill it to win; the timer
#                           running out closes the rift with no reward.
#   3 Echoed       10 min   residue, then the monument fades for good
# Win: every character in the copy who would still get XP from the boss (not gray) gets a random Legendary item from
# Classic-PoP (monument_legendary_pool). Everyone online gets one more stack of Chronal Momentum, a server-wide
# XP buff (stack N = spell 44830 + N - 1, +5% XP per stack, cap 10). The stack count lasts 2 hours from the last win.
# Characters too high to get XP from the zone can't earn anything here.
#
# State is in data buckets per instance id so the copy shutting down while empty doesn't lose it:
#   mon_roll_<inst>  "0" / "1"                 the 20% roll for this copy
#   mon_<inst>       "<state>|<expires>|<x>|<y>|<z>|<h>|<wave>|<boss level>"   state 4 = done
#   monument_stacks  stack count, expires 2h after the last win
# Off until the bucket monuments_enabled is "1" (the 12/6 Sunday step sets it, after the buff spells are in the client).

my $MON_NPC       = 1200132;
my $MON_CHANCE    = 0.20;
my @MON_DUR       = (600, 300, 1800, 600);   # seconds in states 0-3
my $MON_WAVES     = 4;                       # waves before the boss
my $MON_WAVE_SIZE = 3;
my $MON_WAVE_SEC  = 60;
my $MON_BOSS_HP   = 8;                       # boss HP multiplier
my $MON_STACK0    = 44830;                   # Chronal Momentum I
my $MON_MAXSTACK  = 10;
my $MON_STACK_SEC = 7200;

sub MonumentInst  { return plugin::val('$instanceid') || 0; }

sub MonumentGet {
	my $inst = shift;
	my $v = quest::get_data("mon_$inst");
	return () unless $v;
	return split(/\|/, $v);
}

sub MonumentSet {
	my ($inst, @f) = @_;
	quest::set_data("mon_$inst", join("|", @f), "3h");   # outlives the 2h copy
}

sub MonumentIsRespawning {
	my $dz = quest::get_expedition();
	return $dz && $dz->GetName() =~ /\(Respawning\)$/;
}

# global_player EVENT_ENTERZONE
sub MonumentCheck {
	my $inst = MonumentInst();
	return unless $inst && quest::get_data("monuments_enabled") eq "1" && MonumentIsRespawning();
	my $roll = quest::get_data("mon_roll_$inst");
	if ($roll eq "") {
		$roll = rand() < $MON_CHANCE ? "1" : "0";
		quest::set_data("mon_roll_$inst", $roll, "3h");
	}
	return unless $roll eq "1";
	my @s = MonumentGet($inst);
	return if @s && $s[0] >= 4;                                # this copy's cycle is over
	my $entity_list = plugin::val('$entity_list');
	return if $entity_list->GetNPCByNPCTypeID($MON_NPC);
	unless (@s) {
		my @spots = grep { !$_->IsPet() && $_->GetNPCTypeID() != $MON_NPC } $entity_list->GetNPCList();
		return unless @spots;                                  # not populated yet; next entry tries again
		my $p = $spots[int(rand(@spots))];
		@s = (0, time + $MON_DUR[0], $p->GetX(), $p->GetY(), $p->GetZ(), $p->GetHeading(), 0, 0);
		MonumentSet($inst, @s);
	}
	quest::spawn2($MON_NPC, 0, 0, $s[2], $s[3], $s[4], $s[5]);
}

# --- the monument NPC (quests/global/1200132.pl) ---

sub MonumentSpawn {
	my $inst = MonumentInst();
	my @s = MonumentGet($inst);
	if (@s && $s[0] == 2) {                  # the copy shut down mid-rift: its mobs are gone, restart the waves
		$s[6] = 0;
		$s[7] = 0;
		$s[1] = time + $MON_DUR[2] if $s[1] < time + 300;
		MonumentSet($inst, @s);
	}
	quest::settimer("mon_tick", 5);
	MonumentLook(plugin::val('$npc'), $s[0] || 0);
}

sub MonumentLook {
	my ($npc, $state) = @_;
	my @names = ("a Chronal Monument", "a flickering Chronal Monument", "a fractured Chronal Monument",
		"an echoing Chronal Monument");
	$npc->TempName($names[$state] // $names[0]);
}

sub MonumentSay {
	my $text = plugin::val('$text');
	return unless $text =~ /hail/i;
	my @s = MonumentGet(MonumentInst());
	my @lines = ("The stone hums quietly. Something old is sleeping inside it.",
		"The stone shudders. Cracks of violet light crawl across its face.",
		"The monument is torn open. Out-of-time creatures pour through the rift!",
		"The stone is quiet again, but the air still rings with echoes.");
	plugin::val('$client')->Message(15, $lines[$s[0] // 0]);
}

sub MonumentTimer {
	my $npc  = plugin::val('$npc');
	my $inst = MonumentInst();
	my @s = MonumentGet($inst);
	return quest::depop() unless @s && $s[0] < 4;
	my ($state, $exp) = @s;
	my $now = time;

	if ($state == 2) {
		my $boss = MonumentBoss();
		if ($s[7] && !$boss) {                                   # boss spawned and gone: won
			MonumentWin($s[7]);
			return MonumentEnter($npc, $inst, \@s, 3, "The Rift Anchor falls! The monument seals with a ringing echo.");
		}
		if ($now >= $exp) {
			MonumentCleanup();
			return MonumentEnter($npc, $inst, \@s, 3, "The rift collapses before it can be anchored. The moment is lost.");
		}
		my $last = $npc->GetEntityVariable("mon_wave_at") || 0;
		if (!$s[7] && $now >= $last + $MON_WAVE_SEC) {
			$npc->SetEntityVariable("mon_wave_at", $now);
			if ($s[6] < $MON_WAVES) {
				MonumentWave($npc);
				$s[6]++;
				quest::ze(15, "Wave " . $s[6] . " of rift-touched creatures pours from the fractured monument!");
			} else {
				$s[7] = MonumentSpawnBoss($npc);
				quest::ze(15, "A Rift Anchor tears its way out of the monument. Destroy it before the rift closes!");
			}
			MonumentSet($inst, @s);
		}
		return;
	}
	return if $now < $exp;
	if    ($state == 0) { MonumentEnter($npc, $inst, \@s, 1, "The ground trembles. A Chronal Monument begins to flicker..."); }
	elsif ($state == 1) { MonumentEnter($npc, $inst, \@s, 2, "The Chronal Monument fractures! A rift tears open!"); }
	else {
		$s[0] = 4;
		MonumentSet($inst, @s);
		quest::ze(15, "The echoes fade. The Chronal Monument crumbles to dust.");
		quest::depop();
	}
}

sub MonumentEnter {
	my ($npc, $inst, $s, $state, $msg) = @_;
	$s->[0] = $state;
	$s->[1] = time + $MON_DUR[$state];
	MonumentSet($inst, @$s);
	MonumentLook($npc, $state);
	quest::ze(15, $msg);
}

sub MonumentRiftMobs {
	my $entity_list = plugin::val('$entity_list');
	return grep { $_->GetEntityVariable("mon_rift") eq "1" } $entity_list->GetNPCList();
}

sub MonumentBoss {
	my ($b) = grep { $_->GetEntityVariable("mon_boss") eq "1" } MonumentRiftMobs();
	return $b;
}

sub MonumentCleanup {
	$_->Depop() foreach MonumentRiftMobs();
}

# Zone's own fighters, not pets, quest NPCs, merchants, raid targets or the monument's own spawns.
sub MonumentPool {
	my $entity_list = plugin::val('$entity_list');
	return grep {
		!$_->IsPet() && $_->GetNPCTypeID() != $MON_NPC && $_->GetClass() < 20 && !$_->IsRaidTarget()
			&& $_->GetEntityVariable("mon_rift") ne "1" && $_->GetLevel() > 0
	} $entity_list->GetNPCList();
}

sub MonumentNear {
	my $npc = shift;
	my $entity_list = plugin::val('$entity_list');
	my @c = grep { $_->CalculateDistance($npc->GetX(), $npc->GetY(), $npc->GetZ()) < 300 } $entity_list->GetClientList();
	return @c;
}

sub MonumentPlace {
	my ($npc, $type, $r) = @_;
	my $a = rand(6.283);
	my $id = quest::spawn2($type, 0, 0, $npc->GetX() + cos($a) * $r, $npc->GetY() + sin($a) * $r, $npc->GetZ(), $npc->GetHeading());
	my $m = plugin::val('$entity_list')->GetNPCByID($id);
	return unless $m;
	$m->SetEntityVariable("mon_rift", "1");
	$m->TempName("a rift-touched " . $m->GetCleanName()) if $m->GetCleanName() !~ /^rift/i;
	my @near = MonumentNear($npc);
	$m->AddToHateList($near[int(rand(@near))], 1) if @near;
	return $m;
}

sub MonumentWave {
	my $npc = shift;
	my @pool = MonumentPool();
	return unless @pool;
	MonumentPlace($npc, $pool[int(rand(@pool))]->GetNPCTypeID(), 25) for 1 .. $MON_WAVE_SIZE;
}

sub MonumentSpawnBoss {
	my $npc = shift;
	my @pool = sort { $b->GetLevel() <=> $a->GetLevel() } MonumentPool();
	return 0 unless @pool;
	my $boss = MonumentPlace($npc, $pool[0]->GetNPCTypeID(), 15);
	return 0 unless $boss;
	$boss->SetEntityVariable("mon_boss", "1");
	$boss->TempName("Rift Anchor");
	$boss->ModifyNPCStat("max_hp", int($boss->GetMaxHP() * $MON_BOSS_HP));
	$boss->SetHP($boss->GetMaxHP());
	return $boss->GetLevel();
}

sub MonumentWin {
	my $boss_level = shift;
	my $entity_list = plugin::val('$entity_list');
	my $db = plugin::LoadMysql();
	foreach my $c ($entity_list->GetClientList()) {
		if (lc($c->GetConsiderColor($boss_level)) eq "gray") {
			$c->Message(15, "You are too powerful for this era. The monument's reward passes you by.");
			next;
		}
		my $item = 0;
		if ($db) {
			my $q = $db->prepare("SELECT item_id FROM monument_legendary_pool ORDER BY RAND() LIMIT 1");
			$q->execute();
			($item) = $q->fetchrow_array();
			$q->finish();
		}
		if ($item) {
			$c->SummonItem($item);
			$c->Message(15, "The monument's echo leaves something behind for you.");
		}
	}
	$db->disconnect() if $db;

	# Chronal Momentum: one more stack, server-wide; the higher stack overwrites the lower in every buff window
	my $n = (quest::get_data("monument_stacks") || 0) + 1;
	$n = $MON_MAXSTACK if $n > $MON_MAXSTACK;
	quest::set_data("monument_stacks", $n, $MON_STACK_SEC . "s");
	my $spell = $MON_STACK0 + $n - 1;
	my $left = quest::get_global_buff($spell) - time;
	$left = 0 if $left < 0;
	quest::add_global_buff($spell, $MON_STACK_SEC - $left) if $MON_STACK_SEC > $left;
	quest::reload_global_buffs();
	quest::we(15, "A Chronal Monument has been anchored! Chronal Momentum grows to $n stack" . ($n == 1 ? "" : "s")
		. " (+" . ($n * 5) . "% experience for everyone, 2 hours).");
}

return 1;
