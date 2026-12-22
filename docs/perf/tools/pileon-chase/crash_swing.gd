extends SceneTree
## The walls' and the meet's sim pieces one at a time, on field planet 7 with both on (Performance and Platform, 2026-12-21). Scratch tree only (crash-bench.mjs copies it in):
##   bash tools/godot-run.sh --path . --script res://crash_swing.gd
## Prints counts (exact, the same on any machine) and times (only good on a quiet one). It writes to its own sim, never to a build.
## CLEAR: SimSwing.clearAngle, asked by every swing with the walls on: the samples it takes times the kept bodies times the buildings posed near each is its work.
## PIECES: what 13 bodies in the densest block cost a tick. MEET: one meeting with a building, with the fall it brings.

const SETUP: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "walls": true, "meet": true, "depth": false}


func _init() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": false, "p2": false}, SETUP)
	var city: float = _densest(S)
	print("CRASH world: %d buildings, walls %s, meet %s, W %.0f, city at x %.0f" % [S.buildings.size(), S.wallsOn, S.meetOn, SimConst.W, city])
	_clear(S, city)
	_pieces(S, city)
	_meet(S, city)
	quit()


func _densest(S: SimState) -> float:
	var n: int = int(SimConst.W / 2000.0)
	var bins := PackedInt32Array()
	bins.resize(n)
	for b in S.buildings:
		if b.alive:
			bins[clampi(int(SimWrap.wrap(b.x) / 2000.0), 0, n - 1)] += 1
	var best: int = 0
	var score: int = -1
	for i in range(n):
		var sum: int = bins[(i + n - 1) % n] + bins[i] + bins[(i + 1) % n]
		if sum > score:
			score = sum
			best = i
	return best * 2000.0 + 1000.0


func _place(f, x: float, y: float) -> void:
	f.x = SimWrap.wrap(x)
	f.y = y
	f.z = 0.0
	f.vx = 0.0
	f.vy = 0.0
	f.state = "free"


func _clear(S: SimState, city: float) -> void:
	var A = S.fighters[0]
	var B = S.fighters[1]
	print("CRASH CLEAR deg  apart  high  samples  candidates  angle  ms(best of 3)")
	for high in [true, false]:
		for apart in [0.0, 500.0, 2000.0, 5000.0, 10000.0, 20000.0, 40000.0, 70000.0]:
			if apart > SimConst.W * 0.5:
				continue
			for deg in [20.0, 90.0]:
				_place(A, city, 0.0)
				_place(B, city + apart, 0.0)
				for f in [A, B]:
					f.y = WorldTerrain.groundY(S, f.x) + (20000.0 if high else 600.0)
				# clearAngle's own numbers (sim/core/swing.gd): the pivot at player one, as a swing that holds a seat
				var far: float = maxf(1.0, apart)
				var step: float = clampf(2.0 * SimDepth.rx / far * 180.0 / SimMathx.PI, 0.05, 2.0)
				var n: int = mini(int(ceil(deg / step)), 720)
				var reach: float = far * deg * SimMathx.PI / 180.0
				var cand: int = 0
				for f in SimSwing._kept(S):
					cand += SimSwing._nearOn(S, S.frame, f, reach).size()
				var best: int = 1 << 60
				var got: float = 0.0
				for k in range(3):
					var t0: int = Time.get_ticks_usec()
					got = SimSwing.clearAngle(S, A.x, deg, 1.0)
					best = mini(best, Time.get_ticks_usec() - t0)
					if best > 2000000:
						break
				print("CRASH CLEAR %3.0f %6.0f %5s %8d %11d %6.1f %10.2f" % [deg, apart, str(high), n, cand, got, best / 1000.0])


func _pieces(S: SimState, city: float) -> void:
	var rows: Array = []
	for k in range(13):
		rows.append(Vector2(SimWrap.wrap(city - 1200.0 + 200.0 * k), WorldTerrain.groundY(S, SimWrap.wrap(city - 1200.0 + 200.0 * k)) + 300.0 + 100.0 * (k % 3)))
	var near: int = 0
	for p in rows:
		near += WorldStructures.near(S, p.x, SimDepth.rx + 400.0).size()
	print("CRASH PIECES 13 bodies, %d buildings returned by near() in all (mean %.0f a body)" % [near, near / 13.0])
	var reps: int = 200
	var t0: int = Time.get_ticks_usec()
	for r in range(reps):
		for p in rows:
			DirWalls.inside(S, p.x, p.y, 0.0)
	print("CRASH PIECES inside() for 13 bodies: %.3f ms a tick" % [(Time.get_ticks_usec() - t0) / 1000.0 / reps])
	var A = S.fighters[0]
	t0 = Time.get_ticks_usec()
	for r in range(reps):
		for p in rows:
			_place(A, p.x + 40.0, p.y)
			SimFighter.contactLine(S, A, p.x, p.y)
	print("CRASH PIECES contactLine() for 13 bodies (a 40 unit step): %.3f ms a tick" % [(Time.get_ticks_usec() - t0) / 1000.0 / reps])
	t0 = Time.get_ticks_usec()
	for r in range(reps):
		for p in rows:
			DirWalls.ahead(S, p.x, p.y, 0.0, 1.0, 600.0, true)
	print("CRASH PIECES ahead() for 13 bodies: %.3f ms a tick" % [(Time.get_ticks_usec() - t0) / 1000.0 / reps])


func _meet(S: SimState, city: float) -> void:
	var A = S.fighters[0]
	var B = S.fighters[1]
	var by_class: Array = [[], [], []]
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.alive and not WorldSettle.noTarget(b.landmark):
			var c: int = clampi(WorldBrunt.strengthClass(b), 0, 2)
			if by_class[c].size() < 12:
				by_class[c].append(i)
	var names: Array = ["house", "low tower", "tall tower"]
	for c in range(3):
		var us: Array = []
		var outs: Dictionary = {}
		var fx: int = 0
		for i in by_class[c]:
			var b = S.buildings[i]
			var before: int = S.out.fx.size()
			var y: float = WorldStructures.baseY(S, b) + minf(WorldStructures.curH(b) * 0.3, 200.0)
			_place(B, b.x, y)
			var t0: int = Time.get_ticks_usec()
			var d: Dictionary = SimMeet.meet(S, B, b, y, 3600.0, 0.0, A, "end", b.x, 0.0)
			us.append(Time.get_ticks_usec() - t0)
			fx += S.out.fx.size() - before
			outs[d.outcome] = int(outs.get(d.outcome, 0)) + 1
		if us.is_empty():
			print("CRASH MEET %s: none" % names[c])
			continue
		us.sort()
		print("CRASH MEET %s at 3600: %d met, %s, median %.2f ms, worst %.2f ms, %.0f events each" % [names[c], us.size(), str(outs), us[us.size() / 2] / 1000.0, us[-1] / 1000.0, float(fx) / us.size()])
	print("CRASH done")
