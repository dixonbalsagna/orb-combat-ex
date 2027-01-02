extends SceneTree
## A fight that starts in the air (data/fight/intro.json manyStarts; a setup's "manyStarts" and "startHeight", in body heights
## over the higher of the ground or the water). Both hang level from the first tick, nothing is dug, the dry-start retry stays out.
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


## A match on planet 5: big unless `size` is empty (medium), one on one with no entrance unless `more` says otherwise.
func _match(more: Dictionary, size: String = "big", ai: Dictionary = {"p1": false, "p2": false}) -> SimState:
	var su: Dictionary = {"horde": false, "intro": false, "planet": 5, "planetGen": 3}
	if size != "":
		su["planetSize"] = size
	su.merge(more, true)
	var S := SimState.new()
	SimCore.newMatch(S, 7, ai, su)
	return S


func _level(S: SimState, bh: float) -> float:
	return _high(maxf(_under(S, 0), _under(S, 1)) + bh * WorldBrunt.BH)


func _under(S: SimState, k: int) -> float:   # the higher of the ground or the water below slot k
	return maxf(WorldTerrain.groundY(S, S.fighters[k].x), WorldWater.surfaceAt(S, S.fighters[k].x))


func _high(v: float) -> float:   # down here is no ground and no water, never a place: red by itself
	if v < -100000.0:
		_ok(false, "a height of %.0f is no place at all" % v)
	return v


func _at(S: SimState, y: float) -> bool:
	return absf(_high(S.fighters[0].y) - y) < 0.5 and absf(_high(S.fighters[1].y) - y) < 0.5


func _run(S: SimState, ticks: int) -> void:
	for t in range(ticks):
		SimCore.step(S)
		S.out.fx.clear()
		S.out.feed.clear()


func _where(S: SimState, x: float, when: String) -> void:   # print only: the line's turn, and the ground at a spot and one 20 columns on
	var w = S.swing
	var turn: String = "none" if w == null else "%d turns, deg %.2f, left %.2f, active %s" % [w.n, w.deg, w.left, str(w.active)]
	for at in [x, x + 20.0 * SimConst.COL]:
		print("      %s, x %.1f: line %s; ground %.2f, water %.2f" % [when, at, turn, WorldTerrain.groundY(S, at), WorldWater.surfaceAt(S, at)])


const SWING_BY: int = 600   # the first swing at the player begins within 10 s: named before the first run


## The card's own height in Pile-On (starts.json many.highBH, highSmallBH): the player moves at the first tick, hangs there
## with no hand on the stick, no body goes under the ground or falls before a blow, and the fight reaches him.
func _cardHigh(size: String, bh: float) -> void:
	var more: Dictionary = {"horde": true, "manyStarts": true, "startHeight": bh}
	var C := _match(more, size, {"p1": false, "p2": true})
	var push := SimIntent.new()
	push.mx = 1.0
	var x0: float = C.fighters[0].x
	SimCore.step(C, [push])
	_ok(C.fighters[0].state == "free" and SimWrap.sdx(x0, C.fighters[0].x) > 0.0, "%s, %.0f bh: the player moves at the first tick (%s, %.1f)" % [size, bh, C.fighters[0].state, SimWrap.sdx(x0, C.fighters[0].x)])
	SimCore.dispose(C)
	var S := _match(more, size, {"p1": false, "p2": true})
	var P = S.fighters[0]
	var y0: float = P.y
	var low: float = y0
	var swing: int = -1
	var under: int = 0
	var loose: int = 0
	for t in range(SWING_BY):
		SimCore.step(S)
		for e in S.out.fx:
			if swing < 0 and str(e.get("kind")) == "horde_wind":
				swing = t
		S.out.fx.clear()
		S.out.feed.clear()
		if swing < 0:
			low = minf(low, P.y)
		for k in range(S.fighters.size()):
			var f = S.fighters[k]
			if f.out:
				continue
			if swing < 0 and (f.state == "launched" or f.state == "down"):
				loose += 1
			if k > 0 and f.y < WorldTerrain.groundY(S, f.x) - 2.0:
				under += 1
	_ok(under == 0, "%s: no body of the other side is ever under the ground (%d body ticks)" % [size, under])
	_ok(swing >= 0, "%s: the first swing at him begins within %d ticks (at %d)" % [size, SWING_BY, swing])
	_ok(loose == 0 and low >= y0 - WorldBrunt.BH, "%s: before it he hangs where he was put and nobody is falling (sank %.1f bh, %d body ticks loose)" % [size, (y0 - low) / WorldBrunt.BH, loose])
	SimCore.dispose(S)


func _init() -> void:
	var air: Dictionary = {"manyStarts": true, "startHeight": 60}
	var G := _match({})
	var off := _match({"manyStarts": false, "startHeight": 60})
	if SimIntro.manyOn != true:
		_ok(SimIntro.manyOn == false, "main's data has many starts off")
	else:
		print("      not asked: the data has many starts on")
	_ok(off.startAir == 0.0 and off.fighters[0].y == G.fighters[0].y and off.fighters[1].y == G.fighters[1].y, "off: a setup with startHeight starts on the ground as without it")
	var A := _match(air)
	var y: float = _level(A, 60.0)
	_ok(A.startAir == 60.0 * WorldBrunt.BH and _at(A, y), "on, 60 body heights: both at %.0f (got %.0f and %.0f)" % [y, A.fighters[0].y, A.fighters[1].y])
	_ok(A.fighters[0].x == G.fighters[0].x and A.fighters[1].x == G.fighters[1].x, "over the same spots as the ground start")
	var H := _match(air)
	var h1 = SimHash.stateHash(H).gameplay
	H.startAir += WorldBrunt.BH
	_ok(SimHash.stateHash(H).gameplay != h1, "on: the height is in the state hash")
	_ok(SimHash.stateHash(off).gameplay == SimHash.stateHash(G).gameplay, "off: the state hashes as without startHeight")
	_run(A, 180)
	_ok(_at(A, y) and A.fighters[0].state == "free" and A.fighters[1].state == "free", "three seconds with nothing pressed: both still there, free (%.0f and %.0f)" % [A.fighters[0].y, A.fighters[1].y])
	var Ge := _match({"intro": true})
	_run(Ge, 900)
	_ok(Ge.intro.left <= 0 and int(Ge.storeN) > 0, "control: the entrance on the ground digs (%d marks in the planet's store)" % int(Ge.storeN))
	var Ae := _match({"intro": true, "manyStarts": true, "startHeight": 60})
	var ye: float = _level(Ae, 60.0)   # the level where they start, read before anything has run
	var xe: float = Ae.fighters[0].x
	var there: bool = false
	var gap: float = 0.0
	_where(Ae, xe, "at the start")
	for t in range(900):
		_run(Ae, 1)
		var from: float = maxf(absf(Ae.fighters[0].y - ye), absf(Ae.fighters[1].y - ye))
		there = there or from < 0.5
		if there:
			gap = maxf(gap, from)
	_ok(Ae.intro.left <= 0 and there and gap < 0.5, "the entrance in the air: both arrive at the start's level and never leave it (%.0f and %.0f, level %.0f, at most %.0f off)" % [Ae.fighters[0].y, Ae.fighters[1].y, ye, gap])
	_where(Ae, xe, "900 ticks on")
	print("      900 ticks on: slot 0 has moved %.0f along, and the level under them now reads %.0f" % [SimWrap.sdx(xe, Ae.fighters[0].x), _level(Ae, 60.0)])
	_ok(int(Ae.storeN) == 0 and Ae.craters.size() == 0, "and dig nothing (%d marks, %d craters)" % [int(Ae.storeN), Ae.craters.size()])
	var As := _match({"intro": "skip", "manyStarts": true, "startHeight": 12})
	_ok(_at(As, _level(As, 12.0)) and int(As.storeN) == 0, "the skipped entrance: both at 12 body heights, nothing dug")
	var Bg := _match({}, "")
	FighterData.quiet = true
	for bad in [200, -1, "high"]:
		var B := _match({"manyStarts": true, "startHeight": bad}, "")
		_ok(B.startAir == 0.0 and B.fighters[0].y == Bg.fighters[0].y and B.fighters[1].y == Bg.fighters[1].y, "startHeight %s is not taken: the match starts on the ground" % str(bad))
	FighterData.quiet = false
	SimCore.plantWet = [100.0]
	var W := _match(air, "")
	_ok(W.startWet == 0.0 and W.startMoved == 0 and SimCore.plantWet.size() == 1, "in the air the dry-start retry asks nothing (wet %.0f, moved %d)" % [W.startWet, W.startMoved])
	var Wg := _match({}, "")
	_ok((Wg.startMoved > 0 or Wg.startWet == 100.0) and SimCore.plantWet.is_empty(), "control: on the ground it asks, and moves if it can (moved %d, wet %.0f)" % [Wg.startMoved, Wg.startWet])
	SimCore.plantWet = []
	var P := _match({"horde": true, "manyStarts": true, "startHeight": 12}, "big", {"p1": false, "p2": true})
	var Pg := _match({"horde": true}, "big", {"p1": false, "p2": true})
	var py: float = _high(_under(P, 0) + 12.0 * WorldBrunt.BH)
	var others: int = 0
	for k in range(1, P.fighters.size()):
		others += 1 if P.fighters[k].y != Pg.fighters[k].y else 0
	_ok(P.hordeOn and absf(P.fighters[0].y - py) < 0.5 and others == 0, "Pile-On with one seat: the player at %.0f (got %.0f), the bodies away as on the ground (%d moved)" % [py, P.fighters[0].y, others])
	var card: Dictionary = WorldStarts.data().many
	_cardHigh("big", float(card.highBH))
	_cardHigh("small", float(card.highSmallBH))
	var K := _match(air)
	var dry: int = -1
	var wet: int = -1
	for i in range(SimConst.NC):
		var at: float = (float(i) + 0.5) * SimConst.COL
		if dry < 0 and WorldWater.surfaceAt(K, at) < WorldTerrain.groundY(K, at):
			dry = i
		if wet < 0 and WorldWater.surfaceAt(K, at) > WorldTerrain.groundY(K, at) + WorldBrunt.BH:
			wet = i
	_ok(dry >= 0 and wet >= 0, "the planet has dry land and water (columns %d, %d)" % [dry, wet])
	for c in [dry, wet]:
		var x: float = (float(c) + 0.5) * SimConst.COL
		for k in range(2):
			K.fighters[k].x = x
		var under: float = WorldWater.surfaceAt(K, x) if c == wet else WorldTerrain.groundY(K, x)
		_ok(absf(_high(SimIntro._airY(K)) - under - K.startAir) < 0.5, "over %s: 60 body heights above it (%.0f)" % ["water" if c == wet else "dry land", under])
	print("START HEIGHT: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
