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
    return max(w, 2 * SIDE * d / 0.95), d   # World's side guard (maxSide 0.95): no side reaches 45 degrees, so a deep trench is made wider
SIDE = 1.5396   # the groove's steepest side is this times depth over half width (WorldTrench.SIDE)
WORLD, ART = ((1.0, 1.0), (0.667, 0.5)), ((1.333, 1.5), (0.706, 0.6875))   # (width, depth) as shares of the force's size, at full speed and at none: World's parked trench.json; Art's drawing, 6.8 x 2.4 to 3.6 x 1.1 on 5.1 x 1.6
def size(F, ground, ratio, rule=WORLD):
    """(width, depth, the width drawn before the side guard) where the body goes at `ratio` of its landing speed."""
    gw = {"soil": 1.0, "rock": 0.8}[ground]; (w1, d1), (w0, d0) = rule
    w = 3.1 * (F / 5.9) ** 0.31 * gw * (w0 + (w1 - w0) * ratio); d = 0.8 * (F / 5.9) ** 0.5 * (d0 + (d1 - d0) * ratio)
    return max(w, 2 * SIDE * d / 0.95), d, w
def ends(F, ground, deg, rule=WORLD):
    """The two ends of the trench: where he touched, and where the skid turns into a roll (under skidToTumble it's only a thin furrow)."""
    v = g.U * math.sqrt(F); return size(F, ground, math.cos(math.radians(deg)), rule), size(F, ground, min(1.0, C["bands"]["skidToTumble"] / v), rule)
def past(F, ground, br, deg):
    """(width, depth) of the first trench past the opening scoop, which runs while he has slid less than one width of the trench at his speed there (World's scoopLengths 1): the biggest anyone sees."""
    a = math.radians(deg); U = g.U * math.sqrt(F); v = U * math.cos(a); tv = g.trav(math.cos(a), -math.sin(a)); x = 0.0
    while x / BH < size(F, ground, v / U)[0]:
        v2 = v - (MU * br + KV * v) * DT; x += (v + v2) * 0.5 * tv * DT; v = v2
    return size(F, ground, v / U)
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
    print("the two ends, FULL, thrown at 20 to level ground (width x depth, bh; the scoop, about one and a half times as wide, covers the first)")
    for nm, rule in (("World's parked trench", WORLD), ("Art's drawing", ART)):
        for ground, br in (("rock", ROCK), ("soil", SOIL)):
            row = []
            for t in (1, 2, 3, 4):
                E = g.energy(t); a = math.radians(20); vn = g.U * math.sqrt(E) * math.cos(a); tv = g.trav(math.cos(a), -math.sin(a)); (tw, td, t0), (sw, sd, s0) = ends(E, ground, 20, rule)
                L = slide(vn, tv, br, 0.0)[0]; roll = slide(C["bands"]["skidToTumble"] - 0.01, tv, br, 0.0)[0]
                row.append("T%d %.1f x %.1f%s, past the scoop %.1f x %.1f, to %.1f x %.1f, %.0f long, the last %.1f a roll" % ((t, tw, td, " (drawn %.1f)" % t0 if tw > t0 + 0.05 else "") + (past(E, ground, br, 20)[:2] if rule is WORLD else (tw, td)) + (sw, sd, L, roll)))
            print("  %s, %s: %s" % (nm, ground, " | ".join(row)))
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
