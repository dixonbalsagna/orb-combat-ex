extends SceneTree
## SimField's kept ground (World's request, docs/world/pending/field-static-memo/request.md): godot --headless --path . --script res://sim/core/tools/field_static_check.gd
## - every read of a column through the memos, fine and far, is the ground read whole, bit for bit, through a match of
##   computer fighters with craters dug every 1.5 s and two swings, on two planets
## - the same matches with the kept ground and without it: the same hash on every tick
## - re-reads after a dig find the kept ground; rough: what a re-read costs, kept against whole
## - every building's ground the memo holds (buildingGround: its kept part, and what a dig forgets by box of the planet) is its ground read whole, bit for bit
## - every kind of store record (a crater, a merged mark, a scorch, a heap, a trench and a beam scar, each with its bank or rim) forgets what it reaches:
##   one state alone, the columns round it and the building grounds the memo holds, read just after it is laid, are the ground read whole
## - with the walls on (field planet 7, touch 1: buildings across the line), heaps laid by the fighters every 0.75 s: a state stepped alone gives the hash
##   of the same state with its memos laid whole before every tick, on every tick (Netcode's find, 2026-12-21: a heap, a merged mark and a scar forgot
##   only the columns at their point and a trench stopped short of its bank, so a lone state kept the old ground round them; two states in turn or a
##   rollback lay the memos whole, so two PCs could read a new heap differently)
## - over levelled floors (craters.json globe.flatten), where the planet's table bounds a stretch (planetCeilAt speaks) the far reads (groundCeilAt) are never above it, and it still speaks off them
## - a level floor under a column read takes the column's kept ground (hereGround): each one in the matches against a fresh sample, and the columns
##   round a crater after the line has moved (never a ground from before it) and after a rewind; --negative-control takes it whatever its stamp
## --negative-control-ceil bounds a levelled floor as before (SimField.ceilFlatOff), and the ceiling row must see a read above the table.
## --negative-control reads a kept ground without the store's delta, and the comparison must see it; then, with every record reaching nothing past
## its point (SimField.reachBlind), the kinds rows and the lone row must see it too; --negative-control-buildings has a dig forget no building's ground, and the building rows must see it.

var fails: int = 0
const WORLDS: Array = [{"intro": false, "planet": 7, "touch": 3, "planetGen": 3}, {"intro": false, "planet": 12, "touch": 3, "planetGen": 3}]
const TICKS: int = 1500


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)


## Window 8: World's clear opening (planet.json touchClear, docs/world/pending/opening-distance/) moves planet 7's opening, and planet 7's rows stand on the
## old opening's ground: its buildings near the fight (at the clear opening the building row reads 0 of 0) and the hilly places its levelled floors are dug on (the
## ceiling's negative control finds 0 of 115 stretches above the table there). So planet 7's rows and their negative controls run with touchClear 0, and planet 12's
## on the opening as shipped (Simulation's w8-core-pins, as parity's _oldOpening). The made planets are forgotten before and after: planets are memoised by
## seed, and from gen 2 a planet copies the data when it is made.
func _oldOpening(row: Callable):
	var cfg: Dictionary = WorldPlanet.cfg()
	var had: bool = cfg.has("touchClear")
	var was = cfg.get("touchClear", 0.0)
	cfg["touchClear"] = 0.0
	WorldPlanet.forget()
	var r = row.call()
	if had:
		cfg["touchClear"] = was
	else:
		cfg.erase("touchClear")
	WorldPlanet.forget()
	return r


func _new(world: Dictionary) -> SimState:
	var su: Dictionary = world.duplicate()
	su["horde"] = false   # one on one, as written: in Orb's state the data's default is a Pile-On
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": true, "p2": true}, su)
	return S


func _whole(S: SimState, i: int, far: bool) -> float:
	SimField.pointAt(S, float(i) * SimConst.COL)
	return SimField._ground(S, SimField._stride if far else 1)


## The planet's table ready to speak (planetCeilAt's own conditions, but a stretch's): its tiles and World's records done for this field and world.
func _tableReady(S: SimState) -> bool:
	return SimField._ctF == SimField._F and SimField._ctK >= 6 * SimField._ctN * SimField._ctN and SimField._crW == S.worldId and SimField._crN == S.fieldRecs.size() and SimField._crI >= SimField._crN


## Big special craters (a radius of about 1,990) on hilly ground on planet 7, levelled (globe.flatten on, as craters.json ships), the table warmed: every stretch out to 4 radii of each
## crater, the table's bound against the far reads. [stretches the table spoke for, stretches read above it, the most by, craters]
func _ceilFlat() -> Array:
	var was: bool = WorldCraters.globeFlatten()
	WorldCraters.setFlatten(true)
	var fd: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3}
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 77, {"p1": false, "p2": false}, fd)
	var cands: Array = []   # hilly places on the line: ground from 60 up, rising 260 or more within 2,000 units, 3,000 apart (World's crater_flatten_check picks them so)
	var step: float = 200.0
	var nh: int = int(float(SimConst.NC) * SimConst.COL / step)
	var hs: Array = []
	for i in range(nh):
		SimField.pointAt(S0, float(i) * step)
		hs.append(WorldStore._fieldH(S0, SimField.ox, SimField.oy, SimField.oz))
	for i in range(10, nh - 10):
		var lo: float = 1.0e30
		var hi: float = -1.0e30
		for j in range(-10, 11):
			lo = minf(lo, hs[i + j])
			hi = maxf(hi, hs[i + j])
		if lo > 60.0 and hi - lo >= 260.0 and hi < 2500.0 and (cands.is_empty() or float(i) * step - float(cands[cands.size() - 1]) > 3000.0):
			cands.append(float(i) * step)
			if cands.size() >= 12:
				break
	SimCore.dispose(S0)
	cands.append(92400.0)
	var n: int = int(SimField.data().ceilCols)
	var said: int = 0
	var bad: int = 0
	var worst: float = 0.0
	var dug: int = 0
	for x in cands:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 77, {"p1": false, "p2": false}, fd)
		for t in range(5):
			SimCore.step(S)
		var rec = WorldCrater.dig(S, x, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)   # a special: x9 energy
		if rec == null:
			SimCore.dispose(S)
			continue
		dug += 1
		SimField._fresh(S)
		WorldField.bakeStep(SimField._F, 1 << 40)
		var tries: int = 0
		while tries < 4000 and not _tableReady(S):
			SimField._ceilStep(S, 100000)
			SimField.warmStep(S)
			if tries % 10 == 0:
				SimCore.step(S)
			tries += 1
		var c0: int = int((x - 4.0 * rec.r) / SimConst.COL)
		var c1: int = int((x + 4.0 * rec.r) / SimConst.COL)
		var c: int = c0 - posmod(c0, n)
		while c <= c1:
			var cs: int = posmod(c, SimConst.NC)
			var p: float = SimField.planetCeilAt(S, cs)
			if p != INF:
				said += 1
				var g: float = SimField.groundCeilAt(S, cs)
				if g > p:
					bad += 1
					worst = maxf(worst, g - p)
			c += n
		SimCore.dispose(S)
	WorldCraters.setFlatten(was)
	return [said, bad, worst, dug]


## Every building's ground the memo holds for this state's store, against its ground read whole. [reads, differ]
func _compareB(S: SimState) -> Array:
	if S.bDir.size() != S.buildings.size() * 3 or SimField._bKey != (S.storeHash ^ (S.get_instance_id() << 8) ^ S.bDir.size()):
		return [0, 0]
	var n: int = 0
	var bad: int = 0
	for k in SimField._bHave.keys():
		var i: int = int(k) >> 1
		SimField.ox = S.bDir[i * 3]
		SimField.oy = S.bDir[i * 3 + 1]
		SimField.oz = S.bDir[i * 3 + 2]
		n += 1
		if float(SimField._bHave[k]) != SimField._ground(S, SimField._stride if (int(k) & 1) == 1 else 1):
			bad += 1
	return [n, bad]


## A crater of 260 units at strip x.
func _dig(S: SimState, x: float) -> void:
	SimField.pointAt(S, x)
	WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, 260.0, 90.0, 20.0, 1.0, 0, 0, S.T, 0)


## Columns around the pair through the memos, and far ones on the stride, each against the ground read whole. [reads, differ]
func _compare(S: SimState) -> Array:
	var n: int = 0
	var bad: int = 0
	var c0: int = int(floor(S.fighters[0].x / SimConst.COL))
	for d in range(-150, 151, 3):
		var i: int = posmod(c0 + d, SimConst.NC)
		var a: float = SimField.col(S, i)
		n += 1
		if a != _whole(S, i, false):
			bad += 1
	var st: int = SimField._st
	SimField.far()
	var k: int = posmod(c0 - c0 % st, SimConst.NC)
	for j in range(40):
		var c: int = posmod(k + (j - 20) * st * 3, SimConst.NC)
		c -= c % st
		var a: float = SimField.col(S, c)
		n += 1
		if a != _whole(S, c, true):
			bad += 1
	SimField.near()
	return [n, bad]


## A level floor inside a column's read takes the column's kept ground (SimField.hereGround). Levelled craters dug at one strip x, the line
## where it is and then moved twice, so the column is another point of the planet each time: far reads of the columns round it (each asks for
## the fine ground there) against the ground read whole. Fine reads follow, so this line's grounds are kept when it moves on. Then the same
## after a rewind. [reads, differ, moved, asks that sampled, reads after the rewind, differ]
func _hereRows() -> Array:
	var was: bool = WorldCraters.globeFlatten()
	WorldCraters.setFlatten(true)
	var S := _new(WORLDS[1])
	for t in range(30):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	var st: int = SimField._st
	var c: int = posmod(int(floor(S.fighters[0].x / SimConst.COL)) + 60 * st, SimConst.NC)
	c -= c % st
	var x: float = float(c) * SimConst.COL
	SimField.hereSamples = 0
	var n: int = 0
	var bad: int = 0
	var moved: int = 0
	for k in range(3):
		_dig(S, x)
		var r: Array = _floorReads(S, c, true)
		n += r[0]
		bad += r[1]
		for d in range(-3 * st, 3 * st + 1):
			SimField.col(S, posmod(c + d, SimConst.NC))
		if k < 2 and SimSwing.ask(S, {"deg": 20.0, "cause": "launch"}):
			moved += 1
			for t in range(900):
				SimCore.step(S)
				S.out.fx.clear()
				S.out.feed.clear()
				if not S.swing.active:
					break
	var samples: int = SimField.hereSamples
	var snap: NetSnapshot = NetSnapshot.take(S)
	_dig(S, x + 100.0)
	_floorReads(S, c, true)
	for t in range(30):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	NetSnapshot.restore(S, snap)
	_dig(S, x - 100.0)
	var far_: Array = _floorReads(S, c, true)
	var fine: Array = _floorReads(S, c, false)
	SimCore.dispose(S)
	WorldCraters.setFlatten(was)
	return [n, bad, moved, samples, far_[0] + fine[0], far_[1] + fine[1]]


## Five columns round c on the far stride, through the memos (far or fine), against the ground read whole. [reads, differ]
func _floorReads(S: SimState, c: int, far: bool) -> Array:
	var bad: int = 0
	if far:
		SimField.far()
	for k in range(-2, 3):
		var i: int = posmod(c + k * SimField._st, SimConst.NC)
		var a: float = SimField.col(S, i)
		if a != _whole(S, i, far):
			bad += 1
	if far:
		SimField.near()
	return [5, bad]


func _match(world: Dictionary, splitOff: bool, compare: bool) -> Dictionary:
	SimField.splitOff = splitOff
	SimField.kept = 0
	SimField.hereAudit = compare
	SimField.hereHits = 0
	SimField.hereSamples = 0
	SimField.hereBad = 0
	var S := _new(world)
	var hs: Array = []
	var n: int = 0
	var bad: int = 0
	var bn: int = 0
	var bbad: int = 0
	var swung: int = 0
	for t in range(TICKS):
		if t % 90 == 45:
			_dig(S, S.fighters[(t / 90) % 2].x + 250.0 * float(1 - 2 * ((t / 180) % 2)))
		if t == 400 or t == 900:
			if SimSwing.ask(S, {"deg": 20.0 if t == 400 else -25.0, "cause": "launch"}):
				swung += 1
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
		hs.append(str(SimHash.stateHash(S).gameplay))
		if compare and t % 10 == 0:
			var r: Array = _compare(S)
			n += r[0]
			bad += r[1]
		if compare and t % 90 == 46:   # the tick after each dig, before anything reads the buildings again
			var rb: Array = _compareB(S)
			bn += rb[0]
			bbad += rb[1]
	var out: Dictionary = {"hs": hs, "n": n, "bad": bad, "bn": bn, "bbad": bbad, "kept": SimField.kept, "swung": swung, "store": S.storeN,
		"hits": SimField.hereHits, "sampled": SimField.hereSamples, "hbad": SimField.hereBad}
	SimCore.dispose(S)
	SimField.splitOff = false
	SimField.hereAudit = false
	return out


## Rough, a loaded PC: columns read, then dug, then read again kept, and the same columns read whole, in turn.
func _time(world: Dictionary) -> Array:
	var S := _new(world)
	for t in range(60):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	var kept: int = 0
	var whole: int = 0
	var cols: int = 0
	for r in range(8):
		var x: float = S.fighters[0].x + 700.0 * float(r + 1)
		var c: int = int(floor(x / SimConst.COL))
		for d in range(-25, 26):
			SimField.col(S, posmod(c + d, SimConst.NC))
		_dig(S, x)
		var t0: int = Time.get_ticks_usec()
		for d in range(-25, 26):
			SimField.col(S, posmod(c + d, SimConst.NC))
		var t1: int = Time.get_ticks_usec()
		for d in range(-25, 26):
			_whole(S, posmod(c + d, SimConst.NC), false)
		var t2: int = Time.get_ticks_usec()
		kept += t1 - t0
		whole += t2 - t1
		cols += 51
	SimCore.dispose(S)
	return [float(kept) / float(cols), float(whole) / float(cols)]


## ===================================================================== every kind of record, and a lone state
const KINDS: Array = ["crater", "merge", "scorch", "heap", "trench", "scar"]
const TWIN_WORLD: Dictionary = {"intro": false, "planet": 7, "touch": 1, "planetGen": 3, "walls": true}
const TWIN_TICKS: int = 600


## Lays one record of a kind on the line at strip x (a segment's other end 240 along it), as the store's own adds make them.
func _lay(S: SimState, kind: String, x: float) -> void:
	SimField.pointAt(S, x)
	var p: Array = [SimField.ox, SimField.oy, SimField.oz]
	SimField.pointAt(S, x + 240.0)
	var q: Array = [SimField.ox, SimField.oy, SimField.oz]
	match kind:
		"crater":
			WorldStore.add(S, p[0], p[1], p[2], 120.0, 40.0, 12.0, 1.0, 0, 0, S.T, 0)
		"merge":
			WorldStore.addMerge(S, p, 120.0, 40.0, 12.0, S.T)
		"scorch":
			WorldStore.addScorch(S, p, 60.0, 12.0, 1.0, S.T, 0)
		"heap":
			WorldStore.addHeap(S, p, 260.0, 120.0, S.T, 0)
		"trench":
			WorldStore.addTrench(S, p, q, 30.0, 70.0, S.T, 0, 25.0)
		"scar":
			WorldStore.addScar(S, p, q, 30.0, 70.0, S.T, 0, 25.0)


## Each kind laid on the line in one state stepped alone, away from the fighters (their own records are the match's), the columns round it read through the memos
## just before and again just after, against the ground read whole, and the building grounds the memo holds. {kind: [reads, differ, building reads, differ]}
func _kinds(world: Dictionary) -> Dictionary:
	var S := _new(world)
	for t in range(60):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()
	var out: Dictionary = {}
	var k: int = 0
	for kind in KINDS:
		var x: float = SimWrap.wrap(S.fighters[0].x + 300.0 * SimConst.COL * float(k + 1))   # 300 columns apart, and from the fighters: each kind's 200 columns are its own
		k += 1
		var c0: int = int(floor(x / SimConst.COL))
		for d in range(-80, 120):
			SimField.col(S, posmod(c0 + d, SimConst.NC))
		for b in range(S.buildings.size()):
			if S.bDir.size() == S.buildings.size() * 3 and absf(SimWrap.sdx(x, S.buildings[b].x)) < 1100.0:
				SimField.buildingGround(S, b)
		_lay(S, String(kind), x)
		var n: int = 0
		var bad: int = 0
		for d in range(-80, 120):
			var i: int = posmod(c0 + d, SimConst.NC)
			n += 1
			if SimField.col(S, i) != _whole(S, i, false):
				bad += 1
		var rb: Array = _compareB(S)
		out[kind] = [n, bad, rb[0], rb[1]]
	SimCore.dispose(S)
	return out


## The walls on, heaps laid beside each fighter in turn every 45 ticks, one state stepped alone: as it plays, or with every memo laid whole before each tick
## (what two states in turn, or a rollback, do to it). Its gameplay hash every tick, then whether the walls were on.
func _lone(whole: bool) -> Array:
	var A := _new(TWIN_WORLD)
	var hs: Array = []
	for t in range(TWIN_TICKS):
		if t % 45 == 20:
			var f = A.fighters[(t / 45) % 2]
			SimField.pointAt(A, f.x + 90.0)
			WorldStore.addHeap(A, [SimField.ox, SimField.oy, SimField.oz], 220.0, 90.0, A.T, 0)
		if whole:
			SimField._recN = -1   # the next bind lays the ground and the store again (SimField._bind)
			SimField._bind(A)
		SimCore.step(A)
		A.out.fx.clear()
		A.out.feed.clear()
		hs.append(str(SimHash.stateHash(A).gameplay))
	hs.append(A.wallsOn)
	SimCore.dispose(A)
	return hs


## The kinds rows and the lone row. With want false (the negative control) they must fail.
func _reachRows(want: bool) -> void:
	var anyBad: bool = false
	for w in [WORLDS[1], WORLDS[0]]:   # planet 12's columns are 32 units, planet 7's 8: a short reach's pad of two columns hides more on the first
		var r: Dictionary = _oldOpening(func(): return _kinds(w)) if int(w.planet) == 7 else _kinds(w)
		for kind in KINDS:
			var v: Array = r[kind]
			print("  planet %d, %s: %d column reads, %d differ from the ground read whole; %d building grounds held, %d differ" % [w.planet, kind, v[0], v[1], v[2], v[3]])
			if want:
				ok(int(v[1]) == 0 and int(v[3]) == 0, "planet %d: a %s forgets what it reaches: every memo read round it is the ground read whole (%d and %d differ)" % [w.planet, kind, v[1], v[3]])
			anyBad = anyBad or int(v[1]) > 0 or int(v[3]) > 0
	var a: Array = _lone(false)
	var b: Array = _lone(true)
	var first: int = -1
	for t in range(TWIN_TICKS):
		if a[t] != b[t]:
			first = t
			break
	print("  the walls on (%s), heaps laid by the fighters: a lone state against itself with its memos laid whole every tick, first tick apart %d" % [str(a[TWIN_TICKS]), first])
	if want:
		ok(bool(a[TWIN_TICKS]) and first < 0, "the walls on, heaps by the fighters: a state stepped alone gives the hash of its memos laid whole every tick, on every tick (first apart at %d)" % first)
	else:
		ok(anyBad, "the kinds rows see a record that reaches nothing past its point")
		ok(first >= 0, "the lone row sees it (first apart at %d)" % first)

func _init() -> void:
	WorldClimate.useGen(3)
	if OS.get_cmdline_user_args().has("--negative-control-ceil"):
		SimField.ceilFlatOff = true
		var rc: Array = _oldOpening(_ceilFlat)
		SimField.ceilFlatOff = false
		print("negative: a levelled floor bounded as before: %d of %d stretches read above the table, by up to %.1f" % [int(rc[1]), int(rc[0]), float(rc[2])])
		ok(int(rc[1]) > 0, "the ceiling row sees a read above the table over a levelled floor")
		print("FIELDSTATIC negative control (ceiling): %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--negative-control-buildings"):
		SimField.clearSkip = true
		var rn: Dictionary = _oldOpening(func(): return _match(WORLDS[0], false, true))
		SimField.clearSkip = false
		print("negative: a dig forgets no building's ground: %d of %d building reads differ" % [rn.bbad, rn.bn])
		ok(rn.bbad > 0, "the building rows see a ground a dig should have forgotten")
		print("FIELDSTATIC negative control (buildings): %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--negative-control"):
		SimField.blindStore = true
		var r: Dictionary = _oldOpening(func(): return _match(WORLDS[0], false, true))
		SimField.blindStore = false
		print("negative: a kept ground read without the store's delta: %d of %d reads differ" % [r.bad, r.n])
		ok(r.bad > 0, "the comparison sees the store's delta left out")
		SimField.reachBlind = 1
		_reachRows(false)
		SimField.reachBlind = 0
		SimField.keptStale = true
		var h: Array = _hereRows()
		SimField.keptStale = false
		print("negative: a level floor takes a column's kept ground whatever its stamp: %d of %d reads differ" % [h[1], h[0]])
		ok(int(h[1]) > 0, "the moved-line rows see a kept ground from before the move")
		print("FIELDSTATIC negative control: %d check(s) failed" % fails)
		quit(1 if fails > 0 else 0)
		return
	for w in WORLDS:
		if int(w.planet) == 7:
			_oldOpening(func(): _world(w))
		else:
			_world(w)
	_reachRows(true)
	var hr: Array = _hereRows()
	print("level floors under column reads, the line moved %d times: %d of %d reads differ (%d asks sampled); after a rewind %d of %d differ" % [hr[2], hr[1], hr[0], hr[3], hr[5], hr[4]])
	ok(int(hr[2]) == 2 and int(hr[3]) > 0, "the line moved twice and level floors asked (%d moves, %d sampled)" % [hr[2], hr[3]])
	ok(int(hr[1]) == 0, "after the line moves, a level floor never takes a ground from before it (%d of %d reads differ)" % [hr[1], hr[0]])
	ok(int(hr[5]) == 0, "after a rewind the columns under level floors are the ground read whole (%d of %d differ)" % [hr[5], hr[4]])
	var cf: Array = _oldOpening(_ceilFlat)
	print("levelled floors: %d big craters on hilly ground; the table spoke for %d stretches out to 4 radii; %d read above it, by up to %.1f" % [int(cf[3]), int(cf[0]), int(cf[1]), float(cf[2])])
	ok(int(cf[3]) >= 3 and int(cf[0]) > 0, "the table still speaks round levelled floors (%d stretches, %d craters)" % [int(cf[0]), int(cf[3])])
	ok(int(cf[1]) == 0, "over levelled floors the far reads are never above the table (%d stretches read above it, by up to %.1f)" % [int(cf[1]), float(cf[2])])
	print("FIELDSTATIC: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## One world's rows: the match with the kept ground and without it, the building grounds, the re-reads, the swings, the hash, the rough timing.
func _world(w: Dictionary) -> void:
	var a: Dictionary = _match(w, false, true)
	var b: Dictionary = _match(w, true, false)
	var first: int = -1
	for t in range(TICKS):
		if a.hs[t] != b.hs[t]:
			first = t
			break
	print("planet %d: %d reads through the memos, %d differ from the ground read whole; %d found a kept ground; %d store records, %d swings" % [w.planet, a.n, a.bad, a.kept, a.store, a.swung])
	ok(a.bad == 0, "planet %d: every memo read is the ground read whole (%d differ)" % [w.planet, a.bad])
	print("planet %d: %d building grounds held by the memo after the digs, %d differ from the ground read whole" % [w.planet, a.bn, a.bbad])
	ok(a.bn > 0 and a.bbad == 0, "planet %d: every building ground the memo holds is the ground read whole (%d of %d differ)" % [w.planet, a.bbad, a.bn])
	ok(a.kept > 0, "planet %d: re-reads found the kept ground (%d)" % [w.planet, a.kept])
	print("planet %d: level floors under column reads took a kept ground %d times and sampled %d; %d of the kept differ from a fresh sample" % [w.planet, a.hits, a.sampled, a.hbad])
	ok(a.hits > 0 and a.hbad == 0, "planet %d: every kept ground a level floor took is the ground sampled afresh (%d of %d differ)" % [w.planet, a.hbad, a.hits])
	ok(a.swung > 0, "planet %d: the line swung (%d)" % [w.planet, a.swung])
	ok(first < 0, "planet %d: the same hash on every tick, kept or not (first differs at %d)" % [w.planet, first])
	var tm: Array = _time(w)
	print("  rough, a re-read of a column a dig forgot: kept %.1f us, whole %.1f us" % [tm[0], tm[1]])
