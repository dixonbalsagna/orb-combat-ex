extends "res://sim/world/tools/check_base.gd"
## The laid line (WorldLanes.laid; docs/world/road-paint.md): the line the lane table's positions are measured on, after the turntable has turned the course. Ends on "LANES LAID: N check(s) failed".
##   godot --headless --path . --script res://sim/world/tools/lanes_laid_check.gd [-- --negative-control]
## The check places points by the formula in laid()'s own comment, not by SimField, since that formula is what a shader is written from. Rows: the hand-made world has no laid line; on a planet the line is the match's
## first and a turn does not move it; every building of a district with a stretch comes back within 1 unit of where it was laid; each one on the streets (with people) has its middle inside its district's stretch, so the paint is under it; a read writes nothing.
## The negative control reads the current line in place of the laid one: the place rows must fail after a turn.

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _line(S: SimState) -> Dictionary:
	if not control:
		return WorldLanes.laid(S)
	var f = S.frame
	return {"p": PackedFloat64Array([f.px, f.py, f.pz]), "t": PackedFloat64Array([f.tx, f.ty, f.tz]), "n": PackedFloat64Array([f.ty * f.pz - f.tz * f.py, f.tz * f.px - f.tx * f.pz, f.tx * f.py - f.ty * f.px]), "x0": float(f.x0), "r": float(SimField.R)}


## [x, z] of planet direction i of S.bDir on the line L, by the formula of laid()'s comment.
func _place(L: Dictionary, S: SimState, i: int) -> Array:
	var qx: float = S.bDir[3 * i]
	var qy: float = S.bDir[3 * i + 1]
	var qz: float = S.bDir[3 * i + 2]
	var x: float = SimWrap.wrap(float(L.x0) + float(L.r) * atan2(qx * L.t[0] + qy * L.t[1] + qz * L.t[2], qx * L.p[0] + qy * L.p[1] + qz * L.p[2]))
	return [x, float(L.r) * asin(qx * L.n[0] + qy * L.n[1] + qz * L.n[2])]


func _rows(S: SimState, deg: float) -> void:
	var t: PackedFloat32Array = S.lanes
	var off: int = int(t[12])
	var L: Dictionary = _line(S)
	var n: int = 0
	var lane: int = 0
	var off_place: int = 0
	var off_stretch: int = 0
	var worst: float = 0.0
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.district < 0 or b.district >= int(t[3]):
			continue
		var x0: float = t[off + 6 * b.district]
		var x1: float = t[off + 6 * b.district + 1]
		if x1 <= x0:
			continue   # a district with no stretch of the line: nothing of it is painted
		n += 1
		var at: Array = _place(L, S, i)
		var d: float = maxf(absf(SimWrap.sdx(float(b.g.x), float(at[0]))), absf(float(at[1]) - float(b.g.z)))
		worst = maxf(worst, d)
		if d > 1.0:
			off_place += 1
			print("  (off its place: building %d, district %d, x %.1f, laid at %.1f z %.1f against %.1f z %.1f, width %.0f, floors %s, people %.0f)" % [i, b.district, b.x, float(at[0]), float(at[1]), float(b.g.x), float(b.g.z), b.w, str(b.get("floors")), float(b.pop)])
		if float(b.pop) <= 0.0:
			continue   # a far-plan building beyond the streets (no people): it stands outside the stretch, with no street of the table
		lane += 1
		var mid: float = (x0 + x1) * 0.5
		if absf(SimWrap.sdx(mid, float(at[0]))) > (x1 - x0) * 0.5 + 1.0:
			off_stretch += 1
	ok(n > 100 and off_place == 0, "after %.0f degrees: every one of %d buildings comes back to where it was laid (%d more than 1 unit off, the worst %.3f)" % [deg, n, off_place, worst])
	ok(lane > 60 and off_stretch == 0, "after %.0f degrees: every one of the %d on the streets (the peopled ones) stands in its district's stretch, so the paint is under it (%d outside)" % [deg, lane, off_stretch])


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")

	print("the hand-made world")
	WorldPin.arena()
	var A: SimState = SimCore.createSim()
	SimCore.newMatch(A, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false})
	ok(WorldLanes.laid(A).is_empty() and A.lanes.size() >= 13, "no laid line: the lane table is in world coordinates")

	for size in ["small", "medium"]:
		print("a %s planet" % size)
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "planetSize": size})
		var before: String = str(SimHash.stateHash(S).gameplay)
		var L0: Dictionary = WorldLanes.laid(S)
		ok(not L0.is_empty() and L0.p[0] == S.frame.px and L0.t[0] == S.frame.tx and L0.x0 == S.frame.x0, "at the start the laid line is the line")
		ok(str(SimHash.stateHash(S).gameplay) == before, "a read writes nothing")
		var pivot: float = S.fighters[0].x
		_rows(S, 0.0)
		var turned: float = 0.0
		for deg in [30.0, 90.0]:
			SimSwing._applyTurn(S.frame, pivot, deg - turned)
			turned = deg
			ok(str(WorldLanes.laid(S)) == str(L0) and (S.frame.tx != L0.t[0] or S.frame.ty != L0.t[1]), "after %.0f degrees the line has turned and the laid line has not moved" % deg)
			_rows(S, deg)
	print("LANES LAID: %d check(s) failed" % bad)
	end_check()
