extends SceneTree
## Performance, 28 December: WorldRanges.belt's short cut (the waves' draws tabled, a pair left early) gives the same ground to the bit. Each planet is read twice, the plain way and the short way: points on the
## unit sphere (scattered, and runs of near neighbours) and the arena ring at touch 0. --cut=0.9 is the control: a pair left too near, which must fail. The verdict is the last line and the exit code.
##   godot --headless --path . --script res://sim/world/tools/ground_read_check.gd [-- --sizes=small,medium,big --seeds=7,4,5,9,13,14,15,16 --n=8000 --cut=0.9]


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _points(n: int) -> PackedFloat64Array:
	var rng := SimRng.new(99)
	var out := PackedFloat64Array()
	for i in range(n):
		var y: float = rng.next() * 2.0 - 1.0
		var th: float = rng.next() * TAU
		if i % 2 == 1:   # the point before it, a few units on
			y = clampf(out[out.size() - 2] + 0.0003, -1.0, 1.0)
			th = WorldPlanet.atan2f(out[out.size() - 1], out[out.size() - 3]) + 0.0003
		var c: float = sqrt(1.0 - y * y)
		out.append_array(PackedFloat64Array([c * SimDetMath.cos(th), y, c * SimDetMath.sin(th)]))
	return out


func _init() -> void:
	WorldFieldCache.enabledOverride = 0
	var n: int = int(_arg("n", "8000"))
	var pts: PackedFloat64Array = _points(n)
	var fails: int = 0
	var reads: int = 0
	var lifted: int = 0
	for size_ in _arg("sizes", "small,medium,big").split(","):
		for sd in _arg("seeds", "7,4,5,9,13,14,15,16").split(","):
			SimConst.setPlanet(WorldPlanetSize.colsOf({"planet": int(sd), "planetGen": 3, "planetSize": size_}))
			WorldClimate.useGen(3)
			var heights: Array = []
			var rings: Array = []
			for plain in [true, false]:
				WorldRanges.plain = plain
				WorldRanges.cut = 0.0 if plain else float(_arg("cut", "0"))
				WorldRanges.setOn(true)   # forgets the made planets and rings
				var P = WorldPlanet.make(int(sd))
				var h := PackedFloat64Array()
				h.resize(n)
				for i in range(n):
					h[i] = WorldPlanet.ground(P, pts[i * 3], pts[i * 3 + 1], pts[i * 3 + 2])
					if plain and WorldRanges.belt(P, pts[i * 3], pts[i * 3 + 1], pts[i * 3 + 2]) > 0.0:
						lifted += 1
				heights.append(h.to_byte_array())
				rings.append(WorldPlanet.sliceHash(WorldPlanet.sliceFor(int(sd), 0)))
			reads += n
			var same: bool = heights[0] == heights[1] and rings[0] == rings[1]
			if not same:
				fails += 1
			print("GROUND_READ %s seed %s: heights %s, ring %s / %s" % [size_, sd, "same" if heights[0] == heights[1] else "DIFFER", rings[0], rings[1]])
	if lifted == 0:
		fails += 1
		print("GROUND_READ: no point stood on a range, so nothing was compared")
	print("GROUND_READ CHECK: %d check(s) failed (%d reads each way, %d of them on a range)" % [fails, reads, lifted])
	quit(0 if fails == 0 else 1)
