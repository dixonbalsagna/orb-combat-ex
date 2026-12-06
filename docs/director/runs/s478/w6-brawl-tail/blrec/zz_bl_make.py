"""zz_bl_make.py <tree>: a scratch copy of QA's records.gd (qa/godot/zz_bl.gd) that also keeps every brawl as [live ticks, why]
in rec.brawl.byWhy. A brawl that ends with no brawl_end cue (a finisher taking it over, before brawl-end-cue) is kept as
[its exchange clock on its last tick as a brawl, "(none:<tpl>)"]; one still open when the match stops, as "(open)".
Encounter's window 6 brawl-tail read (EP brief 2026-12-05). Never in the repo."""
import sys, os
T = sys.argv[1]
src = os.path.join(T, "qa/godot/records.gd")
dst = os.path.join(T, "qa/godot/zz_bl.gd")
s = open(src, encoding="utf-8").read()


def rep(a, b):
    global s
    assert s.count(a) == 1, "%d x %r" % (s.count(a), a[:80])
    s = s.replace(a, b)


rep("func _init() -> void:\n",
    "var _bx = null\nvar _bxSaid: bool = false\nvar _bxT: int = 0\n\n\nfunc _init() -> void:\n")
rep('"lens": [], "nblows": []}', '"lens": [], "nblows": [], "byWhy": []}')
rep("\twhile ticks < cap and (S.T < capsec",
    "\t_bx = null\n\t_bxSaid = false\n\t_bxT = 0\n\twhile ticks < cap and (S.T < capsec")
rep("\t\tticks += 1\n\t\tif ticks % 30 == 1:\n",
    "\t\tticks += 1\n"
    "\t\tfor e in S.out.fx:\n"
    "\t\t\tif str(e.type) == \"cue\" and str(e.kind) == \"brawl_end\":\n"
    "\t\t\t\t_bxSaid = true\n"
    "\t\tif _bx != null and DirBrawl.isBrawl(_bx) and _bx.branch == \"\":\n"
    "\t\t\t_bxT = int(round(_bx.t * DirData.TICKS_PER_SEC))\n"
    "\t\tvar ex2 = S.dirS.ex\n"
    "\t\tif _bx != null and (ex2 != _bx or not DirBrawl.isBrawl(_bx)):\n"
    "\t\t\tif not _bxSaid:\n"
    "\t\t\t\trec.brawl.byWhy.append([_bxT, \"(none:\" + str(_bx.tpl) + \")\"])\n"
    "\t\t\t_bx = null\n"
    "\t\tif ex2 != null and DirBrawl.isBrawl(ex2) and str(ex2.tag) != \"ZIP\" and ex2 != _bx and ex2.branch == \"\":\n"
    "\t\t\t_bx = ex2\n"
    "\t\t\t_bxSaid = false\n"
    "\t\t\t_bxT = 0\n"
    "\t\tif ticks % 30 == 1:\n")
rep("\t\t\t\t\trec.brawl.lens.append(int(e.get(\"amount\")))                       # live ticks\n",
    "\t\t\t\t\trec.brawl.lens.append(int(e.get(\"amount\")))                       # live ticks\n"
    "\t\t\t\t\trec.brawl.byWhy.append([int(e.get(\"amount\")), bw])\n")
rep("\trec.ticks = ticks\n\trec.timeout = S.game.ko == null\n",
    "\tif _bx != null and not _bxSaid:\n"
    "\t\trec.brawl.byWhy.append([_bxT, \"(open)\"])\n"
    "\trec.ticks = ticks\n\trec.timeout = S.game.ko == null\n")
open(dst, "w", encoding="utf-8", newline="\n").write(s)
print("zz_bl ok", dst)
