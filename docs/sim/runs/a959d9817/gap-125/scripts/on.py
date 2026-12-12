# on.py <tree>: the three Pile-On switches on in the data (Orb's build's: fall_flight, roof_send, pack_landing)
import sys, os
W = sys.argv[1]
for rel, o, n in [
    ("data/fight/horde.json", '"flight": {"enabled": false, "perSeat": 2},', '"flight": {"enabled": true, "perSeat": 2},'),
    ("data/biomes/roof.json", '  "enabled": false,', '  "enabled": true,'),
    ("data/biomes/packland.json", '  "enabled": false,', '  "enabled": true,'),
]:
    p = os.path.join(W, rel)
    s = open(p, encoding="utf-8", newline="").read()
    assert s.count(o) == 1, (rel, s.count(o))
    open(p, "w", encoding="utf-8", newline="").write(s.replace(o, n))
    print("on:", rel)
