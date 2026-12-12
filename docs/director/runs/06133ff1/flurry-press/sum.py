# flurry-press: sums pileon_read4's PILE lines. sum.py <log>...
import json, sys, os
def mmss(t): s=round(t/60); return "%d:%02d" % (s//60, s%60)
for f in sys.argv[1:]:
    rs=[json.loads(l[5:]) for l in open(f,encoding="utf-8",errors="replace") if l.startswith("PILE {")]
    if not rs: print(os.path.basename(f),"no runs"); continue
    n=len(rs); h=[r["blowCue"].get("half",0) for r in rs]; t=[r["runT"] for r in rs]; lo=[100*r["lost"][0] for r in rs]
    print("%-18s %d runs, cleared %d, downs %d; halves %d (%s; a run %.0f); time mean %s (%s to %s); body lost mean %.1f (%s); switches: flight carried %d, gap %d, target %s" % (os.path.basename(f)[:-4], n, sum(r["over"]==1 for r in rs), sum(sum(r["downs"]) if isinstance(r["downs"],list) else r["downs"] for r in rs), sum(h), ", ".join(map(str,h)), sum(h)/n, mmss(sum(t)/n), mmss(min(t)), mmss(max(t)), sum(lo)/n, ", ".join("%.0f"%x for x in lo), sum(r["carried"] for r in rs), rs[0]["gap"], rs[0]["targetOn"]))
