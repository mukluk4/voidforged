# Chronal Monument (Respawning Echo copies, 20% chance). All logic in plugins/monument.pl.
sub EVENT_SPAWN { plugin::MonumentSpawn(); }
sub EVENT_SAY   { plugin::MonumentSay(); }
sub EVENT_TIMER { plugin::MonumentTimer(); }
