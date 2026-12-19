extends "res://sim/world/tools/check_base.gd"
## The lane table's stretches over the seam (x = 0): a town that straddles it was given a district from its least to its greatest wrapped x, nearly the whole planet, so streets were painted almost everywhere (plan.gd;
## docs/world/road-paint.md). Ends on "LANES SEAM: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/lanes_seam_check.gd [-- --negative-control]
## Seeds whose ring has a town on or by the seam. Rows: a district's stretch is [a, b] with a in [0, W), longer than nothing and shorter than a quarter of the planet (over the seam b runs past W); every peopled
## building of a district stands inside it; every cross street is short and written on its district's side of the seam (one can stand past the stretch, where the plan's buildings were not laid: not the seam's doing); some seed here does straddle the seam. The negative control lays the stretches as before: the stretch rows must fail.

const SEEDS: Array = [["small", 15], ["small", 27], ["small", 40], ["medium", 2], ["medium", 8]]

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _init() -> void:
	WorldPlan.rawSpans = OS.get_cmdline_user_args().has("--negative-control")
	var over: int = 0
	for s in SEEDS:
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, int(s[1]), {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": int(s[1]), "touch": 2, "planetGen": 3, "planetSize": s[0]})
		print("%s planet, seed %d" % [s[0], s[1]])
		var t: PackedFloat32Array = S.lanes
		var W: float = SimConst.W
		var nd: int = int(t[3])
		var off: int = int(t[12])
		var n: int = 0
		var wrong: int = 0
		var longest: float = 0.0
		for i in range(nd):
			var a: float = t[off + 6 * i]
			var b: float = t[off + 6 * i + 1]
			if a > b:
				continue   # a place off the ring
			n += 1
			longest = maxf(longest, b - a)
			if b > W:
				over += 1
			if a < 0.0 or a >= W or b <= a or b - a >= W * 0.25:
				wrong += 1
		ok(n > 0 and wrong == 0, "every one of %d stretches starts in [0, W) and is under a quarter of the planet (%d not; the longest %.0f of %.0f)" % [n, wrong, longest, W])
		var people: int = 0
		var outside: int = 0
		for bi in range(S.buildings.size()):
			var bl = S.buildings[bi]
			if bl.district < 0 or bl.district >= nd or float(bl.pop) <= 0.0:
				continue
			var a2: float = t[off + 6 * bl.district]
			var b2: float = t[off + 6 * bl.district + 1]
			if a2 > b2:
				continue
			people += 1
			if fposmod(float(bl.x) - a2 + 1.0, W) > b2 - a2 + 2.0:
				outside += 1
		ok(people > 0 and outside == 0, "every one of %d peopled buildings stands in its district's stretch (%d outside)" % [people, outside])
		var na: int = int(t[4])
		var astray: int = 0
		for k in range(na):
			var o: int = off + 6 * nd + 3 * k
			var d: int = int(t[o + 2])
			var u: float = t[o]
			var v: float = t[o + 1]
			var a3: float = t[off + 6 * d]
			var b3: float = t[off + 6 * d + 1]
			if v - u <= 0.0 or v - u > 3000.0 or (a3 <= b3 and absf(u - a3) > W * 0.25):
				astray += 1
		ok(astray == 0, "every one of %d cross streets is short and on its district's side of the seam (%d not)" % [na, astray])
	if not WorldPlan.rawSpans:
		ok(over > 0, "a district here does run over the seam (%d)" % over)
	WorldPlan.rawSpans = false
	print("LANES SEAM: %d check(s) failed" % bad)
	end_check()
