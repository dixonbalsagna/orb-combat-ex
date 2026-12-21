extends SceneTree
## GB-019's flight slots (Game Design, docs/design/rulings-2026-12-11.md section 2; sim/core/horde.gd carry, data/fight/horde.json flight, off):
## a felled pack body leaves its place when it falls and flies on in a flight slot past the places. Simulation.
##   godot --headless --path . --script res://sim/core/tools/fall_flight_check.gd [-- --full] [-- --negative-control]
## The plain run is CI's (a few minutes); --full is the record run: row 3 on three openings in each scenario, rows 2 and 5 longer.
## --probe=touch,n[,free]: one flight of row 3 (the n-th heavy at that opening, main's data), its first difference said; free leaves the refills on.
## Rows:
##   1 off: no flight slot (five slots, and carry refuses); the setup's "hordeFlight" makes four, away and parked (eight with the juggle on:
##     flight.perSeatJuggle a seat); a setup that says nothing follows the data's switch, off or on.
##   2 idle: flight slots that carry nothing change nothing: a run with them, its flight slots taken out, hashes as the same run without them
##     every tick, with the same events.
##   3 the carried flight is the flight in place: the same match twice, one carrying a felled body at its fall and one leaving it in its place,
##     from the fall to its landing: every tick, the carried match with the two slots swapped back hashes as the other (the bodies, the terrain
##     with its craters, the buildings, the run), the two fliers are the same field for field, and the tick's events are the same (the flier's
##     slot read as its place; the order inside a tick may differ, as the flier is stepped in its new slot). Heavies (launches) and a medium's
##     1 bh send; the data's switches, Orb's trial switches (the Pile-On ones too), and World's roof send (seat 0 started where
##     WorldBrunt.roofStart puts a Pile-On, as Encounter's setup will). The data's scenario must see a crater dug: when none of its falls digs,
##     further falls are flown (MORE_FALLS, in order) until one does, and the floor fails only if none of those digs either.
##   4 a seat's two (the juggle off: its four a seat leave three places nothing to overflow): three bodies felled by one seat at once fill
##     its two flight slots and the third keeps its place; the other seat's stay
##     free; a slot whose flier has landed is free again for the next fall. Encounter's wiring is stood in for: the place refills after
##     respawn.ticks, and a landed flight slot refills nothing.
##   5 determinism: a carried run played twice hashes the same every tick.
##   6 the same tick: a flight slot freed by a landing takes a charged shot's fall that tick; the tick's events are renamed so the landing's
##     name the place and the new fall's the flight slot, horde_carry last (a view swaps its two slots' states before reading them).
## --negative-control: row 3 with the flier nudged at the carry (1 unit a second up, or its rush's end 1 unit on) must find every flight different.
## The drive: seat 0 played and still (no input), seat 1 empty; each pack body in the fight is felled by seat 0 ten ticks after its settle.
## Ends on "FALL FLIGHT: N check(s) failed".

const BASE: Dictionary = {"horde": true, "hordeFlight": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "v2": [true, true], "assists": [[], []]}   # no flight slot unless a row asks, whatever the data's switch says
const SLOT_FIELDS: Array = ["actor", "attacker", "victim", "target", "owner"]
const SKIP_FIELDS: Array = ["keys"]   # a slot keeps its key: the flier's changes with the slot, by design
const WORLD_FIELDS: Array = ["deform", "deformZ", "rubbleZ", "world", "craters", "bAlive", "bFdmg", "bFirst", "bFled", "bFmask", "bG", "bHp", "bMarks", "bPopAlive", "bWear", "tAlive", "tBurn", "tG"]
const WORLD_EVENTS: Array = ["crater", "crater_refused", "scorch", "slide", "slide_dust", "building_hit", "building_stage", "building_fall", "floors_fall", "floor_hit", "lodge", "evacuate", "collateral_state", "embed"]
const WHERE_SKIP: Array = ["worldId", "out", "hold"]   # a match's own id, the host's event lists, the records' bind (its owner is the state's instance): never alike
const TOUCHES: Array = [2, 3, 0]       # row 3's openings on planet 7: three places, three grounds
## Row 3's further falls in the data's scenario, [opening, fall], flown in order only while no fall before has dug a crater: the comparison of
## the ground means something only if a flight dug. Whether a fall digs follows the plan it flies, and that moves with the data (in Orb's state
## on 2026-12-15 the three falls at opening 2 dig nothing; 2 of 11 falls probed there dug). A cap, so a data where nothing digs fails.
const MORE_FALLS: Array = [[0, 1], [0, 2], [3, 1], [3, 2], [0, 3], [3, 3], [2, 4], [2, 5]]

var fails: int = 0
var checks: int = 0
var neg: bool = false
var nudged: bool = false
var full: bool = false
var probing: bool = false
var HOLD_REFILLS: bool = true   # row 3 holds the refills in both matches once the carry is made (_holdRefills); --probe can turn it off
var roofStartOn: bool = false


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _init() -> void:
	neg = OS.get_cmdline_user_args().has("--negative-control")
	full = OS.get_cmdline_user_args().has("--full")
	DirHorde.noCarryForTests = true   # Encounter's wiring (GB-019: DirHorde._fell carries a sent body) off: this check drives SimHorde.carry itself
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--probe="):
			var v: PackedStringArray = a.substr(8).split(",")
			HOLD_REFILLS = not (v.size() > 2 and v[2] == "free")
			probing = true
			var r: Dictionary = _flight(41 + int(v[0]), int(v[1]), 3, {"touch": int(v[0])})
			print("probe touch %s fall %s, refills %s: %s" % [v[0], v[1], "held" if HOLD_REFILLS else "free", ("same, %d ticks, %s" % [r.ticks, r.plan]) if r.ok else "DIFFERS: " + r.why])
			quit(0)
			return
	if neg:
		_negative()
	else:
		_row1()
		_row2()
		_row3()
		_row4()
		_row5()
		_row6()
	print("fall flight: %d checks run" % checks)
	print("FALL FLIGHT: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


func _match(seed: int, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = BASE.duplicate(true)
	su.merge(more, true)
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	return S


## One tick: the step, then the drive (a fall, and a carry when asked), then the tick's events, drained.
func _tick(S: SimState, d: Dictionary) -> Array:
	SimCore.step(S, null)
	_drive(S, d)
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	return ev


## The drive's state: w the blow's weight (3 a heavy, 2 a medium); carry true to carry every fall; n > 0 to stop felling after the n-th fall
## (one flight to compare), carrying it when carryN; falls counted; last the last carry.
func _d(w: int, carry: bool, n: int = 0, carryN: bool = false) -> Dictionary:
	return {"w": w, "carry": carry, "n": n, "carryN": carryN, "falls": 0, "stop": false, "last": {}, "standIn": false, "refusals": 0}


func _drive(S: SimState, d: Dictionary) -> void:
	if d.stop or S.horde.over != 0:
		return
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var M = S.fighters[k]
		if M.out or M.hd.phase < 2 or M.hd.phase > 5 or S.tick < M.hd.ready + 10:
			continue
		DirHorde._fell(S, S.fighters[0], M, int(d.w))
		d.falls += 1
		var nth: bool = d.falls == int(d.n)
		if nth and not d.carryN:
			d.stop = true
			return
		if d.carry or nth:
			var j: int = SimHorde.carry(S, k, 0)
			if j < 0:
				d.refusals += 1
				if nth:
					d.stop = true
					return
				continue
			d.last = {"k": k, "j": j, "tick": S.tick, "plan": "", "kind": SimHorde.KINDS[M.hd.kind]}
			if d.standIn:
				S.fighters[k].hd.t = S.tick + int(SimHorde.data().respawn.ticks)   # Encounter's refill, stood in for
			if nudged:
				if M.rush != null:
					M.rush.px = SimWrap.wrap(M.rush.px + 1.0)
				else:
					M.vy += 1.0
			if nth:
				d.stop = true
				return


func _hash(S: SimState) -> String:
	return SimHash.stateHash(S).gameplay


## The match's hash with its flight slots taken out (row 2's): the bodies, their marks, and the director's CRATER SLAM times (DirLaunch sizes
## them by the slots, with the new-biome bonus's time after them).
func _hashFive(S: SimState) -> String:
	var pe: int = SimHorde.placeEnd()
	var fs: Array = S.fighters
	var m: PackedInt32Array = S.horde.mark
	var c: PackedFloat64Array = S.dirS.craterT
	S.fighters = fs.slice(0, pe)
	S.horde.mark = m.slice(0, pe)
	if c.size() >= fs.size():
		S.dirS.craterT = c.slice(0, pe) + c.slice(fs.size())
	var h: String = _hash(S)
	S.fighters = fs
	S.horde.mark = m
	S.dirS.craterT = c
	return h


## Where two matches differ, for a failing row: the first top-level field of the state, its object field, or a body's.
func _where(A: SimState, B: SimState, n: int) -> String:
	var found: PackedStringArray = []
	for p in A.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or WHERE_SKIP.has(p.name) or found.size() >= 4:
			continue
		var r0: String = _whereField(A, B, p.name, n)
		if r0 != "":
			found.append(r0)
	return ", ".join(found) if found.size() > 0 else "(no field found)"


func _whereField(A: SimState, B: SimState, name: String, n: int) -> String:
	for p in [{"name": name}]:
		var a = A.get(p.name)
		var b = B.get(p.name)
		if p.name == "fighters":
			var fr: PackedStringArray = []
			for k in range(n):
				var r: String = _diff(a[k], b[k], "fighters[%d]" % k, 1)
				if r != "":
					fr.append(r)
			if fr.size() > 0:
				return " ".join(fr)
		elif p.name == "out":
			continue
		elif a is Object and b is Object:
			var r2: String = _diff(a, b, p.name, 1)
			if r2 != "":
				return r2
		elif typeof(a) != typeof(b) or (not (a is Array) and a != b):
			return p.name
		elif a is Array:
			if a.size() != b.size():
				return "%s (size %d, %d)" % [p.name, a.size(), b.size()]
			for i in range(a.size()):
				if a[i] is Object:
					var r3: String = _diff(a[i], b[i], "%s[%d]" % [p.name, i], 0)
					if r3 != "":
						return r3
				elif a[i] != b[i]:
					return "%s[%d]" % [p.name, i]
	return ""


## A tick's events as sorted lines, each slot field read through the swap a <-> b (none when a < 0); the carry's own cue left out.
func _lines(ev: Array, a: int = -1, b: int = -1) -> Array:
	var out: Array = []
	for e in ev:
		if String(e.type) == "cue" and String(e.kind) == "horde_carry":
			continue
		var parts: PackedStringArray = []
		for p in e.get_property_list():
			if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE):
				continue
			var v = e.get(p.name)
			if a >= 0 and SLOT_FIELDS.has(p.name):
				v = float(b) if v == float(a) else (float(a) if v == float(b) else v)
			parts.append("%s=%s" % [p.name, var_to_str(v)])
		out.append(";".join(parts))
	out.sort()
	return out


## Two objects field for field, objects inside them `depth` levels down: the first difference, or "".
func _diff(x, y, path: String = "", depth: int = 2) -> String:
	if x == null or y == null:
		return "" if x == null and y == null else path
	for p in x.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or SKIP_FIELDS.has(p.name):
			continue
		var a = x.get(p.name)
		var b = y.get(p.name)
		if a is Object and b is Object and not (a is Script):
			if depth > 0:
				var r: String = _diff(a, b, path + "." + p.name, depth - 1)
				if r != "":
					return r
			continue
		if typeof(a) != typeof(b) or a != b:
			if typeof(a) == TYPE_FLOAT and typeof(b) == TYPE_FLOAT and is_nan(a) and is_nan(b):
				continue
			return path + "." + p.name
	return ""


# ---------------------------------------------------------------- row 1
func _row1() -> void:
	print("-- row 1: off makes no flight slot")
	var S := _match(11)
	ok(S.hordeOn and not S.fallOn and S.fighters.size() == SimHorde.placeEnd() and SimHorde.flights(S) == 0, "off: a horde match has its five slots (%d)" % S.fighters.size())
	S.fighters[2].hd.phase = 6
	ok(SimHorde.carry(S, 2, 0) == -1, "off: carry refuses")
	var T := _match(11, {"hordeFlight": true})
	var n: int = SimHorde.seats * (SimHorde.perSeatJuggle if T.jugOn else SimHorde.perSeat)   # the juggle on (Orb's state): its slots a seat
	ok(T.fallOn and T.fighters.size() == SimHorde.placeEnd() + n and SimHorde.flights(T) == n, "on: %d flight slots past the five (%d slots%s)" % [n, T.fighters.size(), ", the juggle on" if T.jugOn else ""])
	var parked: bool = true
	for j in range(SimHorde.placeEnd(), T.fighters.size()):
		var f = T.fighters[j]
		parked = parked and f.out and f.hd.kind == 1 and f.hd.phase == 0 and f.hd.t == 0 and f.y >= SimHorde.parkBh * SimHorde.BH_UNITS and f.keys == "p%d" % (j + 1)
	ok(parked, "on: each flight slot starts away, parked, with its own key")
	var su: Dictionary = BASE.duplicate(true)
	su.erase("hordeFlight")
	var D := SimCore.createSim()
	SimCore.newMatch(D, 11, {"p1": false, "p2": true}, su)
	var dataOn: bool = SimHorde.data().flight.enabled == true
	var nD: int = SimHorde.seats * (SimHorde.perSeatJuggle if D.jugOn else SimHorde.perSeat)
	ok(D.fallOn == dataOn and SimHorde.flights(D) == (nD if dataOn else 0) and D.fighters.size() == SimHorde.placeEnd() + SimHorde.flights(D), "a setup that says nothing follows the data's switch (%s here: %d slots)" % ["on" if dataOn else "off", D.fighters.size()])
	var U := _match(11, {"horde": false, "hordeFlight": true})
	ok(not U.fallOn and U.fighters.size() == 2, "a match that is not a horde has no flight slot, whatever the setup says")


# ---------------------------------------------------------------- row 2
func _row2() -> void:
	print("-- row 2: flight slots that carry nothing change nothing")
	for seed in ([31, 32] if full else [31]):
		var A := _match(seed)
		var B := _match(seed, {"hordeFlight": true})
		var da: Dictionary = _d(3, false)
		var db: Dictionary = _d(3, false)
		var bad: int = -1
		var why: String = ""
		for t in range(2400 if full else 1200):
			var ea: Array = _tick(A, da)
			var eb: Array = _tick(B, db)
			if _hash(A) != _hashFive(B):
				bad = A.tick
				why = "hash, at " + _where(A, B, SimHorde.placeEnd())
				break
			if _lines(ea) != _lines(eb):
				bad = A.tick
				why = "events"
				break
		ok(bad < 0 and da.falls > 5, "seed %d: %d ticks, %d heavy falls in place, the same hash and events every tick%s" % [seed, A.tick, da.falls, "" if bad < 0 else " (first %s difference at tick %d)" % [why, bad]])


# ---------------------------------------------------------------- row 3
## The scenarios: the data's switches; Orb's trial switches, the Pile-On ones too (NetTrial.apply(true, true)); World's roof send.
func _scenario(name: String, on: bool) -> Dictionary:
	if name == "trial":
		if on:
			var why: String = NetTrial.apply(true, true)   # the Pile-On trial's switches too (the kept target, the roof send, the pack landing, the fall flight, far flat out, the eased entrance, the rest swing)
			if why != "":
				print("  trial switches: " + why)
			return NetTrial.SETUP.duplicate(true)
		NetTrial.apply(false, true)
	elif name == "roof":
		WorldBrunt.setRoof(on)
		roofStartOn = on
	return {}


## World's roof start (WorldBrunt.roofStart, as Encounter's setup will call it): seat 0 moved to the pick, startUpBh over the ground.
func _roofStart(S: SimState) -> String:
	var P = S.fighters[0]
	var r: Dictionary = WorldBrunt.roofStart(S, P.x)
	if not r.get("ok", false):
		return "no pick"
	P.x = float(r.x)
	P.y = WorldTerrain.groundY(S, P.x) + float(WorldBrunt.roofCfg().get("startUpBh", 4.0)) * SimHorde.BH_UNITS
	return "x %d, %d houses in reach, %d sends" % [int(r.x), int(r.get("houses", 0)), int(r.get("sends", 0))]


## Once the carry is made, both matches hold their refills (every away body's refill tick cleared after each tick): in the carried match the place
## is free and a wave would refill it while the body flies, which is GB-019's point, not the flight's. Held in both, the pack around the one flight
## stays the same, and the comparison reads the flight alone.
func _holdRefills(S: SimState) -> void:
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			f.hd.t = 0


## The world's state that a flight changes, compared field for field (the gameplay hash's world part): the ground and its craters, the buildings,
## the trees, the world's counts. The first difference, or "".
func _worldDiff(A: SimState, B: SimState) -> String:
	for name in WORLD_FIELDS:
		var r: String = _whereField(A, B, name, 0)
		if r != "":
			return r
	return ""


## A tick's events of the flight: those naming the flier's slot (actor, attacker, victim, target, owner), and the world's own (craters, buildings,
## slides, evacuations), whoever made them.
func _ours(ev: Array, slot: int) -> Array:
	var out: Array = []
	var fs: float = float(slot)
	for e in ev:
		if WORLD_EVENTS.has(String(e.type)) or e.actor == fs or e.attacker == fs or e.victim == fs or e.target == fs or e.owner == fs:
			out.append(e)
	return out


## One flight compared: seed, the n-th fall carried, weight w. Returns its read. From the fall to the landing, strict: the flier field for field,
## the world (_worldDiff) and the flight's events (_ours), every tick. The whole match is read too, and said where it first parts: a pack body
## stepped before the flier in a tick reads the ground its landing changed one tick later than one stepped after it, and slot order decides which
## (in its place the bodies in higher places read it at once; in a flight slot, past the places, none does).
func _flight(seed: int, n: int, w: int, more: Dictionary) -> Dictionary:
	var su: Dictionary = more.duplicate(true)
	su["hordeFlight"] = true
	var X := _match(seed, su)
	var Y := _match(seed, su)
	if roofStartOn:
		_roofStart(X)
		_roofStart(Y)
	var dx: Dictionary = _d(w, false, n, false)
	var dy: Dictionary = _d(w, false, n, true)
	var r: Dictionary = {"ok": false, "why": "", "ticks": 0, "plan": "", "craters": 0, "hits": 0, "kind": "", "landed": false, "whole": true, "parted": ""}
	var k: int = -1
	var j: int = -1
	var t0: int = -1
	for t in range(4000):
		var ex: Array = _tick(X, dx)   # X fells as Y does and stops at the same fall, never carrying
		var ey: Array = _tick(Y, dy)
		if j < 0 and not dy.last.is_empty():
			k = int(dy.last.k)
			j = int(dy.last.j)
			t0 = Y.tick
			r.kind = dy.last.kind
		if dx.falls != dy.falls:
			r.why = "the drives parted (falls %d and %d)" % [dx.falls, dy.falls]
			return r
		if dy.stop and j < 0:
			r.why = "the %d-th fall found no free flight slot" % n
			return r
		if j >= 0 and HOLD_REFILLS:
			_holdRefills(X)
			_holdRefills(Y)
		if j >= 0:
			SimHorde._swap(Y, k, j)
		var hx: String = _hash(X)
		var hy: String = _hash(Y)
		var df: String = _diff(X.fighters[k], Y.fighters[k]) if j >= 0 else ""
		var wd: String = _worldDiff(X, Y)
		var wh: String = _where(X, Y, X.fighters.size()) if hx != hy and r.whole else ""
		if j >= 0:
			SimHorde._swap(Y, k, j)
		var lx: Array = _lines(ex)
		var ly: Array = _lines(ey, k, j)
		if probing and hx != hy and r.whole:
			print("  probe: carried %d -> %d at tick %d; first difference at tick %d: %s" % [k, j, t0, Y.tick, wh])
		if j < 0 and (hx != hy or lx != ly):
			r.why = "tick %d, before the carry: %s" % [Y.tick, ("hash, at " + wh) if hx != hy else "events " + _firstDiff(lx, ly)]
			return r
		if j >= 0:
			if hx != hy and r.whole:
				r.whole = false
				r.parted = "tick %d (%d after the carry): %s" % [Y.tick, Y.tick - t0, wh]
			var fx: Array = _lines(_ours(ex, k))
			var fy: Array = _lines(_ours(ey, j), k, j)
			if df != "" or wd != "" or fx != fy:
				r.why = "tick %d (%d after the carry): %s" % [Y.tick, Y.tick - t0, ("flier field " + df) if df != "" else (("ground or buildings " + wd) if wd != "" else "the flight's events " + _firstDiff(fx, fy))]
				return r
		if j >= 0:
			for e in ex:
				var ty: String = String(e.type)
				if ty == "launch_plan" and int(e.target) == k:
					r.plan = e.chosen
				elif ty == "crater":
					r.craters += 1
				elif ty == "building_hit" and int(e.actor) == k:
					r.hits += 1
			if Y.fighters[j].out:
				r.landed = X.fighters[k].out
				r.ticks = Y.tick - t0
				r.ok = r.landed
				if not r.landed:
					r.why = "the carried body landed and the one in place did not"
				return r
	r.why = "no carried flight landed in 4,000 ticks (carried: %s)" % str(j >= 0)
	return r


func _firstDiff(a: Array, b: Array) -> String:
	for i in range(maxi(a.size(), b.size())):
		var x: String = a[i] if i < a.size() else "(none)"
		var y: String = b[i] if i < b.size() else "(none)"
		if x != y:
			return "in place %s | carried %s" % [x.left(160), y.left(160)]
	return ""


func _row3() -> void:
	print("-- row 3: the carried flight is the flight in place, from the fall to the landing")
	for scn in ["main", "trial", "roof"]:
		var more: Dictionary = _scenario(scn, true)
		var good: int = 0
		var all: int = 0
		var whole: int = 0
		var craters: int = 0
		var plans: Dictionary = {}
		if roofStartOn:
			var S0 := _match(43, more)
			print("  roof start: %s" % _roofStart(S0))
		var falls: Array = []
		for touch in (TOUCHES if full else [2]):
			for n in ([1, 2, 3] if full or scn == "main" else [1]):
				falls.append([touch, n])
		var first: int = falls.size()
		if scn == "main":
			for f in MORE_FALLS:
				if not falls.has(f):
					falls.append(f)
		for i in range(falls.size()):
			if i >= first and craters > 0:
				break
			var touch: int = falls[i][0]
			var n: int = falls[i][1]
			var mt: Dictionary = more.duplicate(true)
			mt["touch"] = touch
			var r: Dictionary = _flight(41 + touch, n, 3, mt)
			all += 1
			if r.ok:
				good += 1
				craters += int(r.craters)
				plans[r.plan] = int(plans.get(r.plan, 0)) + 1
				if r.whole:
					whole += 1
			print("  %s touch %d fall %d (%s)%s: %s" % [scn, touch, n, r.kind, ", a further fall (none before dug)" if i >= first else "", ("same, %d ticks, %s, %d crater(s), %d building hit(s); %s" % [r.ticks, r.plan, r.craters, r.hits, "the whole match too" if r.whole else "the match parts at " + r.parted]) if r.ok else "DIFFERS: " + r.why])
		ok(good == all, "%s: %d of %d heavies carried at the fall fly, dig and land as in their place, every tick (plans %s; %d craters); the whole match byte for byte to the landing in %d" % [scn, good, all, str(plans), craters, whole])
		if scn == "main":
			ok(craters > 0, "main: the carried flights dug craters (%d), the same as in place (%d falls flown: the first %d, then further ones until one dug, at most %d)" % [craters, all, first, falls.size()])
			var m: Dictionary = _flight(41, 1, 2, more)
			print("  main seed 41 fall 1, a medium (%s): %s" % [m.kind, ("same, %d ticks" % m.ticks) if m.ok else "DIFFERS: " + m.why])
			ok(m.ok, "main: a medium's 1 bh send carried at the fall moves and lands as in its place")
		if scn == "roof":
			print("  roof: plans flown %s (a roof send is the planner's pick where a house is in reach, never forced)" % str(plans))
		_scenario(scn, false)


# ---------------------------------------------------------------- row 4
func _row4() -> void:
	print("-- row 4: a seat's two flight slots")
	var S := _match(51, {"hordeFlight": true, "juggle": false})   # the fall flight's two a seat (the juggle's four leave nothing to overflow)
	var pe: int = SimHorde.placeEnd()
	var t: int = 0
	var all3: bool = false
	while t < 3000:
		SimCore.step(S, null)
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		var n: int = 0
		for k in range(SimHorde.seats, pe):
			var M = S.fighters[k]
			if not M.out and M.hd.phase >= 2 and M.hd.phase <= 5:
				n += 1
		if n == SimHorde.places:
			all3 = true
			break
	ok(all3, "all three places in the fight at once (tick %d)" % S.tick)
	if not all3:
		return
	ok(SimHorde.carry(S, 0, 0) == -1 and SimHorde.carry(S, pe, 0) == -1 and SimHorde.carry(S, 2, 0) == -1 and SimHorde.carry(S, 2, 2) == -1, "carry refuses a seat, a flight slot, a body not sent, and a slot that is not a seat")
	var got: Array = []
	for k in range(SimHorde.seats, pe):
		DirHorde._fell(S, S.fighters[0], S.fighters[k], 3)
		var j: int = SimHorde.carry(S, k, 0)
		got.append(j)
		if j >= 0:
			S.fighters[k].hd.t = S.tick + int(SimHorde.data().respawn.ticks)   # Encounter's refill, stood in for
	ok(got == [pe, pe + 1, -1], "three heavies from seat 0 at once: the first two take seat 0's flight slots, the third keeps its place (%s)" % str(got))
	ok(S.fighters[pe + 2].out and S.fighters[pe + 3].out, "seat 1's flight slots stay free")
	ok(S.fighters[SimHorde.seats + 2].hd.phase == 6 and not S.fighters[SimHorde.seats + 2].out, "the third flies on in its place")
	var freed: int = -1
	var freedOk: bool = false
	var most: int = 0
	var reused: int = -1
	var was: Array = [true, true]   # seat 0's two flight slots, both flying after the three falls
	for i in range(3000):
		SimCore.step(S, null)
		S.out.fx.clear()
		S.out.feed.clear()
		var busy: int = 0
		for j in range(pe, pe + SimHorde.perSeat):
			var f = S.fighters[j]
			if f.out and bool(was[j - pe]):
				if freed < 0:
					freed = j
					freedOk = f.hd.phase == 0 and f.hd.t == 0 and f.y >= SimHorde.parkBh * SimHorde.BH_UNITS and f.rush == null   # landed: parked by Encounter's wiring (DirHorde._away), with nothing to refill
			was[j - pe] = not f.out
			if not f.out:
				busy += 1
		most = maxi(most, busy)
		if freed >= 0:
			for k in range(SimHorde.seats, pe):
				var M = S.fighters[k]
				if not M.out and M.hd.phase >= 2 and M.hd.phase <= 5 and S.tick >= M.hd.ready + 10:
					DirHorde._fell(S, S.fighters[0], M, 3)
					reused = SimHorde.carry(S, k, 0)
					break
		if reused >= 0:
			break
	ok(most <= SimHorde.perSeat, "seat 0 never has more than %d bodies in flight slots (%d at most)" % [SimHorde.perSeat, most])
	ok(freed >= 0 and freedOk, "a flier lands and its flight slot is away again, parked, with nothing to refill (slot %d)" % freed)
	ok(reused == freed or (reused >= pe and reused < pe + SimHorde.perSeat), "the next heavy fall is carried into a free slot of seat 0 (%d)" % reused)


# ---------------------------------------------------------------- row 5
func _row5() -> void:
	print("-- row 5: determinism")
	var hs: Array = []
	for run in range(2):
		var S := _match(61, {"hordeFlight": true})
		var d: Dictionary = _d(3, true)
		d.standIn = true
		var h: PackedStringArray = []
		for t in range(1800 if full else 900):
			_tick(S, d)
			for j in range(SimHorde.placeEnd(), S.fighters.size()):
				var f = S.fighters[j]
				if f.out and f.hd.t > 0:
					f.hd.t = 0
			h.append(_hash(S))
		hs.append(h)
		if run == 0:
			print("  run of %d ticks: %d falls, %d refused a slot" % [S.tick, d.falls, d.refusals])
	ok(hs[0] == hs[1], "a carried run played twice hashes the same every tick")


# ---------------------------------------------------------------- row 6
## A flight slot freed by a landing takes a new fall on the same tick (Audio's case, 2026-12-11). The flier lands in the fighters' step and
## DirHorde.tick parks its slot; a later fall that tick (a charged shot's, through DirHorde.shots: the seats' own blows land earlier in that
## loop, before the slot is free) is carried into it, and _swap renames every event of the tick that names either slot. So the landing's events
## name the place, where the landed body now is, and the new fall's name the flight slot, and horde_carry comes after both: a view swaps its
## two slots' states on horde_carry before it reads the tick's events. Staged with one flight slot a seat (in memory), the fall made after the
## landing tick's step, as DirHorde.shots makes it; Encounter's refill and its landed slot's no-refill stood in for. The tick's events are printed
## in order for the views to test against.
func _row6() -> void:
	print("-- row 6: a flight slot freed by a landing takes a new fall on the same tick")
	var was: int = SimHorde.perSeat
	SimHorde.perSeat = 1
	var S := _match(41, {"hordeFlight": true})
	var pe: int = SimHorde.placeEnd()
	var d: Dictionary = _d(3, false, 1, true)
	d.standIn = true
	var F = null
	var j: int = -1
	for t in range(1200):
		_tick(S, d)
		if not d.last.is_empty():
			j = int(d.last.j)
			F = S.fighters[j]
			break
	ok(j == pe and F != null and F.hd.phase == 6, "one flight slot a seat: a heavy from seat 0 is carried into slot %d" % j)
	if F == null:
		SimHorde.perSeat = was
		return
	var ev: Array = []
	var M = null
	var k2: int = -1
	var j2: int = -1
	var at: int = -1
	for t in range(3000):
		SimCore.step(S, null)
		if F.out:
			F.hd.t = 0   # Encounter's wiring, stood in for: a landed flight slot refills nothing
			at = S.tick
			for k in range(SimHorde.seats, pe):
				var C = S.fighters[k]
				if not C.out and C.hd.phase >= 2 and C.hd.phase <= 5:
					M = C
					k2 = k
					break
			if M != null:
				DirHorde._fell(S, S.fighters[0], M, 2)   # a charged shot's weight (horde.json blow.shot): sent 1 bh
				j2 = SimHorde.carry(S, k2, 0)
			ev = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			break
		S.out.fx.clear()
		S.out.feed.clear()
	SimHorde.perSeat = was
	ok(at > 0 and M != null, "the flier lands (tick %d) with a pack body in the fight to fell" % at)
	if M == null:
		return
	ok(j2 == j, "a charged shot's fall on the landing tick is carried into the slot the landing freed (%d)" % j2)
	ok(S.fighters[k2] == F and F.out and S.fighters[j] == M and M.hd.phase == 6 and not M.out, "at the tick's end the landed body is parked in place %d and the new flier is in slot %d" % [k2, j])
	var falls: Array = []
	var carryAt: int = -1
	var landK: bool = true
	var lines: PackedStringArray = []
	for i in range(ev.size()):
		var e = ev[i]
		var ty: String = String(e.type)
		if ty == "cue" and String(e.kind) == "horde_fall":
			falls.append([i, int(e.actor), String(e.text)])
		elif ty == "cue" and String(e.kind) == "horde_carry":
			carryAt = i
			ok(int(e.actor) == j and String(e.text) == str(k2), "horde_carry names the new slot %d and the place %d it left" % [int(e.actor), int(String(e.text))])
		elif (ty == "land" or ty == "journey_end") and int(e.actor) != k2:
			landK = false
		if int(e.actor) == k2 or int(e.actor) == j or ty == "cue":
			lines.append("%d %s%s actor %d%s" % [i, ty, (" " + String(e.kind)) if ty == "cue" else "", int(e.actor), (" text " + String(e.text)) if ty == "cue" else ""])
	ok(falls.size() == 2 and falls[0][1] == k2 and falls[0][2] == "sent" and falls[1][1] == j, "the landing's horde_fall (first, %s) names the place it is parked in; the new fall's (second, %s) names the flight slot" % [str(falls[0]) if falls.size() > 0 else "none", str(falls[1]) if falls.size() > 1 else "none"])
	ok(landK, "the landing's ground events (land, journey_end) name the place too")
	ok(carryAt > (falls[1][0] if falls.size() > 1 else 1 << 30), "horde_carry comes after both in the tick's list (at %d): a view swaps first, then reads" % carryAt)
	print("  the tick's events naming slot %d or %d, and its cues, in order:" % [k2, j])
	for l in lines:
		print("    " + l)


# ---------------------------------------------------------------- the negative control
func _negative() -> void:
	print("-- negative control: row 3 with the flier nudged at the carry")
	nudged = true
	var same: int = 0
	var all: int = 0
	for seed in [41, 42]:
		for n in [1, 2]:
			var r: Dictionary = _flight(seed, n, 3, {})
			all += 1
			if r.ok:
				same += 1
			print("  seed %d fall %d: %s" % [seed, n, "same (the control missed)" if r.ok else "differs: " + r.why])
	var m: Dictionary = _flight(41, 1, 2, {})
	all += 1
	if m.ok:
		same += 1
	print("  seed 41 fall 1, a medium: %s" % ("same (the control missed)" if m.ok else "differs: " + m.why))
	ok(same == 0, "NEGATIVE CONTROL: every nudged flight differs from its flight in place (%d of %d)" % [all - same, all])
