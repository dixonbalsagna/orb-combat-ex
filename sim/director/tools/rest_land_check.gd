extends SceneTree
## Pile-On's turn between waves looks at the land first (data/fight/horde.json rest.swing.land, off; DirSwing._landPick, landOver). The hills are staged (DirSwing.landForTests), the choice is the game's own
## (DirSwing.atRest). Every row's control is the same ask with the switch off.
##   godot --headless --path . --script res://sim/director/tools/rest_land_check.gd

const BH: float = 75.0

var failed: int = 0
var S: SimState
var A
var fr: Dictionary


func _init() -> void:
	DirSwing.setRestForce(1)
	S = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	S.wallsOn = false
	A = S.fighters[0]
	for _t in range(400):
		A.hp = A.maxhp
		SimCore.step(S, [null, null, null, null, null])
	var lo: float = float(DirSwing._restCfg().minDeg)
	var cap: float = DirSwing.restMost(600)
	var mark: Dictionary = {}
	for k in range(int(SimConst.W / (4.0 * BH))):
		A.x = float(k) * 4.0 * BH
		A.y = SimFighter.floorFor(S, A, A.x, A.z)
		DirSwing.landForTests = func(_q): return 0.0
		mark = _ask(1, false)
		if mark.asked and mark.id >= 0:
			break
	_ok(mark.get("id", -1) >= 0, "a place where the turn goes to a landmark with the switch off (%s)" % str(mark))
	fr = DirSwing._frame(S, float(A.x))
	var flat: Dictionary = _ask(1, true)
	_ok(flat.asked and flat.deg == mark.deg, "flat land: on and off turn the same (%.1f, %.1f)" % [flat.deg, mark.deg])
	var h0: String = _hash(false)
	var land: Dictionary = DirSwing._restCfg().land
	DirSwing._restCfg().erase("land")
	var h1: String = _hash(null)
	DirSwing._restCfg()["land"] = land
	_ok(h0 == h1, "off, the state's hash is the same as with no such block in the data")
	DirSwing.landForTests = _hill.bind(float(mark.deg))
	var off: Dictionary = _ask(1, false)
	DirSwing.setLandForce(1)
	DirSwing.landReads = 0
	var on: Dictionary = _ask(1, true)
	var paid: int = DirSwing.landReads
	var at_mark: float = DirSwing.landOver(S, A.x, off.deg)
	var at_on: float = DirSwing.landOver(S, A.x, on.deg)
	_ok(off.deg == mark.deg and at_mark > 1.0, "  control, a hill where the landmark's turn ends: off still takes it (%.1f degrees, the hill %.1f body heights over the line)" % [off.deg, at_mark])
	_ok(on.asked and on.deg != off.deg and at_on <= 0.0, "a hill where the landmark's turn ends: on takes a free side (%.1f degrees, %.2f)" % [on.deg, at_on])
	_ok(_hash(true) != _hash(false), "  control: on and off then end in different states")
	DirSwing.landForTests = _hill.bind(float(mark.deg))
	_ask(1, true)
	DirSwing.landReads = 0
	_ask(1, true)
	_ok(paid > 0 and paid <= 63 * 12 and DirSwing.landReads == 0, "one choice reads %d heights; asked again from the same place, %d" % [paid, DirSwing.landReads])
	var want: float = -lerpf(lo, cap, 1.0 / 3.0)
	DirSwing.landForTests = _ring.bind(want)
	DirSwing._landAt = []   # (other land: nothing kept)
	var none: Dictionary = _ask(1, true)
	var least: float = INF
	for k in range(8):
		least = minf(least, DirSwing.landOver(S, A.x, (1.0 if k < 4 else -1.0) * lerpf(lo, cap, float(k % 4) / 3.0)))
	var got: float = DirSwing.landOver(S, A.x, none.deg)
	_ok(none.asked and got > 0.0 and got <= least, "land on every side: the lowest (%.1f degrees, %.2f body heights over; the lowest of the eight %.2f)" % [none.deg, got, least])
	DirSwing.lensBlindForTests = true
	DirSwing.landForTests = func(_q): return 0.0
	DirSwing._landAt = []   # (other land: nothing kept)
	var b0: Dictionary = _ask(1, false)
	var b1: Dictionary = _ask(1, true)
	DirSwing.lensBlindForTests = false
	_ok(b0.asked == b1.asked and (not b0.asked or b0.deg == b1.deg), "no landmark in reach, flat land: on turns as off does (%.1f, %.1f)" % [b1.deg, b0.deg])
	DirSwing.landForTests = Callable()
	DirSwing.setLandForce(1)
	var seam: float = 0.0
	for t in [-90.0, 45.0, 135.0]:
		var w0: float = DirSwing.landOver(S, 0.0, t)
		seam = maxf(seam, absf(w0 - DirSwing.landOver(S, SimConst.W - 1.0, t)))
	_ok(seam < 0.000001, "the seam, the planet's own land: the same from both sides (%.6f apart)" % seam)
	DirSwing.setLandForce(-1)
	DirSwing.setLensForce(-1)
	DirSwing.setRestForce(-1)
	print("REST LAND: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


## One ask of the rest, as at its start: what it turned to. land null: as the data has it.
func _ask(lens: int, land) -> Dictionary:
	DirSwing.setLensForce(lens)
	if land != null:
		DirSwing._landForce = 1 if land else 0
	else:
		DirSwing._landForce = -1
	S.swing.active = false
	DirSwing._s(S, DirSwing.W_LAST, 0)
	S.out.fx.clear()
	DirSwing.atRest(S, 600, 600)
	var r: Dictionary = {"asked": S.swing.active, "deg": 0.0, "id": DirSwing._g(S, DirSwing.W_PLACE) - 1}
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "rest":
			r.deg = float(e.amount)
	S.out.fx.clear()
	return r


func _hash(land) -> String:
	var snap = NetSnapshot.take(S)
	_ask(1, land)
	var h: String = SimHash.stateHash(S).gameplay
	NetSnapshot.restore(S, snap)
	SimField.bindStep(S)
	A = S.fighters[0]
	return h


func _where(q: Array) -> Array:
	var M: Array = fr.M
	return [DirSwing._phi(q, fr), WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R / BH]


## A hill 12 body heights high in front of the line as it stands after `turn`, 3 to 10 body heights out.
func _hill(q: Array, turn: float) -> float:
	var w: Array = _where(q)
	return 12.0 * BH if w[1] > 3.0 and w[1] < 10.0 and absf(DirSwing._wrap180(float(w[0]) - turn - 90.0)) < 30.0 else 0.0


## Land on every side, lowest in front of the line as it stands after `turn`.
func _ring(q: Array, turn: float) -> float:
	var w: Array = _where(q)
	return BH * (12.0 - 6.0 * cos(deg_to_rad(DirSwing._wrap180(float(w[0]) - turn - 90.0)))) if w[1] > 3.0 and w[1] < 10.0 else 0.0
