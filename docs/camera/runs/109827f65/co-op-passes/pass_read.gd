extends SceneTree
## Co-op's passes on today's frames (docs/design/co-op-setups.md sections 3 and 7), by geometry: two seats of a Pile-On held still D body heights
## apart, the sim held, the picture settled (12 s); then the design's arcs from seat 0 toward seat 1, tick by tick, against each picture as it
## stands (nobody has claimed the body, so no picture moves). For each: the picture's width and height in body heights, the seats' drawn size, how
## much of the arc is in each picture, the longest run out of all of them, the apex and the landing in it or not.
const VW: float = 1280.0
const VH: float = 720.0
const BH: float = 75.0


func _rig(S: SimState, seat: int, human: int) -> SplitRig:
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView")
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.net_seat = seat
	r.test_human_slot = human
	r.reset(S, VW, VH)
	return r


func _in(fr: SplitFrame, x: float, y: float) -> bool:
	for p in range(2):
		if fr.shows(p) and DrawnPlace.shown(fr, p, DrawnPlace.at(fr, p, SimWrap.wrap(x), y, 0.0, CamParams.CHEST)):
			return true
	return false


## The flat line that comes down at the partner, D body heights off, at speed v: its rise in degrees (45 where v can't reach them).
func _flat(v: float, D: float, g: float) -> float:
	var q: float = D * BH * g / (v * v)
	return 45.0 if q >= 1.0 else rad_to_deg(asin(q)) * 0.5


func _initialize() -> void:
	var g: float = 820.0 * 820.0 / (15.0 * BH)   # the design's own: 15 body heights at 820 and 45 degrees
	print("pass read: gravity %.0f; arcs: [name, speed, degrees]" % g)
	for D in [8.0, 12.0, 16.0, 20.0, 24.0, 30.0]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": true, "intro": false, "planet": 7, "touch": 1, "planetGen": 3, "power": true, "v2": [true, true], "juggle": true})
		for t in range(30):
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
			S.out.fx.clear()
			S.out.feed.clear()
		var a = S.fighters[0]
		var b = S.fighters[1]
		var x0: float = a.x
		var y0: float = WorldTerrain.groundY(S, x0)
		b.x = SimWrap.wrap(x0 + D * BH)
		a.y = y0
		b.y = WorldTerrain.groundY(S, b.x)
		for f in [a, b]:
			f.vx = 0.0
			f.vy = 0.0
		for k in range(2, S.fighters.size()):   # the pack near the pair, so it doesn't size the picture
			S.fighters[k].x = SimWrap.wrap(x0 + (0.5 * D + (k - 3) * 2.0) * BH)
			S.fighters[k].y = y0
		var rigs: Array = [_rig(S, 0, 0), _rig(S, 1, 1), _rig(S, -1, -2)]
		for rg in rigs:
			for t in range(720):
				rg.step(S, VW, VH, [])
		var fr: Array = rigs.map(func(rg): return rg.current())
		var line: PackedStringArray = []
		for i in range(3):
			var z: float = fr[i].cam_z[0]
			line.append("%s %.0f by %.0f bh, fighter %.1f%%, room over him %.1f bh%s" % [["passer's PC", "partner's PC", "one screen"][i], VW / z / BH, VH / z / BH, 100.0 * BH * z / VH, (DrawnPlace.at(fr[i], 0, S.fighters[1 if i == 1 else 0].x, S.fighters[1 if i == 1 else 0].y, 0.0, CamParams.CHEST).y) / z / BH, (", split %.1f" % fr[i].sep) if fr[i].sep > 0.01 else ""])
		print("apart %.0f bh: %s" % [D, "; ".join(line)])
		for q in [["tap's pass", 610.0, 45.0], ["level 2 pass", 820.0, 45.0], ["level 3 pass", 1060.0, 45.0], ["return, 963", 963.0, _flat(963.0, D, g)], ["return, 1387", 1387.0, _flat(1387.0, D, g)], ["return, cap", 2500.0, _flat(2500.0, D, g)], ["missed: 1387 at 30", 1387.0, 30.0]]:
			var vx: float = q[1] * cos(deg_to_rad(q[2]))
			var vy: float = q[1] * sin(deg_to_rad(q[2]))
			var T: int = int(round(2.0 * vy / g * 60.0))
			var n: Array = [0, 0, 0]
			var none: int = 0
			var run: int = 0
			var worst: int = 0
			var reach: int = -1
			for t in range(T + 1):
				var s: float = float(t) / 60.0
				var x: float = x0 + vx * s
				var y: float = y0 + vy * s - 0.5 * g * s * s
				var w: Array = [_in(fr[0], x, y), _in(fr[1], x, y), _in(fr[2], x, y)]
				for i in range(3):
					n[i] += 1 if w[i] else 0
				if not w[0] and not w[1]:
					run += 1
					none += 1
				else:
					run = 0
				worst = maxi(worst, run)
				if reach < 0 and vx * s >= (D - 22.0) * BH:
					reach = t
			var lx: float = x0 + vx * float(T) / 60.0
			print("   %-18s %5.1f bh in %.1f s, top %.1f: seen passer %3d%%, partner %3d%%, one screen %3d%%; in neither PC's %d ticks (run %d); landing in: %s %s %s" % [q[0], vx * T / 60.0 / BH, T / 60.0, vy * vy / 2.0 / g / BH, 100 * n[0] / (T + 1), 100 * n[1] / (T + 1), 100 * n[2] / (T + 1), none, worst, "passer" if _in(fr[0], lx, y0) else "-", "partner" if _in(fr[1], lx, y0) else "-", "one screen" if _in(fr[2], lx, y0) else "-"])
	quit(0)
