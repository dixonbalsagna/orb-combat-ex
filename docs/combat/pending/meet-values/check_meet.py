"""Combat's check of data/fight/meet.json against Combat's values (meet.combat.json beside this file).

Read-only: it never writes. meet.json is Simulation's file; if a value differs, Simulation sets it in its own file.

    python -I check_meet.py <tree>

<tree> is a tree holding project.godot and data/fight/meet.json (Simulation's projectiles park applied).
Exit 0: every Combat key is present with Combat's value. Exit 1: a key is missing or differs (each is listed).
Exit 2: bad arguments or no meet.json. The key in "untouched" (enabled, the switch) is only checked to exist.
"""
import json
import os
import sys


def leaves(d, path=""):
    for k, v in d.items():
        p = path + "." + k if path else k
        if isinstance(v, dict):
            yield from leaves(v, p)
        else:
            yield p, v


def get(d, path):
    cur = d
    for part in path.split("."):
        if not isinstance(cur, dict) or part not in cur:
            return False, None
        cur = cur[part]
    return True, cur


def main(argv):
    if len(argv) != 2 or argv[1].startswith("-"):
        print("usage: python -I check_meet.py <tree>")
        return 2
    tree = argv[1]
    meet = os.path.join(tree, "data", "fight", "meet.json")
    if not os.path.isfile(os.path.join(tree, "project.godot")) or not os.path.isfile(meet):
        print("check_meet: no project.godot or data/fight/meet.json under " + tree + " (apply Simulation's projectiles park first)")
        return 2
    here = os.path.dirname(os.path.abspath(__file__))
    with open(os.path.join(here, "meet.combat.json"), encoding="utf-8") as fh:
        want = json.load(fh)
    with open(meet, encoding="utf-8") as fh:
        have = json.load(fh)
    bad = []
    for p, v in leaves(want["values"]):
        ok, h = get(have, p)
        if not ok:
            bad.append(p + ": missing (Combat's value " + json.dumps(v) + ")")
        elif isinstance(h, bool) or not isinstance(h, (int, float)) or abs(float(h) - float(v)) > 1e-9:
            bad.append(p + ": " + json.dumps(h) + ", Combat's value " + json.dumps(v))
    for k in want["untouched"]:
        if not get(have, k)[0]:
            bad.append(k + ": missing (Simulation's key, by projectile-meet.md)")
    if bad:
        print("check_meet: " + str(len(bad)) + " difference(s) in " + meet)
        for b in bad:
            print("  " + b)
        return 1
    n = sum(1 for _ in leaves(want["values"]))
    print("check_meet: ok, " + str(n) + " Combat values match in " + meet + " (enabled present, not judged)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
