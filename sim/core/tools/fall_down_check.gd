extends SceneTree
## A body down or sliding over ground dug away falls (trial row fall_when_down). The switch off is the control: the jump.
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _new(on: bool, slide: bool) -> SimState:
	var S := SimState.new()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 1, "planetGen": 3, "fallWhenDown": on})
	var f = S.fighters[0]
	f.y = WorldTerrain.groundY(S, f.x)
	f.vx = 0.0
	f.vy = 0.0
	if slide:
		WorldSlide.begin(S, f, S.fighters[1], 4500.0, 1.0)
		f.launchBy = S.fighters[1]
		f.launchT = 1.0
		f.vx = 4500.0
	else:
		f.state = "down"
		f.stateT = 0.0
		f.embedT = 0
	return S


## Digs under P1; how far the floor there went.
func _dig(S: SimState, r: float, depth: float) -> float:
	var x: float = S.fighters[0].x
	var g0: float = WorldTerrain.groundY(S, x)
	SimField.pointAt(S, x)
	WorldStore.add(S, SimField.ox, SimField.oy, SimField.oz, r, depth, 0.0, 1.0, 0, 0, S.T, 0)
	return g0 - WorldTerrain.groundY(S, x)


## Steps P1 n times; the most it went down in one tick.
func _go(S: SimState, n: int) -> float:
	var f = S.fighters[0]
	var most: float = 0.0
	for i in range(n):
		var y0: float = f.y
		SimFighter.stepFighter(S, f, SimConst.DT)
		most = maxf(most, y0 - f.y)
	return most


func _init() -> void:
	for on in [true, false]:
		var L := _new(on, false)
		var d: float = _dig(L, 300.0, 150.0)
		var m: float = _go(L, 40)
		var f = L.fighters[0]
		_ok(d > 80.0, "the hole under the lying body is %.0f deep" % d)
		if on:
			_ok(m <= 20.0 and absf(f.y - WorldTerrain.groundY(L, f.x)) < 0.01, "lying: falls (most %.1f a tick) and lands" % m)
		else:
			_ok(m >= 80.0, "lying, control, switch off: jumps %.0f in one tick" % m)
		var T := _new(on, true)
		var x0: float = T.fighters[0].x
		var dd: float = _dig(T, 500.0, 60.0)
		var m2: float = _go(T, 10 if on else 1)
		_ok(dd > 40.0, "the hole under the sliding body is %.0f deep" % dd)
		if on:
			_ok(m2 <= 20.0 and T.fighters[0].slide > 0.0 and absf(SimWrap.sdx(x0, T.fighters[0].x)) > 300.0, "sliding: falls (most %.1f a tick), still sliding, keeps its speed along" % m2)
		else:
			_ok(m2 > 37.5, "sliding, control, switch off: jumps %.0f in one tick" % m2)
	var G := _new(true, false)
	G.fighters[0].stateT = 0.74
	_dig(G, 300.0, 150.0)
	_go(G, 10)
	_ok(G.fighters[0].state == "down", "getting up waits for the landing")
	var A := _new(true, false)
	_dig(A, 300.0, 150.0)
	_go(A, 10)
	var snap = NetSnapshot.take(A)
	_go(A, 30)
	var h1: String = str(SimHash.collect(A, "gameplay"))
	NetSnapshot.restore(A, snap)
	_go(A, 30)
	var B := _new(true, false)
	_dig(B, 300.0, 150.0)
	_go(B, 40)
	_ok(str(SimHash.collect(A, "gameplay")) == h1 and str(SimHash.collect(B, "gameplay")) == h1, "a rollback in mid-fall and a second machine end the same")
	var ends: Array = []
	for on in [true, false]:
		var W := _new(on, true)
		_go(W, 240)
		ends.append([W.fighters[0].x, W.fighters[0].y, W.fighters[0].vx])
	_ok(ends[0] == ends[1], "a long ordinary slide, its own trench and all, ends the same on and off: %s %s" % [str(ends[0]), str(ends[1])])
	print("%d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
