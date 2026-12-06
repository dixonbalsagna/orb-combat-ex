"""w8_edit.py <tree>: Game Design's window 8 climb lever (rulings-2026-12-05.md): ai.json levels.medium.brawl tapGap 8 -> 10, tapGapMax 11 -> 12, with the note's history."""
import sys, os
p = os.path.join(sys.argv[1], "data/director/ai.json")
s = open(p, encoding="utf-8").read()
A = '"brawl": {"tapGap": 8, "tapGapMax": 11, "paceMatch": {"enabled": true, "floor": 12, "ceiling": 30, "windowSec": 3, "noHuman": 8, "_note": "X-06 candidate (Encounter, 2026-11-21): '
NOTE = ("Window 8 (Game Design, rulings-2026-12-05.md, the climb): tapGap 10 and tapGapMax 12 (8 and 11 until window 8). "
        "Against a player a string's gap is the paced one, never under floor 12, so both values sit under it there; three waits read tapGap "
        "directly (after a riposte, a dig-in at a rival with no tap pace, a signature pick) and are 2 ticks longer. Encounter's check, "
        "2026-12-05: against the scripted masher and beam player the computer's light-tap gaps in a brawl hardly move (median 10 to 11 and "
        "10 to 10 ticks, mean +0.1 and +0.3), so it stays paced. Computer-against-computer strings slow, and noHuman 8 sits under tapGap, "
        "so it no longer binds. ")
B = '"brawl": {"tapGap": 10, "tapGapMax": 12, "paceMatch": {"enabled": true, "floor": 12, "ceiling": 30, "windowSec": 3, "noHuman": 8, "_note": "' + NOTE + 'X-06 candidate (Encounter, 2026-11-21): '
assert s.count(A) == 1, s.count(A)
assert '"' not in NOTE
s = s.replace(A, B)
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("w8_edit ok")
