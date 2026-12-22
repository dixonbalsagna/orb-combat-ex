extends "res://sim/world/tools/check_base.gd"
## A fast body slides out (docs/world/ground-contact.md; contact.json tumble.endBelow and holdSeconds): with the switch at 900, neither the journey's caps nor the tumble's time limit stops it at 900 u/s or more.
## Ends on "SLIDE OUT: N check(s) failed". Runs with or without the trench (sim/world/trench.gd): where it is there, every row runs with it off and on.
##   godot --headless --path . --script res://sim/world/tools/slide_out_check.gd [-- --negative-control]
## Runs both ways whatever the data says: at 900 (the rule) and off (0 in the data: the limits end a body at any speed, as before).
## The negative control leaves the rule off in the at-900 rows: they must fail.

const TRENCH := "res://sim/world/trench.gd"

var bad: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _mk() -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## The flattest dry stretch of the ring with nothing standing on it, 220 columns (94 body heights) of it: {x, step: the most one column differs from the next, units}.
func _flat(S: SimState) -> Dictionary:
	var H := PackedFloat64Array()
	H.resize(SimConst.NC)
	for i in range(SimConst.NC):
		H[i] = WorldTerrain.groundY(S, float(i) * SimConst.COL)
	var out := {"x": S.fighters[0].x, "step": 1.0e9}
	for s0 in range(0, SimConst.NC, 8):
		var worst: float = 0.0
		for k in range(-8, 220):
			var a: int = posmod(s0 + k, SimConst.NC)
			if WorldTerrain.seaAt(S, float(a) * SimConst.COL):
				worst = 1.0e9
				break
			worst = maxf(worst, absf(H[posmod(a + 1, SimConst.NC)] - H[a]))
			if worst >= out.step:
				break
		if worst < out.step and WorldStructures.along(S, SimWrap.wrap(float(s0 - 8) * SimConst.COL), SimWrap.wrap(float(s0 + 220) * SimConst.COL), 10.0).is_empty():
			out = {"x": float(s0) * SimConst.COL, "step": worst}
	return out


## Makes the stretch dead level (the deform layer, the one craters write), so the rows ask about the limits and not the ground.
func _level(S: SimState, x: float) -> float:
	var c0: int = int(floor(x / SimConst.COL))
	var h: float = 1.0e9   # its lowest column: the ground is only ever dug down to it, as a crater would (a raised column would be cut back by the slide's own furrow)
	for k in range(-10, 222):
		h = minf(h, WorldTerrain.groundY(S, float(posmod(c0 + k, SimConst.NC)) * SimConst.COL))
	for k in range(-10, 222):
		var i: int = posmod(c0 + k, SimConst.NC)
		S.deform[i] += h - WorldTerrain.groundY(S, float(i) * SimConst.COL)
	var worst: float = 0.0
	for k in range(-8, 220):
		worst = maxf(worst, absf(WorldTerrain.groundY(S, float(posmod(c0 + k, SimConst.NC)) * SimConst.COL) - h))
	return worst


## A body at `speed` on the flat stretch with `contacts` contacts and `jt` ticks of journey behind it, either coming down (8 degrees; with 2 contacts that landing is its third, the cap) or already sliding
## (`rolled` >= 0: tumbling, that many ticks of the tumble behind it; -2: skidding). {enter: its speed going into the tick the journey ended on, ticks, off: ticks more than 2 units off the ground while
## the caps hold it, hit: a wall or a slam stopped it, ended}
func _go(speed: float, contacts: int, jt: int, rolled: int = -1) -> Dictionary:
	var S := _mk()
	S.powerOn = true
	var f = S.fighters[1]
	var x: float = _flat(S).x
	_level(S, x)
	f.launchBy = S.fighters[0]
	f.launchT = 1.0
	f.launchTier = 3.0
	f.launchSpecial = false
	f.slideFeet = false
	f.state = "launched"
	f.x = x
	f.slide = 0.0
	f.tumbleT = -1
	f.bounces = 0.0
	f.jContacts = contacts
	f.jT = jt
	f.jV0 = speed   # the blow's energy: a journey never turns a fall into more than a share of it
	f.jLips = 0
	f.hopped = false
	f.stateT = 0.0
	f.vx = speed
	if rolled == -1:
		f.y = WorldTerrain.groundY(S, x) + 2.0
		f.vy = -speed * tan(deg_to_rad(8.0))
	else:
		f.y = WorldTerrain.groundY(S, x)
		f.vy = 0.0
		f.slide = speed
		f.tumbleT = maxi(rolled, -1)
	var r := {"enter": 0.0, "ticks": 0, "off": 0, "hit": false, "ended": false, "kind": ""}
	for _t in range(900):
		var v0: float = f.slide if f.slide > 0.0 else absf(f.vx) / maxf(0.001, f.launchT)
		S.out.fx.clear()
		WorldContact.stepFighter(S, f, SimConst.DT)
		S.tick += 1
		r.ticks += 1
		r.enter = v0
		for e in S.out.fx:
			if String(e.type) == "journey_end":
				r.ended = true
				r.kind = String(e.kind)
				r.hit = r.kind in ["wall", "slam"]
		if r.ended or f.state != "launched":
			break
		if (f.jContacts >= 3 or f.jT >= WorldContact.K_MAXT) and f.slide <= 0.0 and f.tumbleT < 0:   # in the air again (the ground it carves under itself isn't a hop)
			r.off += 1
	SimCore.dispose(S)
	return r


func _rows(on: String) -> void:
	var limit: float = 900.0
	var slack: float = 60.0   # one tick of braking above the line it goes down under
	var cases: Array = [[1760.0, 2, 60, -1, "the third contact as it lands, 1,760 u/s"], [2481.0, 2, 60, -1, "the third contact as it lands, 2,481 u/s"], [2481.0, 1, WorldContact.K_MAXT - 2, -2, "the 4 s cap arriving mid-slide, 2,481 u/s"], [2481.0, 1, 90, WorldContact.K_TUMT - 2, "the tumble's 1.2 s running out, 2,481 u/s"]]
	WorldContact.K_ENDBELOW = 1.0e18 if control else limit
	for c in cases:
		var r := _go(c[0], c[1], c[2], c[3])
		ok(r.ended and not r.hit and r.enter < limit + slack and r.off == 0, "%sat 900, %s: it slides out on the ground and goes down slow (%.0f u/s into its last tick, %d ticks, %d in the air, ends %s)" % [on, c[4], r.enter, r.ticks, r.off, r.kind])
	var bound: int = WorldContact.K_MAXT + WorldContact.K_HOLDT
	var b := _go(2481.0, 3, bound)
	ok(b.ended and b.ticks <= WorldContact.K_TAILT + 2, "%sat 900, past %.0f s of journey the limits end it at any speed, so no downhill holds it (%d ticks more)" % [on, float(bound) * SimConst.DT, b.ticks])
	WorldContact.K_ENDBELOW = INF   # what 0 in the data loads as
	for c in cases:
		var r := _go(c[0], c[1], c[2], c[3])
		ok(r.ended and r.enter > limit + slack and r.ticks <= WorldContact.K_TAILT + 2, "%soff, %s: it goes down still fast, as before (%.0f u/s after %d ticks, ends %s)" % [on, c[4], r.enter, r.ticks, r.kind])


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	ok(WorldContact.errors().is_empty(), "contact.json loads")
	var said: float = float(JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/contact.json")).tumble.endBelow)
	ok(WorldContact.K_ENDBELOW == (said if said > 0.0 else INF), "the data's %.0f loads as %s" % [said, "off" if said <= 0.0 else "the speed"])
	var h0: String = WorldContact.dataHash()
	WorldContact.setSlideOut(true, 900.0)
	var h1: String = WorldContact.dataHash()
	ok(WorldContact.K_ENDBELOW == 900.0 and (said == 900.0 or h1 != h0), "turned on for a process, it reads 900 and the data's hash says so")
	WorldContact.setSlideOut(false)
	ok(WorldContact.K_ENDBELOW == (said if said > 0.0 else INF) and WorldContact.dataHash() == h0, "and turned back, both are the data's again")
	var S0 := _mk()
	WorldContact.K_FUR[2] = 0.0   # no furrow of its own: these rows are about the limits (a slide can catch on the groove it has just cut, which ends it as a wall and is not the limits' doing)
	var off: float = _level(S0, _flat(S0).x)
	SimCore.dispose(S0)
	ok(off < 1.0, "level ground to run on: within %.2f units over 90 body heights" % off)
	var T = load(TRENCH) if ResourceLoader.exists(TRENCH) else null
	if T == null:
		_rows("")
	else:
		for on in [false, true]:
			T.setOn(on)
			_rows("trench %s: " % ("on" if on else "off"))
		T.setOn(false)
	print("SLIDE OUT: %d check(s) failed" % bad)
	end_check(0 if bad == 0 else 1)
