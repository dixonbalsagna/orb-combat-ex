extends SceneTree
## The throw along the ground under rollback (Netcode, 2026-12-22; docs/director/pending/ground-throw). The thrower's PC holds the right stick
## toward the rival and lets go. The other PC hasn't heard of the release yet: it predicts the stick still held and runs on. The release reaches
## it LATE ticks late, it runs those ticks again, and then it must have the match the thrower's PC has, and the one a single PC has that knew at
## once: the same send, the same end of the slide, every tick's digest, the whole state's hash and the ground. Two sessions with the LAN game's
## own settings, no transport: the inputs are handed across by hand, so how late they are is exact.
## Every case runs on big planets 7 and 4 and on medium planet 4, on the planets as the data and --trial have them. Its place is searched: open flat
## ground as it lies, else the flattest stretch with no house and no water, made level (the skid check's way). The row prints the place and how far
## the ground is open there; with none it "saw nothing" and is red.
##
## Run: godot --headless --path . --script res://net/tools/throw_rollback_check.gd -- [--trial] [--stack] [--entry] [--house] [--negative-control]
##      [--ground=7:big,4:big,4:medium]
## Cases: a standing rival at tier 1 and at tier 3 (thrown along the ground), and one over the sea (sent across).
## --stack: World's trench and slide-out on, at tiers 3 and 4 (a tree without the trench fails); both sticks also move for a few ticks
## mid-slide, so each PC takes back ticks in which the ground was being dug. Implies --trial, which turns the trench and the slide-out on; stay-down is
## the trench's own.
## --entry: --stack, begun as the game begins a match (World's baked start, the entrance skipped), so both stand in the holes they landed in: the throw from the
## rival's hole, each way (one of them across the thrower's), tiers 2 to 4. The rival stands on its hole's floor; where the ground past the hole is
## not open flat ground it is cleared of houses and made level.
## --house: --stack with a house in the way, tiers 2 to 4; the mid-slide ticks are the ones the house is first hit in.
## --trial: the same with Orb's trial switches all on (net/tools/trial.gd), as a build that is played has them.
## --negative-control: (with --stack the ground must differ too) one tick's input is left out of the replay: the other PC keeps what it had guessed for
## the release's tick, and every other tick is corrected as usual. The hash row must then fail in every case.

const BH: float = 75.0
const DELAY: int = 2        # the LAN game's input delay
const LATE: int = 7         # ticks after the other PC has run the release's tick that the release reaches it
const HOLD_FROM: int = 10   # the tick the stick goes across
const AFTER: int = 30       # ticks compared past the slide's end
const MOST: int = 1500      # the most ticks a case may take
const SEED: int = 11
const GROUNDS: Array = [[7, "big"], [4, "big"], [4, "medium"]]   # the planets and sizes every case runs on (--ground= picks others)
const REACH: float = 3500.0      # the open ground a throw asks for ahead of the rival
const LONG: int = 150            # a stretch made level: this many columns ahead at the most (4,800 units, the skid check's)
const NEED: int = 112            # ... and this many at the least with no house and no water (REACH and a little over)
const HOLE: float = 6.0 * BH     # an entrance's hole: the ground within this of the rival stays as the entrance dug it
const SHOW: int = 250            # the most columns of open ground a row counts (8,000 units)
const SETUP: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "slots": ["PROTAGONIST", "RIVAL"]}
const CASES: Array = [
	{"what": "tier 1, a standing rival", "seat": 0, "tier": 1.0, "sea": false, "fam": "throw"},
	{"what": "tier 3, a standing rival", "seat": 1, "tier": 3.0, "sea": false, "fam": "throw"},
	{"what": "tier 3, a rival over the sea", "seat": 0, "tier": 3.0, "sea": true, "fam": "across"},
]

const MID: int = 4          # --stack: the ticks both sticks are held mid-slide
const STACK_CASES: Array = [
	{"what": "tier 3, a standing rival, on the trench", "seat": 1, "tier": 3.0, "sea": false, "fam": "throw"},
	{"what": "tier 4, a standing rival, on the trench", "seat": 0, "tier": 4.0, "sea": false, "fam": "throw"},
]
const ENTRY_CASES: Array = [
	{"what": "tier 2, from the entrance's hole, one way", "seat": 1, "tier": 2.0, "sea": false, "fam": "throw", "entry": true, "dir": 1.0},
	{"what": "tier 2, from the entrance's hole, the other way", "seat": 0, "tier": 2.0, "sea": false, "fam": "throw", "entry": true, "dir": -1.0},
	{"what": "tier 3, from the entrance's hole, one way", "seat": 1, "tier": 3.0, "sea": false, "fam": "throw", "entry": true, "dir": 1.0},
	{"what": "tier 3, from the entrance's hole, the other way", "seat": 0, "tier": 3.0, "sea": false, "fam": "throw", "entry": true, "dir": -1.0},
	{"what": "tier 4, from the entrance's hole, one way", "seat": 1, "tier": 4.0, "sea": false, "fam": "throw", "entry": true, "dir": 1.0},
	{"what": "tier 4, from the entrance's hole, the other way", "seat": 0, "tier": 4.0, "sea": false, "fam": "throw", "entry": true, "dir": -1.0},
]
const HOUSE_CASES: Array = [
	{"what": "tier 2, a house in the way", "seat": 0, "tier": 2.0, "sea": false, "fam": "throw", "house": true},
	{"what": "tier 3, a house in the way", "seat": 1, "tier": 3.0, "sea": false, "fam": "throw", "house": true},
	{"what": "tier 4, a house in the way", "seat": 0, "tier": 4.0, "sea": false, "fam": "throw", "house": true},
]

var stack: bool = false
var fails: int = 0
var su: Dictionary = SETUP.duplicate(true)   # the match's setup; --trial adds the trial's per-match switches


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print("%s  %s" % ["  ok" if c else "FAIL", what])


func _init() -> void:
	var negative: bool = "--negative-control" in OS.get_cmdline_user_args()
	print("Orb Combat EX throw rollback check   Godot %s%s" % [Engine.get_version_info().string, "   negative control" if negative else ""])
	var entry: bool = "--entry" in OS.get_cmdline_user_args()
	var house: bool = "--house" in OS.get_cmdline_user_args()
	stack = entry or house or "--stack" in OS.get_cmdline_user_args()
	var trial: bool = stack or "--trial" in OS.get_cmdline_user_args()
	if trial:
		var why: String = NetTrial.apply(true)
		if why != "":
			print("FAIL  " + why)
			quit(1)
			return
		su.merge(NetTrial.SETUP, true)
		su["horde"] = false
		print("      %s" % NetTrial.line())
	var grounds: Array = GROUNDS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ground="):
			grounds = []
			for g in a.substr(9).split(",", false):
				var p: PackedStringArray = g.split(":")
				grounds.append([int(p[0]), p[1] if p.size() > 1 else "medium"])
	if stack:   # the trial setup's trench row and arm turn it on: asked here, so a tree without them cannot pass
		var trench: GDScript = load("res://sim/world/trench.gd") if ResourceLoader.exists("res://sim/world/trench.gd") else null
		if trench == null or not trench.on():
			print("FAIL  --stack: the trial setup turned no trench on (World's trench and its row are needed)")
			quit(1)
			return
		print("      trench on by the trial setup")
	DirStick.throwForce = 1
	var differed: int = 0
	var cases: Array = ENTRY_CASES if entry else (HOUSE_CASES if house else (STACK_CASES if stack else CASES))
	var rows: int = 0
	for g in grounds:
		su["planet"] = int(g[0])   # planet-gen: SETUP names 3
		su["planetSize"] = String(g[1])
		ok(WorldPlanetSize.nameOf(su) == String(g[1]), "planet %d plays at the size asked for, %s (%d columns)" % [g[0], g[1], WorldPlanetSize.colsOf(su)])
		print("  planet %d, %s, generation %d, seed %d, %s" % [g[0], g[1], int(su.planetGen), SEED, "the new planets" if WorldStarts.setName() == "new-planet" else "today's planets"])
		for c in cases:
			var d: Dictionary = c.duplicate()
			d["what"] = "%d %s, %s" % [g[0], g[1], c.what]
			rows += 1
			var before: int = _skipped.size()
			differed += 1 if _case(d, negative) else 0
			rows -= _skipped.size() - before
	if _skipped.size() > 1:
		ok(false, "more than one case was not judged")
	DirStick.throwForce = -1
	if negative:
		var good: bool = rows > 0 and differed == rows and fails == 0
		print("%s  negative control: with one tick's input left out of the replay, the hash row failed in %d of %d rows" % ["PASS" if good else "FAIL", differed, rows])
		quit(0 if good else 1)
		return
	print("THROW ROLLBACK: %d check(s) failed" % fails)
	print("cases: %d judged, %d not judged %s" % [rows, _skipped.size(), ", ".join(PackedStringArray(_skipped))])
	quit(0 if fails == 0 else 1)


## One case. True when the hash row failed (and with --stack the ground differs), which is what the control must see.
const STEP_AT_THROW: float = 30.0


var _skipped: Array = []   # cases with no level line in their six: not judged, at most one


func _case(c: Dictionary, negative: bool) -> bool:
	var spec: Dictionary = c.duplicate()
	spec["M"] = -1
	var one: Dictionary = _alone(spec)   # one PC that knows at once: it finds where to stand and the tick the charge is full
	# The row proves its stage: the line must still be level when the throw comes. At most STEP_AT_THROW units' step at the throw
	# tick in the straight run (the EP's figure from one run: the green cases read 0 to 25, the red one 51), else the
	# next line, begun two body heights further out, six at most.
	var line: int = 0
	var worst: float = 0.0
	while spec.get("entry", false) and not one.is_empty():
		var at: float = float(spec.get("step", INF))
		worst = maxf(worst, at)
		print("      %s: line %d, worst step at the throw %.0f units (at most %.0f)" % [c.what, line + 1, at, STEP_AT_THROW])
		if at <= STEP_AT_THROW:
			break
		line += 1
		var spot: Array = []
		if line < 6:
			for k in ["said", "step", "add"]:
				spec.erase(k)
			spec["shift"] = line
			spec["level"] = []
			spec["cleared"] = []
			spot = _entrySpot(spec)
		if spot.is_empty():
			print("NOT JUDGED: %s: the natural ground steps here, worst %.0f units" % [c.what, worst])
			_skipped.append(c.what)
			return false
		spec.x = spot[0]
		spec.way = spot[1]
		spec.y = spot[2]
		spec.level = spot[3]
		one = _alone(spec)
	if stack and not one.is_empty() and one.launched >= 0 and one.end >= 0:
		var t0: int = one.launched + maxi(8, (one.end - one.launched) / 4)   # early in the slide, while the ground is being dug
		while spec.M < 0 and t0 + LATE <= one.end:   # the ticks taken back are M to M + LATE - 1
			if int(one.trench.get(t0 + LATE - 1, 0)) > int(one.trench.get(t0 - 1, 0)):
				spec.M = t0
			t0 += 1
		if spec.M < 0 and not c.get("house", false):
			ok(false, "%s: no %d ticks running in which the straight run wrote a trench piece, from a quarter into the slide" % [c.what, LATE])
		if c.get("house", false) and one.hit >= 0:
			spec.M = one.hit - 2   # ... or the ticks the house is first hit in
		one = _alone(spec)
	if one.is_empty():
		return false
	print("      %s: %s" % [c.what, spec.place])
	if not negative:
		ok(one.fam == c.fam and one.end >= 0, "%s: let go at tick %d, sent '%s' (%s); the slide ends at tick %d, the rival %s, %.1f bh on" % [c.what, spec.R, one.fam, one.plan, one.end, one.state, one.far / BH])
	var F: int = one.end + AFTER if one.end >= 0 else int(spec.R) + 300
	var seat: int = int(c.seat)
	var Sa: SimState = _world(spec)
	var Sb: SimState = _world(spec)
	var a := NetSession.new(Sa, seat, DELAY, 2)       # the thrower's PC
	var b := NetSession.new(Sb, 1 - seat, DELAY, 2)   # the other one
	var recA: Dictionary = {"dig": {}, "fam": {}, "plan": {}, "state": {}, "store": {}, "path": {}}
	var recB: Dictionary = {"dig": {}, "fam": {}, "plan": {}, "state": {}, "store": {}, "path": {}}
	var rollsA: Array = []
	var first: Dictionary = {}   # tick -> the thrower's second word as the other PC first ran it
	var rolls: Array = []        # [the save it went back to, the other PC's frame]
	var lateBy: int = -1         # ticks the other PC had run from the release's on, when the release reached it
	var rolled: Array = []       # the rollback the release caused
	for s in [a, b]:
		NetLan.tune(s, null)
		s.hashChecks = false
	var usedB: Array = b.usedW   # not the session: a hook that holds its own session is never freed
	a.beforeTick = func(S: SimState, t: int) -> void: _pin(S, t, spec)
	b.beforeTick = func(S: SimState, t: int) -> void:
		_pin(S, t, spec)
		if not first.has(t):
			first[t] = int(usedB[seat].get(t, 0))
	a.perturb = func(S: SimState, t: int) -> void: _note(S, t, spec, recA)   # after every run of tick t: a re-run's replaces the one before
	b.perturb = func(S: SimState, t: int) -> void: _note(S, t, spec, recB)
	a.onRollback = func(s: int, f: int) -> void: rollsA.append([s, f])
	b.onRollback = func(s: int, f: int) -> void: rolls.append([s, f])
	for f in range(F + LATE + 60):
		var heard: int = f - LATE   # the other side's input for this tick arrives now
		var n: int = rolls.size()
		if heard >= DELAY and a.hasInput(seat, heard):
			if heard == int(spec.R):
				lateBy = b.frame - heard
			if negative and heard == int(spec.R):   # the control: this one tick's input is left out of the replay, and the other PC keeps what it guessed
				b.addInput(seat, heard, int(b.used[seat].get(heard, NetSession.NEUTRAL)), int(b.usedW[seat].get(heard, 0)))
			else:
				b.addInput(seat, heard, a.inputFor(seat, heard), a.wordFor(seat, heard))
		if heard >= DELAY and b.hasInput(1 - seat, heard):
			a.addInput(1 - seat, heard, b.inputFor(1 - seat, heard), b.wordFor(1 - seat, heard))
		if a.frame <= F:
			var mine: Array = _stick(a.frame + DELAY, spec)
			a.advance(mine[0], mine[1])
		if b.frame <= F:
			b.advance(_other(b.frame + DELAY, spec), 0)
		if heard == int(spec.R) and rolls.size() > n:
			rolled = rolls[n]
	a.sync()
	b.sync()

	var apart: int = -1   # the first tick whose digest differs between the two PCs
	var off: int = -1     # ... and between the thrower's and the one that knew at once
	for t in range(F + 1):
		if apart < 0 and recA.dig.get(t, "") != recB.dig.get(t, "-"):
			apart = t
		if off < 0 and recA.dig.get(t, "") != one.dig.get(t, "-"):
			off = t
	var hashA: String = str(SimHash.stateHash(Sa).gameplay)
	var hashB: String = str(SimHash.stateHash(Sb).gameplay)
	var sameGround: bool = Sa.store.to_byte_array() == Sb.store.to_byte_array()   # the dug ground itself (a line that has turned can read differently with no change to it)
	var hashGood: bool = hashA == hashB and hashA == one.hash and _ground(Sa, spec) == _ground(Sb, spec) and _ground(Sa, spec) == one.ground
	var hashRow: String = "%s: at tick %d the whole state's hash and the ground along the line are the same on all three (%s)" % [c.what, F, hashA.left(12)]
	if negative:
		print("%s  %s [the control: this row has to fail]" % ["  ok" if hashGood else "FAIL", hashRow])   # not counted: the verdict asks for it
		print("      %s: the two PCs first differ at tick %d (the release was tick %d); hashes %s, the dug ground %s" % [c.what, apart, spec.R, "the same" if hashA == hashB else "differ", "the same" if sameGround else "differs"])
	else:
		var R: int = spec.R
		var held: int = int(first.get(R, 0))
		ok((held & 1) == 1 and (held & 4) == 0, "%s: the other PC first ran tick %d with the stick still held (word %d)" % [c.what, R, held])
		ok(lateBy >= 6 and not rolled.is_empty() and int(rolled[0]) <= R and a.frame == F + 1 and b.frame == F + 1, "%s: the release reached it %d ticks late, and it went back to tick %d and ran them again (both at tick %d)" % [c.what, lateBy, int(rolled[0]) if not rolled.is_empty() else -1, F])
		ok(apart < 0 and off < 0, "%s: every tick's digest the same on both PCs and on one that knew at once (first difference: between them %d, from it %d)" % [c.what, apart, off])
		var fa: Array = recA.fam.values()
		var fb: Array = recB.fam.values()
		ok(fa == [one.fam] and fb == [one.fam] and recA.plan.values() == recB.plan.values() and _end(recA) == one.end and _end(recB) == one.end,
			"%s: one send on each PC, the same ('%s' and '%s'), the slide ending at tick %d and %d" % [c.what, ",".join(fa), ",".join(fb), _end(recA), _end(recB)])
		ok(hashGood, hashRow)
		if stack:
			var M: int = spec.M
			var seen: PackedStringArray = []
			for t in range(M, M + LATE):
				seen.append("%d: %s" % [t, one.where.get(t, "not recorded")])
			print("      %s: the thrown body at the release (tick %d): %s" % [c.what, R, one.where.get(R - 1, "not recorded")])
			print("      %s: and in the ticks taken back mid-slide, %s" % [c.what, "; ".join(seen)])
			var deep: Array = _dug(Sa, spec, recA.path)
			ok(float(deep[0]) >= 0.25 * BH and M > 0, "%s: the slide dug a trench, %.1f bh deep at the most, at %d of the %d points the body passed" % [c.what, deep[0] / BH, deep[1], recA.path.size()])
			var ra: Array = rollsA.filter(func(r): return r[1] == M + LATE and r[0] <= M)
			var rb: Array = rolls.filter(func(r): return r[1] == M + LATE and r[0] <= M)
			var pieces: int = 0   # trench records written in the ticks run again: the store only grows, so they are the ones between the two counts
			for k in range(int(one.stores.get(M - 1, 0)), int(one.stores.get(M + LATE - 1, 0))):
				pieces += 1 if int(Sa.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH else 0
			if c.get("house", false):   # here the ticks are the hit's own, which can come before the body is down: the house's rows are below
				ok(not ra.is_empty() and not rb.is_empty(), "%s: both PCs took back ticks %d to %d and ran them again (%d trench pieces written in them)" % [c.what, M, M + LATE - 1, pieces])
			else:
				ok(not ra.is_empty() and not rb.is_empty() and pieces > 0, "%s: mid-slide, both PCs took back ticks %d to %d and ran them again, and the trench was being dug in them (%d pieces written)" % [c.what, M, M + LATE - 1, pieces])
	if c.get("house", false) and not negative:
		var H: int = one.hit
		ok(H >= int(spec.M) and H < int(spec.M) + LATE and not one.struck.is_empty(), "%s: a house was hit at tick %d, one of the ticks both PCs ran again (%d to %d); %d hurt" % [c.what, H, spec.M, int(spec.M) + LATE - 1, one.struck.size()])
		ok(_houses(Sa, one.struck) == one.houses and _houses(Sb, one.struck) == one.houses, "%s: what is left of it, whole and floor by floor, is the same on all three" % c.what)
	a.close()
	b.close()
	SimCore.dispose(Sa)
	SimCore.dispose(Sb)
	return not hashGood and not (stack and sameGround)   # --stack's control: the ground must differ too, or it proves nothing about the trench


## The case's setup. An entrance case is composed as the game composes one: the planet's baked start in it, and the entrance, skipped.
func _setupOf(spec: Dictionary) -> Dictionary:
	var d: Dictionary = su.duplicate(true)
	if spec.get("entry", false):
		WorldStarts.data()["enabled"] = true
		d["intro"] = "skip"
		var st: Dictionary = WorldStarts.baked(d)
		if not st.is_empty():
			d["arena"] = st.arena
	return d


## [x, the way, the rival's height, what to make level] after the entrance, where the rival stands on the floor of its own hole; fills spec.from (the
## entrance's end), spec.hold and spec.cleared. Past the hole, a line that is not open flat ground for a throw's reach is cleared of houses and made level.
func _entrySpot(spec: Dictionary) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, _setupOf(spec))
	var n: int = 0
	while n < 1200 and S.intro != null and S.intro.left > 0:
		SimCore.step(S, [NetSession.intentOf(NetSession.NEUTRAL, 0), NetSession.intentOf(NetSession.NEUTRAL, 0)])
		n += 1
	var D = S.fighters[1 - int(spec.seat)]
	spec["from"] = n
	spec["hold"] = n + HOLD_FROM
	var way: float = float(spec.dir)
	var floorY: float = WorldTerrain.groundY(S, D.x)
	print("      %s: the entrance ends at tick %d, the rival's hole %.1f bh under the ground around (the rival %.1f bh over its floor as the entrance leaves them)" % [
		spec.what, n, (WorldContact.aroundY(S, D.x) - floorY) / BH, (D.y - floorY) / BH])
	var clear: Array = WorldStructures.along(S, SimWrap.wrap(minf(D.x - way * 300.0, D.x + way * REACH)), SimWrap.wrap(maxf(D.x - way * 300.0, D.x + way * REACH)), 10.0)
	for bi in clear:
		S.buildings[bi].alive = false
	var x0: float = SimWrap.wrap(D.x + way * (HOLE + float(spec.get("shift", 0)) * 2.0 * BH))
	var lv: Array = []
	if _openRun(S, x0, way, false, 8) < REACH - HOLE:
		lv = [x0, 0, LONG, WorldTerrain.groundY(S, x0)]
	# measured, not assumed: no step between neighbouring columns over a tenth of a body height
	if lv.is_empty() and _worstStep(S, x0, way) > 0.1 * BH:
		lv = [x0, 0, LONG, WorldTerrain.groundY(S, x0)]
	if not lv.is_empty():
		var was: PackedFloat32Array = S.deform.duplicate()
		_level(S, lv[0], way, lv[3], lv[1], lv[2])
		var add: Dictionary = {}
		for i in range(was.size()):
			if S.deform[i] != was[i]:
				add[i] = S.deform[i] - was[i]
		spec["add"] = add
	spec["x0"] = x0
	var rough: float = _worstStep(S, x0, way)
	if rough > 0.1 * BH:
		print("      saw nothing: after levelling, the line still steps %.0f units (%.2f bh); the entrance's hole gives no other place" % [rough, rough / BH])
		SimCore.dispose(S)
		return []
	print("      worst step accepted on the line: %.1f units (%.2f bh)" % [rough, rough / BH])
	spec["cleared"] = clear
	var out: Array = [D.x, way, floorY, lv]
	SimCore.dispose(S)
	return out


## Open flat ground with a house 500 to 1800 units on and none before it. [x, the way, y, what to make level]; [] when the planet has none. Where no
## run-up is flat as it lies, the least uneven one with no water and no nearer house, made level up to the house's lot.
func _houseSpot(S: SimState, skip: int) -> Array:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	var last: float = -1.0e9
	var found: int = 0
	for i in range(int(SimConst.W / 80.0)):
		var x: float = SimWrap.wrap(float(i) * 80.0)
		if absf(SimWrap.sdx(last, x)) <= 1500.0:
			continue
		for way in [1.0, -1.0]:
			var span := func(a: float, b: float) -> Array: return WorldStructures.along(S, SimWrap.wrap(x + minf(way * a, way * b)), SimWrap.wrap(x + maxf(way * a, way * b)), 10.0)
			if not span.call(-300.0, 450.0).is_empty() or span.call(550.0, 1800.0).is_empty():
				continue
			var good: bool = true
			for k in range(-4, 56):
				var xk: float = SimWrap.wrap(x + way * 32.0 * float(k))
				var g: float = WorldTerrain.groundY(S, xk)
				if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - way * 256.0))) > steep:
					good = false
					break
			if not good:
				continue
			last = x
			found += 1
			if found > skip:
				return [x, way, WorldTerrain.groundY(S, x), []]
			break
	var cols: Array = _columns(S)
	var n: int = SimConst.NC
	var list: Array = []
	for c in range(0, n, 4):
		for w in [1, -1]:
			var edge: int = -1
			var good: bool = true
			for k in range(-10, 57):
				var i: int = posmod(c + w * k, n)
				if cols[1][i] != 0 or (cols[2][i] != 0 and k < 15):
					good = false
					break
				if cols[2][i] != 0:
					edge = k
					break
			if not good or edge < 17:
				continue
			var h: float = cols[0][posmod(c + w * (edge - 1), n)]
			var off: float = 0.0
			for k in range(-10, edge):
				off = maxf(off, absf(cols[0][posmod(c + w * k, n)] - h))
			list.append([off, c, w, h, edge])
	var p: Array = _pick(list, skip - found, 1500.0)
	if p.is_empty():
		return []
	var px: float = float(p[1]) * SimConst.COL
	return [px, float(p[2]), float(p[3]), [px, -10, int(p[4]) - 1, float(p[3])]]


## Per column of the planet: [the ground's height, 1 where there is sea or water over it, 1 where a house stands].
func _columns(S: SimState) -> Array:
	var n: int = SimConst.NC
	var h := PackedFloat64Array()
	var wet := PackedByteArray()
	var built := PackedByteArray()
	h.resize(n)
	wet.resize(n)
	built.resize(n)
	built.fill(0)
	for i in range(n):
		var x: float = float(i) * SimConst.COL
		var y: float = WorldTerrain.groundY(S, x)
		h[i] = y
		wet[i] = 1 if WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > y + 1.0 else 0
	for b in S.buildings:
		if b.alive:
			var half: float = SimBox.halfX(b) + 40.0
			for i in range(int(floor((b.x - half) / SimConst.COL)), int(ceil((b.x + half) / SimConst.COL)) + 1):
				built[posmod(i, n)] = 1
	return [h, wet, built]


## The skip-th of the places in list ([how uneven, column, way, ...]), least uneven first, each more than `apart` from the ones before it; [] when
## there are not that many.
func _pick(list: Array, skip: int, apart: float) -> Array:
	list.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
	var taken: Array = []
	for p in list:
		var x: float = float(p[1]) * SimConst.COL
		if taken.any(func(t): return absf(SimWrap.sdx(t, x)) <= apart):
			continue
		taken.append(x)
		if taken.size() > skip:
			return p
	return []


## The columns k0 to k1 going `way` from x, made level at height h (the deform layer, as a crater would dig it).
func _worstStep(S: SimState, x: float, way: int) -> float:
	var worst: float = 0.0
	for k in range(1, LONG + 1):
		worst = maxf(worst, absf(WorldTerrain.groundY(S, SimWrap.wrap(x + float(way * k) * SimConst.COL)) - WorldTerrain.groundY(S, SimWrap.wrap(x + float(way * (k - 1)) * SimConst.COL))))
	return worst


func _level(S: SimState, x: float, way: int, h: float, k0: int, k1: int) -> void:
	var c: int = int(floor(SimWrap.wrap(x) / SimConst.COL))
	for k in range(k0, k1 + 1):
		var i: int = posmod(c + way * k, SimConst.NC)
		S.deform[i] += h - WorldTerrain.groundY(S, float(i) * SimConst.COL)


## How far the ground stays open from x going `way`, in units: no house, no water, and past the first `slopeFrom` steps no 256 units steeper than 16
## degrees. With `sea`, how far the open water goes. Counted to SHOW steps of 32.
func _openRun(S: SimState, x: float, way: float, sea: bool, slopeFrom: int = 0) -> float:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for k in range(SHOW):
		var xk: float = SimWrap.wrap(x + way * 32.0 * float(k))
		var g: float = WorldTerrain.groundY(S, xk)
		var wet: bool = WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0
		if sea:
			if not wet:
				return 32.0 * float(k)
		elif wet or not WorldStructures.along(S, xk, xk, 10.0).is_empty() or (k >= slopeFrom and absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - way * 256.0))) > steep):
			return 32.0 * float(k)
	return 32.0 * float(SHOW)


## One PC: the stick held toward the rival until the charge is full, then let go. Fills in where the two stand (spec.x, way, y), the release
## tick (spec.R) and the last tick they are held in place (spec.last), and returns what happened.
func _alone(spec: Dictionary) -> Dictionary:
	spec["x"] = 0.0
	spec["way"] = 1.0
	spec["y"] = 0.0
	spec["R"] = MOST
	spec["last"] = MOST
	spec["from"] = 0
	spec["hold"] = HOLD_FROM
	spec["level"] = []
	spec["cleared"] = []
	var S := SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, _setupOf(spec))
	var spot: Array = [] if spec.get("entry", false) else (_houseSpot(S, int(spec.tier) - 2) if spec.get("house", false) else _spot(S, bool(spec.sea), int(spec.seat)))
	SimCore.dispose(S)
	if spec.get("entry", false):
		spot = _entrySpot(spec)
	if spot.is_empty():
		ok(false, "%s: saw nothing: no place on this planet for it" % spec.what)
		return {}
	spec.x = spot[0]
	spec.way = spot[1]
	spec.y = spot[2]
	spec.level = spot[3]
	S = _world(spec)
	var entry: bool = spec.get("entry", false)
	var open: float = HOLE + _openRun(S, SimWrap.wrap(float(spec.x) + float(spec.way) * HOLE), float(spec.way), false, 8) if entry else _openRun(S, float(spec.x), float(spec.way), bool(spec.sea))
	spec["place"] = "place: planet %d, %s, generation %d, seed %d: x %.0f going %s, %s; %d units (%.0f bh) of open %s ahead%s" % [
		int(su.planet), su.planetSize, int(su.planetGen), SEED, spec.x, "right" if float(spec.way) > 0.0 else "left",
		"as it lies" if spec.level.is_empty() else "the ground made level", int(open), open / BH, "water" if spec.sea else "ground",
		"" if spec.cleared.is_empty() else ", %d house(s) on the line cleared" % spec.cleared.size()]
	var seat: int = int(spec.seat)
	var rec: Dictionary = {"dig": {}, "fam": {}, "plan": {}, "state": {}, "store": {}, "path": {}, "where": {}}   # "where": in this run only, for the printed lines
	var launched: int = -1
	var end: int = -1
	var from: float = spec.x
	var hit: int = -1   # the first tick of the slide a building is hurt
	var struck: Array = []   # the buildings hurt
	var hp0 := PackedFloat64Array()
	for t in range(MOST):
		var A = S.fighters[seat]
		if spec.R == MOST and t > int(spec.hold) + 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= int(spec.hold) + 60):
			spec.R = t
		_pin(S, t, spec)
		var mine: Array = _stick(t, spec)
		var ins: Array = [NetSession.intentOf(NetSession.NEUTRAL, 0), NetSession.intentOf(NetSession.NEUTRAL, 0)]
		if t >= DELAY:
			ins[seat] = NetSession.intentOf(mine[0], mine[1])
			ins[1 - seat] = NetSession.intentOf(_other(t, spec), 0)
		hp0 = S.bHp.duplicate()
		SimCore.step(S, ins)
		_note(S, t, spec, rec)
		if launched >= 0 and end < 0 and S.bHp != hp0:
			hit = t if hit < 0 else hit
			for bi in range(S.bHp.size()):
				if S.bHp[bi] != hp0[bi] and not struck.has(bi):
					struck.append(bi)
		S.out.fx.clear()
		S.out.feed.clear()
		var D = S.fighters[1 - seat]
		if launched < 0 and D.state == "launched":
			launched = t
			spec.last = t
		elif launched >= 0 and end < 0 and D.state != "launched":
			end = t
		if end >= 0 and t >= end + AFTER:
			break
		if spec.R < MOST and launched < 0 and t > spec.R + 200:
			break
	var out: Dictionary = {"dig": rec.dig, "end": end, "state": String(S.fighters[1 - seat].state), "far": absf(SimWrap.sdx(from, S.fighters[1 - seat].x)),
		"launched": launched, "stores": rec.store, "trench": rec.get("trench", {}), "fam": ",".join(rec.fam.values()), "plan": ",".join(rec.plan.values()), "hash": str(SimHash.stateHash(S).gameplay), "ground": _ground(S, spec), "hit": hit, "struck": struck, "houses": _houses(S, struck), "where": rec.where}
	SimCore.dispose(S)
	return out


## The named buildings' strength, whole and floor by floor.
func _houses(S: SimState, which: Array) -> String:
	var v: PackedStringArray = []
	for bi in which:
		v.append("%d:%s:%s" % [bi, str(S.bHp[bi]), str(S.bFdmg[bi])])
	return ",".join(v)


## A match with the two standing where the case puts them, the thrower a body and a quarter short of the rival.
func _world(spec: Dictionary) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, _setupOf(spec))
	var lv: Array = spec.get("level", [])
	# the entrance levelled after it had run: here, before it runs, the same difference is laid on
	var lay: Dictionary = spec.get("add", {})
	for i in lay:
		S.deform[i] += lay[i]
	if lay.is_empty() and not lv.is_empty():
		_level(S, lv[0], int(spec.way), lv[3], lv[1], lv[2])
	for bi in spec.get("cleared", []):
		S.buildings[bi].alive = false
	var A = S.fighters[int(spec.seat)]
	var D = S.fighters[1 - int(spec.seat)]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	A.tier = float(spec.tier)
	if spec.get("entry", false):   # the entrance places them; _pin takes over when it ends
		return S
	D.x = float(spec.x)
	D.y = float(spec.y)
	A.x = SimWrap.wrap(D.x - float(spec.way) * 95.0)
	A.y = D.y
	return S


## Both held where they stand until the blow lands (Encounter's way, ground_throw_check.gd): a function of the state and the tick alone, so a
## tick run again does it again.
func _pin(S: SimState, t: int, spec: Dictionary) -> void:
	if t == int(spec.get("R", -1)) and spec.has("x0") and not spec.has("said"):
		spec["said"] = true
		var now: float = _worstStep(S, float(spec.x0), int(spec.way))
		spec["step"] = now
		print("      at the throw, tick %d, the line's worst step: %.0f units (%.2f bh)" % [t, now, now / BH])
	var A = S.fighters[int(spec.seat)]
	var D = S.fighters[1 - int(spec.seat)]
	if t < int(spec.from) or t > int(spec.last) or D.state == "launched":
		return
	if spec.get("entry", false):
		A.tier = float(spec.tier)
		if t <= int(spec.R):   # placed until the release: from there the throw moves them
			A.x = SimWrap.wrap(float(spec.x) - float(spec.way) * 95.0)
			A.y = maxf(float(spec.y), WorldTerrain.groundY(S, A.x))
	D.x = float(spec.x)
	D.y = float(spec.y)
	D.vx = 0.0
	D.vy = 0.0
	A.vx = 0.0
	A.vy = 0.0
	A.ki = 100.0


## The thrower's inputs for tick t: [first word, second word].
func _stick(t: int, spec: Dictionary) -> Array:
	var i := SimIntent.new()
	var R: int = int(spec.R)
	if t >= int(spec.hold) and t <= R:
		i.rsDir = SimStrikeRead.RIGHT if float(spec.way) > 0.0 else SimStrikeRead.LEFT
		i.rsLevel = 3 if t >= int(spec.hold) + 60 or t == R else 0
		i.rsStart = t == int(spec.hold)
		i.rsHeld = t < R
		i.rsRelease = t == R
	if int(spec.M) >= 0 and t >= int(spec.M) and t < int(spec.M) + MID:
		i.mx = 1.0
	return [SimIntent.pack(i), SimIntent.pack2(i)]


## The thrown player's first word for tick t: the stick at rest, but for --stack's mid-slide ticks.
func _other(t: int, spec: Dictionary) -> int:
	var i := SimIntent.new()
	if int(spec.M) >= 0 and t >= int(spec.M) and t < int(spec.M) + MID:
		i.mx = -1.0
	return SimIntent.pack(i)


## The ground's height every 40 units along the line.
func _heights(S: SimState, spec: Dictionary) -> PackedFloat64Array:
	var v := PackedFloat64Array()
	for k in range(-10, 160):
		v.append(WorldTerrain.groundY(S, SimWrap.wrap(float(spec.x) + float(spec.way) * 40.0 * float(k))))
	return v


## The dug ground at the planet points the body passed, against the same points before the throw: [the deepest drop, the points dug a fifth of a body height or more].
func _dug(S: SimState, spec: Dictionary, path: Dictionary) -> Array:
	var S0: SimState = _world(spec)
	var most: float = 0.0
	var n: int = 0
	for p in path.values():
		var d: float = maxf(0.0, WorldStore.heightDelta(S0, p[0], p[1], p[2]) - WorldStore.heightDelta(S, p[0], p[1], p[2]))
		most = maxf(most, d)
		n += 1 if d >= 0.2 * BH else 0
	SimCore.dispose(S0)
	return [most, n]


## What tick t left: its digest, the rival's state, and the send and its plan if this tick made them.
func _note(S: SimState, t: int, spec: Dictionary, rec: Dictionary) -> void:
	rec.dig[t] = NetDesync.digest(S)
	if stack:
		rec.store[t] = int(S.storeN)
		var got: int = int(rec.get_or_add("trench", {}).get(t - 1, 0))   # trench records so far
		for k in range(int(rec.store.get(t - 1, 0)), int(S.storeN)):
			got += 1 if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_TRENCH else 0
		rec.trench[t] = got
		rec.path.erase(t)
		var D = S.fighters[1 - int(spec.seat)]
		if rec.has("where"):
			rec.where[t] = _whereIs(S, D)
		if D.state == "launched":
			SimField.pointAt(S, D.x)   # the planet point under him: the ring turns during a throw, so a place on the line is not a place on the planet
			rec.path[t] = [SimField.ox, SimField.oy, SimField.oz]
	rec.state[t] = String(S.fighters[1 - int(spec.seat)].state)
	rec.fam.erase(t)
	rec.plan.erase(t)
	for e in S.out.fx:
		if String(e.type) == "cue" and String(e.kind) == "stick_full_send" and int(e.actor) == int(spec.seat):
			rec.fam[t] = String(e.source)
		if String(e.type) == "launch_plan" and int(e.target) == 1 - int(spec.seat):
			rec.plan[t] = String(e.chosen)


## Where a body is, for the printed lines: its height over the ground under it in body heights, open water under it or not, the ground's slope
## across two body heights, and its state.
func _whereIs(S: SimState, D) -> String:
	var rise: float = WorldTerrain.groundY(S, SimWrap.wrap(D.x + BH), D.z) - WorldTerrain.groundY(S, SimWrap.wrap(D.x - BH), D.z)
	return "%.1f bh up%s, ground %.0f deg, %s" % [(D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH, " over water" if WorldTerrain.seaAt(S, D.x) else "", rad_to_deg(atan(rise / (2.0 * BH))), D.state]


## The first tick after the launch on which the rival isn't launched.
func _end(rec: Dictionary) -> int:
	var was: bool = false
	var ticks: Array = rec.state.keys()
	ticks.sort()
	for t in ticks:
		if rec.state[t] == "launched":
			was = true
		elif was:
			return t
	return -1


## The ground's height every 40 units from behind the two to well past where a tier 3 send goes (for sameness: the same samples on each PC).
func _ground(S: SimState, spec: Dictionary) -> String:
	return _heights(S, spec).to_byte_array().hex_encode().md5_text()


## [x, the way, the rival's height, what to make level]: open sea, half a body height up, or open flat ground with no building on the line (Encounter's
## test) as it lies. Where this ground has no stretch flat enough, the least uneven stretch with no building and no water for NEED columns, made level
## as far as it stays clear, up to LONG (the skid check's way; the clear ones that long come first). The second seat's case takes the next place
## along. [] when the planet has none.
func _spot(S: SimState, sea: bool, skip: int) -> Array:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	var last: float = -1.0e9
	var found: int = 0
	for i in range(int(SimConst.W / 80.0)):
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var way: float = 1.0
		if absf(SimWrap.sdx(last, x)) <= 1500.0:
			continue
		var good: bool = true
		if sea:
			for k in range(-10, 60):
				var xk: float = SimWrap.wrap(x + way * 32.0 * float(k))
				if not WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) <= WorldTerrain.groundY(S, xk) + 1.0:
					good = false
					break
		else:
			if not WorldStructures.along(S, SimWrap.wrap(minf(x - way * 300.0, x + way * 3500.0)), SimWrap.wrap(maxf(x - way * 300.0, x + way * 3500.0)), 10.0).is_empty():
				continue
			for k in range(-4, 108):
				var xk: float = SimWrap.wrap(x + way * 32.0 * float(k))
				var g: float = WorldTerrain.groundY(S, xk)
				if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - way * 256.0))) > steep:
					good = false
					break
		if not good:
			continue
		last = x
		found += 1
		if found > skip:
			return [x, way, WorldWater.surfaceAt(S, x) + 0.5 * BH if sea else WorldTerrain.groundY(S, x), []]
	if sea:
		return []
	var cols: Array = _columns(S)
	var n: int = SimConst.NC
	var list: Array = []
	for c in range(0, n, 4):
		for w in [1, -1]:
			var lo: float = 1.0e9
			var hi: float = -1.0e9
			var end: int = -11   # the last column that is clear
			for k in range(-10, LONG + 1):
				var i: int = posmod(c + w * k, n)
				if cols[1][i] != 0 or cols[2][i] != 0:
					break
				lo = minf(lo, cols[0][i])
				hi = maxf(hi, cols[0][i])
				end = k
			if end >= NEED:
				list.append([hi - lo + (0.0 if end >= LONG else 1.0e9), c, w, lo, end])
	var p: Array = _pick(list, skip - found, 1500.0)
	if p.is_empty():
		return []
	var px: float = float(p[1]) * SimConst.COL
	return [px, float(p[2]), float(p[3]), [px, -10, int(p[4]), float(p[3])]]
