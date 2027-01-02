extends SceneTree
# horde-default: one staged throw at a time; it runs on main's data and in Orb's state
## contact.json area.reach (a landing's blast harms no house farther than this from its spot), on the real landing path: a body is sent straight
## down into a downtown twice, at forms 1 to 4, with the limit off and on.
##   godot --headless --path . --script res://sim/world/tools/landing_reach_check.gd
const BH: float = 75.0
const STRETCH: Array = [0.0, -12.0, 12.0, -6.0, 6.0, 0.0]   # the landings of one stretch, body heights from the densest spot

var fails: int = 0
var CAP: float = 0.0   # the data's reach, units
var FAR: float = 0.0   # a body height past it


func _say(ok: bool, what: String) -> void:
	print("%s %s" % ["  ok  " if ok else "FAIL  ", what])
	if not ok:
		fails += 1


## A stretch of slams in one downtown. Returns the houses that lost hit points, the times a landing hurt one at FAR or more from it, the felled, and the ground.
func _differ(a: PackedByteArray, b: PackedByteArray) -> int:
	var n: int = absi(a.size() - b.size())
	for i in range(mini(a.size(), b.size())):
		if a[i] != b[i]:
			n += 1
	return n


func _run(form: float, cap: float, bare: bool = false) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {}, {"intro": false})
	WorldContact.K_REACH = cap
	var best = null
	var most: int = -1
	for b in S.buildings:
		var c: int = 0
		for o in S.buildings:
			if absf(SimWrap.sdx(b.x, o.x)) < 1500.0:
				c += 1
		if c > most:
			most = c
			best = b
	var mid: float = best.x
	if bare:   # no house standing: the ground then holds the blast's own craters and no heap
		for b in S.buildings:
			b.alive = false
	var fresh: PackedByteArray = var_to_bytes([S.deform, S.store])   # on a field world the craters are the store's records, not deform
	var D = S.fighters[0]
	var A = S.fighters[1]
	var hp0: Array = []
	for b in S.buildings:
		hp0.append([b.hp, b.alive])
	var spots: Array = []
	var far: int = 0
	for k in range(STRETCH.size()):
		var at: float = SimWrap.wrap(mid + float(STRETCH[k]) * BH)
		A.tier = form
		D.hp = 1.0e9
		D.state = "free"
		D.x = at
		D.y = WorldTerrain.groundY(S, at) + 900.0
		D.vx = 0.0
		D.vy = 0.0
		var hpWas: Array = []
		for b in S.buildings:
			hpWas.append(b.hp)
		S.out.fx.clear()
		DirLaunch.doLaunch(S, A, D, {"ux": 0.05, "uy": -1.0, "fm": 1.0}, 2400.0)
		var g: int = 0
		var spot: Array = []
		while D.state == "launched" and g < 900:
			SimFighter.stepLaunched(S, D, SimConst.DT)
			if spot.is_empty() and D.y <= WorldTerrain.groundY(S, D.x) + 120.0:
				spot = [D.x, D.z]
			S.out.fx.clear()
			g += 1
		if spot.is_empty():
			spot = [D.x, D.z]
		spots.append(spot)
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if b.hp < float(hpWas[i]) - 0.001 and Vector2(maxf(0.0, absf(SimWrap.sdx(float(spot[0]), b.x)) - b.w / 2.0), maxf(0.0, absf(float(spot[1]) - b.z) - SimBox.halfZ(b))).length() >= FAR:
				far += 1
	var hurt: int = 0
	var inFelled: int = 0   # of the felled, those within the data's reach of one of the landings
	var felled: int = 0
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if b.hp >= float(hp0[i][0]) - 0.001:
			continue
		hurt += 1
		if hp0[i][1] and not b.alive:
			felled += 1
			for sp in spots:
				if Vector2(maxf(0.0, absf(SimWrap.sdx(float(sp[0]), b.x)) - b.w / 2.0), maxf(0.0, absf(float(sp[1]) - b.z) - SimBox.halfZ(b))).length() <= CAP:
					inFelled += 1
					break
	var ground: PackedByteArray = var_to_bytes([S.deform, S.store])
	SimCore.dispose(S)
	return {"inFelled": inFelled, "hurt": hurt, "far": far, "felled": felled, "ground": ground, "dug": ground != fresh, "houses": most}


func _init() -> void:
	var j: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/contact.json"))
	CAP = float(j.area.reach.bh) * BH
	FAR = CAP + BH
	var farOff: int = 0
	for t in [1, 2, 3, 4]:
		var off: Dictionary = _run(float(t), 0.0)
		var on: Dictionary = _run(float(t), CAP)
		farOff += int(off.far)
		var kept: float = float(on.hurt) / float(maxi(1, int(off.hurt)))
		print("     form %d: houses hurt %d off, %d on (kept %.0f in 100); felled %d off, %d on; past the reach %d off, %d on; %d houses within 20 bh of the spot" % [t, off.hurt, on.hurt, 100.0 * kept, off.felled, on.felled, off.far, on.far, off.houses])
		print("     form %d: felled within the reach of a landing: %d off, %d on" % [t, off.inFelled, on.inFelled])
		_say(int(off.felled) > 0, "form %d: today the stretch brings houses down at all (%d)" % [t, off.felled])
		_say(5 * int(on.inFelled) >= 4 * int(off.inFelled), "form %d: within the reach the stretch fells at least 8 in 10 of today's (%d of %d)" % [t, on.inFelled, off.inFelled])
		_say(3 * int(on.felled) >= 2 * int(off.felled), "form %d: and everything together at least two thirds (%d of %d)" % [t, on.felled, off.felled])
		_say(int(on.far) == 0, "form %d: with the limit on no house %.0f bh or more away is hurt (%d)" % [t, FAR / BH, on.far])
		# A fallen house's rubble is ground too where heaps are not records (main's rows), and fewer fall with the limit on: the craters are compared with none standing.
		var bare0: Dictionary = _run(float(t), 0.0, true)
		var bare1: Dictionary = _run(float(t), CAP, true)
		var again: Dictionary = _run(float(t), 0.0, true)   # the same run a second time: whether two runs can be held to the byte at all
		print("     form %d, no house standing: bytes of ground that differ, cap off and on %d, cap off twice %d" % [t, _differ(bare0.ground, bare1.ground), _differ(bare0.ground, again.ground)])
		_say(bare0.ground == again.ground, "form %d: the same run twice gives the same ground (no house standing)" % t)
		_say(bare0.dug and bare0.ground == bare1.ground, "form %d: the crater is the same byte for byte (no house standing, so no heap)" % t)
	_say(farOff > 0, "control: with the limit off some house %.0f bh or more away is hurt (%d)" % [FAR / BH, farOff])
	print("LANDING REACH CHECK: %s (%d failed)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails > 0 else 0)
