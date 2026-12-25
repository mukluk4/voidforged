"""Compare level 65 Duel buckets (key TAB JSON) with parse_dummy.log."""
import argparse
import csv
import json
import statistics
import sys
from collections import defaultdict

def compare(buckets, dummy):
    runs, rounds = {}, {}
    for line in buckets:
        key, _, value = line.strip().partition("\t")
        if key.startswith("de_run_"):
            r = json.loads(value)
            if not r["gm"] and r["result"] != "void" and r["level"] == 65:
                runs[r["uid"]] = r
        elif key.startswith("de_round_"):
            rounds[key] = json.loads(value)
    best = defaultdict(lambda: defaultdict(int))
    for r in runs.values():
        players = best[r["combo"]]
        players[r["char"]] = max(players[r["char"]], r["wins"])
    baseline, combat = defaultdict(list), defaultdict(list)
    for line in dummy:
        fields = line.strip().split("|")
        if len(fields) == 7 and fields[1] == "tier 500" and fields[3] == "65" and int(fields[2]) >= 300:
            baseline[fields[4]].append(float(fields[-1]))
    for row in rounds.values():
        if row["uid"] in runs:
            combat[runs[row["uid"]]["combo"],row["round"]].append(row["dps"])
    def average(values):
        return round(statistics.mean(values), 2) if values else ""
    yield ["combo","round","dummy_dps","duel_dps","attempts","mean_personal_best"]
    for combo,n in sorted(combat):
        values = combat[combo,n]
        yield [combo,n,average(baseline[combo]),average(values),len(values),average(best[combo].values())]

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("buckets", type=argparse.FileType("r", encoding="utf-8-sig"))
    parser.add_argument("dummy", type=argparse.FileType("r", encoding="utf-8-sig"))
    args = parser.parse_args()
    csv.writer(sys.stdout, lineterminator="\n").writerows(compare(args.buckets,args.dummy))
