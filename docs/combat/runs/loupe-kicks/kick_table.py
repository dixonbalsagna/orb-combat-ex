#!/usr/bin/env python3
"""Counts for Loupe's big kicks.
The counts behind docs/combat/loupe-kicks.md. No Godot, no runs: it reads data/combat/recipes.json and the moveset generator's grammar.
1. Every full-size kick the grammar has for Loupe (the `rival` key): Legal's shape rows, where it sends him, which presses may throw it, who already has it.
2. How often a B is a kick, press by press, today and with each set added: the game's own pick (DirRecipe.pickWhere: a random start in
   the pool, never one of his last two pieces, no two blows running to the gut), a long run of each press alone, seeded.
3. Legal's string rules: how many of B's pieces may follow any two blows of X, Y and B, the fewest and the median, before and after.
Usage: python kick_table.py"""
import json, os, random, sys
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__)); R = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
MG = os.path.join(R, "docs", "combat", "pending", "movegen"); sys.path.insert(0, MG)
import gen_moveset as g
parts = g.load(os.path.join(MG, "parts.json")); idn = g.load(os.path.join(MG, "identity.json"))["fighters"]; G = parts["strike"]
for limb, tips in list(G["tips"].items()) + list(G["heavy"]["tips"].items()):
    g.TIPS_OF.setdefault(limb, []); g.TIPS_OF[limb] += [t for t in tips if t not in g.TIPS_OF[limb]]
rec = json.load(open(os.path.join(R, "data", "combat", "recipes.json"), encoding="utf-8"))
mv = {w: g.load(os.path.join(MG, "moveset.%s.json" % w)) for w in ("rival", "protagonist")}
own = {w: {(m["tip"], m["path"], m["target"]): m["keys"]["set"] for m in mv[w]["cells"]["martial.b"]["moves"] if m["limb"] == "foot"} for w in mv}

def kick(m, leap=False):
    has = (["leap"] if leap else []); fl = {"has": has, "not": [f for r in g.shape_rows(parts) for f in r["match"].get("flags", []) if f not in has]}
    wind = g.windup_of(G, m, 0, has); forms = g.forms_of(G, m, 0, has)
    hit = [r["id"] for r in g.shape_rows(parts) if g.banned_hit(r, m, forms, 0, fl) == "match"]
    no = [r["why"] for r in idn["rival"]["never"] if g.match(r["shape"], m)]
    return wind, forms, hit, no

print("1. every full-size kick the grammar has"); print("%-28s %-8s %-6s %-26s %s" % ("tip, path, place", "sends", "reads", "forms", "notes"))
for m in g.shapes(G):
    if m["weight"] != "heavy" or m["limb"] != "foot": continue
    w, f, hit, no = kick(m); k = (m["tip"], m["path"], m["target"])
    note = (["his today: " + own["rival"][k]] if k in own["rival"] else []) + (["GRIST'S: " + own["protagonist"][k]] if k in own["protagonist"] else []) + (["refused by " + ",".join(hit)] if hit else []) + (["not his: " + no[0]] if no else [])
    print("%-28s %-8s %-6s %-26s %s" % (", ".join(k), G["sends"][m["path"]], w["reads"], " ".join(f), "; ".join(note)))
w, f, hit, no = kick({"limb": "foot", "tip": "sole", "path": "line", "target": "chest", "weight": "heavy"}, True)
print("the same sole to the chest, as a drop kick (a leap): reads %s, forms %s, Legal %s" % (w["reads"], " ".join(f), hit or "clear"))

P = {k: dict(v, id=k) for k, v in rec["pieces"].items() if isinstance(v, dict)}
NEW = {"round": {"limb": "foot", "tip": "instep", "path": "arc_in", "target": "gut", "sends": ["turned"]},
       "round_chest": {"limb": "foot", "tip": "instep", "path": "arc_in", "target": "chest", "sends": ["turned"]},
       "thrust": {"limb": "foot", "tip": "heel", "path": "line", "target": "chest", "sends": ["across"]},
       "drop": {"limb": "foot", "tip": "sole", "path": "line", "target": "chest", "sends": ["across"]},
       "round_legs": {"limb": "foot", "tip": "instep", "path": "arc_in", "target": "legs", "sends": ["turned"]},
       "sole_fall": {"limb": "foot", "tip": "sole", "path": "drop", "target": "gut", "sends": ["down"]}}
for k, v in NEW.items(): P["new." + k] = dict(v, id="new." + k)
def pools(who, add=(), cut=()):
    out = {k: [x["id"] for x in rec["pools"][who][k] if x.get("status") != "waiting" and x["id"][7:] not in cut] for k in ("brawl.light", "brawl.medium.stop", "brawl.medium.grind", "brawl.heavy", "brawl.heavy.advance", "brawl.heavy.held", "brawl.launcher")}
    for a in add:
        i = "new." + a; p = P[i]; out["brawl.heavy"].append(i)
        out["brawl.heavy.advance" if p["path"] in ("line", "drop") else "brawl.heavy.held"].append(i)
        if a != "drop" and p["target"] not in ("legs", "arm_r"): out["brawl.launcher"].append(i)
    return out
def draw(rng, pool, last, gut, want=None):
    for again in (False, True):
        s = rng.randrange(len(pool)); old = new = None
        for i in range(len(pool)):
            x = pool[(s + i) % len(pool)]
            if (gut and P[x]["target"] == "gut") or (want and want not in P[x]["sends"]): continue
            if x == last[0]: old = x
            elif x == last[1]: new = x
            elif not again: return x
        if again: return old or new
def share(pool, want=None, n=60000):
    rng = random.Random(7); last = [None, None]; gut = False; k = seen = 0
    for _ in range(n):
        x = draw(rng, pool, last, gut, want)
        if x is None: gut = False; continue
        seen += 1; k += P[x]["limb"] == "foot"; last = [last[1], x]; gut = P[x]["target"] == "gut"
    return 100.0 * k / seen
VAR = [("Grist today", "protagonist", (), ()), ("Loupe today", "rival", (), ()), ("+ roundhouse, thrust kick", "rival", ("round", "thrust"), ()),
       ("+ the same, round to chest", "rival", ("round_chest", "thrust"), ()), ("+ the first two, two fists out", "rival", ("round", "thrust"), ("su_fist_unwind", "su_hammer")), ("+ roundhouse, drop kick", "rival", ("round", "drop"), ()),
       ("+ four kicks", "rival", ("round", "thrust", "round_legs", "sole_fall"), ()), ("+ four, two fists out", "rival", ("round", "thrust", "round_legs", "sole_fall"), ("su_fist_unwind", "su_hammer"))]
print("\n2. kicks in every hundred Bs, by press (and kicks of pieces in the pool)")
print("%-28s %14s %14s %14s | launch: %5s %5s %5s %5s" % ("", "tapped", "mashed", "held", "up", "down", "tow.", "away"))
for nm, who, add, cut in VAR:
    p = pools(who, add, cut); row = []
    for k in ("brawl.heavy", "brawl.heavy.advance", "brawl.heavy.held"): row.append("%3.0f (%d of %d)" % (share(p[k]), sum(P[x]["limb"] == "foot" for x in p[k]), len(p[k])))
    print("%-28s %14s %14s %14s |         %5.0f %5.0f %5.0f %5.0f" % ((nm,) + tuple(row) + tuple(share(p["brawl.launcher"], s, 20000) for s in ("up", "down", "across", "turned"))))
print("\n3. how many Bs may follow any two blows Legal's string rules allow (fewest, median), and the share of blind pairs that break one")
for nm, who, add, cut in VAR:
    p = pools(who, add, cut); pl = {"x": p["brawl.light"], "y": sorted(set(p["brawl.medium.stop"] + p["brawl.medium.grind"])), "b": p["brawl.heavy"], }
    pl = {b: [{k: v for k, v in P[x].items() if k in ("id", "limb", "path", "target", "tip")} for x in v] for b, v in pl.items()}
    c, blind = g.after_two(parts, pl); print("%-28s %2d, %2d of %d; %.1f%%" % (nm, min(c["b"]), sorted(c["b"])[len(c["b"]) // 2], len(pl["b"]), blind))
