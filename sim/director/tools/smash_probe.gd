extends SceneTree
## A probe for Game Design's rulings-2026-12-21.md section 2 (a planned smash reaches its building). It changes nothing. Pile-On by a town,
## both seats flying at the nearest standing body and mashing, in whatever data the tree holds (Orb's state for the rows). Each run has its
## own mash: a press every 6, 8, 11 or 15 ticks (the seats out of step), B every 2nd, 3rd or 5th press, and in every other run each B held
## for a charge of 20 to 70 ticks, so no row rests on one rhythm.
## Every launch the planner makes for a pack body (launch_plan) is counted by kind, and its body followed (the object: a carried body
## changes slot) until it meets a building, is caught, or its flight ends:
##   - reached: it met the building it was planned at, before any catch; "other": a building it wasn't planned at came first;
##   - caught: a blow took it into the juggle first; ended: its flight ended with neither;
##   - the outcomes, in the game's own words (the meet on: through, embed, bounce, glance, stop; off: the old rule's);
##   - once it has arrived: the ticks to its first catch, how many of those catches found it inside a standing building, and how many
##     went down with no catch.
## Set-ups: "orb" the data's own; "meet" the walls and the meet on; "walls" the walls on, the meet off.
##   godot --headless --path . --script res://sim/director/tools/smash_probe.gd -- [--from=1] [--seeds=8] [--ticks=7200]
##     [--setups=orb,meet,walls] [--planet=7] [--power=0]
## --power: both seats' power held there (0 to 100), for a read at a charge's or a tier's full speed; -1 leaves it alone.

const PIECES: Array = ["BUILDING SMASH", "ROOF SMASH", "MOUNTAINSIDE"]
const OPENERS: Array = ["UPPERCUT", "DRIVE DOWN", "PROP SMASH", "TREE LINE", "CLIFFSIDE"]   # not set pieces: caught as any launch (DRIVE DOWN is the planner's name for the ruling's SLAM DOWN)
var from: int = 1
var seeds: int = 8
var ticks: int = 7200
var planet: int = 7
var power: float = -1.0


func _init() -> void:
	var setups: Array = ["orb", "meet", "walls"]
	for x in OS.get_cmdline_user_args():
		var s: String = String(x)
		if s.begins_with("--from="):
			from = int(s.substr(7))
		elif s.begins_with("--seeds="):
			seeds = int(s.substr(8))
		elif s.begins_with("--ticks="):
			ticks = int(s.substr(8))
		elif s.begins_with("--planet="):
			planet = int(s.substr(9))
		elif s.begins_with("--power="):
			power = float(s.substr(8))
		elif s.begins_with("--setups="):
			setups = Array(s.substr(9).split(","))
	print("smash probe: the juggle is %s in this data; planet %d, seeds %d to %d, %d ticks each, power %s" % ["on" if bool(DirHorde._jc().get("enabled", false)) else "OFF", planet, from, from + seeds - 1, ticks, "as it comes" if power < 0.0 else str(power)])
	for su in setups:
		_setup(String(su))
	print("smash probe done")
	quit(0)


func _near(S: SimState, s: int):
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var M = S.fighters[k]
		if M.out or M.hd == null or M.hd.kind == 0 or M.hd.phase == 6 or M.hd.phase == 8:
			continue
		var d: float = DirBands.dist(S.fighters[s], M)
		if d < bd:
			bd = d
			best = M
	return best


## Seat s's hands at tick t: m the run's mash {every, b, charge, hold}, st the seat's own {n, till}.
func _hands(S: SimState, s: int, t: int, m: Dictionary, st: Dictionary) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	if M == null:
		return i
	var dx: float = SimWrap.sdx(a.x, M.x)
	var d: float = DirBands.dist(a, M)
	if d > DirHorde.lungeReach(S) * 0.6:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if t < int(st.till):
		i.sigHeld = true   # B held on: the charge
		return i
	if d <= DirHorde.lungeReach(S) and (t + s * 3) % int(m.every) == 0:
		st.n = int(st.n) + 1
		if int(st.n) % int(m.b) == 0:
			i.sig = true
			if bool(m.charge):
				i.sigHeld = true
				st.till = t + int(m.hold)
		else:
			i.light = true
	return i


## Is f's point inside a standing building's footprint? (The probe's own reading: the box as drawn, turned or not.)
func _inside(S: SimState, f) -> bool:
	for b in S.buildings:
		if not b.alive or absf(SimWrap.sdx(b.x, f.x)) > b.w + b.d:
			continue
		SimBox.local(b, f.x, f.z)
		var foot: float = WorldStructures.baseY(S, b)
		if absf(SimBox.u) < b.w * 0.5 and absf(SimBox.v) < b.d * 0.5 and f.y >= foot and f.y < foot + WorldStructures.curH(b):
			return true
	return false


func _setup(su: String) -> void:
	var kinds: Dictionary = {}
	var by: Dictionary = {}   # a set piece's kind -> its counts
	for k in PIECES:
		by[k] = {"n": 0, "reached": 0, "other": 0, "caught": 0, "ended": 0, "open": 0, "out": {}, "after": [], "inside": 0, "down": 0}
	var first: Dictionary = {}
	for k in OPENERS:
		first[k] = []
	var town: Array = [0, 0]   # the start town's buildings (within 9,000 units), standing at the start and at the end, over the matches
	var lost: int = 0          # ... and buildings lost anywhere
	for sd in range(from, from + seeds):
		var S := SimCore.createSim()
		var setup: Dictionary = {"horde": true, "intro": false, "planet": planet, "touch": 2, "planetGen": 3, "v2": [true, true]}
		if su != "orb":
			setup["walls"] = true
			setup["meet"] = su == "meet"
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, setup)
		var m := {"every": [6, 8, 11, 15][sd % 4], "b": [2, 3, 5][sd % 3], "charge": sd % 2 == 1, "hold": 20 + (sd * 17) % 51}
		var st: Array = [{"n": 0, "till": 0}, {"n": 0, "till": 0}]
		var watch: Array = []   # {f, kind, at, b, done, arrived, caught}
		var x0: float = S.fighters[0].x
		var near: Array = range(S.buildings.size()).filter(func(q): return S.buildings[q].alive and absf(SimWrap.sdx(x0, S.buildings[q].x)) <= 9000.0)
		var all0: int = S.buildings.reduce(func(n, q): return n + (1 if q.alive else 0), 0)
		for t in range(ticks):
			if power >= 0.0:
				for s in range(2):
					S.fighters[s].power = power
			SimCore.step(S, [_hands(S, 0, t, m, st[0]), _hands(S, 1, t, m, st[1]), null, null, null])
			for e in S.out.fx:
				var ty: String = String(e.type)
				if ty == "launch_plan":
					var tg: int = int(e.target)
					if tg < SimHorde.seats or tg >= S.fighters.size() or S.fighters[tg].hd == null or S.fighters[tg].hd.kind == 0:
						continue
					var ch: String = String(e.chosen)
					kinds[ch] = int(kinds.get(ch, 0)) + 1
					if not (PIECES.has(ch) or OPENERS.has(ch)):
						continue
					var pb: int = -1
					for part in String(e.text).split("|"):
						if part.begins_with(ch + "#"):
							pb = int(part.substr(ch.length() + 1).split(" ")[0])
							break
					for w in watch:
						if w.f == S.fighters[tg]:
							w.done = true   # (the body's a new one now)
					watch.append({"f": S.fighters[tg], "kind": ch, "at": S.tick, "b": pb, "done": false, "arrived": -1})
					if PIECES.has(ch):
						by[ch].n += 1
				elif ty == "building_hit":
					var a: int = int(e.actor)
					for w in watch:
						if bool(w.done) or int(w.arrived) >= 0 or not PIECES.has(String(w.kind)) or a < 0 or a >= S.fighters.size() or S.fighters[a] != w.f:
							continue
						w.arrived = S.tick
						var r: Dictionary = by[w.kind]
						if int(w.b) >= 0 and int(e.b) != int(w.b):
							r.other += 1
						else:
							r.reached += 1
						var how: String = String(e.outcome) if String(e.outcome) != "" else String(e.text)   # (the meet says its word in text)
						r.out[how] = int(r.out.get(how, 0)) + 1
				elif ty == "cue" and String(e.kind) == "horde_juggle":
					var c: int = int(e.actor)
					for w in watch:
						if bool(w.done) or c < 0 or c >= S.fighters.size() or S.fighters[c] != w.f:
							continue
						w.done = true
						if OPENERS.has(String(w.kind)):
							first[w.kind].append(S.tick - int(w.at))
						elif int(w.arrived) >= 0:
							by[w.kind].after.append(S.tick - int(w.arrived))
							if _inside(S, w.f):
								by[w.kind].inside += 1
						else:
							by[w.kind].caught += 1
			S.out.fx.clear()
			S.out.feed.clear()
			for w in watch:
				if not bool(w.done) and int(w.arrived) < 0 and PIECES.has(String(w.kind)) and w.f.state != "launched" and S.tick - int(w.at) > 1:
					w.done = true
					by[w.kind].ended += 1
				if not bool(w.done) and not DirHorde.broken(w.f):
					w.done = true   # down, or away: its object comes back as another body
					if int(w.arrived) >= 0:
						by[w.kind].down += 1
					elif PIECES.has(String(w.kind)):
						by[w.kind].ended += 1
			watch = watch.filter(func(w): return not bool(w.done))
		town[0] += near.size()
		town[1] += near.filter(func(q): return S.buildings[q].alive).size()
		lost += all0 - int(S.buildings.reduce(func(n, q): return n + (1 if q.alive else 0), 0))
		for w in watch:
			if int(w.arrived) < 0 and PIECES.has(String(w.kind)):
				by[w.kind].open += 1
		SimCore.dispose(S)
	var tot: int = 0
	for k in kinds:
		tot += int(kinds[k])
	var ks: Array = kinds.keys()
	ks.sort_custom(func(x, y): return int(kinds[x]) > int(kinds[y]) or (int(kinds[x]) == int(kinds[y]) and x < y))
	print("== %s: %d launches planned for pack bodies: %s" % [su, tot, ", ".join(ks.map(func(k): return "%s %d (%.1f%%)" % [k, int(kinds[k]), 100.0 * float(kinds[k]) / maxf(1.0, float(tot))]))])
	print("   the start town: %d of %d buildings still standing at the end; %d lost anywhere, %d matches of %d ticks" % [town[1], town[0], lost, seeds, ticks])
	for k in PIECES:
		var r: Dictionary = by[k]
		r.after.sort()
		print("   %-15s planned %3d: reached %d, another building first %d, caught first %d, flight ended first %d, still flying at the end %d | outcomes %s | once arrived: caught %d (median %s ticks after, %d of them inside a building), down uncaught %d" % [k, r.n, r.reached, r.other, r.caught, r.ended, r.open, JSON.stringify(r.out), r.after.size(), str(r.after[r.after.size() / 2]) if r.after.size() > 0 else "-", r.inside, r.down])
	for k in OPENERS:
		var f: Array = first[k]
		f.sort()
		print("   %-15s first catches %d of %d: ticks after the plan, least %s, median %s, most %s" % [k, f.size(), int(kinds.get(k, 0)), str(f[0]) if f.size() > 0 else "-", str(f[f.size() / 2]) if f.size() > 0 else "-", str(f.back()) if f.size() > 0 else "-"])
