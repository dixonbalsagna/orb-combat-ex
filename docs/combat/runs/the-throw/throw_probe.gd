extends SceneTree
## Which send a full hold of the right stick really gives, and the skid it makes (docs/combat/the-throw.md sections 2, 3 and 6). Combat's own
## reading; QA's rows are docs/qa/throw-acceptance.md. NOT in CI. Copy it into a scratch tree's sim/director/tools and run it there:
##   godot --headless --path <tree> --script res://sim/director/tools/zz_throw_probe.gd [-- --tries=10 --dirs=toward,down --tiers=1,2,3,4 --deg=10 --dry --later=0 --up=0 --stage=2,6]
## The press is a press: the stick is held through the input until his top stage, then let go, beside a rival standing on the ground who does
## nothing. Ten open spots, both facings. Every throw prints its own line; the counts come after. A hold that sent nobody is counted as such.
## Where the length goes: from the speed he touches with, the same braking is run on level ground, then along the real ground as it lay before
## the throw without ever leaving it. Level less that is the slope's share; that less the real skid is the bumps' (leaving the ground, landing
## again) and his own trench's. --dry digs no trench, so the two runs together split those last two. --later: that many seconds pass first, so
## the planner's straight slam is due (every 30 s, at tiers 3 and 4). --up: both start that many bh over the ground.
## Every take-off prints the ground's slope behind him, just ahead (the column the game reads) and past that, and one cause of three: his own
## trench (on the ground as it lay he'd have stayed down); the boost alone (he'd have stayed down if the sideways boost counted in his fall down
## the slope too); or a crest. --stage: no natural spots, but a smooth slope that many degrees down, laid from the thrower's feet for 110 bh.

const BH: float = 75.0
var dry: bool = false
var later: float = 0.0
var up: float = 0.0
var stage: float = NAN      # degrees down of the laid slope; NAN: the ground as it is
var lay := {}               # the ground as it lay before the throw, by column
var misread: int = 0        # times he left the ground when this file's copy of the game's leave test says he shouldn't
var kept: int = 0           # ticks he kept to the ground when it says he'd leave: none on main, World's stay-down with it on


func _lay(x: float) -> float:
	var c: float = SimWrap.wrap(x) / SimConst.COL
	var i: int = int(floor(c))
	return lerpf(float(lay.get(i % SimConst.NC, 0.0)), float(lay.get((i + 1) % SimConst.NC, 0.0)), c - floor(c))


## A smooth slope `deg` down from just behind the thrower for 110 bh, level behind him. Laid as marks on top of the ground, never under it.
func _slope(S: SimState, x: float, d: float, deg: float) -> void:
	var t: float = tan(deg_to_rad(deg))
	var c0: int = int(floor(x / SimConst.COL))
	var n: int = int(110.0 * BH / SimConst.COL)
	var top: float = -1.0e9
	for pass_ in range(2):
		for k in range(-24, n):
			var i: int = posmod(c0 + int(d) * k, SimConst.NC)
			var s_: float = clampf(SimWrap.sdx(x, float(i) * SimConst.COL) * d, -64.0, 1.0e9)
			if pass_ == 0:
				top = maxf(top, WorldTerrain.baseAt(S, i) + t * s_)
			else:
				S.deform[i] = top - t * s_ - WorldTerrain.baseAt(S, i)
	WorldTerrain.lowRefresh(S, posmod(c0 + int(d) * (n / 2 - 12), SimConst.NC), n / 2 + 14)


## The game's leave test (WorldContact.stepContact) before the tick runs, on the ground as it is and as it lay, and with the boost counted in
## his fall down a slope. Each number is how far over the ground his next step ends; over leave.clear he leaves it.
func _leave(S: SimState, D, way: float) -> Dictionary:
	var C: float = SimConst.COL
	var tv: float = maxf(0.001, D.launchT) * SimDetMath.pow(0.55, SimConst.DT)
	var v: float = D.slide
	var sl: float = (WorldTerrain.groundY(S, D.x + way * C, D.z) - D.y) / C
	var a: float = WorldSlide.MU * WorldContact._brake(S, D.x) + WorldSlide.KV * v + WorldSlide.GRAV * sl
	if D.tumbleT >= 0:
		a *= WorldContact.K_TUMBRAKE
	var v2: float = maxf(0.0, v - a * SimConst.DT)
	if WorldContact.K_GAINCAP > 0.0:
		v2 = minf(v2, WorldContact.K_GAINCAP * D.jV0)
	var lip: float = WorldContact.K_LIFT * (WorldContact.K_RIMLIFT if WorldContact._nearRim(S, D.x) else 1.0)
	var xa: float = SimWrap.wrap(D.x + way * v2 * tv * SimConst.DT)
	var fall: float = SimConst.DT * SimConst.DT * 1000.0
	var y0: float = _lay(D.x)
	var s1: float = (_lay(D.x + way * C) - y0) / C
	var o := {"x": D.x, "v": v, "ahead": s1, "behind": (y0 - _lay(D.x - way * C)) / C, "past": (_lay(D.x + way * 3.0 * C) - _lay(D.x + way * C)) / (2.0 * C)}
	var run: float = maxf(absf(SimWrap.sdx(D.x, xa)), 1.0e-6)   # the wall rule's own read (leave.wall): the step ahead on the ground as it is, and as it lay before he slid
	o.rise = (WorldTerrain.groundY(S, xa, D.z) - D.y) / run
	o.riseLay = (_lay(xa) - y0) / run
	o.now = D.y + sl * v2 * (lip if sl > 0.0 else WorldContact.K_LIFT) * SimConst.DT - fall - WorldTerrain.groundY(S, xa, D.z)
	o.lain = y0 + s1 * v2 * (lip if s1 > 0.0 else WorldContact.K_LIFT) * SimConst.DT - fall - _lay(xa)
	o.mend = y0 + s1 * v2 * (lip if s1 > 0.0 else tv) * SimConst.DT - fall - _lay(xa)
	o.cause = "his own trench" if o.lain <= WorldContact.K_CLEAR else ("the boost alone" if o.mend <= WorldContact.K_CLEAR else "a crest")
	return o


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _mk(seed_: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## Open spots: no building within 45 bh ahead or 4 behind, no water, never over --deg degrees read over 256 units in the first 45 bh (10 is Game Design's start).
func _spots(S: SimState, want: int) -> Array:
	var out: Array = []
	var no := {"building": 0, "sea": 0, "water": 0, "slope": 0}
	var steep: float = tan(deg_to_rad(float(_arg("deg", "10")))) * 256.0
	for i in range(int(SimConst.W / 80.0)):
		if out.size() >= want:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if out.size() % 2 == 0 else -1.0
		if not WorldStructures.along(S, SimWrap.wrap(minf(x - d * 300.0, x + d * 3500.0)), SimWrap.wrap(maxf(x - d * 300.0, x + d * 3500.0)), 10.0).is_empty():
			no.building += 1
			continue
		var ok := true
		for k in range(-4, 108):
			var xk: float = SimWrap.wrap(x + d * 32.0 * float(k))
			var g: float = WorldTerrain.groundY(S, xk)
			var g4: float = WorldTerrain.groundY(S, SimWrap.wrap(xk - d * 256.0))
			var why: String = "sea" if WorldTerrain.seaAt(S, xk) else ("water" if WorldWater.surfaceAt(S, xk) > g + 1.0 else ("slope" if absf(g - g4) > steep else ""))   # lakes and rivers too: a body skims off them, and that reads as a bounce
			if why != "":
				no[why] += 1
				ok = false
				break
		if ok and (out.is_empty() or absf(SimWrap.sdx(float(out[out.size() - 1][0]), x)) > 1500.0):
			out.append([x, d])
	print("spots looked at: %d, turned down for %s" % [int(SimConst.W / 80.0), str(no)])
	return out


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


## The skid the braking alone gives, bh: WorldContact.stepContact's rule from speed v, on level ground or along the ground h (heights every
## 8 units from the release, br the grip there), never leaving it.
func _model(v: float, tv: float, h: PackedFloat64Array, br: PackedFloat64Array, from: float, level: bool) -> float:
	var x: float = from
	var top: float = v * WorldContact.K_GAINCAP
	var roll: int = 0
	for _t in range(900):
		var i: int = clampi(int(x / SimConst.COL), 0, h.size() - 3)
		var u: float = x / SimConst.COL - float(i)
		var sl: float = 0.0 if level else (lerpf(h[i + 1], h[i + 2], u) - lerpf(h[i], h[i + 1], u)) / SimConst.COL
		var a: float = WorldSlide.MU * br[i] + WorldSlide.KV * v + WorldSlide.GRAV * sl
		if v < WorldContact.K_SK2TU or roll > 0:
			a *= WorldContact.K_TUMBRAKE
			roll += 1
		var v2: float = maxf(0.0, v - a * SimConst.DT)
		if top > 0.0:
			v2 = minf(v2, top)
		x += (v + v2) * 0.5 * tv * SimConst.DT
		v = v2
		if v <= WorldContact.K_STOP or roll >= WorldContact.K_TUMT:
			break
	return (x - from) / BH


func _throw(seed_: int, x: float, d: float, tier: int, what: String) -> Dictionary:
	var S := _mk(seed_)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
	A.tier = tier
	A.power = 50.0
	A.x = x
	D.x = SimWrap.wrap(x + d * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	D.y = WorldTerrain.groundY(S, D.x, D.z)
	var none := SimIntent.new()
	for _k in range(int(later * 60.0)):
		SimCore.step(S, [none, none]); S.out.fx.clear(); S.out.feed.clear()
	A.x = x
	D.x = SimWrap.wrap(x + d * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z) + up * BH
	D.y = WorldTerrain.groundY(S, D.x, D.z) + up * BH
	D.hp = 100000.0
	if not is_nan(stage):
		_slope(S, x, d, stage)
		A.y = WorldTerrain.groundY(S, A.x, A.z) + up * BH
		D.y = WorldTerrain.groundY(S, D.x, D.z) + up * BH
	var r := {"stop": {}, "step": {}, "roll": {}, "landed": [], "offs": [], "tv": 0.0, "sent": false, "plan": "none", "cue": "", "up": 0.0, "hold": 0, "stage": 0, "of": 0, "ang": 0.0, "force": 0.0, "bounces": 0, "len": 0.0, "slideT": 0, "air": 0, "how": "", "offT": 0, "lips": 0, "first": "-", "slope": 0.0, "cuts": [], "v0": 0.0, "level": 0.0, "shape": 0.0, "hops": [], "grip": 0.0}
	for _k in range(10):
		SimCore.step(S, [none, none]); S.out.fx.clear(); S.out.feed.clear()
	var dir: int = {"toward": SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT, "down": SimStrikeRead.DOWN, "up": SimStrikeRead.UP}[what]
	var held: int = 0
	var let_go := false
	var atTop: int = 0
	var bad := 0
	for k in range(420):
		var w: SimIntent
		if let_go:
			w = none
		elif atTop >= 6 or held >= 300:
			w = _word(dir, false, true, false, int(DirStick._reader().level_at(held)))
			let_go = true
			r.hold = held
			r.stage = DirBeamMove.stage(A)
			r.of = DirBeamMove._g(A, DirBeamMove.M_COUNT)
			r.up = (D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH
		else:
			w = _word(dir, held == 0, false, true, int(DirStick._reader().level_at(held)))
			held += 1
		A.ki = 100.0
		SimCore.step(S, [w, none])
		if not let_go and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			atTop += 1
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				r.cue = String(e.source)
			if String(e.type) == "launch_plan" and int(e.target) == 1:
				r.plan = String(e.chosen)
		S.out.fx.clear(); S.out.feed.clear()
		if D.state == "launched":
			r.sent = true
			break
	if not r.sent:
		r.how = "never sent (%s)" % D.state
		SimCore.dispose(S)
		return r
	if dry:
		WorldContact.K_FUR[0] = 0.0   # no trench: its depth is held at nothing
		WorldContact.K_FUR[1] = 0.0
		WorldContact.K_FUR[2] = 0.0
	var h := PackedFloat64Array()
	var br := PackedFloat64Array()
	var x0: float = D.x
	var way: float = signf(D.vx) if D.vx != 0.0 else d
	for k in range(900):
		var xk: float = SimWrap.wrap(x0 + way * SimConst.COL * float(k))
		h.append(WorldTerrain.groundY(S, xk))
		br.append(WorldContact._brake(S, xk))
	lay.clear()
	for k in range(-8, 900):
		var ci: int = posmod(int(floor(x0 / SimConst.COL)) + int(way) * k, SimConst.NC)
		lay[ci] = WorldTerrain.groundY(S, float(ci) * SimConst.COL)
	r.tv = D.launchT
	var offX: float = 0.0
	var vb: float = 0.0
	var touched := false
	var n0: int = S.storeN
	r.seen = n0
	r.vAt = {}
	var tx: float = 0.0
	var pvx: float = 0.0
	var pvy: float = 0.0
	for k in range(900):
		pvx = D.vx / maxf(0.001, D.launchT)
		pvy = D.vy
		var b0: float = D.bounces
		var pre: Dictionary = _leave(S, D, way) if D.slide > 0.0 else {}
		if not pre.is_empty():
			r.step = pre
		var capped: bool = D.jContacts >= WorldContact._maxC(S) or D.jT >= WorldContact.K_MAXT
		var v0: float = D.slide
		var roll0: int = D.tumbleT if D.slide > 0.0 else -1
		var ground0: String = WorldContact.surfaceAt(S, D.x)
		SimCore.step(S, [none, none])
		for e in S.out.fx:
			if String(e.type) == "journey_end" and int(e.actor) == 1:
				r.stop = {"kind": String(e.kind), "v": v0, "x": D.x}
		S.out.fx.clear(); S.out.feed.clear()
		if D.state == "launched" and D.slide > 0.0:
			if v0 <= 0.0:
				r.landed.append("rolling" if D.tumbleT >= 0 else "skidding")
			if D.tumbleT < 0:
				r.roll = {}   # skidding: no roll is running
			elif roll0 < 0 or D.tumbleT > roll0 + 1:   # a roll begins, or its clock is put forward
				var tail: bool = D.tumbleT >= WorldContact.K_TUMT - WorldContact.K_TAILT
				var why: String = "under %.0f u/s" % WorldContact.K_SK2TU
				if tail:
					why = "the cap, %d contacts, %d ticks" % [D.jContacts, D.jT]
				elif v0 <= 0.0:
					why = "landed on " + WorldContact.surfaceAt(S, D.x) if bool(WorldContact.K_TUMBLEONLY[WorldContact.surfaceAt(S, D.x)]) else "landed under %.0f u/s" % WorldContact.K_TUMBLEBELOW
				r.roll = {"tail": tail, "air": v0 <= 0.0, "v": D.slide, "why": why}
		for kk in range(int(r.seen), S.storeN):
			r.vAt[kk] = float(pre.get("v", 0.0))   # how fast he went when this piece was cut
		r.seen = S.storeN
		if D.state != "launched":
			break
		if not pre.is_empty() and D.slide <= 0.0:   # he left the ground on this tick, from where he stood before it
			pre.at = absf(SimWrap.sdx(tx, float(pre.x))) / BH
			pre.high = 0.0
			r.offs.append(pre)
			if float(pre.now) <= WorldContact.K_CLEAR:
				misread += 1
		elif not pre.is_empty() and D.x != float(pre.x) and not capped and float(pre.now) > WorldContact.K_CLEAR:
			kept += 1
		if D.slide <= 0.0 and not r.offs.is_empty():
			r.offs[-1].high = maxf(float(r.offs[-1].high), (D.y - _lay(D.x)) / BH)
		if r.first == "-" and (D.bounces > b0 or D.slide > 0.0):
			var gs: float = signf(pvx) * 64.0
			r.slope = rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(D.x + gs)) - WorldTerrain.groundY(S, SimWrap.wrap(D.x - gs))) / 128.0))
			r.first = "%s, force %.1f at %.0f deg to the ground" % ["bounces" if D.bounces > b0 else "skids", (pvx * pvx + pvy * pvy) / 810000.0, rad_to_deg(atan2(-pvy, absf(pvx))) + r.slope]
		if D.bounces > b0:
			r.bounces += 1
		r.lips = maxi(r.lips, int(D.jLips))
		if D.slide > 0.0:
			if not touched:
				touched = true
				tx = D.x
				var sl: float = (WorldTerrain.groundY(S, SimWrap.wrap(D.x + signf(pvx) * 64.0)) - WorldTerrain.groundY(S, D.x)) / 64.0
				r.ang = rad_to_deg(atan2(-pvy, absf(pvx))) + rad_to_deg(atan(sl))
				r.force = (pvx * pvx + pvy * pvy) / 810000.0
				r.v0 = absf(pvx)
				var s0: float = tan(deg_to_rad(r.slope)) * way
				var vN: float = absf(pvx + s0 * pvy) / sqrt(1.0 + s0 * s0) / sqrt(1.0 + s0 * s0)   # the contact's split: only the part along the ground goes on
				var at: float = maxf(0.0, SimWrap.sdx(x0, D.x) * way)
				r.level = _model(vN, D.launchT, h, br, at, true)
				r.shape = _model(vN, D.launchT, h, br, at, false)
				r.grip = br[clampi(int(at / SimConst.COL), 0, br.size() - 1)]
			elif offX != 0.0:
				r.hops.append([absf(SimWrap.sdx(offX, D.x)) / BH, vb, absf(D.vx) / maxf(0.001, D.launchT)])
			offX = 0.0
			vb = absf(D.vx) / maxf(0.001, D.launchT)
			r.slideT += 1
		elif touched:
			if offX == 0.0:
				offX = D.x
			r.offT += 1
		else:
			r.air += 1
	for k in range(n0, S.storeN):   # the trench's pieces in the order he cut them: [half width, depth, his speed then], units
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH and S.store[o + 8] > SimConst.COL + 0.5:   # a roll's furrow is one column wide: not the trench (World's mend, trench-nose)
			r.cuts.append([S.store[o + 8], S.store[o + 7], float(r.vAt.get(k, 0.0))])
	r.how = String(D.state)
	r.fin = _fin(r)
	r.len = absf(SimWrap.sdx(tx, D.x)) / BH if touched else 0.0
	SimCore.dispose(S)
	return r


## What ended the slide, in the game's own words (journey_end), and how fast he went on his last sliding tick. A roll ends on a clock whatever its speed:
## contact.gd:921 after tumble.maxSeconds, or tumble.cappedTail after a cap put the clock forward, as he landed (:839) or as he slid (:930). A dead stop:
## over 900 u/s, by a clock and nothing hit.
const DEAD: float = 900.0


## Whose wall it was: his own furrow's when the same step was no wall on the ground as it lay before he slid.
func _whose(r: Dictionary) -> String:
	if r.step.is_empty() or float(r.step.rise) <= WorldContact.K_WALL:
		return "not seen by the probe"
	return ("HIS OWN FURROW" if float(r.step.riseLay) <= WorldContact.K_WALL else "there before him") + " (rises %.2f a unit, %.2f before; over %.2f is a wall)" % [r.step.rise, r.step.riseLay, WorldContact.K_WALL]


func _fin(r: Dictionary) -> String:
	if r.stop.is_empty():
		return "no journey_end"
	var k: String = str(r.stop.kind)
	var by: String = k
	if k == "stop":
		by = "friction" if float(r.stop.v) < WorldContact.K_STOP + 40.0 else "a wall of ground met under 900 u/s (leave.wallHaltBelow), " + _whose(r)   # a last tick of friction takes about 15 u/s
	elif k == "wall":
		by = "a wall of ground, " + _whose(r)
	elif k == "tumble" or k == "capped":
		by = "no roll seen" if r.roll.is_empty() else (("the capped roll's 0.3 s (%s)" % ("839, as he landed" if r.roll.air else "930, as he slid")) if r.roll.tail else "the roll's 1.2 s (921)")
	r.by = by
	r.dead = float(r.stop.v) > DEAD and k != "wall" and not by.begins_with("a wall")
	return "%s, last speed %.0f u/s%s | landed %s%s" % [by, r.stop.v, " DEAD STOP" if r.dead else "", ", then ".join(r.landed), "" if r.roll.is_empty() else "; rolling from %.0f u/s (%s)" % [r.roll.v, r.roll.why]]


## The trench against World's rule (data/biomes/trench.json): the scoop, just past it, and the end. Each piece's depth is asked at the speed he
## had when it was cut, so a throw that hops is judged as fairly as one that doesn't. It fails if a piece is over a twentieth off, if the
## trench doesn't narrow, or if the scoop isn't at least 1.4 times as wide as the trench past it.
func _ends(r: Dictionary) -> String:
	if r.cuts.is_empty():
		return "INVALID, no trench"
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")).body
	var deep: float = float(b.depthBH) * pow(r.force / float(b.refForce), float(b.depthPow)) * BH
	var full: float = 900.0 * sqrt(r.force)
	var wide: int = 0   # the first pieces open out: the scoop is the widest of the first eight (World's mend, trench-nose)
	for i in range(1, mini(8, r.cuts.size())):
		if float(r.cuts[i][0]) > float(r.cuts[wide][0]):
			wide = i
	var a: Array = r.cuts[wide]
	var m: Array = a
	for i in range(wide + 1, r.cuts.size()):
		if float(r.cuts[i][0]) < float(a[0]) * 0.75:
			m = r.cuts[i]   # the first piece past the scoop
			break
	var z: Array = r.cuts[-1]
	var d0: float = deep * lerpf(float(b.slowDepth), 1.0, minf(1.0, float(m[2]) / full))
	var d1: float = deep * lerpf(float(b.slowDepth), 1.0, minf(1.0, float(z[2]) / full))
	var said: String = "scoop %.1f x %.1f, past it %.1f x %.1f, ends %.1f x %.1f, %d pieces" % [a[0] * 2.0 / BH, a[1] / BH, m[0] * 2.0 / BH, m[1] / BH, z[0] * 2.0 / BH, z[1] / BH, r.cuts.size()]
	var ok_: bool = absf(m[1] - d0) <= 0.05 * d0 and absf(z[1] - d1) <= 0.05 * d1 and float(z[0]) < float(m[0]) and float(a[0]) >= 1.4 * float(m[0])
	return "%s: %s (depth should be %.1f past the scoop and %.1f at the end; the scoop is %.2f times as wide)" % ["PASS" if ok_ else "FAIL", said, d0 / BH, d1 / BH, float(a[0]) / maxf(1.0, float(m[0]))]


func _offs(r: Dictionary) -> void:
	for o in r.offs:
		print("      leaves at %.1f bh, %.0f u/s | slope behind %+.1f, ahead %+.1f, past %+.1f deg | %s | next step ends %.1f over the ground, %.1f as it lay, %.1f with the boost counted | %.2f bh at its highest" % [o.at, o.v, rad_to_deg(atan(o.behind)), rad_to_deg(atan(o.ahead)), rad_to_deg(atan(o.past)), o.cause, o.now, o.lain, o.mend, o.high])


func _init() -> void:
	dry = "--dry" in OS.get_cmdline_user_args()
	later = float(_arg("later", "0"))
	up = float(_arg("up", "0"))
	print("pressed %.0f s into the match, %.1f bh up" % [later, up])
	if dry:
		print("DRY: no trench is dug")
	var trench: bool = FileAccess.file_exists("res://data/biomes/trench.json") and bool(JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")).get("enabled", false))
	print("World's trench by force: %s" % ("on, both ends read" if trench else "off or not in this tree, ends not read"))
	var tries: int = int(_arg("tries", "10"))
	var S0 := _mk(7)
	var spots: Array = _spots(S0, tries)
	var stages: PackedStringArray = _arg("stage", "").split(",", false)
	SimCore.dispose(S0)
	print("spots %d of %d: %s" % [spots.size(), tries, str(spots)])
	if not stages.is_empty():
		var x1: float = float(spots[0][0])
		print("STAGED at x %.0f, both ways: a smooth slope down, laid by the probe; no natural ground" % x1)
		for t in _arg("tiers", "3").split(","):
			for g in stages:
				stage = float(g)
				for d in [1.0, -1.0]:
					var r: Dictionary = _throw(7, x1, d, int(t), _arg("dirs", "down").split(",")[0])
					var full: int = 0
					for o in r.offs:
						if float(o.v) >= 1500.0:
							full += 1
					print("  T%s, %s deg down, facing %+.0f | %s, %s | touches at %.0f deg, %.0f u/s along, boost %.2f | %.1f bh; on paper staying down %.1f | leaves the ground %d times, %d of them over 1,500 u/s | ends %s" % [t, g, d, r.plan, r.first, r.ang, r.v0, r.tv, r.len, r.shape, r.offs.size(), full, r.how])
					_offs(r)
		print("misread %d, kept down %d ticks" % [misread, kept])
		print("THROW PROBE: done, staged")
		quit(0)
		return
	var why := {}
	for what in _arg("dirs", "toward,down").split(","):
		for t in _arg("tiers", "1,2,3,4").split(","):
			var plans := {}
			var lens: Array = []
			var lev: Array = []
			var sha: Array = []
			for n in range(spots.size()):
				var r: Dictionary = _throw(7 + n, float(spots[n][0]), float(spots[n][1]), int(t), String(what))
				plans[r.plan] = int(plans.get(r.plan, 0)) + 1
				if r.sent:
					lens.append(r.len)
					if r.level > 0.0:
						lev.append(r.level)
						sha.append(r.shape)
				print("  %s T%s #%d x %.0f facing %+.0f | held %d, stage %d of %d, rival %.2f bh up | %s %s | first touch %s (slope %+.0f) | air %d, skid lands %.1f at %.0f deg, bounces %d, %.0f bh in %d ticks, off the ground %d, lips %d, ends %s, by %s" % [what, t, n, spots[n][0], spots[n][1], r.hold, r.stage, r.of, r.up, r.cue, r.plan, r.first, r.slope, r.air, r.force, r.ang, r.bounces, r.len, r.slideT, r.offT, r.lips, r.how, r.get("fin", "-")])
				if r.level > 0.0:
					var hs: PackedStringArray = []
					for q in r.hops:
						hs.append("%.1f bh, %.0f to %.0f" % q)
					print("      length: level %.1f, along this ground %.1f, real %.1f | the slope takes %.1f, the rest %.1f | grip %.2f | off the ground: %s" % [r.level, r.shape, r.len, r.level - r.shape, r.shape - r.len, r.grip, "; ".join(hs) if not hs.is_empty() else "never"])
				_offs(r)
				for o in r.offs:
					var wk: String = "T%s %s, %s" % [t, o.cause, "over 1,500 u/s" if float(o.v) >= 1500.0 else "slower"]
					why[wk] = int(why.get(wk, 0)) + 1
				if trench and r.sent:
					print("      ends " + _ends(r))
			lens.sort()
			print("SUM %s tier %s: %s; skid median %s bh (%s to %s)" % [what, t, str(plans), ("%.0f" % lens[lens.size() / 2]) if not lens.is_empty() else "-", ("%.0f" % lens[0]) if not lens.is_empty() else "-", ("%.0f" % lens[-1]) if not lens.is_empty() else "-"])
			lev.sort()
			sha.sort()
			if not lev.is_empty():
				print("    of the %d that skidded, middles: level %.1f, along this ground %.1f" % [lev.size(), lev[lev.size() / 2], sha[sha.size() / 2]])
	print("take-offs by cause: %s; misread %d, kept down %d ticks" % [str(why), misread, kept])
	print("THROW PROBE: done, %d spots" % spots.size())
	quit(0)
