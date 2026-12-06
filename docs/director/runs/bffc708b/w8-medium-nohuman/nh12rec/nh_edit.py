"""nh_edit.py <tree>: Game Design's window 8 climb (rulings-2026-12-05.md): ai.json levels.medium.brawl.paceMatch.noHuman 8 -> 12, with the note's history."""
import sys, os
p = os.path.join(sys.argv[1], "data/director/ai.json")
s = open(p, encoding="utf-8").read()
A = '"brawl": {"tapGap": 8, "tapGapMax": 11, "paceMatch": {"enabled": true, "floor": 12, "ceiling": 30, "windowSec": 3, "noHuman": 8, "_note": "X-06 candidate (Encounter, 2026-11-21): '
NOTE = ("Window 8 (Game Design, rulings-2026-12-05.md, the climb): noHuman 12, Medium's own floor, the same rule as Easy's (8 until window 8, "
        "Medium's tapGap floor). Against a player noHuman isn't read: Encounter's check, 2026-12-05, 12 of 12 matches against the scripted masher "
        "and beam player identical. A computer against another computer now throws its brawl strings at least 12 ticks apart: brawl blows a minute "
        "319 to 252, and Medium computer-only length median 334 to 365 s on 30 seeds; match_end_check and floorlift_check pass. ")
B = A.replace('"noHuman": 8, "_note": "', '"noHuman": 12, "_note": "' + NOTE)
assert s.count(A) == 1 and '"' not in NOTE
open(p, "w", encoding="utf-8", newline="\n").write(s.replace(A, B))
print("nh_edit ok")
