"""zz_tap_make.py <tree>: a scratch copy of QA's records.gd (qa/godot/zz_tap.gd) that keeps the gaps between the computer's (slot 1) consecutive
light blows inside one brawl exchange (rec.aiTaps), and the scripted human's (slot 0) the same way (rec.huTaps). Encounter, window 8 pace check."""
import sys, os
T = sys.argv[1]
s = open(os.path.join(T, "qa/godot/records.gd"), encoding="utf-8").read()
def rep(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a[:60]); s = s.replace(a, b)
rep("func _init() -> void:\n", "var _tapT: Array = [-1, -1]\nvar _tapEx: Array = [-1, -1]\n\n\nfunc _init() -> void:\n")
rep('"lens": [], "nblows": []}', '"lens": [], "nblows": []}, "aiTaps": [], "huTaps": []')
rep("\twhile ticks < cap and (S.T < capsec", "\t_tapT = [-1, -1]\n\t_tapEx = [-1, -1]\n\twhile ticks < cap and (S.T < capsec")
rep("\t\tticks += 1\n\t\tif ticks % 30 == 1:\n",
    "\t\tticks += 1\n"
    "\t\tfor e in S.out.fx:\n"
    "\t\t\tif str(e.type) == \"cue\" and str(e.kind) == \"blow\" and str(e.text) == \"light\" and int(e.actor) >= 0 and int(e.actor) <= 1:\n"
    "\t\t\t\tvar sl: int = int(e.actor)\n"
    "\t\t\t\tvar exn: int = S.dirS.ex.n if (S.dirS.ex != null and DirBrawl.isBrawl(S.dirS.ex)) else -1\n"
    "\t\t\t\tif exn >= 0 and _tapEx[sl] == exn and int(_tapT[sl]) >= 0:\n"
    "\t\t\t\t\t(rec.aiTaps if sl == 1 else rec.huTaps).append(S.tick - int(_tapT[sl]))\n"
    "\t\t\t\t_tapT[sl] = S.tick\n"
    "\t\t\t\t_tapEx[sl] = exn\n"
    "\t\tif ticks % 30 == 1:\n")
open(os.path.join(T, "qa/godot/zz_tap.gd"), "w", encoding="utf-8", newline="\n").write(s)
print("zz_tap ok")
