"""hg_climb.py <tree>: floorlift_check counts the bed's climb under a sideways move like the floor's: the part of his rise up to the ground where
he ends is solid ground carrying him, not the floor's rate (the in-bed fix puts a parted body on the bed where it moves him)."""
import sys, os
p = os.path.join(sys.argv[1], "sim/director/tools/floorlift_check.gd")
s = open(p, encoding="utf-8").read()
a = "\t\t\tvar climb: float = maxf(0.0, maxf(fl1, flStep) - float(p[5]))\n"
assert s.count(a) == 1, s.count(a)
s = s.replace(a, a + "\t\t\t# ... or the bed's climb: a move that ends on a bed higher than where he started is the solid ground carrying him up to it, not the\n"
              "\t\t\t# floor's rate (the mood window's read, 2026-12-06: a clinch's parting puts him on the bed where it moves him, and the brawl's pull\n"
              "\t\t\t# then shifts him 0.3 along it, so he ends 0.1 over the bed after a 10.2 rise onto it).\n"
              "\t\t\tclimb = maxf(climb, WorldTerrain.groundY(S, f.x, f.z) - float(p[1]))\n")
open(p, "w", encoding="utf-8", newline="\n").write(s)
print("hg_climb ok")
