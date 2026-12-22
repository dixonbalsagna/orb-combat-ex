#!/usr/bin/env python3
"""The arithmetic behind docs/combat/blows-on-ground.md: what each send lands with on flat ground. No Godot, no runs.
It flies a launched body as sim/world/contact.gd does before its first contact (gravity 1,000, the sideways speed x0.55 a second),
classifies the landing by _land's two angles, and brakes a skid as stepContact does. Speeds are the unboosted ones the crater reads.
Usage: python ground_table.py            (reads data/fight/power.json and data/biomes/contact.json from the repo)"""
import json, math, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "..")
def load(p):
    return json.load(open(os.path.join(R, p), encoding="utf-8"))
P = load("data/fight/power.json"); C = load("data/biomes/contact.json")
BH = 75.0; DT = 1 / 60.0; TRAV = P["launchTravel"]; U = P["speedUnit"]; TOP = P["energy"]["topOverBase"]; E0 = P["energy"]["base"]
SLAM2 = C["bands"]["slamSin2"]; SKID2 = C["bands"]["skidSin2"]
CEIL = 24000.0
def energy(tier, power=50.0):
    return E0 * TOP ** (P["level"]["tierShare"] * (tier - 1) / 3 + P["level"]["powerShare"] * power / 100)
def trav(ux, uy):
    s = abs(ux) / (abs(ux) + abs(uy) + 1e-9); return 1 + (TRAV - 1) * s
def fly(v, deg, h):
    """v at deg above level (negative: down) from h units up, over flat ground: (landing speed, landing angle in degrees below level, seconds, bh along)."""
    a = math.radians(deg); ux, uy = math.cos(a), math.sin(a); tv = trav(ux, uy)
    x, y, vx, vy, t = 0.0, h, ux * v * tv, uy * v, 0.0
    while t < 60:
        vy -= 1000 * DT; vx *= 0.55 ** DT; x += vx * DT; y += vy * DT; t += DT
        if y > CEIL: y = CEIL; vy = min(vy, 0.0)
        if y <= 0: break
    n = vx / tv
    return math.hypot(n, vy), math.degrees(math.atan2(-vy, abs(n))), t, x / BH
def skid(vN, E, tier, brake=1.3, deg=0.0):
    """Length (bh), first depth and width (bh) of the trench a skid at vN cuts on flat ground."""
    tv = trav(math.cos(math.radians(deg)), math.sin(math.radians(deg))); x = 0.0; v = vN
    while v > 60:
        a = 1200 * brake + 1.2 * v; v2 = max(0.0, v - a * DT); x += (v + v2) * 0.5 * tv * DT; v = v2
    f = C["furrow"]; tierF = 1 + f["tierMul"] * (tier - 1)
    depth = min(152 * f["dMaxMul"], (16 + 0.032 * f["depthMul"] * vN) * tierF)
    return x / BH, depth / BH, 2 * (56 + 24 * math.sqrt(E)) / BH
def bowl(E, vert=1.0):
    r = 160 * math.sqrt(E); return r / BH, r * 0.22 * (0.6 + 0.4 * vert) / BH
def row(name, share, deg, h, power=50.0):
    out = []
    for t in (1, 2, 3, 4):
        v = U * math.sqrt(energy(t, power) * share); sp, ang, sec, along = fly(v, deg, h * BH)
        E = (sp / U) ** 2; s2 = math.sin(math.radians(ang)) ** 2
        cap = min(P["contact"]["maxTerrainBounces"], C["settle"]["perTier"][t - 1])
        k = "bowl" if s2 >= SLAM2 else ("bounce" if s2 >= SKID2 and cap > 0 else "trench")
        if k == "bowl":
            r, d = bowl(E, math.sin(math.radians(ang))); m = "bowl %.1f x %.1f" % (r, d)
        else:
            vN = sp * math.cos(math.radians(ang)); L, d, w = skid(vN, E, t, deg=deg); m = "%s %.1f wide x %.1f, %.0f long" % (k, w, d, L)
        out.append("T%d: left at %.1f, lands at %.1f, %.0f deg, %s" % (t, energy(t, power) * share, E, ang, m))
    print("%-34s" % name); [print("    " + o) for o in out]
if __name__ == "__main__":
    print("energy by tier at half power:", ["%.2f" % energy(t) for t in (1, 2, 3, 4)])
    for nm, sh in (("LAUNCH", 0.5), ("FULL", 1.0)):
        row(nm + " drive down, from 2 bh", sh, -25, 2); row(nm + " drive down, from 12 bh", sh, -50, 12)
        row(nm + " crater slam, from 3 bh", sh, math.degrees(math.atan2(-1.25, 0.2)), 3)
        row(nm + " across, from the ground", sh, math.degrees(math.atan2(0.32, 1)), 0.1)
        row(nm + " up, from the ground", sh, math.degrees(math.atan2(1, 0.25)), 0.1)
    print("beam today, by power meter (no tier in it):")
    for pw in (0, 25, 50, 75, 100):
        b = 0.5 + pw / 25.0; E = 2 * b * (1 + 0.4 * b) * 9
        print("  power %3d: groove %.1f bh wide x %.2f deep; a beam 15 deg or more down also digs a bowl %.1f x %.1f (force %.0f)" % (pw, 2 * (240 + 176 * b) / BH, (24 + 17.6 * b) / BH, *bowl(E), E))
