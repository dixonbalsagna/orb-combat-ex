# Pool the probe's per-seed lines: groove delays (count-weighted mean, the worst, still waiting) per kind, and each fill's wall time (call-weighted mean, worst p95/p99/max)
import re, sys, io
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10/out/"
for tag in sys.argv[1:]:
    t = io.open(W + tag + ".log", encoding="utf-8", errors="replace").read()
    out = []
    for kd in ["crater", "scorch", "trench"]:
        n = 0; s = 0.0; mx = 0; wait = 0
        for m in re.finditer(r"marks %s: (\d+) shown, frames to show: mean ([\d.]+), p50 -?\d+, p95 -?\d+, max (-?\d+); (\d+) still waiting" % kd, t):
            c = int(m.group(1)); n += c; s += c * float(m.group(2)); mx = max(mx, int(m.group(3))); wait += int(m.group(4))
        if n or wait:
            out.append("%s %d shown, mean %.1f, worst %d, %d waiting at the end" % (kd, n, s / max(n, 1), mx, wait))
    calls = 0; ws = 0.0; p95 = 0; p99 = 0; mx = 0
    for m in re.finditer(r"fill wall us: (\d+) calls, mean ([\d.]+), p50 \d+, p95 (\d+), p99 (\d+), max (\d+)", t):
        c = int(m.group(1)); calls += c; ws += c * float(m.group(2)); p95 = max(p95, int(m.group(3))); p99 = max(p99, int(m.group(4))); mx = max(mx, int(m.group(5)))
    if calls:
        out.append("fill wall: %d calls, mean %.1f us, worst seed p95 %d, p99 %d, max %d" % (calls, ws / calls, p95, p99, mx))
    print(tag + ": " + "; ".join(out))
