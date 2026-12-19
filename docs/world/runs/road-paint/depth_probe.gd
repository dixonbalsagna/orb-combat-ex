extends SceneTree
## The lane table's depth answers after the course turns, for docs/world/road-paint.md, with depth forced on (it is off in the data). At spots in the districts, at each street's middle:
## what WorldLanes.depthRoom allows against the footprints as they stand, and whether SimFighter's contact rule stops a move it allows into one.
## A body counts as inside a building only past 1 unit of overlap, so standing against a face is not inside.
##   bash tools/godot-run.sh --fresh --path . --script res://docs/world/runs/road-paint/depth_probe.gd -- <size> <seed> ...
## "D,size,seed,deg,spots,allows_into_building,contact_leaves_inside,refuses_clear_band,cross_street_not_clear"
##   allows_into_building: the answered interval holds a depth inside a footprint. contact_leaves_inside: stepTo there ends inside one. refuses_clear_band: the whole band is clear at x and the answer is less.
##   cross_street_not_clear: avenueAt says a cross street where a footprint stands somewhere in the band.

const ZS: Array = [0.0, -1012.0, -2025.0]


func _free(S: SimState, x: float, y: float, z: float, rx: float, rz: float) -> bool:
	for bi in WorldStructures.near(S, x, rx):
		var b = S.buildings[bi]
		if b.alive and SimBox.meets(b, x, z, rx, rz) and WorldStructures.baseY(S, b) + WorldStructures.curH(b) > y:
			return false
	return true


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var size: String = a[0]
	for si in range(1, a.size()):
		var seed_: int = int(a[si])
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "depth": true, "planet": seed_, "touch": 2, "planetGen": 3, "planetSize": size})
		var t: PackedFloat32Array = S.lanes
		var spans: Array = []
		var off: int = int(t[12])
		for k in range(int(t[3])):
			if t[off + 6 * k + 1] > t[off + 6 * k]:
				spans.append([float(t[off + 6 * k]), float(t[off + 6 * k + 1])])
		var rx: float = SimDepth.rx
		var rz: float = SimDepth.rz
		var turned: float = 0.0
		var pivot: float = S.fighters[0].x
		var f = S.fighters[0]
		for deg in [0.0, 30.0, 90.0]:
			if deg != turned:
				SimSwing._applyTurn(S.frame, pivot, deg - turned)
				turned = deg
				SimSwing._poses(S, true)
			var spots: int = 0
			var into: int = 0
			var left_in: int = 0
			var refused: int = 0
			var ave: int = 0
			var lim: Array = WorldLanes.limits()
			for s in spans:
				var x: float = s[0] + 100.0
				while x < s[1] - 100.0:
					var xw: float = SimWrap.wrap(x)
					for z in ZS:
						var y: float = WorldTerrain.groundY(S, xw, z) + 40.0
						if not _free(S, xw, y, z, rx - 1.0, rz - 1.0):
							continue
						spots += 1
						var room: Array = WorldLanes.depthRoom(S, xw, y, z, rx, rz)
						var whole: bool = true
						var bad_z: float = NAN
						var q: float = float(lim[1]) + rz
						while q <= float(lim[0]) - rz:
							if not _free(S, xw, y, q, rx - 1.0, rz - 1.0):
								whole = false
								if is_nan(bad_z) and q >= float(room[0]) and q <= float(room[1]):
									bad_z = q
							q += 25.0
						if whole and (float(room[0]) > float(lim[1]) + rz + 1.0 or float(room[1]) < float(lim[0]) - rz - 1.0):
							refused += 1
						if not whole and WorldLanes.avenueAt(S, xw, rx) >= 0:
							ave += 1
						if not is_nan(bad_z):
							into += 1
							f.x = xw
							f.y = y
							f.z = z
							for n in range(200):   # short steps, as a body drifts (a single long one is not a move the game makes)
								if is_equal_approx(f.z, bad_z) or not SimFighter.stepTo(S, f, f.x, f.y, move_toward(f.z, bad_z, 20.0)):
									break
							if not _free(S, f.x, f.y, f.z, rx - 1.0, rz - 1.0):
								left_in += 1
					x += 100.0
			print("D,%s,%d,%.0f,%d,%d,%d,%d,%d" % [size, seed_, deg, spots, into, left_in, refused, ave])
	quit()
