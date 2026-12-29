extends RefCounted
## Tests only: the one row a check keeps on the NEW ground (the planet change) while the rest of it is pinned to today's planet (WorldPin.oldPlanet). A throw, a slam and a hit
## at a house on planet 4, big, each sent by the game's own launch (DirLaunch.doLaunch). The check starts its match with SETUP, calls send, steps and draws TICKS ticks its own
## way, then asks failed. Load it at run time (load(), it has no class_name).

const SETUP := {"horde": false, "intro": false, "planet": 4, "touch": 3, "planetGen": 3, "planetSize": "big"}
const KINDS := ["throw", "slam", "house"]
const TICKS := 300
const BH := 75.0


## A dry stretch from `from` on: no sea over it, and its two ends within two body heights of each other.
static func _dry(S: SimState, from: float) -> float:
	for i in range(600):
		var x: float = SimWrap.wrap(from + float(i) * 300.0)
		var wet: bool = false
		for k in range(-2, 21):
			if WorldTerrain.seaAt(S, SimWrap.wrap(x + float(k) * 150.0)):
				wet = true
				break
		if not wet and absf(WorldTerrain.groundY(S, SimWrap.wrap(x + 3000.0)) - WorldTerrain.groundY(S, x)) < 2.0 * BH:
			return x
	return from


## Sends fighter 0 by fighter 1 at tier 3: "throw" along the ground, "slam" straight down from 8 bh, "house" aimed at a building. Returns what failed() reads.
static func send(S: SimState, kind: String) -> Dictionary:
	var D = S.fighters[0]
	var A = S.fighters[1]
	A.tier = 3.0
	A.hp = 1.0e9
	D.hp = 1.0e9
	var force: float = 2000.0
	D.x = _dry(S, D.x)
	D.y = WorldTerrain.groundY(S, D.x)
	D.z = 0.0
	D.vx = 0.0
	D.vy = 0.0
	D.slide = 0.0
	D.aimB = -1
	var plan = null
	var house: int = -1
	if kind == "throw":
		var v: Array = DirLaunch.throwDir(S, D, 1.0, 20.0, A)
		plan = {"name": "THROW", "ux": float(v[0]), "uy": float(v[1]), "throw": true}
	elif kind == "slam":
		D.y += 8.0 * BH
		plan = {"name": "SLAM DOWN", "ux": 0.0, "uy": -1.0}
	else:
		var tried: int = 0
		for i in range(S.buildings.size()):
			var b = S.buildings[i]
			if not b.alive or float(b.pop) <= 0.0:
				continue
			D.x = SimWrap.wrap(b.x - 2600.0)
			D.y = WorldTerrain.groundY(S, D.x) + 150.0
			for cbi in WorldBrunt.candidates(S, D):
				plan = WorldBrunt.aim(S, A, D, S.buildings[cbi], force, 1.0 + A.ld.launch * (A.tier - 1.0))
				if plan != null:
					house = int(plan.brunt.b)
					break
			tried += 1
			if plan != null or tried >= 300:
				break
		if plan == null:
			return {"kind": kind, "why": "no house takes an aimed send (%d places tried)" % tried}
	var ground: Array = []
	for k in range(-5, 6):
		ground.append(WorldTerrain.groundY(S, SimWrap.wrap(D.x + float(k) * 30.0)))
	var st := {"kind": kind, "why": "", "x": D.x, "house": house, "hp": 0.0, "ground": ground, "records": int(S.storeN)}
	if house >= 0:
		st.hp = float(S.buildings[house].hp)
	DirLaunch.doLaunch(S, A, D, plan, force)
	return st


## "" when the send did what it says, else what it did instead.
static func failed(S: SimState, st: Dictionary) -> String:
	if st.why != "":
		return st.why
	var D = S.fighters[0]
	if st.kind == "throw":
		var went: float = absf(SimWrap.sdx(st.x, D.x)) / BH
		return "" if went >= 5.0 else "the thrown body went %.1f bh (5 or more)" % went
	if st.kind == "slam":
		var dug: float = 0.0   # read at the bowls the send itself made: a slam down a slope comes to rest, and may first touch, away from where it was sent
		for k in range(int(st.records), int(S.storeN)):
			if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_CRATER:
				var q: Array = WorldStore.centreOf(S, k)
				dug = maxf(dug, -WorldStore.heightDelta(S, q[0], q[1], q[2]))
		for k in range(-5, 6):   # and the ground's own drop at the points noted before the send: only this send happened since
			dug = maxf(dug, float(st.ground[k + 5]) - WorldTerrain.groundY(S, SimWrap.wrap(float(st.x) + float(k) * 30.0)))
		var kinds: Array = []
		for k in range(int(st.records), int(S.storeN)):
			kinds.append(int(S.store[k * WorldStore.STRIDE]))
		return "" if dug > 10.0 else "new record kinds %s; " % [kinds] + "the slam dug %.1f units (over 10): sent at x %.0f, he is now at x %.0f, y %.0f, state %s; records %d -> %d; craters only cut %s; ground at the send point %.0f -> %.0f" % [dug, st.x, D.x, D.y, D.state, st.records, int(S.storeN), str(WorldCraters.globeCutOnly()), float(st.ground[5]), WorldTerrain.groundY(S, st.x)]
	var b = S.buildings[st.house]
	return "" if (not b.alive or float(b.hp) < st.hp or int(D.flightHits) > 0) else "the sent body never struck house %d" % st.house
