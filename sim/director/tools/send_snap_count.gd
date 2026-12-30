extends SceneTree
## A count, read only (no red): a sent body that ends its flight inside the walls' wider body (faceMarginBh, 0.5 bh off a face; a sent body meets a building with its own 0.3)
## is put out of it by DirWalls.tick in one tick. How often in Pile-On, how far, and near enough to the player to be seen?
## Real matches from the game's own starts (WorldStarts.baked), a scripted player (a computer's seat in Pile-On is an empty one) kept alive, the pack its own.
##   godot --headless --path . --script res://sim/director/tools/send_snap_count.gd [-- --planets=7,4,5,9 --seeds=1,2,3 --ticks=5400 --size=big] [--town]
## The chances are counted beside it, or a zero says nothing: sends that came by a building (its side within 1 bh of the fight's line, the body abreast of it and no higher than its roof), sends that met one, and sends that ended within 2 bh along the line of one.
## Fewer than 20 of the last: TOO FEW TO SAY. --town: the match starts in a street, where the buildings within 1 bh of the line stand highest and closest together, and the player stays by it, low; no building near the line: "no street here", not counted.
## The control first: a send that ends beside a tower, its side 0.4 bh off the line, counts one; at 0.7 bh none. If that fails the counts below mean nothing, and it says so.

var BH: float = DirBands.BH
const RUSH_END: String = "a rush at a body ended inside"
const PHASES: Array = ["away", "arriving", "in the fight", "winding up", "open", "reeling", "sent", "down", "broken"]
var seenBh: float = 12.0
var town: bool = false
var least: int = 20   # sends that ended by a building, for the count to say anything


func _init() -> void:
	var a := {"planets": "7,4,5,9", "seeds": "1,2,3", "ticks": "5400", "size": "big"}
	for w in OS.get_cmdline_user_args():
		town = town or w == "--town"
		for k in a:
			if w.begins_with("--%s=" % k):
				a[k] = w.substr(k.length() + 3)
	SimInputData.load_and_apply()
	var solid: bool = SimDepth.walls()   # (read first: it loads the sizes)
	print("SEND SNAP: the walls' body %.2f bh in depth, a sent body's own %.2f; walls %s, the meeting %s in the data" % [SimDepth.rz / BH, float(WorldLanes.body()[2]) / BH, str(solid), str(SimMeet.enabled())])
	var near: int = _control(0.4)
	var far: int = _control(0.7)
	print("SEND SNAP control: a send ending beside a tower 0.4 bh off counts %d (1 wanted), 0.7 bh off %d (0 wanted): %s" % [near, far, "good" if near == 1 and far == 0 else "FAILED, the counts below mean nothing"])
	var all := _tally()
	for planet in a.planets.split(","):
		var T := _tally()
		for sd in a.seeds.split(","):
			_match(int(sd), int(planet), String(a.size), int(a.ticks), T)
		_say("planet %s, %s" % [planet, a.size], T)
		for k in T:
			all[k] = all[k] + T[k]
	_say("all", all)
	if int(all.near) < least:
		print("SEND SNAP: TOO FEW TO SAY: %d sends ended by a building, %d wanted" % [int(all.near), least])
	else:
		print("SEND SNAP: %d of the %d sends that ended by a building ended inside the wider body" % [int(all.ends), int(all.near)])
	print("SEND SNAP: 0 check(s) failed (a count: nothing here is judged)")
	quit(0)


## mins: minutes played; sends; ends: sends ended inside the wider body; out: put out in that very tick, [bh, seen, a pack body]; slow: still inside after it, [ticks till out, bh gone, the most in a tick, seen]; other: put out with no send ending, [bh, seen].
func _tally() -> Dictionary:
	return {"mins": 0.0, "sends": 0, "ends": 0, "by": 0, "met": 0, "near": 0, "none": 0, "out": [], "slow": [], "other": [], "how": [], "hits": 0, "came": 0, "arrT": 0}


func _say(what: String, T: Dictionary) -> void:
	var m: float = maxf(0.001, T.mins)
	print("SEND SNAP %s: %.1f minutes, %d sends ended, %d of them inside the wider body (%.2f a minute)" % [what, T.mins, T.sends, T.ends, T.ends / m])
	print("  the pack: %d hits on the player, %.1f a minute; %d bodies streaked in and arrived, %.1f ticks each; the switch walls.overPace.pack %s" % [T.hits, float(T.hits) / m, T.came, float(T.arrT) / maxf(1.0, float(T.came)), str(DirWalls.cfg().get("overPace", {}).get("pack", "not in the data"))])
	print("  the chances: %d sends came by a building, %d met one, %d ended within 2 bh of one; matches with no street: %d" % [T.by, T.met, T.near, T.none])
	print("  put out in one tick: %s" % _dist(T.out, 0, 1))
	print("  still inside after that tick: %s; ticks till out %s; the most in one tick %s" % [_dist(T.slow, 1, 3), str(T.slow.map(func(q): return q[0]).slice(0, 30)), str(T.slow.map(func(q): return snappedf(q[2], 0.1)).slice(0, 30))])
	print("  put out with no send ending: %s" % _dist(T.other, 0, 1))
	var hows: Array = []
	for q in T.how:
		if not hows.has(q[0]):
			hows.append(q[0])
	for h in hows:
		var L: Array = T.how.filter(func(q): return q[0] == h)
		print("    %s: %d; 0.5 bh or more %d, 2 or more %d; who: %s" % [h, L.size(), L.filter(func(q): return q[2] >= 0.5).size(), L.filter(func(q): return q[2] >= 2.0).size(), str(L.map(func(q): return q[1]))])
	var big: Array = T.how.filter(func(q): return q[2] >= 0.5)
	if not big.is_empty():
		var g: int = big.filter(func(q): return q[0] == RUSH_END).size()
		print("    the first reading (%s) holds for %d of the %d of 0.5 bh or more: %s" % [RUSH_END, g, big.size(), "it stands" if 2 * g >= big.size() else "IT IS WRONG (under half)"])


func _dist(L: Array, d: int, seen: int) -> String:
	var n := func(least: float, only: bool) -> int: return L.filter(func(q): return float(q[d]) >= least and (not only or bool(q[seen]))).size()
	var most: float = 0.0
	for q in L:
		most = maxf(most, float(q[d]))
	return "%d (within %.0f bh of a player %d); 0.5 bh or more %d (%d), 1 or more %d (%d), 2 or more %d (%d); the longest %.2f bh" % [L.size(), seenBh, n.call(0.0, true), n.call(0.5, false), n.call(0.5, true), n.call(1.0, false), n.call(1.0, true), n.call(2.0, false), n.call(2.0, true), most]


func _match(sd: int, planet: int, size: String, ticks: int, T: Dictionary) -> void:
	var at: Dictionary = {"planet": planet, "planetGen": 3, "planetSize": size}
	var b: Dictionary = WorldStarts.baked(at)
	at.merge({"arena": b.arena} if b.has("arena") else {"touch": 2})
	at.merge({"horde": true, "intro": false, "v2": [true, true]})
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": true}, at)
	print("SEND SNAP match: planet %d, %d columns, generation %d, seed %d, start %s, walls %s, meeting %s" % [planet, S.planetNC, S.planetGen, sd, "the game's own" if b.has("arena") else "touch-down 2", str(S.wallsOn), str(S.meetOn)])
	var st: Array = _street(S) if town else []
	if town:
		if st.is_empty():
			print("  no street here: no building within 1 bh of the line with room to start by; not counted")
			T.none += 1
			SimCore.dispose(S)
			return
		var dx: float = SimWrap.sdx(S.fighters[0].x, float(st[0]))
		for f in S.fighters:
			if not f.out:
				f.x = SimWrap.wrap(f.x + dx)
				f.y = SimFighter.floorFor(S, f, f.x, f.z)
		print("  the street: x %.0f, %.0f bh from the game's own start; %d buildings by the line within 15 bh, the highest %.1f bh" % [float(st[0]), dx / BH, int(st[1]), float(st[2])])
	var was: Array = _part(T)
	_run(S, ticks, T, func(t): return _press(S, t, st))
	print("  %d waves, %d sends, %d ended inside, %d put out in one tick; %d came by a building, %d met one, %d ended by one" % [S.horde.wave, T.sends - was[0], T.ends - was[1], T.out.size() - was[2], T.by - was[3], T.met - was[4], T.near - was[5]])
	SimCore.dispose(S)


func _part(T: Dictionary) -> Array:
	return [T.sends, T.ends, T.out.size(), T.by, T.met, T.near]


## Whether a building stands by the body: its side within 1 bh of the body's depth, within `along` units of it along the line, the body no higher than its roof.
func _by(S: SimState, f, along: float) -> bool:
	for bi in WorldStructures.near(S, f.x, along + BH):
		var b = S.buildings[bi]
		if b.alive and SimBox.meets(b, f.x, f.z, along, BH):
			var g: float = WorldStructures.baseY(S, b)
			if f.y >= g - 2.0 * SimDepth.ry and f.y <= g + WorldStructures.curH(b):
				return true
	return false


## The street: of the buildings within 1 bh of the line in depth, the one with the most height standing within 15 bh along it, and the nearest clear start by it: [x, how many stand there, the highest, bh]; [] for none.
func _street(S: SimState) -> Array:
	var on: Array = []
	for b in S.buildings:
		if b.alive and SimBox.span(b, 0.0, float(WorldLanes.body()[0]), BH):
			on.append([b.x, WorldStructures.curH(b) / BH])
	var ranked: Array = []
	for q in on:
		var n: Array = on.filter(func(o): return absf(SimWrap.sdx(float(q[0]), float(o[0]))) <= 15.0 * BH)
		ranked.append([n.reduce(func(a, o): return a + float(o[1]), 0.0), float(q[0]), n.size(), n.reduce(func(a, o): return maxf(a, float(o[1])), 0.0)])
	ranked.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for q in ranked.slice(0, 40):
		for k in range(int(12.0 * BH / SimConst.COL)):
			for way in [1.0, -1.0]:
				var x: float = SimWrap.wrap(float(q[1]) + way * float(k) * SimConst.COL)
				var g: float = WorldTerrain.groundY(S, x)
				if not WorldTerrain.seaAt(S, x) and WorldWater.surfaceAt(S, x) <= g + 1.0 and WorldBrunt.startClearAt(S, x) and DirWalls.inside(S, x, g, 0.0) == null:
					return [x, int(q[2]), float(q[3])]
	return []


## Steps S and counts into T. A send is a rush with Rush.send on it, from the tick it's under way to the tick none is (what the meeting makes of it goes on as the same send).
func _run(S: SimState, ticks: int, T: Dictionary, drive: Callable) -> void:
	var on: Dictionary = {}
	var way: Dictionary = {}   # a slot under way -> [came by a building, met one]
	var tail: Dictionary = {}   # a slot -> its last four ticks, a line each
	var slow: Dictionary = {}   # a slot -> [tick, x, y, the most in a tick]
	for t in range(ticks):
		if S.hordeOn and S.horde.over != 0:
			break
		if S.hordeOn:
			S.fighters[0].hp = S.fighters[0].maxhp
		var x: Array = S.fighters.map(func(f): return [f.x, f.y])
		var was: Array = S.fighters.map(func(f): return _now(S, f))   # each body as the tick finds it
		for k in range(was.size()):
			tail[k] = (tail.get(k, []) + [was[k].line]).slice(-4)
		DirWalls.outLog = []
		SimCore.step(S, drive.call(t))
		var log: Array = DirWalls.outLog
		DirWalls.outLog = null
		T.mins += 1.0 / 3600.0
		var struck: Dictionary = {}
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) >= 0 and int(e.victim) < 2 and int(e.attacker) >= 2:
				T.hits += 1
			if e.type == "building_hit":
				struck[int(e.actor)] = true
		for k in range(S.fighters.size()):
			var f = S.fighters[k]
			if k < was.size() and k >= 2 and was[k].phase == 1:
				T.arrT += 1
				T.came += 1 if f.hd.phase == 2 else 0
			var going: bool = f.rush != null and f.rush.send and not f.out
			var ended: bool = on.get(k, false) and not going and not f.out
			if (going or ended) and (not on.get(k, false) or not way.has(k)):
				way[k] = [false, false]
			if going or ended:
				way[k][0] = way[k][0] or _by(S, f, float(WorldLanes.body()[0])) or struck.has(k)
				way[k][1] = way[k][1] or struck.has(k)
			on[k] = going
			var put: Array = log.filter(func(q): return int(q[0]) == k)
			var seen: bool = _seen(S, k)
			if ended:
				T.sends += 1
				T.by += 1 if way[k][0] else 0
				T.met += 1 if way[k][1] else 0
				T.near += 1 if not put.is_empty() or _by(S, f, 2.0 * BH) else 0
			if not put.is_empty():
				var d: float = SimDetMath.hypot(float(put[0][1]), float(put[0][2])) / BH
				if ended:
					T.ends += 1
					T.out.append([d, seen, k >= 2])
				else:
					T.other.append([d, seen])
					var how: String = _how(S, k, was[k], put[0]) if k < was.size() else "new this tick"
					var who: String = ("player" if k == 0 else "partner") if k < 2 else "pack kind %d" % (f.hd.kind if f.hd != null else -1)
					T.how.append([how, who, d])
					if T.how.size() <= 40 and k < was.size():
						var at: Array = [f.x - float(put[0][1]), f.y - float(put[0][2])]   # where it stood inside
						var bb = DirWalls.inside(S, at[0], at[1], f.z)
						print("  put out, tick %d: slot %d (%s), %s; it moved %.2f along and %.2f up in the tick, into building %s (%.1f bh from face to face, its side %.2f bh off the line), and out %.2f along, %.2f up; now %s" % [t, k, who, how, SimWrap.sdx(x[k][0], at[0]) / BH, (at[1] - x[k][1]) / BH, str(bb.idx) if bb != null else "none", _wide(bb), _side(bb), float(put[0][1]) / BH, float(put[0][2]) / BH, _now(S, f).line])
						for q in tail[k]:
							print("      before: " + String(q))
			elif ended and DirWalls.inside(S, f.x, f.y, f.z) != null:
				T.ends += 1
				slow[k] = [t, f.x, f.y, 0.0]
			elif slow.has(k):
				var q: Array = slow[k]
				q[3] = maxf(q[3], SimDetMath.hypot(SimWrap.sdx(x[k][0], f.x), f.y - x[k][1]) / BH if k < x.size() else 0.0)
				if f.out or f.rush != null or t - int(q[0]) >= 120 or DirWalls.inside(S, f.x, f.y, f.z) == null:
					T.slow.append([t - int(q[0]), SimDetMath.hypot(SimWrap.sdx(q[1], f.x), f.y - q[2]) / BH, q[3], seen])
					slow.erase(k)
		S.out.fx.clear()
		S.out.feed.clear()


## A body as it is now: its state, its rush (to a body, to a place, a send), the pack's phase, a dash, and a line of it all.
func _now(S: SimState, f) -> Dictionary:
	var kind: String = "" if f.rush == null else ("send" if f.rush.send else ("to a body" if f.rush.tgt != null else "to a place"))
	var left: int = 0 if f.rush == null else roundi((f.rush.end - S.T) / SimConst.DT)
	var phase: int = f.hd.phase if S.hordeOn and f.hd != null else -1
	var dash: bool = f.input != null and f.input.dash
	return {"state": String(f.state), "rush": kind, "phase": phase, "dash": dash,
		"line": "%s%s%s%s, wallIn %d, stun %d, speed %.0f and %.0f" % [f.state, "" if kind == "" else ", a rush %s with %d ticks left" % [kind, left], "" if phase < 0 or phase >= PHASES.size() else ", " + String(PHASES[phase]), ", dash held" if dash else "", f.wallIn, f.stunTicks, f.vx, f.vy]}


## How a body put out with no send ending came to be inside: by what it was as the tick found it.
func _how(S: SimState, k: int, was: Dictionary, _put: Array) -> String:
	var f = S.fighters[k]
	if was.rush == "to a body":
		return RUSH_END
	if was.rush != "":
		return "a rush %s ended inside" % was.rush
	if was.phase == 1:
		return "a wave landing"
	if was.state == "launched" or was.state == "down" or was.state == "juggled":
		return "came to from a knock"
	if was.state == "locked" or f.state == "locked":
		return "an exchange placed it"
	if S.swing != null and S.swing.active:
		return "the swing carried it"
	return "its own dash" if was.dash else "its own step, or the building reached it where it stood"


func _wide(b) -> float:
	if b == null or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
		return 0.0
	return (SimBox.hi - SimBox.lo) / BH


## How far b's side stands from the line in depth, bh (steps of a hundredth); -1 past the walls' reach.
func _side(b) -> float:
	for q in range(51):
		if b != null and SimBox.span(b, 0.0, float(WorldLanes.body()[0]), float(q) * 0.01 * BH):
			return float(q) * 0.01
	return -1.0


## Within seenBh of a player's fighter who's in the match, or a player's own.
func _seen(S: SimState, k: int) -> bool:
	for s in range(SimHorde.seats if S.hordeOn else 2):
		var P = S.fighters[s]
		if not P.out and absf(SimWrap.sdx(P.x, S.fighters[k].x)) <= seenBh * BH and absf(P.y - S.fighters[k].y) <= seenBh * BH:
			return true
	return false


## The scripted player: at the nearest enemy, X, X and B in turn every 12 ticks; st: _street's place, to stay by.
func _press(S: SimState, t: int, st: Array = []) -> Array:
	var i := SimIntent.new()
	i.mode = 0
	var A = S.fighters[0]
	var M = null
	for k in range(2, SimHorde.placeEnd()):
		var o = S.fighters[k]
		if not o.out and o.hd.phase != 6 and (M == null or DirBands.dist(A, o) < DirBands.dist(A, M)):
			M = o
	if M != null and DirBands.dist(A, M) > 2.0 * BH:
		i.mx = 1.0 if SimWrap.sdx(A.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
		i.dash = DirBands.dist(A, M) > 20.0 * BH
	if not st.is_empty():   # --town: by the street and low, the stick back past 10 bh to the side or 6 over the ground
		var off: float = SimWrap.sdx(A.x, float(st[0])) / BH
		if absf(off) > 10.0:
			i.mx = 1.0 if off > 0.0 else -1.0
		if A.y > WorldTerrain.groundY(S, A.x) + 6.0 * BH:
			i.my = -1.0
	if t % 12 <= 1:
		if t / 12 % 3 < 2:
			i.light = t % 12 == 0
			i.lightHeld = true
		else:
			i.sig = t % 12 == 0
			i.sigHeld = true
	var pads: Array = [i]
	while pads.size() < S.fighters.size():
		pads.append(null)
	return pads


## A send at 600 a second that ends level with a tower's middle, the tower shifted in depth till its side stands asideBh off the line. How many it counts; -1: no tower to stage it by.
func _control(asideBh: float) -> int:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"planet": 7, "touch": 1, "planetGen": 3, "intro": false, "walls": true, "meet": true, "v2": [true, true], "horde": false})
	var f = S.fighters[0]
	for b in S.buildings:
		if not b.alive or WorldStructures.curH(b) < 6.0 * BH or absf(b.z) > 1500.0:
			continue
		var z0: float = b.z
		var way: float = 1.0 if z0 >= 0.0 else -1.0
		b.z = 0.0
		while SimBox.span(b, 0.0, float(WorldLanes.body()[0]), asideBh * BH) and absf(b.z) < 3000.0:
			b.z += way
		b.z -= way
		var y: float = WorldStructures.baseY(S, b) + 3.0 * BH
		var x0: float = SimWrap.wrap(b.x - SimBox.halfX(b) - 3.0 * BH)
		var end = DirWalls.inside(S, b.x, y, 0.0)
		if y < WorldTerrain.groundY(S, x0) + BH or y < WorldTerrain.groundY(S, b.x) + BH or DirWalls.inside(S, x0, y, 0.0) != null or (end != b if asideBh * BH < SimDepth.rz else end != null):
			b.z = z0
			continue
		S.fighters[1].x = SimWrap.wrap(x0 + SimConst.W * 0.5)
		f.x = x0
		f.y = y
		f.vx = 0.0
		f.vy = 0.0
		var r := SimState.Rush.new()
		r.px = b.x
		r.py = y
		r.send = true
		r.end = S.T + absf(SimWrap.sdx(x0, b.x)) / 600.0
		f.rush = r
		f.state = "hit"
		var T := _tally()
		_run(S, 90, T, func(_t): return [SimIntent.new(), SimIntent.new()])
		print("SEND SNAP control: building %d, its side %.1f bh off the line: %d send(s) ended, %d inside, put out %s bh; came by a building %d, ended by one %d" % [b.idx, asideBh, T.sends, T.ends, str(T.out.map(func(q): return snappedf(q[0], 0.01))), T.by, T.near])
		SimCore.dispose(S)
		return T.ends
	SimCore.dispose(S)
	return -1
