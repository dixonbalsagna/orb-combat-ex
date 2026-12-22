extends RefCounted
## The sim's side of the Pile-On chase, as one PC of a LAN match pays for it (Performance and Platform, 2026-12-10). Run in a scratch tree only (prepare.mjs).
##   godot --headless --path . --script res://chase_bench.gd -- [--out=<file>] [--ticks=7200] [--seed=77] [--roll=60] [--depth=8] [--csv=<file>]
## The setup is the LAN's (net/lan.gd SETUP: planet 7, touch-down 3, the field world) with the horde on and two seats driven by chase_pad.gd.
## Every tick: SimCore.step is timed. Every SAVE_EVERY ticks a snapshot is taken (as the LAN's session does while it predicts) and timed. Every --roll ticks the
## match is rewound --depth ticks and run again, timed, and its state hash compared with the first run's (a mismatch fails the run).

const Pad = preload("res://chase_pad.gd")


static func _stat(a: Array) -> String:
	if a.is_empty():
		return "n=0"
	var s: Array = a.duplicate()
	s.sort()
	var sum: float = 0.0
	for v in s:
		sum += v
	return "n=%d mean %.2f p50 %.2f p95 %.2f p99 %.2f max %.2f ms" % [s.size(), sum / s.size() / 1000.0, s[s.size() / 2] / 1000.0, s[int(s.size() * 0.95)] / 1000.0, s[int(s.size() * 0.99)] / 1000.0, s[-1] / 1000.0]


## Entries in the sim's building index (S.bIdx): what a query near a place walks.
static func _entries(S) -> int:
	var n: int = 0
	for bucket in S.bIdx:
		n += bucket.size()
	return n


static func run(args: PackedStringArray) -> int:
	var ticks: int = 7200
	var seed: int = 77
	var roll: int = 60
	var depth: int = 8
	var csv: String = ""
	var ai: bool = false   # --ai: both seats played by the game's own computer player (long launches, so the ring swings)
	var outPath: String = ""
	var lines: Array = []
	for a in args:
		if a == "--ai":
			ai = true
		if a.begins_with("--out="):
			outPath = a.substr(6)
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--seed="):
			seed = int(a.substr(7))
			Engine.set_meta("chase_seed", seed)
		elif a.begins_with("--mode="):
			Engine.set_meta("chase_mode", a.substr(7))   # chase_pad.gd: fly (default) or brawl (near the town, heavies: bodies into buildings)
		elif a.begins_with("--roll="):
			roll = int(a.substr(7))
		elif a.begins_with("--depth="):
			depth = int(a.substr(8))
		elif a.begins_with("--csv="):
			csv = a.substr(6)
	var su: Dictionary = NetLan.SETUP.duplicate(true)
	su["horde"] = true
	var S := SimCore.createSim()
	var t0: int = Time.get_ticks_usec()
	SimCore.newMatch(S, seed, {"p1": ai, "p2": ai}, su)
	if SimField._F != null:
		WorldField.bakeStep(SimField._F, 1 << 40)   # the host's load bakes the ring; a bare newMatch does not
	lines.append("match made in %.0f ms: hordeOn %s, fighters %d, field world %s" % [(Time.get_ticks_usec() - t0) / 1000.0, S.hordeOn, S.fighters.size(), S.frame != null])
	var every: int = NetLan.SAVE_EVERY
	var snaps: Dictionary = {}   # tick boundary -> snapshot, the last depth + every
	var inputs: Array = []
	var all: Array = []
	var swinging: Array = []
	var still: Array = []
	var saves: Array = []
	var restores: Array = []
	var reruns: Array = []
	var rerunsSwing: Array = []
	var rows: Array = []
	var chasers: Array = []
	var dist: float = 0.0
	var lastX: float = S.fighters[0].x
	var swingTicks: int = 0
	var causes: Dictionary = {}
	var lastN: int = 0
	var bad: int = 0
	var swungSince: Array = []
	var bhits: int = 0         # building_hit events (the meet)
	var fhits: int = 0         # rises in any body's flight hits (a building struck, meet or not)
	var fh0: Dictionary = {}
	var idx0: int = _entries(S)
	var idxMax: int = idx0
	for t in range(ticks):
		if t % every == 0:
			var a0: int = Time.get_ticks_usec()
			snaps[t] = NetSnapshot.take(S)
			saves.append(Time.get_ticks_usec() - a0)
			snaps.erase(t - depth - every * 2)
		var ins: Array = [null, null, null, null, null]
		ins[0] = Pad.intent(S, 0, t)
		ins[1] = Pad.intent(S, 1, t)
		inputs.append([SimIntent.pack(ins[0]), SimIntent.pack2(ins[0]), SimIntent.pack(ins[1]), SimIntent.pack2(ins[1])])
		for s2 in range(2):   # the sim steps what a packet would carry, so the re-run below is the same input
			var c := SimIntent.unpack(inputs[t][s2 * 2])
			SimIntent.unpack2(inputs[t][s2 * 2 + 1], c)
			ins[s2] = null if ai else c
		var b0: int = Time.get_ticks_usec()
		SimCore.step(S, ins)
		var us: int = Time.get_ticks_usec() - b0
		for e in S.out.fx:
			if e.type == "building_hit":
				bhits += 1
		for fi in range(S.fighters.size()):
			var fh: int = int(S.fighters[fi].flightHits)
			if fh > int(fh0.get(fi, 0)):
				fhits += fh - int(fh0.get(fi, 0))
			fh0[fi] = fh
		if t % 60 == 0:
			idxMax = maxi(idxMax, _entries(S))
		S.out.fx.clear()
		S.out.feed.clear()
		var sw: bool = S.swing != null and S.swing.active
		swungSince.append(sw)
		all.append(us)
		(swinging if sw else still).append(us)
		if sw:
			swingTicks += 1
		if S.swing != null and S.swing.n != lastN:
			lastN = S.swing.n
			causes[S.swing.cause] = int(causes.get(S.swing.cause, 0)) + 1
		dist += absf(SimWrap.sdx(lastX, S.fighters[0].x))
		lastX = S.fighters[0].x
		var near: int = 0
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and DirBands.dist(S.fighters[0], f) < 6000.0:
				near += 1
		chasers.append(near)
		rows.append("%d,%d,%d,%d,%.0f" % [t, us, int(sw), near, S.fighters[0].x])
		if roll > 0 and t % roll == roll - 1 and t + 1 > depth + every:
			var from: int = t + 1 - depth
			from -= from % every
			if snaps.has(from):
				var h: String = SimHash.stateHash(S).gameplay
				var c0: int = Time.get_ticks_usec()
				NetSnapshot.restore(S, snaps[from])
				restores.append(Time.get_ticks_usec() - c0)
				var d0: int = Time.get_ticks_usec()
				var anySwing: bool = false
				for r in range(from, t + 1):
					if r % every == 0:
						snaps[r] = NetSnapshot.take(S)
					var again: Array = [null, null, null, null, null]
					for s in range(2):
						var i := SimIntent.unpack(inputs[r][s * 2])
						SimIntent.unpack2(inputs[r][s * 2 + 1], i)
						again[s] = null if ai else i
					SimCore.step(S, again)
					S.out.fx.clear()
					S.out.feed.clear()
					anySwing = anySwing or swungSince[r]
				var dur: int = Time.get_ticks_usec() - d0
				reruns.append(dur)
				if anySwing:
					rerunsSwing.append(dur)
				if SimHash.stateHash(S).gameplay != h:
					bad += 1
		if SimCore.ended(S):
			lines.append("the run ended at tick %d" % t)
			break
	var cs: float = 0.0
	var three: int = 0
	for c in chasers:
		cs += c
		if c >= 3:
			three += 1
	lines.append("ticks %d, wave %d, planet lengths flown %.1f, chasers within 6000 mean %.1f (three or more on %d%% of ticks), swing ticks %d (%.0f%%), swings %d by cause %s" % [all.size(), S.horde.wave, dist / SimConst.W, cs / chasers.size(), 100 * three / chasers.size(), swingTicks, 100.0 * swingTicks / all.size(), lastN, str(causes)])
	var down: int = 0
	for b in S.buildings:
		if not b.alive:
			down += 1
	lines.append("building index entries %d at the start, %d at the end, %d at most; meet on %s; building_hit events %d, flight hits %d, houses down %d" % [idx0, _entries(S), idxMax, str(S.get("meetOn")), bhits, fhits, down])
	@warning_ignore("integer_division")
	lines.append("STEP last half %s" % _stat(all.slice(all.size() / 2)))
	lines.append("STEP all       %s" % _stat(all))
	lines.append("STEP swinging  %s" % _stat(swinging))
	lines.append("STEP still     %s" % _stat(still))
	lines.append("SNAPSHOT take  %s" % _stat(saves))
	lines.append("RESTORE        %s" % _stat(restores))
	lines.append("RERUN %d ticks  %s" % [depth, _stat(reruns)])
	lines.append("RERUN with a swing in it  %s" % _stat(rerunsSwing))
	lines.append("rewinds %d, state hash mismatches %d" % [reruns.size(), bad])
	lines.append("final state hash %s" % SimHash.stateHash(S).gameplay)
	if csv != "":
		var fa := FileAccess.open(csv, FileAccess.WRITE)
		fa.store_string("tick,us,swinging,chasers,x\n" + "\n".join(rows) + "\n")
		fa.close()
	print("\n".join(lines))
	if outPath != "":
		var fo := FileAccess.open(outPath, FileAccess.WRITE)
		fo.store_string("\n".join(lines) + "\n")
		fo.close()
	return 1 if bad > 0 else 0
