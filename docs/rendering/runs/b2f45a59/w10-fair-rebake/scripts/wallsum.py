# pool the cost run: per seed, main against the fix, back to back (fill wall mean, reseat walk, stores, order, ask, nodes read)
import re, io, os, sys
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10/out/"
def rd(t):
    p = W + t + ".log"
    if not os.path.exists(p): return None
    s = io.open(p, encoding='utf-8', errors='replace').read()
    m = re.search(r"fill wall us: (\d+) calls, mean ([\d.]+), p50 (\d+), p95 (\d+), p99 (\d+), max (\d+)", s)
    if not m: return None
    g = lambda r: int(re.search(r, s).group(1)) if re.search(r, s) else 0
    return dict(calls=int(m.group(1)), mean=float(m.group(2)), p95=int(m.group(4)), p99=int(m.group(5)), mx=int(m.group(6)),
                walk=g(r"reseat walk: (\d+) us"), store=g(r"stores: \d+, (\d+) us"), stores=g(r"stores: (\d+),"), order=g(r"own time: (\d+) us"), ask=g(r"marks asked: (\d+) us"), nodes=g(r"nodes read (\d+)"))
for pre, seeds in [("w3", range(1, 11)), ("w3d", [2, 5, 8]), ("w3s", [2, 5, 8])]:
    tb = tf = 0.0; n = 0; rows = []; sb = {}; sf = {}
    for s in seeds:
        b = rd("%s-baseT-s%d" % (pre, s)); f = rd("%s-fixT-s%d" % (pre, s))
        if not b or not f: continue
        n += 1; tb += b["mean"] * b["calls"]; tf += f["mean"] * f["calls"]
        for k in ["walk", "store", "order", "ask", "nodes", "calls", "stores"]:
            sb[k] = sb.get(k, 0) + b[k]; sf[k] = sf.get(k, 0) + f[k]
        rows.append("s%d %.0f/%.0f (%+.1f%%)" % (s, b["mean"], f["mean"], 100 * (f["mean"] / b["mean"] - 1)))
    if n:
        print("%s: %d seeds; fill wall mean main %.1f us, fix %.1f us (%+.1f%%); per frame: walk %.1f/%.1f, stores %.1f/%.1f (%d/%d stores), order 0/%.1f, ask %.2f/%.2f; nodes read %d/%d" % (
            pre, n, tb / sb["calls"], tf / sf["calls"], 100 * (tf / tb - 1), sb["walk"] / sb["calls"], sf["walk"] / sf["calls"], sb["store"] / sb["calls"], sf["store"] / sf["calls"], sb["stores"], sf["stores"],
            sf["order"] / sf["calls"], sb["ask"] / sb["calls"], sf["ask"] / sf["calls"], sb["nodes"], sf["nodes"]))
        print("   " + ", ".join(rows))
