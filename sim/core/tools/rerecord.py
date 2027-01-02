#!/usr/bin/env python3
"""Re-record the golden once, for a batch of switches (docs/sim/pending/batch-2-record).

  python3 sim/core/tools/rerecord.py                     golden.gd, the old-against-new print, parity.gd (GODOT in the environment)
  python3 sim/core/tools/rerecord.py --compare OLD NEW   no engine: the print and the must-not keys alone
  python3 sim/core/tools/rerecord.py --paste LOG OUT     no engine: the patch out of a saved job log, for `git apply OUT`

A key that must not move and does is a fault: exit 1, and no patch is printed.
"""
import base64
import gzip
import json
import os
import subprocess
import sys

GOLDEN = "sim/core/test/golden.json"
# Maths, the generator's streams, the rosters and the file's own shape: no switch touches them.
FIXED = "format v godot constants streamSeeds rng wrap sincos powexplog rosterHash checkEvery".split()
BEGIN, END = "-----BEGIN GOLDEN PATCH-----", "-----END GOLDEN PATCH-----"


def changes(a, b, path=""):
    if isinstance(a, dict) and isinstance(b, dict):
        for k in list(a) + [k for k in b if k not in a]:
            yield from changes(a.get(k), b.get(k), path + "." + k if path else k)
    elif isinstance(a, list) and isinstance(b, list) and len(a) == len(b):
        for n, (x, y) in enumerate(zip(a, b)):
            yield from changes(x, y, "%s[%d]" % (path, n))
    elif a != b:
        yield path, a, b


def report(old, new):
    """Prints every changed value; returns the must-not keys that moved."""
    moved = {}
    for path, a, b in changes(old, new):
        top = path.split(".")[0].split("[")[0]
        moved[top] = moved.get(top, 0) + 1
        print("  %s : %s -> %s" % (path, json.dumps(a)[:80], json.dumps(b)[:80]))
    print("changed values by key:", moved or "none")
    print("unchanged keys:", " ".join(k for k in old if k not in moved))
    bad = [k for k in FIXED if k in moved]
    if bad:
        print("FAULT: must not move: %s" % " ".join(bad))
    return bad


def read(path):
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def engine(script, *extra):
    cmd = ["node", "tools/gate.mjs", "--", os.environ["GODOT"], "--headless", "--path", ".", "--script", script, *extra]
    sys.stdout.flush()
    return subprocess.run(cmd).returncode


def paste(log, out):
    with open(log, encoding="utf-8", errors="replace") as f:
        lines = f.read().splitlines()
    a = next(i for i, s in enumerate(lines) if BEGIN in s)
    b = next(i for i, s in enumerate(lines) if END in s)
    packed = "".join(s.split()[-1] for s in lines[a + 1:b] if s.split())   # the log's own prefixes go
    with open(out, "wb") as f:
        f.write(gzip.decompress(base64.b64decode(packed)))
    print("wrote %s; after `git apply`, `git hash-object %s` must give the id the job printed" % (out, GOLDEN))
    return 0


def main(argv):
    if argv[:1] == ["--compare"]:
        return 1 if report(read(argv[1]), read(argv[2])) else 0
    if argv[:1] == ["--paste"]:
        return paste(argv[1], argv[2])
    old = read(GOLDEN)
    code = engine("res://sim/core/tools/golden.gd")
    if code:
        print("golden.gd failed (%d): nothing to record" % code)
        return code
    if report(old, read(GOLDEN)):
        return 1
    patch = subprocess.run(["git", "diff", "--no-ext-diff", "--", GOLDEN], check=True, capture_output=True).stdout
    if patch:
        blob = subprocess.run(["git", "hash-object", GOLDEN], check=True, capture_output=True, text=True).stdout.strip()
        packed = base64.b64encode(gzip.compress(patch, 9, mtime=0)).decode()
        print("new golden.json, git blob id:", blob)
        print(BEGIN)
        for i in range(0, len(packed), 120):
            print(packed[i:i + 120])
        print(END)
    return engine("res://sim/core/tools/parity.gd", "--", "--no-bench")


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
