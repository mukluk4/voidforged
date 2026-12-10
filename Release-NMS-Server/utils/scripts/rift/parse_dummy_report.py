#!/usr/bin/env python3
"""Average DPS by class combo per tier from /data/logs/parse_dummy.log (stored 5:00+ arena dummy parses).
Usage: parse_dummy_report.py [logfile]   (no character names are logged or reported)"""
import sys, collections
path = sys.argv[1] if len(sys.argv) > 1 else "/data/logs/parse_dummy.log"
rows = collections.defaultdict(list)
for line in open(path, encoding="utf-8", errors="replace"):
    p = line.rstrip("\n").split("|")
    if len(p) != 7: continue
    tier = int(p[1].split()[1]); rows[(tier, p[4])].append((float(p[6]), int(p[2]), int(p[3])))
for tier in sorted({t for t, _ in rows}):
    print(f"\nTier {tier}")
    print(f"  {'classes':<16}{'parses':>7}{'avg DPS':>12}{'min':>10}{'max':>10}{'avg min':>9}")
    combos = sorted(((c, v) for (t, c), v in rows.items() if t == tier), key=lambda x: -sum(d for d,_,_ in x[1]) / len(x[1]))
    for c, v in combos:
        d = [x[0] for x in v]
        print(f"  {c:<16}{len(v):>7}{sum(d)/len(d):>12,.0f}{min(d):>10,.0f}{max(d):>10,.0f}{sum(x[1] for x in v)/len(v)/60:>9.1f}")
