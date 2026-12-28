extends "res://sim/world/tools/check_base.gd"
# PROBE (print only): what the sloped foot adds to making a planet. Planet 7 at medium and big, made cold (no memo, no cache files) with the foot off and on in turn, on one machine in one run:
# the match's load (planet, bake, ring), then every column of the line read once (where the sea's reads are). The first make of each size is thrown away (it warms the machine). Planet rows on.
#   godot --headless --path . --script res://sim/world/tools/make_time.gd


func _init() -> void:
	WorldStarts.data()["enabled"] = false   # no start search and no town file in the timing: the default line
	WorldField.data()["cache"] = {"enabled": false}
	var was: float = 0.0
	if not WorldDeep.on():
		print("  the planet rows are off: the deep seas are not on, so the two arms are the same")
	was = float(WorldDeep._d.footSlope)
	for size in ["medium", "big"]:
		_make(size, was)
		var sums: Array = [[0, 0, 0], [0, 0, 0]]   # per arm: makes, load ms, line ms
		for arm in [0, 1, 0, 1, 1, 0]:
			var t: Array = _make(size, 0.0 if arm == 0 else was)
			sums[arm][0] += 1
			sums[arm][1] += t[0]
			sums[arm][2] += t[1]
			print("  PROBE %s foot %s: load %d ms, the line's columns %d ms" % [size, "off" if arm == 0 else "on", t[0], t[1]])
		var off: int = (sums[0][1] + sums[0][2]) / sums[0][0]
		var on: int = (sums[1][1] + sums[1][2]) / sums[1][0]
		print("  PROBE %s planet 7, load and line together: %d ms with the foot off, %d ms with it on: %+d ms" % [size, off, on, on - off])
	WorldDeep._d["footSlope"] = was
	print("MAKE TIME: done")
	end_check(0)


## [the load's ms, the line's columns' ms]
func _make(size: String, foot: float) -> Array:
	WorldDeep._d["footSlope"] = foot
	WorldPlanet.forget()
	var S := SimCore.createSim()
	var su: Dictionary = {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": size}
	var t0: int = Time.get_ticks_msec()
	var job: SimPlanetLoad.Job = SimPlanetLoad.beginFor(su)   # the game's own load: planet, bake, ring
	job.finishNow()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, su)
	var t1: int = Time.get_ticks_msec()
	for i in range(SimConst.NC):
		WorldTerrain.groundY(S, float(i) * SimConst.COL)
	var t2: int = Time.get_ticks_msec()
	SimCore.dispose(S)
	return [t1 - t0, t2 - t1]
