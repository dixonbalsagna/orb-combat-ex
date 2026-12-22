extends SceneTree
## A planned smash is a set piece until it arrives (Game Design, docs/design/rulings-2026-12-21.md section 2, points 1 to 3), on S.jugOn.
## Staged beside towers and blocks round planet 7 at tiers 1 to 3, and the start town's houses at tier 1 (where the roof smashes are): seat 0 breaks a body by B (a tap, or held where charges are on), and both seats
## mash X at that body from the break on. The planner chooses the launch, so each kind's count is what it chose. Rows:
##   - of the BUILDING SMASHes, and of the ROOF SMASHes, at least 95 in 100 reach the building they were planned at, in three set-ups:
##     the data's own, the walls and the meet on, the walls on with the meet off
##   - no catch lands while a set piece flies, and no first catch finds the body still flying inside a standing
##     building (through is out the far side; one lodged or landed in it has arrived)
##   - a smash the meeting sends through a building that still stands is first caught past its far side, never at the wall it went in by
##   - the meet on: no planned building smash arrives as a stop or a glance; the walls on, the meet off: none meets another building first
##   - UPPERCUT and DRIVE DOWN (the planner's name for the ruling's SLAM DOWN): their first catches come on the same ticks as with the rule off
##   - control, the rule off (DirHorde.setPieceBlind): the same smashes are caught before they arrive
##   godot --headless --path . --script res://sim/director/tools/set_piece_check.gd [-- --ci] [-- --more]
## --ci: a third of the places. --more: twice as many, and each row's misses listed. --places=19,23: only those of --more's (for reading one;
## its count row then fails). Ends on the verdict line.

const BHU: float = 75.0
var fails: int = 0
var ci: bool = false
var more: bool = false
var only := PackedStringArray()   # --places=
var list: Array = []   # the buildings staged at, by index


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	ci = "--ci" in OS.get_cmdline_user_args()
	more = "--more" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--places="):
			only = PackedStringArray(a.substr(9).split(","))
			more = true
	var on: Dictionary = {}
	for su in ["own", "meet", "walls"]:
		on[su] = _run(su, false)
	var off: Dictionary = _run("own", true)
	for su in ["own", "meet", "walls"]:
		var r: Dictionary = on[su]
		var name: String = {"own": "the data's own", "meet": "the walls and the meet on", "walls": "the walls on, the meet off"}[su]
		for k in ["BUILDING SMASH", "ROOF SMASH"]:
			var c: Dictionary = r[k]
			var line: String = "%s, %s: %d of %d reach the building they were planned at (outcomes %s; another building first %d, caught %d, flight ended %d)" % [name, k, c.reached, c.n, JSON.stringify(c.out), c.other, c.caught, c.ended]
			if int(c.n) == 0:
				print("      %s, %s: none planned here" % [name, k])
			else:
				ok(int(c.reached) * 100 >= int(c.n) * 95, line)
		ok(int(r.early) == 0 and int(r.inside) == 0, "%s: catches while a set piece flies %d, first catches still flying inside a standing building %d (of %d after an arrival; where it had stopped inside one %s)" % [name, r.early, r.inside, r.after, JSON.stringify(r.lodged)])
	ok(int(on.own["BUILDING SMASH"].n) + int(on.own["ROOF SMASH"].n) >= (6 if ci else 40), "enough set pieces planned to say so (%d and %d in the data's own)" % [on.own["BUILDING SMASH"].n, on.own["ROOF SMASH"].n])
	ok(int(on.meet.near) == 0 and (int(on.meet.thru) > 0 or ci or not only.is_empty()), "the meet on: first catches of a smash gone through a standing building, before its far side: %d of %d" % [on.meet.near, on.meet.thru])
	var bad: int = int(on.meet["BUILDING SMASH"].out.get("stop", 0)) + int(on.meet["BUILDING SMASH"].out.get("glance", 0))
	var said: int = 0
	for w in ["through", "embed", "bounce"]:
		said += int(on.meet["BUILDING SMASH"].out.get(w, 0))
	ok(bad == 0 and said == int(on.meet["BUILDING SMASH"].n) and said > 0, "the meet on: planned building smashes that arrive as a stop or a glance: %d of %d (through, embedded or bounced %d)" % [bad, on.meet["BUILDING SMASH"].n, said])
	ok(int(on.walls["BUILDING SMASH"].other) == 0, "the walls on, the meet off: building smashes that meet another building first: %d of %d" % [on.walls["BUILDING SMASH"].other, on.walls["BUILDING SMASH"].n])
	ok(JSON.stringify(on.own.first) == JSON.stringify(off.first) and (on.own.first as Array).size() > 0, "UPPERCUT and DRIVE DOWN (the ruling's SLAM DOWN): %d first catches, on the same ticks as with the rule off" % (on.own.first as Array).size())
	var ob: int = int(off["BUILDING SMASH"].caught) + int(off["ROOF SMASH"].caught)
	var on_: int = int(off["BUILDING SMASH"].n) + int(off["ROOF SMASH"].n)
	ok(on_ > 0 and ob * 2 > on_, "control, the rule off: %d of %d set pieces are caught before they arrive" % [ob, on_])
	print("      ticks from the break to the first catch, both seats mashing: set pieces with the rule off %s; UPPERCUT and DRIVE DOWN %s" % [_spread(off.soon), _spread((on.own.first as Array).map(func(e): return e[1]))])
	print("SET PIECE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _spread(a: Array) -> String:
	if a.is_empty():
		return "none"
	var b: Array = a.duplicate()
	b.sort()
	return "least %d, median %d, most %d (of %d)" % [b[0], b[b.size() / 2], b[-1], b.size()]


func _blank() -> Dictionary:
	return {"n": 0, "reached": 0, "other": 0, "caught": 0, "ended": 0, "out": {}}


func _run(su: String, blind: bool) -> Dictionary:
	DirHorde.setPieceBlind = blind
	var r: Dictionary = {"BUILDING SMASH": _blank(), "ROOF SMASH": _blank(), "early": 0, "inside": 0, "near": 0, "thru": 0, "soon": [], "lodged": {}, "after": 0, "first": [], "kinds": {}}
	var places: int = 12 if ci else (72 if more else 36)
	var n: int = 0
	for p in range(places):
		if not only.is_empty() and not only.has(str(p)):
			continue
		for dir in [1.0, -1.0]:
			n += _one(su, p, dir, 21 + 2 * p + (0 if dir > 0.0 else 1), r)
	DirHorde.setPieceBlind = false
	print("      %s%s: %d breaks, planned %s" % [su, " (the rule off)" if blind else "", n, JSON.stringify(r.kinds)])
	return r


## One place, one match: breaks beside building p of the list, from a stand further on each time (TRIES of them), until the planner sends one
## as a set piece; that one is watched to its end. Returns the breaks made.
const TRIES: int = 10


func _one(su: String, p: int, dir: float, sd: int, r: Dictionary) -> int:
	var S := SimCore.createSim()
	var setup: Dictionary = {"horde": true, "juggle": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "v2": [true, true]}
	if su != "own":
		setup["walls"] = true
		setup["meet"] = su == "meet"
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, setup)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
	if list.is_empty():
		_places(S)
	var b = S.buildings[int(list[p % list.size()])]
	var tries: int = 0
	while tries < TRIES:
		var q: int = sd + tries * 7
		var house: bool = WorldBrunt.massOf(b) == 1.0
		_stand(S, b, dir, [1.0, 5.0, 3.0][q % 3] if house else [2.0, 5.0, 3.0][q % 3], 250.0 + 190.0 * float(q % 6), 1.0 if house else float(1 + q % 3))
		tries += 1
		if _break(S, su, [0, 24, 45, 70][q % 4], sd * 100 + tries, r):
			break
	SimCore.dispose(S)
	return tries


## The body `up` body heights over building b's foot and `gap` units short of it, the seats on its other side at tier `tier`, nobody else near.
func _stand(S: SimState, b, dir: float, up: float, gap: float, tier: float) -> void:
	var mx: float = SimWrap.wrap(b.x - dir * (SimBox.halfX(b) + gap))
	var my: float = maxf(WorldTerrain.groundY(S, mx), WorldStructures.baseY(S, b)) + up * BHU
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	for k in range(SimHorde.seats + 1, S.fighters.size()):
		if not S.fighters[k].out:
			DirHorde._away(S, k, "check")
	var k0: int = SimHorde.seats
	SimHorde.fresh(S, k0, String(SimHorde.packCfg(1).fighter), mx, my)
	var f = S.fighters[k0]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = 1
	f.hd.worth = 1.0
	f.hd.phase = 5
	f.hd.t = S.tick + 100000
	R.mark[k0] = 0
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	for s in range(2):
		var A = S.fighters[s]
		A.x = SimWrap.wrap(mx - dir * (95.0 + 160.0 * float(s)))
		A.y = my
		A.vx = 0.0
		A.vy = 0.0
		A.face = dir
		A.ki = 100.0
		A.tier = tier
		A.rush = null
		A.state = "free"
		A.stunTicks = 0
		A.hd.at = 0
		A.hd.t = 0
		A.hd.buf = 0
		R.mark[s] = k0
		DirHorde._ts(A, DirHorde.T_ON, 1)
	S.out.fx.clear()
	S.out.feed.clear()


## Seat 0's B (held `hold` ticks) breaks the body, then both seats mash X at it. True when it was sent as a set piece, watched until its
## first catch after it arrived, or its end.
func _break(S: SimState, su: String, hold: int, sd: int, r: Dictionary) -> bool:
	var M = S.fighters[SimHorde.seats]
	var kind: String = ""
	var pb: int = -1
	var arrived: int = -1
	var broke: int = -1
	var hb: int = -1   # the building it went through (the meeting's "through")
	var xb: float = 0.0   # where it broke
	for t in range(600):
		var i0 := SimIntent.new()
		var i1 := SimIntent.new()
		if broke < 0:
			i0.sig = t == 0
			i0.sigHeld = t < hold
		else:   # both mash X at it, three presses in ten ticks, the seats out of step
			i0.light = (t - broke) % 3 == 0
			i1.light = (t - broke) % 3 == 1
		var how_: String = "lodged" if M.wallZ > 0 or M.stunTicks > 0 else String(M.state)   # how it stood when the blow found it
		var px: float = M.x
		var py: float = M.y
		var pz: float = M.z
		SimCore.step(S, [i0, i1, null, null, null])
		var stop: bool = false
		for e in S.out.fx:
			var ty: String = String(e.type)
			var a: int = int(e.actor) if "actor" in e else -1
			if ty == "launch_plan" and kind == "" and int(e.target) >= 0 and S.fighters[int(e.target)] == M:
				kind = String(e.chosen)
				broke = t
				xb = px
				r.kinds[kind] = int(r.kinds.get(kind, 0)) + 1
				for part in String(e.text).split("|"):
					if part.begins_with(kind + "#"):
						pb = int(part.substr(kind.length() + 1).split(" ")[0])
						break
				if r.has(kind):
					r[kind].n += 1
			elif ty == "building_hit" and r.has(kind) and arrived < 0 and a >= 0 and S.fighters[a] == M:
				arrived = t
				var how: String = String(e.outcome) if String(e.outcome) != "" else String(e.text)   # (the meet says its word in text: SimMeet.meet)
				r[kind].out[how] = int(r[kind].out.get(how, 0)) + 1
				hb = int(e.b) if how == "through" else -1
				if more and su == "meet" and kind == "BUILDING SMASH" and (how == "glance" or how == "stop"):
					print("      %s: %s at building %d, %d ticks after the break, side %s, into the face %.0f, speed %.0f (seed %d)" % [how, kind, int(e.b), t - broke, str(e.side), float(e.k), float(e.spd), sd])
				if pb >= 0 and int(e.b) != pb:
					r[kind].other += 1
					if more:
						print("      miss: %s %s at building %d met %d first (seed %d)" % [su, kind, pb, int(e.b), sd])
				else:
					r[kind].reached += 1
			elif ty == "cue" and String(e.kind) == "horde_juggle" and kind != "" and a >= 0 and S.fighters[a] == M:
				if r.has(kind):
					if arrived < 0:
						r[kind].caught += 1
						r.soon.append(t - broke)
						r.early += 1
					else:
						r.after += 1
						if hb >= 0 and how_ == "launched" and S.buildings[hb].alive:
							r.thru += 1
							if _before(S, S.buildings[hb], px, py, pz, SimMathx.jsign(SimWrap.sdx(xb, px))):
								r.near += 1
								if more:
									print("      near: %s %s caught before the far side of building %d (seed %d)" % [su, kind, hb, sd])
						if _inside(S, M):
							if how_ == "launched":
								r.inside += 1
							r.lodged[how_] = int(r.lodged.get(how_, 0)) + 1
				elif kind == "UPPERCUT" or kind == "DRIVE DOWN":
					r.first.append([sd, t - broke])
				stop = true
		S.out.fx.clear()
		S.out.feed.clear()
		if kind != "" and not r.has(kind) and not (kind == "UPPERCUT" or kind == "DRIVE DOWN"):
			break
		if broke < 0 and t > hold + 90:
			break   # the blow never broke it
		if stop:
			break
		if r.has(kind) and arrived < 0 and t > broke + 1 and M.state != "launched":
			r[kind].ended += 1
			if more:
				print("      miss: %s %s at building %d: its flight ended with no building met (seed %d, %s)" % [su, kind, pb, sd, M.state])
			break
	return r.has(kind)


## Towers and blocks in the two near rows, spread evenly round the planet, and the start town's houses, taken in turn.
func _places(S: SimState) -> void:
	var by: Array = [[], [], []]
	for bi in range(S.buildings.size()):
		var b = S.buildings[bi]
		var m: int = int(WorldBrunt.massOf(b))
		if not b.alive or not (b.row == 1.0 or b.row == 2.0) or WorldSettle.noTarget(b.landmark):
			continue
		if m >= 5:
			by[0 if m >= 15 else 1].append(bi)
		elif absf(SimWrap.sdx(S.fighters[0].x, b.x)) <= 9000.0:
			by[2].append(bi)
	var each: int = 24
	for q in range(each):
		for c in by:
			if not c.is_empty():
				list.append(c[int(float((q * 7) % each) * float(c.size()) / float(each))])
	print("      %d towers and %d blocks on the planet, %d houses near the start; %d places staged at" % [by[0].size(), by[1].size(), by[2].size(), list.size()])


func _inside(S: SimState, f) -> bool:
	for b in S.buildings:
		if not b.alive or absf(SimWrap.sdx(b.x, f.x)) > b.w + b.d:
			continue
		SimBox.local(b, f.x, f.z)
		var foot: float = WorldStructures.baseY(S, b)
		if absf(SimBox.u) < b.w * 0.5 and absf(SimBox.v) < b.d * 0.5 and f.y >= foot and f.y < foot + WorldStructures.curH(b):
			return true
	return false


## A body at (x, y, z) flying the way of way (its sign) isn't yet past building b's far side: its middle short of the footprint's far edge at
## that depth, under its roof.
func _before(S: SimState, b, x: float, y: float, z: float, way: float) -> bool:
	if not SimBox.span(b, z, 0.0, 30.0) or y >= WorldStructures.baseY(S, b) + WorldStructures.curH(b):
		return false
	return SimWrap.sdx(b.x, x) * way < (SimBox.hi if way > 0.0 else -SimBox.lo)
