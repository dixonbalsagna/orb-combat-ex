# ENCOUNTER (flurry-press): one fault in a scratch tree's sim/director/horde.gd. faults.py <tree> <old|first|last|seat>
import sys, os
tree, which = sys.argv[1], sys.argv[2]
p = os.path.join(tree, "sim/director/horde.gd"); s = open(p, encoding="utf-8", newline="").read()
def r(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a[:100]); s = s.replace(a, b)
if which == "old":      # today's rule: counted between the landings
    r("	if first < 0 or flurryLandingForTests:", "	if true:")
elif which == "first":  # a blow counts from its first press alone: a replaced press opens the gap after it
    r("	_fs(M, F_L0 + s, last + 1)\n", "	_fs(M, F_L0 + s, first + 1)\n")
elif which == "last":   # ... from its last press alone: it opens the gap before it
    r("absi(first - (was - 1))", "absi(last - (was - 1))")
elif which == "seat":   # one list for both seats
    r("	var was: int = _tg(M, F_L0 + s)\n	_fs(M, F_L0 + s, last + 1)\n", "	var was: int = _tg(M, F_L0)\n	_fs(M, F_L0, last + 1)\n")
open(p, "w", encoding="utf-8", newline="").write(s); print("fault", which)
