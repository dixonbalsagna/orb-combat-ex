"""zz_ch_make.py <tree>: a scratch copy of QA's records.gd (qa/godot/zz_ch.gd) that keeps the chain windows, chain ends and blitz cues
with the band and act when they happen, and the ticks in each band (rec.ch). Encounter, the mood window's read. Never in the repo."""
import sys, os
T = sys.argv[1]
s = open(os.path.join(T, "qa/godot/records.gd"), encoding="utf-8").read()
def rep(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a[:60]); s = s.replace(a, b)
rep('"lens": [], "nblows": []}', '"lens": [], "nblows": []}, "ch": {"win": [], "ends": [], "blitz": [], "bandT": [0, 0, 0], "bandT1": [0, 0, 0]}')
rep("\t\tticks += 1\n\t\tif ticks % 30 == 1:\n",
    "\t\tticks += 1\n"
    "\t\tvar cb: int = clampi(int(S.mood.band), 0, 2)\n"
    "\t\tvar ca: int = SimMood.act(S)\n"
    "\t\trec.ch.bandT[cb] += 1\n"
    "\t\tif ca == 1:\n"
    "\t\t\trec.ch.bandT1[cb] += 1\n"
    "\t\tfor e in S.out.fx:\n"
    "\t\t\tvar et: String = str(e.type)\n"
    "\t\t\tif et == \"window_open\" and str(e.kind) == \"chain\":\n"
    "\t\t\t\tvar wa: int = int(e.actor)\n"
    "\t\t\t\trec.ch.win.append([cb, ca, int(S.fighters[wa].stance), int(e.n), 1 if S.fighters[wa].ai != null else 0])\n"
    "\t\t\telif et == \"chain_end\":\n"
    "\t\t\t\trec.ch.ends.append([cb, int(e.n), 1 if S.fighters[int(e.actor)].ai != null else 0, ca])\n"
    "\t\t\telif et == \"cue\" and str(e.kind) == \"blitz\":\n"
    "\t\t\t\trec.ch.blitz.append([cb, ca])\n"
    "\t\tif ticks % 30 == 1:\n")
open(os.path.join(T, "qa/godot/zz_ch.gd"), "w", encoding="utf-8", newline="\n").write(s)
print("zz_ch ok")
