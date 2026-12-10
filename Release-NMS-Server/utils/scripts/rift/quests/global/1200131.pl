# World`s_Best_Wizard: the Wandering Girplan (wizard form first). All logic in plugins/girplan.pl.
sub EVENT_SPAWN       { plugin::GirplanSpawn(); }
sub EVENT_SAY         { plugin::GirplanSay(); }
sub EVENT_COMBAT      { plugin::GirplanCombat(); }
sub EVENT_TIMER       { plugin::GirplanTimer(); }
sub EVENT_DEATH       { plugin::GirplanDeath(); }
sub EVENT_ITEM        { plugin::GirplanItem(\%itemcount); }
