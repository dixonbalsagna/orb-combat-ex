extends SceneTree
## A beam touches the enemy it's aimed at, standing on the ground too (horde.json beams.endTouch, off on main; sim/director/horde.gd _beamEnd; docs/combat/pending/beam-end):
##   godot --headless --path . --script res://sim/director/tools/beam_end_check.gd
##   [-- --only=flat,slope,wrong,duel, or --only=play by itself, a count]
## A beam is a stream of pieces, 100 to 300 units apart by its flash. The ground takes a piece in the tick it gets there, and a touch is asked of the pieces still flying. So at an enemy on the ground, from
## above, every piece can go from before them to under the ground within its tick, and none of them touches. Here the beam is aimed exactly at the middle of an enemy standing on the ground, every flash to
## the sixth, the switch on and off (the control):
## flat: open soil, level to 8 bh up, 1 to 20 bh off. For each miss it looks whether the ground took the first piece in the very tick in which it would have passed them: if the cause is right, always.
## slope: the steepest dry slope near there, from both sides of it. wrong: whom it mustn't touch: one behind a hill, one just beside the column. duel: the same shots one on one, counted and not judged.

const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0

var fails: int = 0
var checks: int = 0
var _soil: float = 0.0
var _aim: bool = false


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


## Seat 0 in the air over its start, the bodies [x, y, kind] bh from it, everybody still and the pack's turns shut (horde_check.gd's _stage).
func _stage(bodies: Array, extra: Dictionary = {}) -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	su.merge(extra, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": true}, su)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	for n in range(3):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			SimHorde.fresh(S, k, String(SimHorde.packCfg(int(b[2])).fighter), SimWrap.wrap(A.x + float(b[0]) * BH), A.y + float(b[1]) * BH)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = int(b[2])
			f.hd.worth = 500.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		f.vx = 0.0
		f.vy = 0.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
		f.hd.at = 0
		f.hd.t = 0
		f.hd.buf = 0
		if k >= SimHorde.seats:
			f.hd.phase = 5
			f.hd.t = S.tick + 100000
	A.ki = 100.0
	A.hp = A.maxhp
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## The beam in space and the crowd's beams and charges, on for every row here whatever the data says (the rules they belong to have their own checks).
func _rules(on: bool) -> bool:
	DirBeamSpace.setForce(1 if on else -1)
	DirBeamMove.setForce(1 if on else -1)
	DirBeamAim.setForce(1 if on else -1)
	DirHorde.setBeamsForce(1 if on else -1)
	DirHorde.setChargeForce(1 if on else -1)
	DirBeamMove.setStrikeForce(1 if on else -1)
	DirFinish.force = 1 if on else -1   # (a charged B's aim and its send are the last hit's: horde.json juggle.finish)
	SimHorde.data().juggle.finish["breakAim"] = on or _aim
	DirHorde.setToughForce(1 if on else -1)   # (as Orb's copy has it: at a fodder's own worth of 3 today's beams beat everything they touch too)
	return DirBeamSpace.on() and DirHorde.beamsOn() and DirHorde.chargeOn()




var _snap: NetSnapshot = null   # the stage as it was before the first shot, the crowd's or the duel's
var _S: SimState = null
var _foe: int = 0
var _late0: int = 0   # a touch by the first piece comes on this tick after the flight's own whole ticks (read off the level shots, where nothing digs)
var _pours: Dictionary = {}   # by flash: the ticks a beam pours, a piece each


func _arena(duel: bool) -> void:
	if _S != null:
		SimCore.dispose(_S)
	if duel:
		_S = SimCore.createSim()
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		SimCore.newMatch(_S, 21, {"p1": false, "p2": false}, su)
		for _t in range(40):
			SimCore.step(_S, [SimIntent.new(), SimIntent.new()])
		_foe = 1
	else:
		_S = _stage([[1.0, 0.0, 1]], {"juggle": true, "bodyHit": true})
		_foe = SimHorde.seats
	_snap = NetSnapshot.take(_S)


## One beam of flash st from (ax, up bh over the enemy's floor, or its own floor if that's higher) at an enemy standing at mx, aimed at the middle of them and beside it by `side` units across the line.
## short: aimed at the ground before them instead, so that the middle of them stands a body's half width and that many units past the place where the beam goes in.
## [the tick it's touched on, -1 never; whether the ground hides them from the player; what the plain sum says; whether it's touched as the first pieces come by, before the beam has dug; how far
## across its line the middle of them is; the tick of the touch less the ticks the beam flies to them (99 never); whether the ground took the first piece in the very tick in which it would have passed
## them; with short, how far past the beam's end, as the ground lay then, they were touched; the pieces it had poured and the
## ticks it had been out as the shot was over: at the touch, or for a miss at the beam's own end; with short, whether there is such a place on the ground at all: steeply from above there often is none, and
## then the beam stays aimed at the middle of them and the shot says nothing]
func _shot(st: int, ax: float, up: float, mx: float, v: int, side: float = 0.0, short: float = -1.0) -> Array:
	DirHorde.setEndForce(v)
	NetSnapshot.restore(_S, _snap)
	var S: SimState = _S
	var A = S.fighters[0]
	var M = S.fighters[_foe]
	if S.hordeOn:
		M.hd.worth = 500.0
	M.x = SimWrap.wrap(mx)
	M.y = SimFighter.floorFor(S, M, M.x, M.z)
	A.x = SimWrap.wrap(ax)
	A.y = maxf(SimFighter.floorFor(S, A, A.x, A.z), M.y + up * BH)
	for f in [A, M]:
		f.state = "free"
		f.rush = null
		f.stunTicks = 0
		f.vx = 0.0
		f.vy = 0.0
	A.ki = 100.0
	DirBeamMove._s(A, DirBeamMove.M_FIRED, st)   # as its let-go does (DirBeamMove): it pours as long as that flash's beam pours. Without it one single piece flies out
	DirBeamSpace.fire(S, A, st)
	var b = S.beams[S.beams.size() - 1]
	_pours[st] = b.holdT
	var ux: float = SimWrap.sdx(b.ox, M.x)
	var uy: float = M.y + DirBeamSpace.CHEST - b.oy
	var d: float = SimDetMath.hypot(ux, uy)
	if side != 0.0:
		var c: float = sqrt(maxf(0.0, 1.0 - side * side / (d * d)))   # (the line passes them at `side` units)
		var tx: float = ux * c - uy / d * side
		var ty: float = uy * c + ux / d * side
		ux = tx
		uy = ty
	var found: bool = short < 0.0
	if short >= 0.0:
		for g in range(0, 900, 3):
			var gx: float = SimWrap.sdx(b.ox, SimWrap.wrap(M.x - SimMathx.jsign(ux) * float(g)))
			var gy: float = WorldTerrain.groundY(S, SimWrap.wrap(b.ox + gx)) - b.oy
			var gl: float = SimDetMath.hypot(gx, gy)
			if (ux * gx + uy * gy) / gl - gl >= float(DirBeamSpace.cfg().bodyR) + short:
				ux = gx
				uy = gy
				found = true
				break
	var n: float = SimDetMath.hypot(ux, uy)
	b.ux = ux / n
	b.uy = uy / n
	b.aimX = b.ux
	b.aimY = b.uy
	b.len = b.reachS
	var across: float = absf(SimWrap.sdx(b.ox, M.x) * b.uy - (M.y + DirBeamSpace.CHEST - b.oy) * b.ux)
	SimBeamSeg.start(S, b, b.ux, b.uy, false)
	# the ground as it lies, along the line: does it end the beam before them, and does a piece end a tick past them and above it?
	var hidden: bool = false
	var q: float = 6.0
	while q < d - 40.0:
		hidden = hidden or b.oy + b.uy * q < WorldTerrain.groundY(S, SimWrap.wrap(b.ox + b.ux * q))
		q += 6.0
	var says: bool = not hidden
	q = ceil(d / b.sv) * b.sv
	says = says and b.oy + b.uy * q >= WorldTerrain.groundY(S, SimWrap.wrap(b.ox + b.ux * q))
	var ay: float = A.y
	var px: float = A.x
	var my: float = M.y
	var ex: float = M.x
	var at: int = -1
	var ends: int = -1
	var lit: int = 0
	var lx: float = b.ux
	var ly: float = b.uy
	var him: float = SimWrap.sdx(b.ox, M.x) * lx + (M.y + DirBeamSpace.CHEST - b.oy) * ly   # how far along the line the middle of them is
	var past4: float = -1000.0   # the same, a ridge thinner than the beam's own step taken for its end
	var past: float = -1000.0   # touched: how far past the place where the ground, as it lay before that tick, ends the line
	for t in range(150):
		A.ki = 100.0
		A.hp = A.maxhp
		A.x = px
		A.y = ay
		A.vx = 0.0
		A.vy = 0.0
		M.x = ex
		M.y = my
		M.vx = 0.0
		M.vy = 0.0
		if S.hordeOn:
			M.hd.phase = 5
			M.hd.t = S.tick + 1000
		var stop: float = 0.0
		var stop4: float = -1.0
		if short >= 0.0:   # the ground as a piece reads it: at 8 places on its way in a tick (SimBeamSeg._cut), so what it's under for less than that doesn't end it
			var w: float = 0.0
			var under: float = 0.0
			while w < him + 10.0 + b.sv / 8.0 and under <= b.sv / 8.0:
				if b.oy + ly * w >= WorldTerrain.groundY(S, SimWrap.wrap(b.ox + lx * w)):
					stop = w + 4.0
					under = 0.0
				else:
					stop4 = w if stop4 < 0.0 else stop4
					under += 4.0
				w += 4.0
		SimCore.step(S, [SimIntent.new(), null, null, null, null] if S.hordeOn else [SimIntent.new(), SimIntent.new()])
		lit += 1 if S.beams.has(b) else 0
		if ends < 0 and b.segThru.size() >= SimBeamSeg.THRU:
			ends = t + 1   # the steps the first piece flew before the ground took it
		for e in S.out.fx:
			if at < 0 and e.type == "cue" and String(e.kind) == "beam_touch" and int(e.actor) == _foe:
				at = t
				past = him - stop
				past4 = him - (stop4 if stop4 >= 0.0 else stop)
		S.out.fx.clear()
		S.out.feed.clear()
		if at >= 0 or S.beams.is_empty():
			break
	DirHorde.setEndForce(-1)
	return [at, hidden, says, at >= 0 and at < int(ceil(d / b.sv)) + _late0, across, at - int(ceil(d / b.sv)) if at >= 0 else 99, ends >= 0 and ends == int(ceil(d / b.sv)), past, b.holdT - b.emitLeft, lit, found, past4]


const UPS: Array = [0.0, 1.0, 2.0, 4.0, 6.0, 8.0]
const OFFS: Array = [1.0, 2.0, 3.0, 5.0, 8.0, 12.0, 20.0]


func _flat() -> void:
	var lv: Dictionary = {}
	for st in range(1, 7):
		for off in [8.0, 12.0, 20.0]:
			var t: int = _shot(st, _soil, 0.0, _soil + off * BH, 0)[5]
			lv[t] = int(lv.get(t, 0)) + 1
	var most: int = 0   # the tick most of them come on: on uneven soil one or two of the level shots meet the ground too, and the latest, or a miss, would have set the clock a tick late
	for k in lv:
		if int(k) < 99 and int(lv[k]) > most:
			most = int(lv[k])
			_late0 = int(k) + 1
	print("  level shots, the tick of the touch after the flight's own ticks: %s; later than that is a later piece" % str(lv))
	var missOn: int = 0
	var n: int = 0
	var hid: int = 0
	var agree: int = 0
	var same: int = 0   # missed, and the ground took its first piece in the very tick in which it would have passed them
	var moved: int = 0
	var late: int = 0   # touched with the switch off only once the beam has dug
	var first: int = 0
	var byF: Array = []   # misses in 100 with the switch off, by flash
	var byU: Array = [0, 0, 0, 0, 0, 0]
	var nU: Array = [0, 0, 0, 0, 0, 0]
	for st in range(1, 7):
		var miss: int = 0
		var here: int = 0
		var full: Array = []   # of each miss, the pieces its beam poured and the ticks it was out
		var line: Array = []
		for iu in range(UPS.size()):
			var say: String = ""
			for off in OFFS:
				var was: Array = _shot(st, _soil, UPS[iu], _soil + off * BH, 0)
				var on: Array = _shot(st, _soil, UPS[iu], _soil + off * BH, 1)
				if was[1]:
					hid += 1
					say += "-"
					continue
				n += 1
				here += 1
				nU[iu] += 1
				agree += 1 if was[3] == was[2] else 0
				same += 1 if was[0] < 0 and was[6] else 0
				first += 1 if was[3] else 0
				late += 1 if was[0] >= 0 and not was[3] else 0
				missOn += 1 if on[0] < 0 else 0
				moved += 1 if was[3] and on[0] != was[0] else 0
				if was[0] < 0:
					full.append([was[8], was[9]])
					miss += 1
					byU[iu] += 1
				say += "x" if was[0] < 0 else ("." if was[3] else "o")
			line.append("%.0f up %s" % [UPS[iu], say])
		byF.append(100.0 * miss / maxf(1.0, here))
		print("  flash %d, the switch off, x a miss, o touched only once the beam has dug, - the ground is in the way (1, 2, 3, 5, 8, 12, 20 bh off): %s. %d of %d miss" % [st, ", ".join(line), miss, here])
		if not full.is_empty():
			print("      (the beams that missed poured %d to %d pieces and were out for %d to %d ticks)" % [full.map(func(q): return q[0]).min(), full.map(func(q): return q[0]).max(), full.map(func(q): return q[1]).min(), full.map(func(q): return q[1]).max()])
	var us: Array = range(6).map(func(k): return 100.0 * byU[k] / maxf(1.0, nU[k]))
	print("  the switch off, misses in 100 by flash %s, by height (0, 1, 2, 4, 6, 8 bh) %s" % [str(byF.map(func(x): return int(round(x)))), str(us.map(func(x): return int(round(x))))])
	ok(_pours.values().all(func(h): return h > 5), "each beam pours as a real one does: %s pieces by flash" % str(_pours))
	ok(byF[5] > byF[2] and byF[2] > byF[0] and us[5] > us[2] and us[2] >= us[0], "the switch off (the control): the misses rise with the charge (%.0f, %.0f and %.0f in 100 at flashes 1, 3 and 6) and with the height (%.0f, %.0f and %.0f level, 2 and 8 bh up)" % [byF[0], byF[2], byF[5], us[0], us[2], us[5]])
	var all: int = byU.reduce(func(p, q): return p + q, 0)
	ok(all > 0 and same >= int(0.9 * all), "the cause: in %d of the %d misses the ground took the first piece in the very tick in which it would have passed the enemy (90 in 100)" % [same, all])
	print("  %d more are touched only by a later piece, through the hole the first ones dug; the first piece, stepped along its line over the ground as it lay, says the same as the game in %d of %d" % [late, agree, n])
	ok(missOn == 0 and n >= 150, "the switch on: %d of %d beams aimed at an enemy on flat ground miss (0); %d more places have the ground in the way" % [missOn, n, hid])
	ok(moved <= 3 and first > 100, "... and one the first piece touched before is touched on the same tick: %d of %d on another" % [moved, first])


func _slopes() -> void:
	NetSnapshot.restore(_S, _snap)   # (the ground without the last shot's hole)
	var at: float = _soil
	var g: float = 0.0
	for j in range(-400, 400):
		var x: float = SimWrap.wrap(_soil + float(j) * BH)
		if WorldTerrain.seaAt(_S, x) or WorldTerrain.seaAt(_S, SimWrap.wrap(x - 8.0 * BH)) or WorldTerrain.seaAt(_S, SimWrap.wrap(x + 8.0 * BH)):
			continue
		var h: float = (WorldTerrain.groundY(_S, SimWrap.wrap(x + 2.0 * BH)) - WorldTerrain.groundY(_S, SimWrap.wrap(x - 2.0 * BH))) / (4.0 * BH)
		if absf(h) > g and absf(h) < 1.5:
			g = absf(h)
			at = x
	var miss: Array = [0, 0]
	var n: int = 0
	var hid: int = 0
	for st in range(1, 7):
		for up in [0.0, 3.0, 7.0]:
			for off in [-7.0, -3.0, 3.0, 7.0]:
				var was: Array = _shot(st, at + off * BH, up, at, 0)
				if was[1]:
					hid += 1
					continue
				n += 1
				miss[0] += 1 if was[0] < 0 else 0
				miss[1] += 1 if _shot(st, at + off * BH, up, at, 1)[0] < 0 else 0
	ok(g > 0.25 and n >= 40 and miss[1] == 0 and miss[0] > 0, "on a slope of %.0f degrees, from both sides, every flash, 0 to 7 bh up: %d of %d miss with the switch on (0), %d off; %d more have the ground in the way" % [atan(g) * 180.0 / PI, miss[1], n, miss[0], hid])


## Whom it mustn't touch.
func _wrong() -> void:
	NetSnapshot.restore(_S, _snap)
	var tops: Array = []   # [x, how far to each side of it they stand, bh]
	for w in [4.0, 7.0, 12.0, 20.0]:
		for j in range(-900, 900):
			var x: float = SimWrap.wrap(_soil + float(j) * 2.0 * BH)
			if tops.size() >= 6 or not tops.all(func(t): return absf(SimWrap.sdx(t[0], x)) > 40.0 * BH):
				continue
			var l: float = SimWrap.wrap(x - w * BH)
			var q: float = SimWrap.wrap(x + w * BH)
			if WorldTerrain.groundY(_S, x) - maxf(WorldTerrain.groundY(_S, l), WorldTerrain.groundY(_S, q)) > 1.5 * BH and not WorldTerrain.seaAt(_S, l) and not WorldTerrain.seaAt(_S, q):
				tops.append([x, w])
	var n: int = 0
	var bad: int = 0
	var hit: int = 0
	var was: int = 0
	for h in tops:
		for st in range(1, 7):
			for way in [1.0, -1.0]:
				var on: Array = _shot(st, h[0] - way * h[1] * BH, 0.0, h[0] + way * h[1] * BH, 1)
				if not on[1]:
					continue
				n += 1
				var o: Array = _shot(st, h[0] - way * h[1] * BH, 0.0, h[0] + way * h[1] * BH, 0)
				hit += 1 if on[0] >= 0 else 0
				was += 1 if o[0] >= 0 else 0
				bad += 1 if on[0] >= 0 and o[0] < 0 else 0
	ok(tops.size() >= 2 and n >= 12 and bad == 0, "an enemy behind a hill (%d hills, %d shots straight at them through it): %d touched only with the switch on (0); %d touched with it on, %d off" % [tops.size(), n, bad, hit, was])
	n = 0
	bad = 0
	hit = 0
	was = 0
	for st in range(1, 7):
		var w: float = DirBeamSpace.half(st) + float(DirBeamSpace.cfg().bodyR) + 8.0   # the column, the body and a hand's width
		for up in [0.0, 4.0, 8.0]:
			for off in [5.0, 8.0]:
				for side in [w, -w]:
					var on: Array = _shot(st, _soil, up, _soil + off * BH, 1, side)
					var o: Array = _shot(st, _soil, up, _soil + off * BH, 0, side)
					n += 1
					hit += 1 if on[0] >= 0 else 0
					was += 1 if o[0] >= 0 else 0
					bad += 1 if on[0] >= 0 and o[0] < 0 else 0
	ok(n >= 60 and bad == 0, "an enemy 8 units beside the column, over it and under it (%d shots): %d touched only with the switch on (0); %d touched with it on, %d off" % [n, bad, hit, was])
	var body: float = float(DirBeamSpace.cfg().bodyR)
	# Three of 131 shots touch 100 to 122 units past the beam's end (flashes 2, 4 and 6, all from 2 bh up and 30 or 40 bh off; 1 January 2027, cause not known). The beam comes in there at 4 to 6 degrees,
	# so that's about a tenth of a body height of ground over it, and nobody would call it a miss gone right: allowed at 75 and 150 past, 3 in 100 of the two together, none past 150 (Executive Producer)
	var pair: Array = [0, 0]
	for far in [10.0, 75.0, 150.0, 300.0]:
		n = 0
		bad = 0
		hit = 0
		was = 0
		var more: int = 0
		var none: int = 0   # no such place on the ground
		var aside: int = 0   # outside the column's width: the row above
		var worst: float = -1000.0
		var ridge: int = 0   # past the first ridge on the line, however thin
		for st in range(1, 7):
			for up in [2.0, 4.0, 8.0]:
				for off in [5.0, 8.0, 12.0, 20.0, 30.0, 40.0]:
					var on: Array = _shot(st, _soil, up, _soil + off * BH, 1, 0.0, far)
					if not on[10]:
						none += 1
						continue
					if on[4] > DirBeamSpace.half(st) + body:
						aside += 1
						continue
					var o: Array = _shot(st, _soil, up, _soil + off * BH, 0, 0.0, far)
					n += 1
					hit += 1 if on[0] >= 0 else 0
					was += 1 if o[0] >= 0 else 0
					more += 1 if on[0] >= 0 and o[0] < 0 else 0
					worst = maxf(worst, on[7])
					bad += 1 if on[0] >= 0 and on[7] > body + 8.0 else 0   # (8: two steps of the measure)
					if on[0] >= 0 and on[11] > body + 8.0:
						ridge += 1
						print("      flash %d, %.0f bh up, %.0f bh off, %.0f past the place aimed at: touched %.0f units past the beam's end, %.0f past the first ground on its line; the switch off %s" % [st, up, off, far, on[7], on[11], "misses" if o[0] < 0 else "touches too"])
		var may: bool = far == 75.0 or far == 150.0
		if may:
			pair[0] += bad
			pair[1] += n
		ok(n >= 30 and (worst <= 150.0 if may else bad == 0), "an enemy in the column's width, %d units past the place aimed at on the ground (%d shots): %d touched farther past the beam's end than a body's half width (%s; the farthest %.0f units), the ground as it lay at that moment: the beam digs toward them. %d are touched with the switch on, %d off, %d only with it on. Left out: %d with no such place on the ground, %d beside the column" % [int(far), n, bad, "a few may, none past 150 units" if may else "0", worst, hit, was, more, none, aside] + "; past a ridge thinner than the beam's own step %d" % ridge)
	ok(pair[1] >= 60 and pair[0] * 100 <= 3 * pair[1], "... at 75 and 150 past together %d of %d (3 in 100 at most: a grazing beam, under a tenth or so of a body height of ground)" % [pair[0], pair[1]])


## One on one, the same shots: a count, for the Executive Producer and Orb. Nothing of it is changed here.
func _duel() -> void:
	_arena(true)
	var all: int = 0
	var miss: int = 0
	var late: int = 0
	var say: Array = []
	for st in range(1, 7):
		var m: int = 0
		var n: int = 0
		for up in UPS:
			for off in OFFS:
				var was: Array = _shot(st, _soil, up, _soil + off * BH, 0)
				if was[1]:
					continue
				n += 1
				m += 1 if was[0] < 0 else 0
				late += 1 if was[0] >= 0 and not was[3] else 0
		say.append("flash %d: %d of %d" % [st, m, n])
		all += n
		miss += m
	print("  one on one, a beam aimed exactly at a rival standing on flat ground, level to 8 bh up, misses: %s. In all %d of %d, and %d more are touched only once it has dug" % ["; ".join(say), miss, all, late])
	ok(all >= 150 and miss < all, "one on one was counted: %d shots, %d of them touched" % [all, all - miss])


## How often it happens in play: whole runs, a pad that holds a beam at its mark to a flash and lets go, again and again, aimed as the game aims a stick (32 ways). One pad stays where the fight finds it,
## one keeps 4 bh over its mark. Of the beams let go at an enemy that could be touched, how many touch that one, by whether it stood on the ground as the beam flew out. Left out, and said: beams at another
## flash than asked, those whose line doesn't pass through the enemy as they fly out (the stick has 32 ways), and those whose enemy was beaten or gone before the beam got there. A speedster that steps out
## of the beam was touched. A count: it says how much the mend is worth. The two arms part after the first beam, so they're two samples and not pairs.
func _play() -> void:
	var lv: String = DirAI.level
	var touched: Array = [[0, 0], [0, 0]]   # [the switch off, on][at one on the ground, in the air]
	var fired: Array = [[0, 0], [0, 0]]
	for c in [[1, 1], [1, 2], [1, 3], [4, 4], [4, 6]]:
		var tier: int = c[0]
		var st: int = c[1]
		var hold: int = int(DirBeamMove.cfg().stageTicks[st - 1]) + 2
		for over in [0.0, 4.0]:
			for v in [0, 1]:
				var hit: Array = [0, 0]
				var all: Array = [0, 0]
				var any: int = 0   # touched somebody else only
				var aside: int = 0   # its line didn't pass through its enemy
				var other: int = 0   # at another flash than asked
				var gone: int = 0   # its enemy was beaten or gone first
				var pieces: Array = []
				var ticks: Array = []
				for planet in [7, 4]:
					DirHorde.setEndForce(v)
					var su: Dictionary = PLAYS.duplicate(true)
					su.merge({"horde": true, "intro": false, "planet": planet, "planetSize": "big", "touch": 2, "planetGen": 3, "aiLevel": "medium", "waves": 3, "juggle": true, "bodyHit": true}, true)
					var S := SimCore.createSim()
					SimCore.newMatch(S, 21, {"p1": false, "p2": true}, su)
					var A = S.fighters[0]
					var t0: int = 30
					var out: Array = []   # [the beam, its enemy, whether that one stands on the ground, the ticks it has been out]
					for t in range(2400):
						A.hp = A.maxhp
						A.ki = 100.0
						A.power = 100.0
						A.tier = tier
						var k: int = S.horde.mark[0]
						var M = S.fighters[k]
						var u: int = t - t0
						var i := SimIntent.new()
						i.mode = 0
						if over > 0.0 and not M.out:   # (between waves the mark may be one put away, high up)
							i.my = clampf((M.y + over * BH - A.y) / 200.0, -1.0, 1.0)
						if u >= 0 and u <= hold:
							i.rsStart = u == 0
							i.rsHeld = u < hold
							i.rsRelease = u == hold
							i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, M.x) >= 0.0 else SimStrikeRead.LEFT
							i.rsMask = DirStick.RB
							i.stanceMask |= DirStick.RB
							i.rsAim = DirBeamSpace.sectorTo(S, A, M)
						var had: Array = S.beams.duplicate()
						var fit: bool = not M.out and M.hd != null and M.hd.kind != 0 and M.hd.phase >= 1 and M.hd.phase <= 5   # (read before the step: a beam flies out and may break them within one)
						var low: bool = M.y - SimFighter.floorFor(S, M, M.x, M.z) <= 4.0
						var mx: float = M.x
						var my: float = M.y + DirBeamSpace.CHEST
						SimCore.step(S, [i, null, null, null, null])
						S.out.fx.clear()
						S.out.feed.clear()
						for b in S.beams:
							if b.A != A or not b.segOn or had.has(b) or not fit:
								continue
							var off: float = absf(SimWrap.sdx(b.ox, mx) * b.aimY - (my - b.oy) * b.aimX)
							if int(b.stage) != st:
								other += 1
							elif off > DirBeamSpace.half(st) + float(DirBeamSpace.cfg().bodyR):
								aside += 1
							else:
								out.append([b, k, low, 0, 0, M])   # [..., 0 not yet, 1 touched, 2 gone first; its body]
						for j in range(out.size() - 1, -1, -1):
							var q: Array = out[j]
							if q[4] == 0:
								if (q[0].touched & (1 << int(q[1]))) != 0:
									q[4] = 1
								elif q[5].out or q[5].hd.phase < 1 or q[5].hd.phase > 5:
									q[4] = 2   # (another may stand in that place by the time the beam gets there)
							if S.beams.has(q[0]):
								q[3] += 1
								continue
							if q[4] == 2:
								gone += 1
								out.remove_at(j)
								continue
							var w: int = 0 if q[2] else 1
							all[w] += 1
							hit[w] += q[4]
							any += 1 if q[4] == 0 and q[0].touched != 0 else 0
							pieces.append(q[0].holdT - q[0].emitLeft)
							ticks.append(q[3])
							out.remove_at(j)
						if u > hold + 2 and A.state == "free" and A.stunTicks <= 0 and not SimBeamSeg.steers(S, A) and not DirBeamMove.pending(A):
							t0 = t + 20
						if S.horde.over != 0:
							break
					SimCore.dispose(S)
				for w in range(2):
					touched[v][w] += hit[w]
					fired[v][w] += all[w]
				pieces.sort()
				ticks.sort()
				print("  form %d, flash %d, the pad %s, the switch %s: at an enemy on the ground %d of %d touch it, at one in the air %d of %d; %d touched only others. The beams poured %s pieces (the middle one) and were out for %s ticks. Left out: %d whose enemy was beaten or gone first, %d not in line with it, %d at another flash" % [
					tier, st, "4 bh over its mark" if over > 0.0 else "where the fight finds it", "on" if v == 1 else "off", hit[0], all[0], hit[1], all[1], any, str(pieces[pieces.size() / 2]) if not pieces.is_empty() else "-", str(ticks[ticks.size() / 2]) if not ticks.is_empty() else "-", gone, aside, other])
	DirHorde.setEndForce(-1)
	DirAI.level = lv
	for v in range(2):
		print("  in all, the switch %s: %d of %d beams at an enemy on the ground touch it (%.0f in 100), %d of %d at one in the air (%.0f in 100)" % ["on" if v == 1 else "off", touched[v][0], fired[v][0], 100.0 * touched[v][0] / maxf(1.0, fired[v][0]), touched[v][1], fired[v][1], 100.0 * touched[v][1] / maxf(1.0, fired[v][1])])
	ok(fired[0][0] + fired[0][1] >= 60 and fired[1][0] + fired[1][1] >= 60, "enough beams to say anything: %d and %d (60 each)" % [fired[0][0] + fired[0][1], fired[1][0] + fired[1][1]])


func _init() -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
	if only.has("play"):   # (a run of its own, from the game's own opening; the staged rows pin the old one)
		ok(_rules(true), "the crowd's beams are on for this count")
		_play()
		_rules(false)
		print("BEAM END: %d check(s), %d failed" % [checks, fails])
		quit(1 if fails > 0 else 0)
		return
	WorldPin.oldOpening()
	print("beams.endTouch in this tree's data: %s" % str(SimHorde.data().beams.get("endTouch")))
	ok(_rules(true), "the crowd's beams are on for this check")
	_arena(false)
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(_S, 0.0)
	ok(flat.ok and _S.beamSegOn, "ground for the rows: %s; a beam is a stream of pieces here" % str(flat.why))
	_soil = float(flat.get("x", 0.0))
	for r in [["flat", _flat], ["slope", _slopes], ["wrong", _wrong], ["duel", _duel]]:
		if only.is_empty() or only.has(r[0]):
			print("-- %s %s" % [r[0], Time.get_time_string_from_system()])
			(r[1] as Callable).call()
	_rules(false)
	SimCore.dispose(_S)
	print("BEAM END: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 2 else 0)
