"""Read the Duel of Echoes fight log (JSON lines, written by echo_arena.lua to /data/logs/duel.log).

  python duel_watch.py < duel.log            summary by class combination, then what looks off
  tail -F duel.log | python duel_watch.py -f   one line per finished run, errors and voids at once
"""
import json, sys
from collections import defaultdict
from statistics import median

FAST = 5          # a round shorter than this was no fight
RATE = 40         # Chronal Marks a minute: the server's event pay guideline
OVERHEAD = 60     # cooldown between runs, part of the real time per run

def held_back(run):
    """Why this run looks like holding back on Captain Cuddles to get a weak Echo, or None."""
    won = [x for x in run["rounds"] if x["result"] == "win"]
    sample = run.get("sample", {})
    used = sample.get("used")
    best = max((x["dps"] for x in won if x["seconds"] >= FAST), default=0)
    fast = sum(x["seconds"] < FAST for x in won)
    why = []
    if won and sample.get("why") == "no hits":
        why.append("never hit Cuddles")
    if used and best > 3 * used:
        why.append("measured %s, later did %s dps" % (big(used), big(best)))
    if fast >= 3:
        why.append("%d rounds under %ds" % (fast, FAST))
    return ", ".join(why) or None

def flags(run):
    """Plain-language things worth a look in one finished run."""
    out, rounds, end = [], run["rounds"], run["finish"]
    won = [x for x in rounds if x["result"] == "win"]
    fast = [x["round"] for x in won if x["seconds"] < FAST]
    if fast:
        out.append("rounds under %ds: %s" % (FAST, ",".join(map(str, fast))))
    idle = [x["round"] for x in rounds if x["seconds"] >= 10 and x["taken"] == 0]
    if idle:
        out.append("took no damage in rounds %s" % ",".join(map(str, idle)))
    if end["result"] in ("loss", "timeout") and end["wins"] == 0:
        out.append("lost in round 1")
    minutes = (end["run_s"] + OVERHEAD) / 60
    if (end.get("marks") or 0) / minutes > 1.5 * RATE:
        out.append("paid %d marks a minute (guide %d)" % (end["marks"] / minutes, RATE))
    return out

def big(n):
    return "%.1fM" % (n / 1e6) if n >= 1e6 else "%dk" % (n / 1e3) if n >= 1e4 else "%d" % n

def hurt(rounds):
    by = defaultdict(float)
    for x in rounds:
        for k, n in (x["by"].items() if isinstance(x["by"], dict) else ()):
            by[k] += n
    total = sum(by.values())
    return ", ".join("%s %d%%" % (k, round(100 * n / total)) for k, n in sorted(by.items(), key=lambda i: -i[1])[:3]) if total else "nothing"

def line(run):
    end, rounds = run["finish"], run["rounds"]
    text = "%s (%s)%s: %d won, %s after %d:%02d, %s marks." % (end["name"], end["combo"], " [GM, unpaid]" if end["gm"] else "",
        end["wins"], end["result"], end["run_s"] // 60, end["run_s"] % 60, end.get("marks", "?"))
    if rounds:
        text += " Rounds " + "/".join("%ds" % x["seconds"] for x in rounds) + ". Hurt by " + hurt(rounds) + "."
        if rounds[-1]["result"] != "win" and rounds[-1].get("echo_left") is not None:
            text += " Echo had %d%% left." % rounds[-1]["echo_left"]
    found = flags(run)
    if held_back(run):
        text = "POSSIBLE HOLDING BACK (%s): " % held_back(run) + text
    return text + (" CHECK: " + "; ".join(found) + "." if found else "")

def read(stream, live):
    open_runs, done, bad = {}, [], []
    for raw in stream:
        try:
            x = json.loads(raw)
            run = open_runs.setdefault(x["uid"], {"rounds": []})
            ev = x["ev"]
        except (ValueError, KeyError, TypeError):
            continue
        if ev == "round":
            run["rounds"].append(x)
        elif ev == "sample":
            run["sample"] = x
        elif ev in ("error", "void"):
            text = "%s: %s (%s)%s: %s" % ("ECHO ERROR" if ev == "error" else "VOIDED", x["name"], x["combo"],
                " round %d" % x["round"] if "round" in x else "", x["why"])
            if text not in bad:      # the same error repeats every 5 seconds
                bad.append(text)
                if live: print(text, flush=True)
        elif ev == "finish":
            run["finish"] = x
            done.append(open_runs.pop(x["uid"]))
            if live: print(line(run), flush=True)
    return done, bad, open_runs

def summary(done, bad, unfinished):
    combos = defaultdict(list)
    for run in done:
        if not run["finish"]["gm"] and run["finish"]["result"] != "void":
            combos[run["finish"]["combo"]].append(run)
    print("%-14s %5s %7s %6s %5s %9s %9s  %s" % ("classes", "runs", "median", "best", "lost1", "dps", "marks/min", "hurt by"))
    for combo, runs in sorted(combos.items(), key=lambda i: -median(r["finish"]["wins"] for r in i[1])):
        wins = [r["finish"]["wins"] for r in runs]
        rounds = [x for r in runs for x in r["rounds"]]
        marks = sum(r["finish"].get("marks") or 0 for r in runs)
        minutes = sum(r["finish"]["run_s"] + OVERHEAD for r in runs) / 60
        print("%-14s %5d %7.1f %6d %5d %9s %9.0f  %s" % (combo, len(runs), median(wins), max(wins), wins.count(0),
            big(median([x["dps"] for x in rounds] or [0])), marks / minutes, hurt(rounds)))
    people = defaultdict(list)
    for run in done:
        if not run["finish"]["gm"] and run["finish"]["result"] != "void":
            people[run["finish"]["name"]].append(run)
    print("\nPossible holding back on Captain Cuddles (one run can be luck, a pattern is not):")
    tally = [(sum(bool(held_back(r)) for r in runs), name, runs) for name, runs in people.items()]
    for n, name, runs in sorted((t for t in tally if t[0]), key=lambda t: (-t[0], t[1])):
        marks = sum(r["finish"].get("marks") or 0 for r in runs if held_back(r))
        print("  %s: %d of %d runs, %d marks from them" % (name, n, len(runs), marks))
    if not any(t[0] for t in tally): print("  nobody")
    print()
    for run in done:
        if flags(run) or held_back(run): print("- " + line(run))
    for text in bad: print("- " + text)
    if unfinished: print("- %d runs started and never finished (still going, or the zone went down)" % len(unfinished))

if __name__ == "__main__":
    live = "-f" in sys.argv[1:]
    result = read(iter(sys.stdin.readline, ""), live)
    if not live: summary(*result)
