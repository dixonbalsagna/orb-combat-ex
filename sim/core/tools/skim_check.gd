extends SceneTree
## A skim off the water is for a body that arrives from above. One that is already under the surface (it slid in along the bed, which marks nothing) is not
## put on the surface and thrown back up (World's contact.gd, moveAir).
##   godot --headless --path . --script res://sim/core/tools/skim_check.gd
## One tick of the air step for one body, over the deepest level spot of planet 7: under the surface, then just above it. Without the mend the first row fails.

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		bad += 1


func _init() -> void:
	SimInputData.load_and_apply()
	WorldContact.data()
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "planetGen": 3, "planetSize": "medium"})
	var x: float = 0.0
	var room: float = 0.0   # water over the ground, as the air step reads the surface
	for i in range(SimConst.NC):
		var at: float = (float(i) + 0.5) * SimConst.COL
		var s: float = WorldWater.surfaceAt(S, at)
		if s == WorldWater.DRY:
			continue
		var d: float = s - WorldTerrain.groundY(S, at)
		if d > room:
			room = d
			x = at
	ok(room >= 3.0 * SimDepth.BH, "there is deep water to stage it in: %.0f units" % room)
	var top: float = WorldWater.surfaceAt(S, x)

	var b = WorldContact.launchBody(x, top - 2.0 * SimDepth.BH, 2000.0, -400.0, 1.0, 3.0, false)
	var ev: Array = []
	WorldContact.moveAir(S, b, SimConst.DT, ev)
	ok(b.y < top - SimDepth.BH and not _has(ev, "skim") and not _has(ev, "enter"), "already under, leaving the bed: it stays under (%.0f units below the surface), no splash there, no skim" % (WorldWater.surfaceAt(S, b.x) - b.y))
	ok(b.wet, "and it is known to be in the water from then on")

	var c = WorldContact.launchBody(x, top + 5.0, 2000.0, -600.0, 1.0, 3.0, false)
	ev = []
	WorldContact.moveAir(S, c, SimConst.DT, ev)
	ok(_has(ev, "enter") and _has(ev, "skim") and c.vy > 0.0, "arriving from above, flat and fast: it splashes and skims as before (%.0f a second upward)" % c.vy)

	# wading, thrown flat: the feet are under, but it is water a fighter stands in, so it splashes and skims. The control takes the mend out (no water counts as wading)
	var wx: float = -1.0
	for i in range(SimConst.NC):
		var at2: float = (float(i) + 0.5) * SimConst.COL
		var s2: float = WorldWater.surfaceAt(S, at2)
		if s2 != WorldWater.DRY and WorldFill.wading(S, at2) and s2 - WorldTerrain.groundY(S, at2) >= 12.0:
			wx = at2
			break
	ok(wx >= 0.0, "there is wading water to stage it in")
	if OS.get_cmdline_user_args().has("--negative-control"):
		WorldFill.K_WADE = 0.0
	var w = WorldContact.launchBody(wx, WorldWater.surfaceAt(S, wx) - 8.0, 2000.0, -100.0, 1.0, 3.0, false)
	ev = []
	WorldContact.moveAir(S, w, SimConst.DT, ev)
	ok(_has(ev, "enter") and _has(ev, "skim"), "wading and thrown flat: it splashes and skims (at %.0f)" % wx)
	print("SKIM CHECK: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


func _has(ev: Array, k: String) -> bool:
	for e in ev:
		if e.k == k:
			return true
	return false
