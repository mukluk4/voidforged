import io, pathlib, sys
from contextlib import redirect_stdout
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent.parent))
import json, duel_watch as W
def ev(uid, kind, **k): return json.dumps({"uid": uid, "ev": kind, "at": 1, "name": "Test", "combo": "WAR", "gm": False, **k})
def rnd(uid, n, s, dps, res="win", taken=9, **k): return ev(uid, "round", round=n, seconds=s, dps=dps, result=res, taken=taken, by={"strikes": 3, "spells": 1} if taken else [], **k)
log = "\n".join([
    ev("a", "sample", rate=100, used=5000, why="no hits"), rnd("a", 1, .5, 9e5), rnd("a", 2, 30, 9e5, taken=0),
    ev("a", "error", round=2, why="boom"), ev("a", "error", round=2, why="boom"), "not json", "[]",
    rnd("a", 3, 20, 1e5, "loss", echo_left=40), ev("a", "finish", result="loss", wins=2, fight_s=30, run_s=60, marks=150),
    ev("b", "void", why="gear changed"), ev("b", "finish", result="void", wins=0, fight_s=0, run_s=1, marks=0),
    rnd("c", 1, 31, 1e6)])
out = io.StringIO()
with redirect_stdout(out): done, bad, left = W.read(io.StringIO(log), True)
text = out.getvalue()
for want in ("2 won, loss after 1:00, 150 marks", "Echo had 40% left", "rounds under 5s: 1", "POSSIBLE HOLDING BACK (never hit Cuddles, measured 5000, later did 900k dps): Test",
             "no damage in rounds 2", "paid 75 marks a minute", "Hurt by strikes 75%", "VOIDED: Test (WAR): gear changed"): assert want in text, (want, text)
assert text.count("ECHO ERROR") == 1 and len(done) == 2 and list(left) == ["c"]
out = io.StringIO()
with redirect_stdout(out): W.summary(done, bad, left)
assert "1 runs started and never finished" in out.getvalue() and "WAR                1     2.0" in out.getvalue(), out.getvalue()
assert "Test: 1 of 1 runs, 150 marks from them" in out.getvalue()
def run(rounds, why="measured", used=1e6): return {"sample": {"why": why, "used": used}, "rounds": [{"result": "win", "seconds": s, "dps": d} for s, d in rounds]}
assert W.held_back(run([(7, 2.9e6), (9, 1e6), (2, 6e7), (30, 1e6)])) is None          # an honest strong run with one lucky burst
assert W.held_back(run([(1, 9e6)] * 3)) == "3 rounds under 5s"                      # leaves before a real fight
assert W.held_back(run([], "no hits", 5000)) is None                                # just stood there and lost
print(out.getvalue()); print("PASS: watch")
