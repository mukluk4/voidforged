from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from report import compare
data = [
    'de_run_r\t{"uid":"r","char":5,"combo":"CLR/WIZ","gm":false,"result":"timeout","wins":2,"level":65}',
    'de_run_v\t{"uid":"v","char":6,"combo":"CLR/WIZ","gm":false,"result":"void","wins":9,"level":65}',
    'de_round_r_1\t{"uid":"r","round":1,"dps":912}',
    'de_round_v_1\t{"uid":"v","round":1,"dps":10000}'
]
rows = list(compare(data,["date UTC|tier 500|300|65|CLR/WIZ|300000|1000.0","date UTC|tier 500|250|65|CLR/WIZ|1000000|4000"]))
assert rows[1:] == [["CLR/WIZ",1,1000,912,1,2]]
print("PASS: comparison excludes short parses and voids")
