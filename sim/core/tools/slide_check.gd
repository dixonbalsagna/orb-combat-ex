extends SceneTree
## A sliding body stays on its ground (sim/world/contact.gd stepFighter): what comes down under it in a tick, a house's rubble, carries it up
## and it slides on. Without that the leave test reads the gap as a steep ramp and throws it off the heap.
##   godot --headless --path . --script res://sim/core/tools/slide_check.gd [-- --negative-control]
## Four pack bodies sent through houses (flat, fast and slower, down from high up, on a slope), and one fighter along ramps written into the ground, rising and
## falling, thrown and not. Run it on main's data. The sends prove the carry (two of them are thrown off without it); the ramps hold the rule on slopes and
## pass without it too. Sliding ticks only. --negative-control turns the carry off (WorldContact.CARRY): the sends must then fail.

const SENDS: Array = [["sent flat", {}], ["sent flat, slower", {"vx": -1500.0}], ["sent down from high up", {"up": 500.0, "vy": -2600.0}], ["sent on a slope", {"slope": true}]]
const COL0: int = 3000
const FOOT: float = 3000.0
const UNDER: float = -2.0   # a sliding body is never further under its floor than this
const RISE: float = 2.0   # the ground under it going up more than this in a tick is rubble (or a heap) coming down under it
const NEAR: int = 8   # columns sampled each side of the body ahead of a tick

var bad: int = 0


func ok(c: bool, what: String) -> void:
	print("ok    " if c else "FAIL  ", what)
	if not c:
		bad += 1


func _init() -> void:
	SimInputData.load_and_apply()
	WorldTrench.setOn(true)
	WorldCraters.setCutOnly(true)
	if OS.get_cmdline_user_args().has("--negative-control"):
		_control()
	else:
		_sends()
		_ramps()
	print("SLIDE CHECK: %d check(s) failed" % bad)
	quit(1 if bad > 0 else 0)


func _sends() -> void:
	var met: int = 0
	for row in SENDS:
		var r: Dictionary = _send(row[1])
		ok(r.sliding > 0 and r.under == 0, "%s: %d sliding ticks, %d of them more than 2 under the floor (worst %.1f)" % [row[0], r.sliding, r.under, r.worst])
		if r.met > 0:
			met += 1
			ok(r.thrown == 0, "%s: rubble came up under it %d time(s), and it was neither thrown up nor stopped (%s)" % [row[0], r.met, r.said])
	ok(met > 0, "rubble came down under the slide in %d of %d sends (with none, the rows above prove nothing)" % [met, SENDS.size()])


func _control() -> void:
	WorldContact.CARRY = false
	var under: int = 0
	var thrown: int = 0
	for row in SENDS:
		var r: Dictionary = _send(row[1])
		under += int(r.under)
		thrown += int(r.thrown)
		print("      %s without the carry: %d sliding tick(s) under, thrown or stopped %d time(s) (%s)" % [row[0], r.under, r.thrown, r.said])
	WorldContact.CARRY = true
	ok(under > 0, "without the carry, sliding bodies go under the rubble (%d ticks)" % under)
	ok(thrown > 0, "without the carry, a slide is thrown or stopped by the rubble of the houses it brought down (%d)" % thrown)


func _ramps() -> void:
	for thrown in [false, true]:
		for slope in [0.12, 0.25, -0.25]:
			var S: SimState = SimCore.createSim()
			SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"intro": false, "horde": false, "walls": false, "planet": 7, "planetGen": 3, "planetSize": "medium"})
			for k in range(-400, 80):   # level behind COL0, then rising or falling toward -x, the way the body goes
				var c: int = posmod(COL0 + k, SimConst.NC)
				var want: float = FOOT + slope * SimConst.COL * float(clampi(-k, 0, 100 if slope > 0.0 else 300))
				S.deform[c] += want - WorldTerrain.groundY(S, float(c) * SimConst.COL)
			var M = S.fighters[0]
			var A = S.fighters[1]
			M.x = SimWrap.wrap(float(COL0 + 6) * SimConst.COL)
			M.y = FOOT + 20.0
			A.x = SimWrap.wrap(M.x + 900.0)
			A.y = FOOT + 2000.0
			DirLaunch.doLaunch(S, A, M, {"name": "DRIVE DOWN", "ux": -1.0, "uy": -0.2, "s": 0.0, "throw": thrown}, 3000.0, false, 0)
			M.vx = -3000.0
			M.vy = -500.0
			var r: Dictionary = _follow(S, M, 150)
			ok(r.sliding > 0 and r.under == 0, "%s along a ramp of %.2f: %d sliding ticks, %d more than 2 under (worst %.1f)" % ["thrown" if thrown else "launched", slope, r.sliding, r.under, r.worst])
			SimCore.dispose(S)


func _tick(S: SimState) -> void:
	SimCore.step(S, null)
	S.out.fx.clear()
	S.out.feed.clear()


## Animation's staging (docs/animation/pending/slide-every-body): a pack body felled by the sim's own fall, then placed and sent by hand.
func _send(o: Dictionary) -> Dictionary:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": true, "intro": false, "hordeFlight": false})
	var G = null
	var ticks: int = 0
	while ticks < 600 and G == null:
		_tick(S)
		ticks += 1
		var cand = S.fighters[2]
		if cand.hd.phase == 2 and not cand.out and ticks > 150:
			G = cand
	if G == null:
		SimCore.dispose(S)
		return {"sliding": 0, "under": 0, "worst": 0.0, "met": 0, "thrown": 0, "said": "no body to send"}
	var x0: float = 0.0
	while x0 < float(SimConst.NC) * SimConst.COL:
		var g0: float = WorldTerrain.groundY(S, x0)
		var rise: float = WorldTerrain.groundY(S, x0 - 400.0) - g0
		if g0 > 40.0 and WorldWater.depthAt(S, x0) <= 0.0 and (absf(rise) > 50.0 and absf(rise) < 100.0 if o.has("slope") else absf(rise) < 20.0 and absf(WorldTerrain.groundY(S, x0 - 900.0) - g0) < 40.0):
			break
		x0 += 100.0
	var P = S.fighters[0]
	P.x = SimWrap.wrap(x0 + 900.0)
	P.y = WorldTerrain.groundY(S, P.x)
	G.x = SimWrap.wrap(x0 + 60.0)
	G.y = P.y
	DirHorde._fell(S, P, G, 3)
	G.x = x0
	G.y = WorldTerrain.groundY(S, x0) + float(o.get("up", 20.0))
	G.z = 0.0
	G.vx = float(o.get("vx", -3000.0))
	G.vy = float(o.get("vy", -500.0))
	G.aimB = -1
	var out: Dictionary = _follow(S, G, 220)
	SimCore.dispose(S)
	return out


## Follows the body: its sliding ticks under the floor, the ticks rubble came up under it, and whether it was thrown up or stopped dead on the tick
## after each. A hop off a heap's far side is the usual crest rule and passes: the fault throws it up at its own speed, a heap's side at far less.
func _follow(S: SimState, G, ticks: int) -> Dictionary:
	var out: Dictionary = {"sliding": 0, "under": 0, "worst": 0.0, "met": 0, "thrown": 0, "said": ""}
	var risen: bool = false
	var speed: float = 0.0
	for t in range(ticks):
		var c: int = int(floor(SimWrap.wrap(G.x) / SimConst.COL))
		var was: Dictionary = {}
		for k in range(-NEAR, NEAR + 1):
			var i: int = posmod(c + k, SimConst.NC)
			was[i] = WorldTerrain.groundY(S, float(i) * SimConst.COL, G.z)
		var z: float = G.z
		_tick(S)
		if G.state != "launched" and G.state != "down":
			break
		if risen:   # the tick after rubble came up: not thrown up, and not stopped from a fast slide
			var kept: bool = G.vy < 0.8 * speed and not (speed > 300.0 and absf(G.vx) < 0.5 * speed)
			if not kept:
				out.thrown += 1
			out.said += "%sslide %.0f, up %.0f, along %.0f from %.0f" % ["; " if out.said != "" else "", G.slide, G.vy, absf(G.vx), speed]
			risen = false
		if G.slide <= 0.0:
			continue
		out.sliding += 1
		var h: float = G.y - WorldWater.floorAt(S, G.x, G.z)
		out.worst = minf(out.worst, h)
		if h < UNDER:
			out.under += 1
		var here: int = int(floor(SimWrap.wrap(G.x) / SimConst.COL))
		for i in [here, posmod(here + 1, SimConst.NC)]:
			if was.has(i) and WorldTerrain.groundY(S, float(i) * SimConst.COL, z) - float(was[i]) > RISE:
				risen = true
		if risen:
			out.met += 1
			speed = absf(G.vx)
	return out
