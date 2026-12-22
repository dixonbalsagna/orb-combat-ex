extends SceneTree
## What World's bones cost (Performance and Platform, 2026-12-21; docs/perf/planet-ground-budget.md; docs/world/planet-with-bones.md section 1). Scratch tree only
## (ground-bench.mjs copies it in):  bash tools/godot-run.sh --path . --script res://bones_bench.gd -- [--seed=7]
## Fresh columns, the same columns again (the cache), bed reads, a crater's footprint read once per 128-unit cell, and a flight line. Times are only good on a quiet PC.
## Says so and stops if the tree has no WorldBones yet. It reads the planet and writes nothing.

const CELL: float = 128.0
const RADII: Array = [600.0, 1700.0, 3000.0, 6100.0, 8320.0]


func _init() -> void:
	if not ResourceLoader.exists("res://sim/world/bones.gd"):
		print("BONES: no sim/world/bones.gd in this tree: nothing to time")
		quit()
		return
	var seed_: int = 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_ = int(a.substr(7))
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": seed_, "touch": 3, "planetGen": 3})
	var P = SimField._planet(seed_, 3)
	var R: float = float(SimField.R)
	var bones = load("res://sim/world/bones.gd")
	var out = bones.Column.new()
	print("BONES: seed %d, planet radius %.0f" % [seed_, R])

	var pts: Array = _scatter(20000)
	print("BONES fresh column: %.2f us (%d columns)" % [_reads(bones, P, pts, out), pts.size()])
	var held: Array = pts.slice(pts.size() - 2000)
	print("BONES same column again: %.2f us (the newest 2,000)" % _reads(bones, P, held, out))
	print("BONES same column after 20,000 others: %.2f us (the oldest 2,000: what is left of a cache smaller than that)" % _reads(bones, P, pts.slice(0, 2000), out))
	var t0: int = Time.get_ticks_usec()
	for p in held:
		for k in range(4):
			bones.bedAt(P, p.x, p.y, p.z, -100.0 * float(k + 1))
	print("BONES bed read: %.2f us" % (float(Time.get_ticks_usec() - t0) / float(held.size() * 4)))

	for r in RADII:
		var c: Vector3 = _scatter(1, 100 + int(r))[0]
		var disc: Array = _disc(c, r, R)
		t0 = Time.get_ticks_usec()
		_reads(bones, P, disc, out)
		var cold: float = float(Time.get_ticks_usec() - t0) / 1000.0
		t0 = Time.get_ticks_usec()
		_reads(bones, P, disc, out)
		print("BONES crater %5.0f: %d cells, fresh %.1f ms, again %.1f ms" % [r, disc.size(), cold, float(Time.get_ticks_usec() - t0) / 1000.0])

	# flight: one body crossing fresh cells at a flat-out speed, then a band 6,400 wide as a picture that read the ground would
	for speed in [3500.0, 8000.0, 18600.0]:
		var line: Array = []
		var c0: Vector3 = _scatter(1, int(speed))[0]
		var t: Vector3 = c0.cross(Vector3.UP if absf(c0.y) < 0.9 else Vector3.RIGHT).normalized()
		var side: Vector3 = c0.cross(t).normalized()
		for i in range(int(speed / CELL)):   # one second of flight
			line.append((c0 + t * (float(i) * CELL / R)).normalized())
		var band: Array = []
		for p in line:
			for w in range(1, 51):
				band.append(((p as Vector3) + side * (float(w) * CELL / R)).normalized())
		var one: float = _reads(bones, P, line, out)
		var wide: float = _reads(bones, P, band, out)
		print("BONES flight %5.0f a second: body %d cells, %.2f ms a frame; picture band %d cells, %.2f ms a frame" % [speed, line.size(), one * float(line.size()) / 60000.0, band.size(), wide * float(band.size()) / 60000.0])
	quit()


## Mean microseconds a read over these points.
func _reads(bones, P, pts: Array, out) -> float:
	var t0: int = Time.get_ticks_usec()
	for p in pts:
		bones.read(P, p.x, p.y, p.z, out)
	return float(Time.get_ticks_usec() - t0) / float(maxi(pts.size(), 1))


func _scatter(n: int, seed_: int = 1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var a: Array = []
	for i in range(n):
		a.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
	return a


func _disc(c: Vector3, r: float, R: float) -> Array:
	var t: Vector3 = c.cross(Vector3.UP if absf(c.y) < 0.9 else Vector3.RIGHT).normalized()
	var u: Vector3 = c.cross(t).normalized()
	var a: Array = []
	var n: int = int(ceil(r / CELL))
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			if (i * i + j * j) * CELL * CELL <= r * r:
				a.append((c + t * (float(i) * CELL / R) + u * (float(j) * CELL / R)).normalized())
	return a
