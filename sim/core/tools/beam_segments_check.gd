extends SceneTree
## Brief 6 of the combat overhaul, the beam as a stream of segments (docs/ep/proposals/combat-overhaul-directive.md section 2 row 4 and
## section 1; sim/core/beam_seg.gd), on the beam in space (Encounter's trial, forced on here as its own check forces it). The stream is on for
## a match by its setup ("beamSeg": true); main's data has it off. Rows:
##   - the switch is off on main, and with it off a trial beam has no segments
##   - a fighter who never enters the beam takes nothing (DODGED); one who stands in all of it takes today's hit to within 2% and is launched;
##     one who leaves halfway takes between 40% and 75%
##   - two beams aimed within 15 degrees of each other always start a struggle and never pass through (gaps, angles, a late fire-back)
##   - a turned beam: its aim turns at most 24 degrees a second (12 at the top stage), and not at all with the stick at rest; every segment
##     flies straight (the same velocity every tick, moved by exactly it); the bend shows in the segment positions
##   - the segment count never exceeds the cap (60) or the hold, in every row and in computer matches
##   - the carve (stream-carve): a steady stream carves the ground and the buildings as the trial's straight beam does, fired the same way;
##     a held stream's impact keeps its looks (the dust) every tick of the hold, over the places it has carved already (not their damage);
##     a turned stream's carry-on past the stop is one line, the newest spent segment's, not a fan (Game Design's ruling (b));
##     a stream bent through a tower damages it, where the same stream held steady passes over it and leaves it whole; the places it has
##     carved and its spent segments carving on are in the gameplay hash
##   - a computer match with the stream on replays bit for bit through text
##   - a lone segment touches what it flew past: a snap (a hold of one tick) at stages 2 and 6, and a held beam, fired level, touch every
##     body along their line, on it and 0.9 of the touch off it, from 20 units out (Encounter's near-origin gap, 2026-12-21)
## The helpers follow Encounter's beam_trial_check.gd (the two in the air, the stick beam's intents).
##   godot --headless --path . --script res://sim/core/tools/beam_segments_check.gd [-- --ci]
## --ci is CI's size: four meets in place of nine, one computer match in place of two; every row as at full size.
## Ends on the verdict line "BEAM SEGMENTS: N check(s) failed".

var fails: int = 0
var checks: int = 0
var ci: bool = false
var _ev: Array = []
var maxSeen: int = 0       # the most segments any beam held
var capOver: int = 0       # ticks a beam held more than its cap (min of maxSegments and its hold)
var segBeams: int = 0      # beams with segments seen


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _watch(S: SimState) -> void:
	for b in S.beams:
		if b.segOn:
			var n: int = SimBeamSeg.count(b)
			maxSeen = maxi(maxSeen, n)
			if n > mini(SimBeamSeg.maxSeg, maxi(1, b.holdT)):
				capOver += 1


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a, b])
	_watch(S)
	for e in S.out.fx:
		_ev.append([S.tick, String(e.type), String(e.kind), String(e.text) if "text" in e else "", int(e.actor) if "actor" in e else -1])
	S.out.fx.clear()
	S.out.feed.clear()


## The two in the air, gap apart (dy: the rival that much higher), free long enough to act; both scripted; the stream on or off.
func _air(gap: float, dy: float, seg: bool, seed: int = 11) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "beamSeg": seg, "horde": false})
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 100000.0
		f.ki = 100.0
		f.tier = 4.0
		if "power" in f:
			f.power = 100.0
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		_step(S, SimIntent.new(), SimIntent.new())
	A.y = WorldTerrain.groundY(S, A.x, A.z) + 600.0
	D.x = SimWrap.wrap(A.x + gap)
	D.y = A.y + dy
	for f in S.fighters:
		f.vx = 0.0
		f.vy = 0.0
	for _k in range(40):
		_step(S, SimIntent.new(), SimIntent.new())
		A.y = WorldTerrain.groundY(S, A.x, A.z) + 600.0
		D.y = A.y + dy
	_ev.clear()
	return S


## A stick beam's intent at tick t of its hold (holdT ticks, then released), aimed at the rival; after the release, steer (a sector, 0 none).
func _beam(S: SimState, f, o, t: int, holdT: int, steer: int = 0) -> SimIntent:
	var a := SimIntent.new()
	a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	a.rsMask = DirStick.RB
	a.stanceMask = DirStick.RB
	a.rsAim = DirBeamSpace.sectorTo(S, f, o)
	if t == 0:
		a.rsStart = true
		a.rsHeld = true
	elif t < holdT:
		a.rsHeld = true
	elif t == holdT:
		a.rsRelease = true
	else:
		a = SimIntent.new()
		a.rsAim = steer
	return a


## A fires a stage-`stage` beam at D; D stands, dashes up from the fire, or dashes up `leaveAt` ticks after the front's touch.
func _shot(stage: int, gap: float, how: String, seg: bool, leaveAt: int = -1) -> Dictionary:
	var S: SimState = _air(gap, 0.0, seg)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var r := {"dmg": 0.0, "touch": -1, "fire": -1, "out": "", "total": 0.0, "launched": false, "segs": false}
	var ref: SimState = _air(gap, 0.0, seg)
	var hpR: float = ref.fighters[1].hp
	SimDamage.hit(ref, null, ref.fighters[0], ref.fighters[1], DirBeamSpace._total(ref.fighters[0], false), {"kind": "beam", "ignoreStance": true, "stop": 0.14, "shake": 16.0, "big": true})
	r.total = hpR - ref.fighters[1].hp   # today's HIT for this pair, its blow's own scaling included
	SimCore.dispose(ref)
	var hp0: float = D.hp
	for t in range(holdT + 300):
		var d := SimIntent.new()
		var leave: bool = (how == "dashing" and int(r.fire) >= 0) or (how == "leave" and int(r.touch) >= 0 and S.tick >= int(r.touch) + leaveAt)
		if leave:
			d.my = 1.0
			d.dash = true
			d.sprint = true
		_step(S, _beam(S, A, D, t, holdT), d)
		for b in S.beams:
			if b.segOn:
				r.segs = true
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_fire" and e[4] == 0 and int(r.fire) < 0:
				r.fire = e[0]
			elif e[1] == "cue" and e[2] == "beam_touch" and e[4] == 1 and int(r.touch) < 0:
				r.touch = e[0]
			elif e[1] == "beam_outcome" and e[4] == 0 and r.out == "":
				r.out = e[2]
		_ev.clear()
		if D.state == "launched":
			r.launched = true
		if r.out != "" and t > holdT + 5:
			break
	r.dmg = hp0 - D.hp
	SimCore.dispose(S)
	return r


## Both fire a stage-`stage` beam at each other (D's `late` ticks after A's), D dy higher: did a struggle start, and did a beam touch anyone first?
func _meet(gap: float, dy: float, stage: int, late: int = 0) -> Dictionary:
	var S: SimState = _air(gap, dy, true)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var r := {"meet": false, "touch": false, "deg": 0.0}
	r.deg = absf(atan2(dy, gap)) * 180.0 / PI
	for t in range(holdT + late + 200):
		_step(S, _beam(S, A, D, t, holdT), _beam(S, D, A, t - late, holdT) if t >= late else SimIntent.new())
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_meet":
				r.meet = true
			elif e[1] == "cue" and (e[2] == "beam_touch" or e[2] == "beam_inside") and not bool(r.meet):
				r.touch = true
		_ev.clear()
		if bool(r.meet) or t > holdT + late + 150:
			break
	SimCore.dispose(S)
	return r


## A fires a stage-`stage` beam at a rival 3,000 off and, from the release, steers toward `steer` (a sector; 0 none). Per tick while it pours:
## the aim's turn (degrees); every segment's straightness; at the end of the pour, the angle between the front and the newest segment and
## the chain's widest gap from the chord between them.
func _turned(stage: int, steer: int) -> Dictionary:
	var S: SimState = _air(3000.0, 1200.0, true)
	var A = S.fighters[0]
	var D = S.fighters[1]
	D.x = SimWrap.wrap(A.x - 3000.0)   # behind him: nobody in the beam's way
	D.y = A.y + 1200.0
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var out := {"maxTurn": 0.0, "crooked": 0, "bend": 0.0, "bow": 0.0, "poured": 0, "fired": false, "aim0": [0.0, 0.0], "steps": 0, "hw": 0.0}
	var last := {}   # emission step -> [x, y, vx, vy]
	var prevAim: Array = []
	var b = null
	for t in range(holdT + 200):
		var a := _beam(S, A, D, t, holdT, steer)
		if t <= holdT:
			a.rsAim = 4   # 45 degrees up and to the right while charging: the throw's sector (the rival is behind him, so no assist snaps it)
		_step(S, a, SimIntent.new())
		b = null
		for x in S.beams:
			if x.segOn and x.A == A:
				b = x
		if b == null:
			if bool(out.fired):
				break
			continue
		out.fired = true
		out.hw = b.hw
		if prevAim.is_empty():
			out.aim0 = [b.aimX, b.aimY]
		else:
			var c: float = clampf(b.aimX * float(prevAim[0]) + b.aimY * float(prevAim[1]), -1.0, 1.0)
			out.maxTurn = maxf(float(out.maxTurn), acos(c) * 180.0 / PI)
		prevAim = [b.aimX, b.aimY]
		var now := {}
		for j in range(SimBeamSeg.count(b)):
			var o: int = j * SimBeamSeg.STRIDE
			var kk: int = int(b.seg[o + 4])
			now[kk] = [b.seg[o], b.seg[o + 1], b.seg[o + 2], b.seg[o + 3]]
			if last.has(kk):
				var w: Array = last[kk]
				if absf(float(w[2]) - b.seg[o + 2]) > 1e-9 or absf(float(w[3]) - b.seg[o + 3]) > 1e-9 or absf(float(w[0]) + float(w[2]) - b.seg[o]) > 1e-6 or absf(float(w[1]) + float(w[3]) - b.seg[o + 1]) > 1e-6:
					out.crooked += 1
		last = now
		if b.emitLeft > 0:
			out.poured += 1
		elif int(out.poured) > 0 and float(out.bend) == 0.0 and SimBeamSeg.count(b) >= 3:
			# the pour is over: the front and the newest segment, and the chain's widest gap from the chord between them
			var n: int = SimBeamSeg.count(b)
			var f0: Array = [b.seg[0], b.seg[1], b.seg[2], b.seg[3]]
			var o2: int = (n - 1) * SimBeamSeg.STRIDE
			var nw: Array = [b.seg[o2], b.seg[o2 + 1], b.seg[o2 + 2], b.seg[o2 + 3]]
			var cc: float = clampf((float(f0[2]) * float(nw[2]) + float(f0[3]) * float(nw[3])) / maxf(1e-9, SimDetMath.hypot(float(f0[2]), float(f0[3])) * SimDetMath.hypot(float(nw[2]), float(nw[3]))), -1.0, 1.0)
			out.bend = acos(cc) * 180.0 / PI
			out.steps = int(b.seg[o2 + 4]) - int(b.seg[4])   # emission steps between the front and the newest
			var cx: float = float(nw[0]) - float(f0[0])
			var cy: float = float(nw[1]) - float(f0[1])
			var cl: float = maxf(SimDetMath.hypot(cx, cy), 1e-9)
			for j in range(n):
				var o3: int = j * SimBeamSeg.STRIDE
				out.bow = maxf(float(out.bow), absf((b.seg[o3] - float(f0[0])) * cy - (b.seg[o3 + 1] - float(f0[1])) * cx) / cl)
	SimCore.dispose(S)
	return out


## stream-carve: what a carve changes, now: the ground's deformation, every building's hp, how many stand, the trees standing.
func _snap(S: SimState) -> Dictionary:
	var hp := PackedFloat64Array()
	var up: int = 0
	for b in S.buildings:
		hp.append(b.hp)
		if b.alive:
			up += 1
	var tr: int = 0
	for t in S.trees:
		if t.alive:
			tr += 1
	return {"deform": S.deform.duplicate(), "hp": hp, "up": up, "trees": tr}


## Between two snaps: the ground moved (the sum over its columns), the hp the buildings lost, buildings fallen, trees lost.
func _delta(a: Dictionary, b: Dictionary) -> Dictionary:
	var dd: float = 0.0
	for i in range(a.deform.size()):
		dd += absf(float(b.deform[i]) - float(a.deform[i]))
	var dh: float = 0.0
	for i in range(a.hp.size()):
		dh += maxf(0.0, float(a.hp[i]) - float(b.hp[i]))
	return {"ground": dd, "hp": dh, "fell": int(a.up) - int(b.up), "trees": int(a.trees) - int(b.trees)}


## The tall-tower row's tower stands within this of the fight's plane, inside a stage 5 stream's carve (damageArea's radius about 430). Batch 2's
## city-landmarks put another tower of the same height (4,875) first in the list, 1,605 off the plane, where the stream passes it by; main's,
## 187.5 off, is still the one taken.
const TALL_DZ: float = 300.0


## Where the carve rows stand (seed 11's planet): the tallest building on the fight's plane that a blast may reach, with A's place `back` units before it at the height
## `over` above the ground there, or at the roof's height (over < 0) with air under him. {} when there is none at least minH tall. maxDz: how far
## off the plane its footprint may stand (a blast's reach unless asked).
func _site(back: float, over: float, minH: float, maxDz: float = INF) -> Dictionary:
	var S: SimState = _air(3000.0, 1200.0, true)
	var best: Dictionary = {}
	for i in range(S.buildings.size()):
		var b = S.buildings[i]
		if not b.alive or WorldSettle.noTarget(b.landmark) or WorldStructures.dz(b) > minf(WorldStructures.Z_REACH, maxDz):   # on the fight's plane, where a blast reaches
			continue
		var h: float = WorldStructures.curH(b)
		var top: float = WorldStructures.baseY(S, b) + h
		var ax: float = SimWrap.wrap(b.x - back)
		var g: float = WorldTerrain.groundY(S, ax)
		var ay: float = g + over if over >= 0.0 else top
		if h < minH or ay < g + 300.0 or (not best.is_empty() and h <= float(best.h)):
			continue
		best = {"bi": i, "x": b.x, "h": h, "top": top, "ax": ax, "ay": ay}
	SimCore.dispose(S)
	return best


## A put at (ax, ay) and held there a moment; his rival 3,000 behind him and 1,200 above, out of the beam's way, so it touches nobody and the
## carve's length (the distance to him plus the overshoot) holds still.
func _place(S: SimState, ax: float, ay: float) -> void:
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(20):
		A.x = SimWrap.wrap(ax)
		A.y = ay
		D.x = SimWrap.wrap(ax - 3000.0)
		D.y = ay + 1200.0
		for f in S.fighters:
			f.vx = 0.0
			f.vy = 0.0
		_step(S, SimIntent.new(), SimIntent.new())
	_ev.clear()


## A fires a stage-`stage` beam thrown at sector `throw` (11.25 degrees a sector) from the site, then steers toward `steer` (0 holds the
## course); the stream on or off. What the carve changed, from the fire until the beam is gone, and the site's building's hp lost. With
## `poke`, once the stream has carved: does the gameplay hash read its carved places and its spent segments carving on?
func _carveRun(seg: bool, site: Dictionary, stage: int, throw: int, steer: int, poke: bool = false, trace: bool = false) -> Dictionary:
	var S: SimState = _air(3000.0, 1200.0, seg)
	SimBeamSeg.trace = [] if trace else null
	_place(S, float(site.ax), float(site.ay))
	var A = S.fighters[0]
	var D = S.fighters[1]
	var tb = S.buildings[int(site.bi)]
	var hp0: float = tb.hp
	var holdT: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var r := {"fired": false, "segs": false, "deg0": 0.0, "deg1": 0.0, "cells": 0, "pokeCell": false, "pokeThru": false, "touched": false, "holdTicks": 0, "holdDust": 0}
	var before: Dictionary = _snap(S)
	for t in range(holdT + 400):
		var a := _beam(S, A, D, t, holdT, steer)
		if t <= holdT:
			a.rsAim = throw
		_step(S, a, SimIntent.new())
		var dustNow: bool = false
		for e in _ev:
			if e[1] == "cue" and (e[2] == "beam_touch" or e[2] == "beam_inside"):
				r.touched = true
			elif e[1] == "dust":
				dustNow = true
		_ev.clear()
		var b = null
		for x in S.beams:
			if x.A == A:
				b = x
		if b == null:
			if bool(r.fired) and t > holdT:
				break
			continue
		var ux: float = b.aimX if b.segOn else b.ux
		var uy: float = b.aimY if b.segOn else b.uy
		if not bool(r.fired):
			r.deg0 = atan2(uy, ux) * 180.0 / PI
		r.fired = true
		r.segs = b.segOn
		r.ox = b.ox
		r.oy = b.oy
		r.deg1 = atan2(uy, ux) * 180.0 / PI
		if b.segOn:
			r.cells = b.segCarved
			if b.emitLeft > 0 and b.seg.size() >= SimBeamSeg.STRIDE and b.seg[4] > 0.0:   # pouring, its first segment spent: the hold's impact
				r.holdTicks += 1
				if dustNow:
					r.holdDust += 1
			if poke and not bool(r.pokeThru) and b.segCarved > 0 and b.segThru.size() > 0:
				var h0: String = String(SimHash.stateHash(S).gameplay)
				b.segCell[-7] = 99
				var h1: String = String(SimHash.stateHash(S).gameplay)
				b.segCell.erase(-7)
				b.segThru.append_array(PackedFloat64Array([99.0, 1.0, 0.0, 0.0, 0.0]))
				var h2: String = String(SimHash.stateHash(S).gameplay)
				b.segThru = b.segThru.slice(0, b.segThru.size() - SimBeamSeg.THRU)
				var h3: String = String(SimHash.stateHash(S).gameplay)
				r.pokeCell = h1 != h0 and h3 == h0
				r.pokeThru = h2 != h0 and h3 == h0
	r.merge(_delta(before, _snap(S)))
	r.trace = SimBeamSeg.trace if trace else []
	SimBeamSeg.trace = null
	r.towerLost = hp0 - tb.hp
	r.towerUp = tb.alive
	SimCore.dispose(S)
	return r


## A computer match on the arena with the trial and the stream on, recorded and played back through text: [ok, segment beams seen].
## The replay rows play seed 71 (and 72 in the full run), then on until one has a stream beam, at most REP_SEEDS: whether the computer fires a beam in its
## minute moves with the data (in Orb's state seed 71's never does; 72 and 73 fire two each).
const REP_SEEDS: int = 8

func _replay(seed: int) -> Array:
	var R := SimCore.createSim()
	var rec := SimReplay.recorder(R, seed, {"p1": true, "p2": true}, {"world": "arena", "intro": false, "beamSeg": true, "horde": false})
	var seen0: int = segBeams
	var ids := {}
	for t in range(3600):
		rec.step([null, null])
		_watch(R)
		for b in R.beams:
			if b.segOn and not ids.has(b.get_instance_id()):
				ids[b.get_instance_id()] = true
				segBeams += 1
		R.out.fx.clear()
		R.out.feed.clear()
		if R.game.ko != null and R.game.koT > 3.0:
			break
	var rp: Dictionary = rec.finish()
	SimCore.dispose(R)
	var res: Dictionary = SimReplay.play(JSON.parse_string(JSON.stringify(rp)))
	return [bool(res.ok), segBeams - seen0, "" if res.ok else String(res.reason) + " at tick " + str(res.firstBadTick)]


## The stream is part of the beam trial (Game Design, wave1-balance-read.md section 7 item 5): a match whose setup names no "beamSeg" has it on
## whenever the trial is, off when the trial is off (main's data), and a setup's own "beamSeg" wins either way. The replay's header agrees.
func _followsTrial() -> void:
	var dataOn: bool = SimBeamSeg.enabled()   # (loads the data first)
	SimBeamSeg.on_ = false   # the stream's own switch held off, as on main: in Orb's state its trial row turns it on, and a match then has it whatever the beam trial says
	var got: Array = []
	for force in [1, 0]:
		DirBeamSpace.setForce(force)
		for su in [{"intro": false, "horde": false}, {"intro": false, "horde": false, "beamSeg": false}, {"intro": false, "horde": false, "beamSeg": true}]:
			var S := SimCore.createSim()
			SimCore.newMatch(S, 3, {"p1": false, "p2": false}, su)
			got.append(S.beamSegOn)
			SimCore.dispose(S)
	var hOn: String = str(SimReplay.dataHash({"intro": false}))
	DirBeamSpace.setForce(1)
	var hTrial: String = str(SimReplay.dataHash({"intro": false}))
	var hSeg: String = str(SimReplay.dataHash({"intro": false, "beamSeg": true}))
	SimBeamSeg.on_ = dataOn
	ok(got == [true, false, true, false, false, true] and hTrial == hSeg and hTrial != hOn, "the stream follows the beam trial: trial on, a match with no setup key has it (%s), its own false keeps it off (%s); trial off, off (%s), its own true on (%s); the replay header reads the same (%s)" % [str(got[0]), str(got[1]), str(got[3]), str(got[5]), str(hTrial == hSeg and hTrial != hOn)])


## A beam fired level from a body 2,000 over the ground, its hold of `hold` ticks, stepped by SimBeamSeg.step alone: the bodies along its line
## (20 to 1,500 units out, on it and 0.9 of the touch off it) that no tick both reached and found inside (SimBeamSeg.reached, dist). Returns
## [missed, bodies, the first missed's distance or -1, sv, the touch].
func _lone(stage: int, hold: int) -> Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4, {"p1": true, "p2": true}, {"intro": false, "horde": false, "beamSeg": true})
	var A = S.fighters[0]
	var D = S.fighters[1]
	A.y = WorldTerrain.groundY(S, A.x) + 2000.0
	D.x = SimWrap.wrap(A.x + 8000.0 * A.face)
	D.y = A.y
	A.ki = 100.0
	DirBeamSpace.fire(S, A, stage)
	var b = S.beams[S.beams.size() - 1]
	if not b.segOn:
		SimCore.dispose(S)
		return [-1, 0, -1.0, 0.0, 0.0]
	if hold > 1:
		b.holdT = hold
		b.emitLeft = hold - 1
	var r: float = b.hw + float(DirBeamSpace.cfg().bodyR)
	var pts: Array = []
	var d: float = 20.0
	while d <= 1500.0:
		pts.append([d, 0.0])
		pts.append([d, 0.9 * r])
		d += 10.0
	var hit := PackedByteArray()
	hit.resize(pts.size())
	var ux: float = b.aimX
	var uy: float = b.aimY
	for t in range(60):
		SimBeamSeg.step(S, b)
		if SimBeamSeg.count(b) == 0:
			break
		for q in range(pts.size()):
			var px: float = ux * pts[q][0] - uy * pts[q][1]
			var py: float = uy * pts[q][0] + ux * pts[q][1]
			if SimBeamSeg.reached(b, px, py) and SimBeamSeg.dist(b, px, py) <= r:
				hit[q] = 1
	var missed: int = 0
	var first: float = -1.0
	for q in range(pts.size()):
		if hit[q] == 0:
			missed += 1
			if first < 0.0:
				first = pts[q][0]
	var out: Array = [missed, pts.size(), first, b.sv, r]
	SimCore.dispose(S)
	return out


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--ci":
			ci = true
	# Window 9b (Simulation's w9b-core-pins): every row here stands on the default world's opening with the fighters 600 over the ground (the trial's
	# places). The opening band (planet.json touchClear 2400, touchReach 3100) opens at a town's edge, where towers stand taller than that: the beams
	# meet buildings, so a dodge reads as a miss, two fronts never meet, and the carve runs on another site. The check runs on the opening it was
	# written on (touchClear 0, World's pin for tests; each check is its own process, so nothing is put back).
	WorldPin.oldOpening()
	SimInputData.load_and_apply()
	if not SimBeamSeg.errors().is_empty():
		print("FAIL  beamseg.json did not load: %s" % "; ".join(SimBeamSeg.errors()))
		print("BEAM SEGMENTS: 1 check(s) failed")
		quit(1)
		return
	print("the stream's own switch in the data: %s (main's is off; Orb's state turns it on, the trial row); cap %d, turn %.0f and %.0f degrees a second" % ["on" if SimBeamSeg.enabled() else "off", SimBeamSeg.maxSeg, SimBeamSeg.turnPlain, SimBeamSeg.turnTop])
	DirBeamSpace.setForce(1)
	_followsTrial()
	var offShot: Dictionary = _shot(3, 1500.0, "stands", false)
	ok(not bool(offShot.segs) and offShot.out == "HIT", "with the stream off, the trial's beam has no segments and plays as before (%s, %.1f of %.1f)" % [offShot.out, float(offShot.dmg), float(offShot.total)])
	# --- touch is damage, by the chain
	var never: Dictionary = _shot(1, 4000.0, "dashing", true)
	var stand: Dictionary = _shot(3, 1500.0, "stands", true)
	var half: Dictionary = _shot(3, 1500.0, "leave", true, 25)
	print("      the stream: never in it %.1f (%s); stands in it %.1f of %.1f (%s, launched %s); leaves 25 ticks after the touch %.1f (%s)" % [float(never.dmg), never.out, float(stand.dmg), float(stand.total), stand.out, str(stand.launched), float(half.dmg), half.out])
	ok(bool(never.segs) and float(never.dmg) == 0.0 and never.out == "DODGE", "a fighter who never enters the stream takes nothing, and is told DODGED (%.1f, %s)" % [float(never.dmg), never.out])
	ok(bool(stand.segs) and absf(float(stand.dmg) - float(stand.total)) <= 0.02 * float(stand.total) and stand.out == "HIT" and bool(stand.launched), "one who stands in all of it takes today's hit to within 2%% (%.1f of %.1f) and is launched (%s)" % [float(stand.dmg), float(stand.total), stand.out])
	ok(bool(half.segs) and float(half.dmg) >= 0.4 * float(half.total) and float(half.dmg) <= 0.75 * float(half.total) and not bool(half.launched), "one who leaves halfway takes between 40%% and 75%% (%.0f%%), and isn't launched (%s)" % [100.0 * float(half.dmg) / maxf(1.0, float(half.total)), half.out])
	# --- fronts that meet
	var meets: Array = []
	var allMeet: bool = true
	var combos: Array = [[1500.0, 0.0, 0], [3000.0, 0.12, 0], [4500.0, -0.2, 0], [3000.0, 0.0, 15]] if ci else [[1500.0, 0.0, 0], [1500.0, 0.12, 0], [1500.0, -0.2, 0], [3000.0, 0.0, 0], [3000.0, 0.12, 0], [3000.0, -0.2, 0], [4500.0, 0.0, 0], [4500.0, -0.2, 0], [3000.0, 0.0, 15]]
	for cmb in combos:
		var m: Dictionary = _meet(float(cmb[0]), float(cmb[0]) * float(cmb[1]), 3, int(cmb[2]))
		meets.append("%d at %.0f deg%s: %s" % [int(cmb[0]), float(m.deg), (" (%d late)" % int(cmb[2])) if int(cmb[2]) > 0 else "", "meet" if bool(m.meet) else ("TOUCH" if bool(m.touch) else "none")])
		allMeet = allMeet and bool(m.meet) and not bool(m.touch)
	ok(allMeet, "two streams aimed within 15 degrees of each other always start a struggle and never pass through: %s" % ", ".join(meets))
	# --- a turned beam
	var plain: Dictionary = _turned(3, 12)   # from 45 degrees up toward 135
	var top: Dictionary = _turned(6, 12)
	var still: Dictionary = _turned(3, 0)
	var rateP: float = SimBeamSeg.turnPlain / 60.0
	var rateT: float = SimBeamSeg.turnTop / 60.0
	print("      turned: stage 3 at most %.3f deg a tick over %d ticks of pour (bend %.1f deg, the chain %.0f off its chord, half-width %.0f); top stage at most %.3f; at rest %.3f" % [float(plain.maxTurn), int(plain.poured), float(plain.bend), float(plain.bow), float(plain.hw), float(top.maxTurn), float(still.maxTurn)])
	ok(bool(plain.fired) and float(plain.maxTurn) <= rateP + 1e-6 and float(plain.maxTurn) >= rateP * 0.99, "the aim turns at most 24 degrees a second at stage 3 (%.4f deg a tick, cap %.4f)" % [float(plain.maxTurn), rateP])
	ok(bool(top.fired) and float(top.maxTurn) <= rateT + 1e-6 and float(top.maxTurn) >= rateT * 0.99, "and at most 12 at the top stage (%.4f, cap %.4f)" % [float(top.maxTurn), rateT])
	ok(bool(still.fired) and float(still.maxTurn) < 1e-9 and float(still.bend) < 1e-6, "with the stick at rest the aim doesn't turn and the stream doesn't bend (%.6f, %.6f)" % [float(still.maxTurn), float(still.bend)])
	ok(int(plain.crooked) == 0 and int(top.crooked) == 0, "every segment flies straight: the same velocity each tick, moved by exactly it (%d and %d off)" % [int(plain.crooked), int(top.crooked)])
	var want: float = rateP * float(int(plain.steps))
	ok(absf(float(plain.bend) - want) <= rateP * 2.0 and float(plain.bow) > float(plain.hw), "the bend shows in the segment positions: front and tail %.1f deg apart (the pour's turn, %.1f), the chain %.0f units off its chord (more than its half-width %.0f)" % [float(plain.bend), want, float(plain.bow), float(plain.hw)])
	# --- the carve (stream-carve)
	var low: Dictionary = _site(1600.0, 600.0, 200.0)   # 600 over the ground 1,600 before a building: thrown 22.5 degrees down, it meets the ground short of it, then carves on under it
	if low.is_empty():
		ok(false, "the carve rows found a building on seed 11's planet to stand by")
	else:
		var line: Dictionary = _carveRun(false, low, 3, 30, 0)
		var steady: Dictionary = _carveRun(true, low, 3, 30, 0, true)
		print("      carve, fired 22.5 degrees down 1,600 before a building %.0f tall: the trial's straight beam moved the ground %.0f, took %.0f hp, felled %d, trees %d; the steady stream %.0f, %.0f, %d, %d (%d places; thrown at %.1f deg, %.1f at its end; touched anyone: %s %s)" % [float(low.h), float(line.ground), float(line.hp), int(line.fell), int(line.trees), float(steady.ground), float(steady.hp), int(steady.fell), int(steady.trees), int(steady.cells), float(steady.deg0), float(steady.deg1), str(line.touched), str(steady.touched)])
		var gOk: bool = float(line.ground) > 0.0 and absf(float(steady.ground) - float(line.ground)) <= 0.05 * float(line.ground)
		var hOk: bool = float(line.hp) > 0.0 and absf(float(steady.hp) - float(line.hp)) <= 0.05 * float(line.hp)
		ok(bool(steady.segs) and not bool(line.segs) and gOk and hOk and absf(float(steady.fell) - float(line.fell)) <= 1.0, "a steady stream carves as the trial's straight beam fired the same way: the ground moved %.0f against %.0f, %.0f hp against %.0f (both within 5%%), %d buildings felled against %d" % [float(steady.ground), float(line.ground), float(steady.hp), float(line.hp), int(steady.fell), int(line.fell)])
		ok(int(steady.holdTicks) > 10 and int(steady.holdDust) * 10 >= int(steady.holdTicks) * 9, "a held stream's impact keeps its looks every tick, as before the carve (dust on %d of the hold's %d ticks after its first segment was spent)" % [int(steady.holdDust), int(steady.holdTicks)])
		# Game Design's ruling (b): a stage 5 stream thrown 22.5 degrees down, then steered up toward 22.5 while it pours (its whole pour 1.3 s), so its
		# later lines meet the ground farther out or not at all: a carry-on along each of them would fan out over new ground and air
		var fan: Array = []
		for st in [2, 0]:
			var tr: Dictionary = _carveRun(true, low, 5, 30, st, false, true)
			var lo: float = 1e9
			var hi: float = -1e9
			var lines: Dictionary = {}
			for q in tr.trace:
				var a: float = atan2(float(q[1]) - float(tr.oy), SimWrap.sdx(float(tr.ox), float(q[0]))) * 180.0 / PI
				lo = minf(lo, a)
				hi = maxf(hi, a)
				lines[int(q[2])] = true
			fan.append({"turn": absf(float(tr.deg1) - float(tr.deg0)), "spread": (hi - lo) if tr.trace.size() > 0 else 0.0, "n": tr.trace.size(), "lines": lines.size()})
		var cap: float = SimBeamSeg.turnPlain * (SimBeamSeg.PACE + 2.0 * SimConst.DT)   # what the aim can turn while the carry-on runs, and two ticks
		print("      carry-on: steered up, the stream turned %.1f deg and its carry-on spanned %.2f deg (%d points over %d lines); held, %.1f and %.2f (%d points over %d lines)" % [float(fan[0].turn), float(fan[0].spread), int(fan[0].n), int(fan[0].lines), float(fan[1].turn), float(fan[1].spread), int(fan[1].n), int(fan[1].lines)])
		ok(float(fan[0].turn) >= 15.0 and float(fan[0].spread) <= cap and float(fan[0].spread) * 3.0 < float(fan[0].turn) and float(fan[1].spread) < 0.01 and int(fan[0].n) > 0 and absf(float(fan[0].n) - float(fan[1].n)) <= 0.25 * float(fan[1].n), "a turned stream's carry-on is one line, not a fan: it turned %.1f deg, its carry-on spans %.2f (at most %.2f, what the aim turns while the carry-on runs), with %d points against the held stream's %d" % [float(fan[0].turn), float(fan[0].spread), cap, int(fan[0].n), int(fan[1].n)])
		ok(bool(steady.pokeCell) and bool(steady.pokeThru), "the places a stream has carved and its spent segments carving on are in the gameplay hash (%s, %s)" % [str(steady.pokeCell), str(steady.pokeThru)])
	var tall: Dictionary = _site(3000.0, -1.0, 600.0, TALL_DZ)   # at a tower's roof height, 3,000 before it, on the stream's own line
	if tall.is_empty():
		ok(false, "the carve rows found a tower at least 600 tall on seed 11's planet")
	else:
		var bent: Dictionary = _carveRun(true, tall, 5, 2, 30)   # thrown 22.5 degrees up, over the roof; then steered down toward -22.5
		var held: Dictionary = _carveRun(true, tall, 5, 2, 0)
		print("      a tower %.0f tall, 3,000 off at its roof's height, a stage 5 stream thrown 22.5 degrees up: steered down it turned from %.1f to %.1f deg and the tower lost %.0f hp (standing: %s); held steady (%.1f to %.1f) it lost %.0f" % [float(tall.h), float(bent.deg0), float(bent.deg1), float(bent.towerLost), str(bent.towerUp), float(held.deg0), float(held.deg1), float(held.towerLost)])
		ok(float(bent.towerLost) > 0.0 and float(held.towerLost) == 0.0 and float(bent.deg1) < 0.0, "a stream bent down through a tower damages it (%.0f hp), where the same stream held steady passes over it and leaves it whole (%.0f)" % [float(bent.towerLost), float(held.towerLost)])
	# --- replays, and the cap everywhere
	var reps: Array = []
	var repOk: bool = true
	var repSegs: int = 0
	var rs: int = 71
	while rs < 71 + (1 if ci else 2) or (repSegs == 0 and rs < 71 + REP_SEEDS):
		var rp: Array = _replay(rs)
		repOk = repOk and bool(rp[0])
		repSegs += int(rp[1])
		reps.append("seed %d: %s, %d stream beams%s" % [rs, "replays" if bool(rp[0]) else "DIFFERS", int(rp[1]), "" if rp[2] == "" else " (" + String(rp[2]) + ")"])
		rs += 1
	ok(repOk and repSegs > 0, "a computer match with the stream on replays bit for bit through text (%s)" % "; ".join(reps))
	var lone: Array = []
	var loneOk: bool = true
	for c in [[2, 1], [6, 1], [2, 20]]:
		var lr: Array = _lone(int(c[0]), int(c[1]))
		loneOk = loneOk and int(lr[0]) == 0 and int(lr[1]) > 0
		lone.append("stage %d, a hold of %d: %d of %d missed%s (%.0f units a tick, the touch %.0f)" % [int(c[0]), int(c[1]), int(lr[0]), int(lr[1]), "" if float(lr[2]) < 0.0 else ", the first at %.0f" % float(lr[2]), float(lr[3]), float(lr[4])])
	ok(loneOk, "a lone segment touches what it flew past: every body along a snap's line and a held beam's is reached and inside on some tick (%s)" % "; ".join(lone))
	ok(capOver == 0 and maxSeen > 0 and maxSeen <= 60, "the segment count never exceeds the cap or the hold, in every row and the computer matches (the most %d; over on %d ticks)" % [maxSeen, capOver])
	DirBeamSpace.setForce(-1)
	print("\nbeam_segments_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("BEAM SEGMENTS: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
