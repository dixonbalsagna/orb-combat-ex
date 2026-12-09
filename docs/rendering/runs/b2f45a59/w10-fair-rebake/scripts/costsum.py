# pool a cost pair set (c4: --wallclock, c5: --wallslow): fill wall per frame, and the time outside the node loops, main against the fix
import re, io, sys
W = r"C:/Users/<user>/AppData/Local/Temp/claude/<session>/scratchpad/w10/out/"
pre = sys.argv[1]
for tag in ["b-s2", "b-s5", "b-s10", "s-s5", "s-s8", "d-s2"]:
    row = []
    for v in ["baseT3", "fixT3"]:
        s = io.open(W + "%s%s-%s-%s.log" % (pre, tag[0], v, tag[2:]), encoding='utf-8', errors='replace').read()
        m = re.search(r"fill wall us: (\d+) calls, mean ([\d.]+), p50 (\d+), p95 (\d+), p99 (\d+), max (\d+)", s)
        nl = int(re.search(r"node loops: (\d+) us", s).group(1)); calls = int(m.group(1))
        wk = int(re.search(r"reseat walk: (\d+) us", s).group(1)); ow = int(re.search(r"own time: (\d+) us", s).group(1)); st = int(re.search(r"stores: \d+, (\d+) us", s).group(1))
        ak = int(re.search(r"marks asked: (\d+) us", s).group(1)); nodes = int(re.search(r"nodes read (\d+)", s).group(1))
        row.append((float(m.group(2)), int(m.group(4)), int(m.group(6)), float(m.group(2)) - nl / calls, wk / calls, ow / calls, st / calls, ak / calls, nodes))
    b, f = row
    print("%-6s fill mean %.0f -> %.0f (%+.1f%%), p95 %d -> %d, max %d -> %d | outside node loops %.0f -> %.0f us/frame (walk %.0f -> %.0f, order %.1f, stores %.1f -> %.1f, asks %.1f -> %.1f) | nodes %d -> %d" % (
        tag, b[0], f[0], 100 * (f[0] / b[0] - 1), b[1], f[1], b[2], f[2], b[3], f[3], b[4], f[4], f[5], b[6], f[6], b[7], f[7], b[8], f[8]))
