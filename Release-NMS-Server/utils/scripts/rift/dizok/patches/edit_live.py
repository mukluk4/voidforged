"""edit_live.py <herald|player|44892|5824|weekly> <in> <out>: adds this event's lines to a copy of a live file.
Finds its place by text, not line number, and stops without writing if the file does not fit or already has the lines."""
import re, sys
kind, src, dst = sys.argv[1:]
s = open(src, encoding='utf-8', newline='').read()
nl = '\r\n' if '\r\n' in s else '\n'
s = s.replace('\r\n', '\n')
def before(anchor, text):
    global s
    if s.count(anchor) != 1: sys.exit(f'{src}: "{anchor.strip()}" found {s.count(anchor)} times, expected 1. Nothing written.')
    s = s.replace(anchor, text + anchor)
if 'dizok' in s.lower() or 'dz_inst_' in s: sys.exit(f'{src}: the event is already in this file. Nothing written.')
BLOCK = ('    # Blocked inside The Essence of Di`zok (Chardok and Arena Two instance version 66).\n'
         '    if (($zoneid == 103 || $zoneid == 180) && $instanceversion == 66) {\n'
         '        $client->Message(13, "Sirablo needs you here. Leave through the Way Home portal.");\n'
         '        return;\n    }\n')
if kind == 'herald':
    before('local function link(text)', '-- The Essence of Di`zok (rift/dizok, 2026-12-24): lines starting "dizok"; loaded with pcall like the others\n'
           'local dz_ok, dzhub = pcall(require, "dizok_hub")\nif not dz_ok then dzhub = nil end\n\n')
    before('    -- GM: "seb close <inst>"', '    if dzhub and dzhub.on_say(npc, client, msg) then return end   -- before Seb: its words match anywhere in a line\n')
    before('        -- Event hub: one link per event', '        if dzhub then dzhub.claim(client) end   -- marks owed from a hunt or bout\n')
    before('        if #links == 0 then', '        local dz = dzhub and dzhub.menu_link(client)\n        if dz then links[#links + 1] = dz end\n')
elif kind == 'player':
    m = re.findall(r"sub InGreaterRift \{\n.*?ne ''\)\);\n\}", s, re.S)
    if len(m) != 1: sys.exit(f'{src}: sub InGreaterRift not found as expected. Nothing written.')
    s = s.replace(m[0], m[0][:-len('));\n}')] + ' || quest::get_data("dz_inst_$instanceid") ne \'\'));\n}')
elif kind == '44892': before('    # Blocked inside the Siege of Seb', BLOCK)
elif kind == '5824': before('    # Arrival spot in zone 151 (Bazaar)', BLOCK + '\n')
elif kind == 'weekly': before('    seb       = "Siege of Sebilis",', '    dizok     = "The Essence of Di`zok",\n')
else: sys.exit('unknown kind')
open(dst, 'w', encoding='utf-8', newline='').write(s.replace('\n', nl))
