"""box_lane_edit.py <tree>: a street lane skips the contact sweep only while the line is the first frame's (SimBox.lineTurned). Scratch tool."""
import os, sys
root = sys.argv[1]
def edit(rel, reps):
    p = os.path.join(root, rel); t = open(p, encoding="utf-8", newline="").read()
    for a, b in reps:
        n = t.count(a); assert n == 1, (rel, n, a[:80]); t = t.replace(a, b)
    open(p, "w", encoding="utf-8", newline="").write(t)
edit("sim/core/fighter.gd", [
("## His centre keeps SimDepth.rx and rz (the body's half extents, and the data's margin at least) from a face. In a street\n## lane, where World builds nothing, no sweep is made.\nstatic func contact(S: SimState, f, x0: float, y0: float, z0: float) -> void:\n\tif SimDepth.clearStreet(z0, f.z):\n\t\treturn\n",
 "## His centre keeps SimDepth.rx and rz (the body's half extents, and the data's margin at least) from a face. In a street\n## lane, where World builds nothing, no sweep is made, while the line is the first frame's: once a swing has turned it, a\n## turned building's drawn footprint can lie over a lane (the lanes are depth bands of the line; the towns turn with the\n## planet), so the sweep runs there as anywhere (SimBox.lineTurned; World's BOXTURNWORLD walks, 2026-12-01).\nstatic func contact(S: SimState, f, x0: float, y0: float, z0: float) -> void:\n\tif SimDepth.clearStreet(z0, f.z) and not SimBox.lineTurned(S):\n\t\treturn\n"),
])
edit("sim/core/box.gd", [
("## turnAt, for a caller", "## turnAt, for a caller") if False else
("## footAt, for a caller without q . (the line's pole) to hand (SimState._bindPoses).",
 "## The line isn't the first frame's: a swing has turned it, so a footprint can be turned, and lie over a street lane (SimFighter.contact).\n## The same test as footAt's square rule, on the poles alone: a few sums.\nstatic func lineTurned(S: SimState) -> bool:\n\tif S.frame == null or S.frame0 == null:\n\t\treturn false\n\tvar f0 = S.frame0\n\tvar fr = S.frame\n\tvar ex: float = (fr.ty * fr.pz - fr.tz * fr.py) - (f0.ty * f0.pz - f0.tz * f0.py)\n\tvar ey: float = (fr.tz * fr.px - fr.tx * fr.pz) - (f0.tz * f0.px - f0.tx * f0.pz)\n\tvar ez: float = (fr.tx * fr.py - fr.ty * fr.px) - (f0.tx * f0.py - f0.ty * f0.px)\n\treturn ex * ex + ey * ey + ez * ez >= SAME_LINE\n\n\n## footAt, for a caller without q . (the line's pole) to hand (SimState._bindPoses)."),
])
print("ok")
