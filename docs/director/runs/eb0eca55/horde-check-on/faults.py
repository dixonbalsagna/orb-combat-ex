# ENCOUNTER (horde-check-on): puts one set of faults back in a scratch tree's shipped code. faults.py <tree> <x1|x2|x3|x4>
import sys, os
tree, which = sys.argv[1], sys.argv[2]
def r(f, a, b, c=1):
    p = os.path.join(tree, f); s = open(p, encoding="utf-8", newline="").read()
    assert s.count(a) == c, (f, s.count(a), a[:100]); open(p, "w", encoding="utf-8", newline="").write(s.replace(a, b))
SIM, REP, HC, DH, DL = "sim/core/sim.gd", "sim/core/replay.gd", "sim/core/horde.gd", "sim/director/horde.gd", "sim/director/launch.gd"
if which == "x1":
    r(SIM, 'setup.get("horde", SimHorde.enabled()) == true', '(SimHorde.enabled() or setup.get("horde", false) == true)', 2)   # a setup's "horde": false ignored
    r(DH, "	if path > lungeReach(S):\n", "	if false:\n")                                                                              # no end past the reach
    r(DH, "		for k in range(SimHorde.seats, SimHorde.placeEnd()):\n			if not S.fighters[k].out and S.horde.mark[k] == s:\n", "		for k in range(SimHorde.seats, S.fighters.size()):\n			if not S.fighters[k].out and S.horde.mark[k] == s:\n")   # a flier counted
    r(DH, "	return t == 0 or S.tick - (t - 1) >=", "	return true or S.tick - (t - 1) >=")                                          # no ration
    r(DL, '	return bool(r.get("enabled", false)) and at[3] <=', '	return false and at[3] <=')                                          # no row allowance
    r(DH, "	if d > float(_tc().leashBh) * DirBands.BH and grew:", "	if d > 0.99 * float(_tc().leashBh) * DirBands.BH and grew:")       # the leash one hundredth early
    r(DH, "		return true   # a pack body never asks for an exchange\n", "		return true   # a pack body never asks for an exchange\n	_ts(A, T_BLOW, _tg(A, T_BLOW))\n")   # the target's integers written with it off
elif which == "x2":
    r(SIM, 'setup.get("horde", SimHorde.enabled()) == true', 'setup.get("horde", false) == true', 2)                                   # the data's switch ignored
    r(REP, 'if setup.get("horde", SimHorde.enabled()) == true:', 'if true:')                                                          # the file always in the hash
    r(DH, "	if S.tick + n > A.hd.at:\n		A.hd.at = S.tick + n\n", "	if false:\n		A.hd.at = S.tick + n\n")                         # the blow's tick not moved: a long step
    r(DH, "	var n: int = T_RN if roofOn() else (T_HN if holdOn() else T_N)", "	var n: int = T_RN")                                    # one size for the block
    r(DH, "	var mul: float = float(_rc().forceMul) if roof else 1.0", "	var mul: float = 1.0")                                         # the force lever dead
    r(HC, 'if setup.get("hordeFlight", flightOn_) == true else 0', 'if flightOn_ or setup.get("hordeFlight", false) == true else 0')    # a setup's "hordeFlight": false ignored
    r(DL, '	return bool(r.get("enabled", false)) and at[3] <=', '	return at[3] <=')                                                     # the allowance never off
elif which == "x3":
    r(DH, "	var roof: bool = ready or (seat and roofWhyForTests)", "	var roof: bool = false and (seat and roofWhyForTests)")           # no roof offered at all
    r(DH, "static func tick(S: SimState, dt: float) -> void:\n", "static func tick(S: SimState, dt: float) -> void:\n	if S.hordeOn and S.tick == 50:\n		S.fighters.append(S.fighters[S.fighters.size() - 1])\n")   # the list grows
elif which == "x4":
    r(DL, "drawKey: int = -1, roof: bool = false,", "drawKey: int = -1, roof: bool = true,")                                        # a fight's launch asks for roofs
print("faults", which, "in", tree)
