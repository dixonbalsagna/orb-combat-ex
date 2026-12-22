#!/usr/bin/env python3
"""The arithmetic behind docs/combat/the-throw.md: a body thrown along the ground, by angle, height, slope and tier. No Godot, no runs.
It uses ground_table.py's flight, then contact.gd's landing bands and stepContact's braking (with the slope's pull), and Game Design's trench
sizes as World's parked trench.json has them. Usage: python throw_table.py"""
import json, math, os
import ground_table as g
R = g.R; BH = g.BH; DT = g.DT
C = g.C; S = C["surfaces"]; ROCK, SOIL = S["rock"]["brake"], S["soil"]["brake"]
GRAV, MU, KV, STOP, WALL = 1000.0, 1200.0, 1.2, C["leave"]["stop"], C["leave"]["wall"]
def slide(vN, tv, brake, slope):
    """(length in bh, seconds) of a skid at vN on a steady slope (rise over run, up is plus). Braking turns to a tumble's under skidToTumble."""
    x = t = 0.0; v = vN; cap = vN * C["slope"]["speedCap"]; roll = 0.0
    while v > STOP and t < C["journey"]["maxSeconds"]:
        tum = v < C["bands"]["skidToTumble"]
        a = MU * brake + KV * v + GRAV * slope
        if tum:
            a *= C["tumble"]["brakeMul"]; roll += DT
            if roll >= C["tumble"]["maxSeconds"]: break
        v2 = min(cap, max(0.0, v - a * DT)); x += (v + v2) * 0.5 * tv * DT; v = v2; t += DT
    return x / BH, t
def trench(F, ground):
    b = {"w": 3.1, "wp": 0.31, "d": 0.8, "dp": 0.5}; gw, gd = {"soil": (1.0, 1.0), "rock": (0.8, 1.0)}[ground]
    w = b["w"] * (F / 5.9) ** b["wp"] * gw; d = b["d"] * (F / 5.9) ** b["dp"] * gd
    return max(w, 2 * 1.5 * d / 0.95), d   # World's side guard (maxSide 0.95): no side reaches 45 degrees, so a deep trench is made wider
def C2(tier, power):
    st = json.load(open(os.path.join(R, "data/director/stick.json"), encoding="utf-8"))["strikeStages"]["stageTicks"]
    lv = g.P["level"]["tierShare"] * (tier - 1) / 3 + g.P["level"]["powerShare"] * power / 100
    n = 2 + int(math.floor(4 * lv + 0.5)); return "stage %d, %.1f s" % (n, st[n - 1] / 60)
def kind(rel, tier):
    s2 = math.sin(math.radians(rel)) ** 2
    if s2 >= C["bands"]["slamSin2"]: return "slam"
    if s2 >= C["bands"]["skidSin2"] and C["settle"]["perTier"][tier - 1] > 0: return "bounce"
    return "skid"
if __name__ == "__main__":
    print("bands: bounce from %.1f deg (tiers 3, 4), slam from %.1f deg" % tuple(math.degrees(math.asin(math.sqrt(C["bands"][k]))) for k in ("skidSin2", "slamSin2")))
    for share, nm in ((1.0, "FULL"), (0.5, "HALF")):
        for ground, br in (("soil", SOIL), ("rock", ROCK)):
            print("%s, level %s, thrown from the ground at 25 below level" % (nm, ground))
            for t in (1, 2, 3, 4):
                E = g.energy(t) * share; v = g.U * math.sqrt(E); a = math.radians(25)
                n = v * math.cos(a); w, d = trench(E, ground); L, s = slide(n, g.trav(math.cos(a), -math.sin(a)), br, 0.0)
                print("  T%d force %.1f lands %.0f, along %.0f: %.1f wide x %.1f deep, %.0f bh long, %.1f s" % (t, E, v, n, w, d, L, s))
    print("MOUNTAINSIDE (3 degrees above level) and SMASH ACROSS from the ground, FULL, over level ground")
    for nm, ux, uy, fm in (("mountainside", 1.0, 0.05, 1.0), ("across", 1.0, 0.32, 1.0)):
        row = []
        for t in (1, 2, 3, 4):
            deg = math.degrees(math.atan2(uy, ux)); sp, ang, sec, al = g.fly(g.U * math.sqrt(g.energy(t)), deg, 0.1 * BH)
            F = (sp / g.U) ** 2; L, s2 = slide(sp * math.cos(math.radians(ang)), g.trav(ux, uy), ROCK, 0.0); w, d = trench(F, "rock")
            row.append("%.1fs up, lands %.1f at %.0f deg, %s, %.1f x %.1f, %.0f bh" % (sec, F, ang, kind(ang, t), w, d, L))
        print("  %s: %s" % (nm, " | ".join(row)))
    print("hold to the top stage (ticks) at half power and full power:", [[C2(t, p) for t in (1, 2, 3, 4)] for p in (0, 50, 100)])
    print("by angle, FULL, soil, level (length bh / seconds / kind)")
    for deg in (10, 15, 20, 25, 30, 35, 40, 50, 60):
        row = []
        for t in (1, 2, 3, 4):
            v = g.U * math.sqrt(g.energy(t)); a = math.radians(deg); k = kind(deg, t)
            L, s = slide(v * math.cos(a), g.trav(math.cos(a), -math.sin(a)), SOIL, 0.0)
            row.append("%s %.0f/%.1fs" % (k, L, s))
        print("  %2d deg: %s" % (deg, " | ".join(row)))
    print("on a steady slope, FULL, rock, thrown 25 below level (the angle to the slope, kind, bh, s)")
    for sd in (-30, -20, -10, 0, 10, 15, 20, 30, 40):
        row = []
        for t in (1, 2, 3, 4):
            rel = 25 + sd; v = g.U * math.sqrt(g.energy(t)); a = math.radians(max(rel, 0.0)); k = kind(rel, t) if rel > 0 else "flies off"
            L, s = slide(v * math.cos(a), g.trav(math.cos(math.radians(25)), -math.sin(math.radians(25))), ROCK, math.tan(math.radians(sd)))
            row.append("%s %.0f/%.1fs" % (k, L, s))
        print("  slope %+d (to it %d): %s" % (sd, rel, " | ".join(row)))
