#!/usr/bin/env python3
"""Writes 2026_12_24_01_dizok.sql from the nameds in lua_modules/dizok_config.lua. Run after changing that list."""
import re, pathlib
here = pathlib.Path(__file__).parent
ORIG = {  # event npc id -> Chardok's own named it copies
 1211220:103212,1211221:103172,1211222:103143,1211223:103051,1211224:103175,1211225:103053,1211226:103169,1211227:103197,
 1211228:103219,1211229:103206,1211230:103184,1211231:103220,1211232:103195,1211233:103170,1211234:103139,1211235:103163,
 1211236:103198,1211237:103171,1211238:103177,1211239:103180,1211240:103191,1211241:103211,1211242:103217,1211243:103215,
 1211244:103080,1211245:103085,1211246:103087,1211247:103088,1211248:103152,1211249:103126,1211250:103127,1211251:103128,
 1211252:103274,1211253:103200,1211254:103056,1211255:103055}
cfg = (here.parent / "lua_modules/dizok_config.lua").read_text(encoding="utf-8")
named = re.findall(r'\{ npc = (\d+), cluster = \d, name = "([^"]+)"', cfg)
assert len(named) == 36 and {int(i) for i, _ in named} == set(ORIG)
rows = ",\n".join(f"  ({i}, {ORIG[int(i)]}, '{n.replace(' ', '_')}')" for i, n in named)
(here / "2026_12_24_01_dizok.sql").write_text((here / "template.sql").read_text(encoding="utf-8").replace("@@NAMED@@", rows), encoding="utf-8", newline="\n")
