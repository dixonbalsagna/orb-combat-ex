extends SceneTree
## B0, why beam clashes are missed in duels (docs/design/co-op-setups.md section 11; the EP's brief of 2026-12-21). A probe: it changes
## nothing in the game and reads the sim from outside, in whatever data the tree holds (main's, or Orb's state with the beam trial on).
##   --grid: A fires a stage 1, 2 or 3 beam at D from 10 to 60 body heights, either level in open air, or fired down at 30 degrees at D
##     standing on flat ground (so the ground stops it just past D). D answers with RB and the stick toward A, starting k ticks from
##     A's fire: with the trial on, pushed again each tick until its hold starts, then let go at stage 1; with it off, the stick's
##     fire-back press, held 20 ticks. Each start k met (a clash) or missed, and why. The run with no answer gives:
##       - A's beam's lit ticks (its fire to its end);
##       - its front's arrival;
##       - the front's real hit-stop: the ticks the fight's clock stands still after the touch;
##       - D's stun just after it.
##   --matches=N [--level=medium]: computer against computer duels from seed 1. Every beam fired at a fighter is counted as answered or
##     not, then met or not, and why.
## The causes, in the order they are judged (section 11's five, as the code shows them):
##   - taken: the answer's hold was taken, by their beam (its front or its launch) or by something else;
##   - dark: their beam was gone when the answer fired;
##   - passed (the stream on): their beam was still out, but no segment of it was left between their hands and D: its tail had gone past
##     D, so the answer's front had nothing to meet;
##   - exchange: an exchange other than a brawl ran while both beams were lit;
##   - out: both fronts were fully out while both were lit, and they never met;
##   - no answer: the computer's draw said no, or its fire-back couldn't start;
##   - refused: the answer was refused, with the game's word;
##   - geometry: both lit, a front travelling, no exchange, and still no meeting (the angle or the lines apart).
##   godot --headless --path . --script res://sim/director/tools/clash_probe.gd -- --grid [--step=6] [--stages=1,2,3] [--ranges=10,20,30,40,50,60] [--out=file.json]
## (the grid scans k every --step ticks and narrows each edge between met and missed to one tick; its cause counts are the scan's)
##   godot --headless --path . --script res://sim/director/tools/clash_probe.gd -- --matches=12 [--level=medium] [--out=file.json]

const BH: float = 75.0
var STAGES: Array = [1, 2, 3]
var RANGES: Array = [10, 20, 30, 40, 50, 60]
const SEED: int = 11
var step: int = 6
var kBack: int = 40
var kFwd: int = 110
var _ev: Array = []
var trial: bool = false
var spotX: float = -1.0
var out: Dictionary = {}


func _init() -> void:
	var a: Array = OS.get_cmdline_user_args()
	var grid: bool = false
	var matches: int = 0
	var level: String = "medium"
	var path: String = ""
	for x in a:
		var s: String = String(x)
		if s == "--grid":
			grid = true
		elif s.begins_with("--step="):
			step = int(s.substr(7))
		elif s.begins_with("--matches="):
			matches = int(s.substr(10))
		elif s.begins_with("--level="):
			level = s.substr(8)
		elif s.begins_with("--stages="):
			STAGES = Array(s.substr(9).split(",")).map(func(v): return int(v))
		elif s.begins_with("--ranges="):
			RANGES = Array(s.substr(9).split(",")).map(func(v): return int(v))
		elif s.begins_with("--out="):
			path = s.substr(6)
	trial = DirBeamSpace.on()
	out["trial"] = trial
	print("clash probe: the beam trial is %s in this tree's data" % ("ON (the beam in space)" if trial else "off (the travelling beam)"))
	if grid:
		_grid()
	if matches > 0:
		_matches(matches, level)
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(JSON.stringify(out, "  "))
		f.close()
	print("clash probe done")
	quit(0)


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a, b])
	for e in S.out.fx:
		_ev.append([S.tick, String(e.type), String(e.kind), String(e.text) if "text" in e else "", int(e.actor) if "actor" in e else -1, String(e.source) if "source" in e else ""])
	S.out.fx.clear()
	S.out.feed.clear()


## The stick's beam intent: 1 its push (a start), 2 held, 3 let go, 0 nothing.
func _stick(S: SimState, f, o, ph: int) -> SimIntent:
	var i := SimIntent.new()
	if ph == 0:
		return i
	i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	i.rsMask = DirStick.RB
	i.stanceMask = DirStick.RB
	i.rsAim = DirBeamSpace.sectorTo(S, f, o)
	if ph == 1:
		i.rsStart = true
		i.rsHeld = true
	elif ph == 2:
		i.rsHeld = true
	else:
		i.rsRelease = true
	return i


## The flattest dry stretch of the planet 4,000 units long (the ground geometry's place), found once.
func _spot(S: SimState) -> float:
	if spotX >= 0.0:
		return spotX
	var best: float = INF
	var x: float = 0.0
	while x < SimConst.W:
		var lo: float = INF
		var hi: float = -INF
		var wet: bool = false
		var s: float = -300.0
		while s <= 4300.0:
			var gx: float = SimWrap.wrap(x + s)
			var g: float = WorldTerrain.groundY(S, gx)
			lo = minf(lo, g)
			hi = maxf(hi, g)
			if WorldTerrain.seaAt(S, gx):
				wet = true
			s += 50.0
		if not wet and hi - lo < best:
			best = hi - lo
			spotX = x
		x += 200.0
	out["groundSpot"] = {"x": spotX, "rise": best}
	print("  the ground geometry's place: x %.0f, the ground varies %.0f units over its 4,600" % [spotX, best])
	return spotX


## The two, gap apart: level in the air (600 above the highest ground under them), or D standing on the flat stretch and A above at 30 degrees.
func _pair(gap: float, ground: bool, sd: int = SEED) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": false}, {"intro": false, "horde": false})
	out["segments"] = bool(S.beamSegOn)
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
	var ax: float
	var ay: float
	var dx: float
	var dy: float
	if ground:
		var x0: float = _spot(S)
		ax = SimWrap.wrap(x0 + 100.0)
		dx = SimWrap.wrap(ax + gap * 0.8660254)
		dy = WorldTerrain.groundY(S, dx)
		ay = dy + gap * 0.5
	else:
		ax = A.x
		dx = SimWrap.wrap(ax + gap)
		var hi: float = -INF
		var s: float = -200.0
		while s <= gap + 200.0:
			hi = maxf(hi, WorldTerrain.groundY(S, SimWrap.wrap(ax + s)))
			s += 36.0
		ay = hi + 600.0
		dy = ay
	for _k in range(40):
		A.x = ax
		A.y = ay
		D.x = dx
		D.y = dy
		for f in S.fighters:
			f.vx = 0.0
			f.vy = 0.0
		_step(S, SimIntent.new(), SimIntent.new())
	_ev.clear()
	return S


## One shot and its answer. k: D's first press, ticks from A's fire (fireAt: A's fire, ticks from A's push); noAnswer: the base run.
func _shot(stage: int, bh: int, ground: bool, k: int, fireAt: int, noAnswer: bool) -> Dictionary:
	var S: SimState = _pair(float(bh) * BH, ground)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var holdA: int = int(DirBeamMove.cfg().stageTicks[stage - 1]) + 2
	var ts: int = fireAt + k
	var r := {"fire": -1, "touch": -1, "gone": -1, "hitstop": 0, "stun": -1, "met": -1, "dStart": -1, "dRel": -1, "dFire": -1, "dTaken": -1,
		"aLitAtDFire": false, "passed": false, "ex": "", "bothOut": false, "words": "", "answered": false, "aOut": "", "aStage": 0}
	var aB = null
	var dB = null
	var counting: bool = false
	for t in range(holdA + 420):
		var ia: SimIntent = _stick(S, A, D, 1 if t == 0 else (2 if t < holdA else (3 if t == holdA else 0)))
		var id := SimIntent.new()
		if not noAnswer and t >= ts and int(r.dFire) < 0 and int(r.dTaken) < 0:
			if trial:
				if int(r.dStart) < 0:
					id = _stick(S, D, A, 1)   # pushed again each tick until its hold starts
				elif int(r.dRel) < 0:
					if DirBeamMove.stage(D) >= 1:
						id = _stick(S, D, A, 3)
						r.dRel = t
					else:
						id = _stick(S, D, A, 2)
			else:
				id = _stick(S, D, A, 1 if t == ts else (2 if t < ts + 20 else (3 if t == ts + 20 else 0)))
		var T0: float = S.T
		_step(S, ia, id)
		if counting:
			if S.T == T0:
				r.hitstop = int(r.hitstop) + 1
			else:
				counting = false
		for e in _ev:
			if e[1] == "cue" and e[2] == "beam_fire" and e[4] == 0 and int(r.fire) < 0:
				r.fire = t
			elif e[1] == "cue" and e[2] == "beam_fire" and e[4] == 1 and int(r.dFire) < 0:
				r.dFire = t
				r.aLitAtDFire = aB != null and S.beams.has(aB)
				r.passed = r.aLitAtDFire and _passed(aB, D)
			elif e[1] == "cue" and e[2] == "beam_touch" and e[4] == 1 and int(r.touch) < 0:
				r.touch = t
				r.stun = D.stunTicks
				counting = true
			elif e[1] == "cue" and e[2] == "beam_meet" and int(r.met) < 0:
				r.met = t
			elif e[1] == "beam_outcome" and e[4] == 0 and String(r.aOut) == "":
				r.aOut = e[2]
				if e[2] == "CLASH" and int(r.met) < 0:
					r.met = t
			elif e[1] == "cue" and e[2] == "stick_refused" and e[4] == 1:
				if e[5] == "taken" and int(r.dStart) >= 0 and int(r.dFire) < 0 and int(r.dTaken) < 0:
					r.dTaken = t
				elif String(r.words) == "":
					r.words = "stick_refused " + e[3] + "/" + e[5]
			elif e[1] == "cue" and e[2] == "answer_refused" and e[4] == 1 and String(r.words) == "":
				r.words = "answer_refused " + e[5]
			elif e[1] == "cue" and e[2] == "answer_held" and e[4] == 1:
				r.answered = true
		_ev.clear()
		for b in S.beams:
			if aB == null and b.A == A:
				aB = b
				r.aStage = int(b.stage)
			elif dB == null and b.A == D:
				dB = b
		if aB != null and int(r.gone) < 0 and not S.beams.has(aB):
			r.gone = t
		if trial and int(r.dStart) < 0 and DirStick._g(D, DirStick.ST_ON) == 3:
			r.dStart = t
		if trial and int(r.dStart) >= 0 and int(r.dRel) < 0 and int(r.dTaken) < 0 and int(r.dFire) < 0 and DirStick._g(D, DirStick.ST_ON) == 0:
			r.dTaken = t   # the hold went before its let-go, with no fire
		var aLit: bool = aB != null and S.beams.has(aB) and not aB.clashing
		var dLit: bool = dB != null and S.beams.has(dB) and not dB.clashing
		if aLit and dLit:
			var ex = DirBrawl.exOf(S)
			if ex != null and not DirBrawl.isBrawl(ex) and String(r.ex) == "":
				r.ex = String(ex.kind) if "kind" in ex else "?"
			if aB.p >= 1.0 and dB.p >= 1.0:
				r.bothOut = true
		if int(r.met) >= 0 and t > int(r.met) + 2:
			break
		if S.game.ko != null:
			break
		var dDone: bool = noAnswer or int(r.dTaken) >= 0 or (int(r.dFire) >= 0 and (dB == null or not S.beams.has(dB))) or t > ts + 200
		if int(r.gone) >= 0 and dDone and not counting and t > holdA + 30:
			break
	if trial and not noAnswer and int(r.dTaken) >= 0 and int(r.dFire) < 0:
		r.takenBy = "their beam" if int(r.touch) >= 0 and int(r.touch) <= int(r.dTaken) else "other"
	r.startDelay = int(r.dStart) - ts if int(r.dStart) >= 0 else -1
	r.fireDelay = int(r.dFire) - ts if int(r.dFire) >= 0 else -1
	r.cause = _cause(r, S, noAnswer)
	SimCore.dispose(S)
	return r


func _cause(r: Dictionary, S: SimState, noAnswer: bool) -> String:
	if int(r.met) >= 0:
		return "met"
	if noAnswer:
		return "-"
	if int(r.fire) < 0:
		return "their beam never fired (the answer struck first)"
	if not trial:
		if bool(r.answered):
			return "answered, no clash (" + String(r.aOut) + ")"
		return "not taken as an answer" + (" (" + String(r.words) + ")" if String(r.words) != "" else "")
	if int(r.dStart) < 0:
		return "refused" + (" (" + String(r.words) + ")" if String(r.words) != "" else " (never started)")
	if int(r.dTaken) >= 0 and int(r.dFire) < 0:
		return "taken by their beam" if String(r.get("takenBy", "")) == "their beam" else "taken (other)"
	if int(r.dFire) < 0:
		return "never fired" + (" (" + String(r.words) + ")" if String(r.words) != "" else "")
	if not bool(r.aLitAtDFire):
		return "dark"
	if bool(r.passed):
		return "passed"
	if String(r.ex) != "":
		return "exchange (" + String(r.ex) + ")"
	if bool(r.bothOut):
		return "out"
	return "geometry"


## With the stream on: true when no segment of their stream is left between their hands and D (its tail has gone past D), so D's
## answer's front has nothing to meet even though their beam is still out.
func _passed(aB, D) -> bool:
	if aB == null or not aB.segOn:
		return false
	var dx: float = SimWrap.sdx(aB.ox, D.x)
	var dy: float = (D.y + DirBeamSpace.CHEST) - aB.oy
	var sD: float = dx * aB.ux + dy * aB.uy
	for j in range(SimBeamSeg.count(aB)):
		var sj: float = float(aB.seg[j * SimBeamSeg.STRIDE]) * aB.ux + float(aB.seg[j * SimBeamSeg.STRIDE + 1]) * aB.uy
		if sj <= sD + float(DirBeamSpace.cfg().bodyR):
			return false
	return true


# ---- the grid ---------------------------------------------------------------------------------------------------------------------------

func _grid() -> void:
	var cells: Array = []
	var t0: int = Time.get_ticks_msec()
	for ground in [false, true]:
		for stage in STAGES:
			for bh in RANGES:
				var base: Dictionary = _shot(stage, bh, ground, 0, 0, true)
				var fireAt: int = int(base.fire)
				if fireAt < 0:
					print("  %s stage %d %d bh: A's beam never fired" % ["ground" if ground else "air", stage, bh])
					continue
				var c := {"geom": "ground" if ground else "air", "stage": stage, "bh": bh, "aStage": int(base.aStage), "fireAfterPush": fireAt,
					"lit": int(base.gone) - fireAt if int(base.gone) >= 0 else -1, "arrives": int(base.touch) - fireAt if int(base.touch) >= 0 else -1,
					"hitstop": int(base.hitstop), "stun": int(base.stun), "ks": [], "met": [], "causes": {}}
				var res: Dictionary = {}   # k -> its cause
				var del: Dictionary = {}   # k -> [its hold's start, its fire], ticks from its first push
				var k: int = -mini(kBack, fireAt)
				var coarse: Array = []
				while k <= kFwd:
					var rk: Dictionary = _shot(stage, bh, ground, k, fireAt, false)
					res[k] = String(rk.cause)
					del[k] = [int(rk.startDelay), int(rk.fireDelay)]
					coarse.append(k)
					k += step
				for i in range(coarse.size() - 1):   # each edge between met and missed, narrowed to one tick
					var lo: int = coarse[i]
					var hi: int = coarse[i + 1]
					var loMet: bool = res[lo] == "met"
					if loMet == (res[hi] == "met"):
						continue
					while hi - lo > 1:
						var mid: int = (lo + hi) / 2
						var rm: Dictionary = _shot(stage, bh, ground, mid, fireAt, false)
						res[mid] = String(rm.cause)
						del[mid] = [int(rm.startDelay), int(rm.fireDelay)]
						if (res[mid] == "met") == loMet:
							lo = mid
						else:
							hi = mid
				var keys: Array = res.keys()
				keys.sort()
				for kk in keys:
					(c.ks as Array).append([kk, res[kk], del[kk][0], del[kk][1]])
					if res[kk] == "met":
						(c.met as Array).append(kk)
				for kk in coarse:
					if res[kk] != "met":
						c.causes[res[kk]] = int(c.causes.get(res[kk], 0)) + 1
				cells.append(c)
				var m: Array = c.met
				print("  %-6s stage %d (fired %d) %2d bh: lit %3d, front arrives %3d, hit-stop %2d, stun %2d | met %2d of %2d, k %s | %s" % [c.geom, stage, c.aStage, bh, c.lit, c.arrives, c.hitstop, c.stun,
					m.size(), (c.ks as Array).size(), ("%d..%d" % [m.min(), m.max()]) if m.size() > 0 else "none", _spans(c.ks)])
	out["grid"] = cells
	print("  (k: D's first push, ticks from A's fire; %d s)" % ((Time.get_ticks_msec() - t0) / 1000))


## The answer starts as runs of one cause: "met -40..12; dark 14..110".
func _spans(ks: Array) -> String:
	var parts: Array = []
	var i: int = 0
	while i < ks.size():
		var j: int = i
		while j + 1 < ks.size() and ks[j + 1][1] == ks[i][1]:
			j += 1
		parts.append("%s %d..%d" % [ks[i][1], ks[i][0], ks[j][0]])
		i = j + 1
	return "; ".join(parts)


# ---- the matches ------------------------------------------------------------------------------------------------------------------------

func _matches(n: int, level: String) -> void:
	DirAI.level = level
	var tally: Dictionary = {}
	var answers: Dictionary = {}
	var beams: int = 0
	var clashes: int = 0
	var ticks: int = 0
	var t0: int = Time.get_ticks_msec()
	for sd in range(1, n + 1):
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": true, "p2": true}, {"intro": false, "horde": false})
		var recs: Array = []
		var open: Dictionary = {}   # trial: a beam's record by the beam; off: the signature exchange's record
		var prevEx = null
		for t in range(21600):
			var T0: float = S.T
			SimCore.step(S, [null, null])
			ticks += 1
			for e in S.out.fx:
				var ty: String = String(e.type)
				var kd: String = String(e.kind)
				var ac: int = int(e.actor) if "actor" in e else -1
				if ty == "cue" and kd == "beam_meet":
					clashes += 1
					for r in recs:
						if int(r.met) < 0 and int(r.end) < 0:
							r.met = S.tick
				elif ty == "beam_outcome" and kd == "CLASH" and not trial:
					clashes += 1
					for r in recs:
						if int(r.met) < 0 and int(r.a) == ac and int(r.end) < 0:
							r.met = S.tick
				elif ty == "beam_outcome" and not trial:
					for r in recs:
						if int(r.a) == ac and String(r.out) == "" and int(r.end) < 0:
							r.out = kd
				elif ty == "cue" and kd == "stick_refused" and String(e.source) == "taken":
					for r in recs:
						if int(r.d) == ac and int(r.dStart) >= 0 and int(r.dFire) < 0 and int(r.end) < 0:
							r.dTaken = S.tick
				elif ty == "cue" and (kd == "stick_refused" or kd == "answer_refused"):
					for r in recs:
						if int(r.d) == ac and int(r.end) < 0 and int(r.dFire) < 0:
							r.words = kd + " " + String(e.text) + "/" + String(e.source)
				elif ty == "cue" and kd == "beam_touch":
					for r in recs:
						if int(r.d) == ac and int(r.touch) < 0 and int(r.end) < 0:
							r.touch = S.tick
			S.out.fx.clear()
			S.out.feed.clear()
			if trial:
				for b in S.beams:
					if b.sv > 0.0 and not open.has(b):
						var a: int = S.fighters.find(b.A)
						var d: int = 1 - a
						var D = S.fighters[d]
						var w: int = DirBeamSpace._g(D, DirBeamSpace.AW)
						var rival = null
						for x in S.beams:
							if x != b and x.A == D and S.beams.has(x) and x.sv > 0.0:
								rival = x
						var r := {"a": a, "d": d, "stage": int(b.stage), "fire": S.tick, "fb": (w & 2) != 0 and absi((w >> 2) - 1 - S.tick) <= 1, "so": (w & 1) != 0 and absi((w >> 2) - 1 - S.tick) <= 1,
							"answer": rival != null, "dHolding": DirStick._g(D, DirStick.ST_ON) == 3, "dStart": S.tick if DirStick._g(D, DirStick.ST_ON) == 3 else -1, "dFire": -1, "dTaken": -1,
							"touch": -1, "met": -1, "end": -1, "aLitAtDFire": false, "passed": false, "ex": "", "bothOut": false, "beam": b, "dB": null, "words": "", "dEndHold": -1}
						open[b] = r
						recs.append(r)
						for r2 in recs:   # this beam is the other one's answer when it's fired at its shooter while that one is open
							if int(r2.end) < 0 and int(r2.d) == a and r2 != r and int(r2.dFire) < 0:
								r2.dFire = S.tick
								r2.dB = b
								r2.aLitAtDFire = S.beams.has(r2.beam)
								r2.passed = r2.aLitAtDFire and _passed(r2.beam, S.fighters[int(r2.d)])
				for r in recs:
					if int(r.end) >= 0:
						continue
					var D2 = S.fighters[int(r.d)]
					if int(r.dStart) < 0 and DirStick._g(D2, DirStick.ST_ON) == 3:
						r.dStart = S.tick
					if int(r.dStart) >= 0 and int(r.dFire) < 0 and int(r.dEndHold) < 0 and DirStick._g(D2, DirStick.ST_ON) != 3 and not DirBeamMove.pending(D2):
						r.dEndHold = S.tick   # its hold ended with no fire of its own (taken, refused, or let go with nothing)
					var aLit: bool = S.beams.has(r.beam) and not r.beam.clashing
					var dLit: bool = r.dB != null and S.beams.has(r.dB) and not r.dB.clashing
					if aLit and dLit:
						var ex = DirBrawl.exOf(S)
						if ex != null and not DirBrawl.isBrawl(ex) and String(r.ex) == "":
							r.ex = String(ex.kind) if "kind" in ex else "?"
						if r.beam.p >= 1.0 and r.dB.p >= 1.0:
							r.bothOut = true
					var gone: bool = not S.beams.has(r.beam)
					if int(r.met) >= 0 or (gone and (r.dB == null or not S.beams.has(r.dB)) and S.tick - int(r.fire) > 30):
						r.end = S.tick
			else:
				var ex = S.dirS.ex
				if ex != null and ex != prevEx and String(ex.kind) == "sig":
					var a: int = S.fighters.find(ex.A)
					var D = ex.D
					var r := {"a": a, "d": S.fighters.find(D), "fire": S.tick, "kiD": D.ki, "answered": false, "out": "", "met": -1, "end": -1, "ex": ex,
						"answer": false, "touch": -1, "dStart": -1, "dFire": -1, "dTaken": -1}
					recs.append(r)
				prevEx = ex
				for r in recs:
					if int(r.end) >= 0:
						continue
					if r.ex == S.dirS.ex:
						for bt in r.ex.beats:
							if String(bt.op) == "press" and bt.args != null and String(bt.args.get("who", "")) == "D":
								r.answered = true
					else:
						r.end = S.tick
			if S.game.ko != null and S.T - S.game.koT > 3.0:
				break
		for r in recs:
			beams += 1
			var c: String = _matchCause(r)
			if bool(r.answer):
				answers[c] = int(answers.get(c, 0)) + 1
			else:
				tally[c] = int(tally.get(c, 0)) + 1
		print("  seed %2d: %5d ticks, %2d beams" % [sd, S.tick, recs.size()])
		SimCore.dispose(S)
	out["matches"] = {"level": level, "n": n, "beams": beams, "clashes": clashes, "first": tally, "answers": answers, "ticks": ticks}
	print("  %s, %d matches (%d ticks, %d s): %d beams, %d clashes" % [level, n, ticks, (Time.get_ticks_msec() - t0) / 1000, beams, clashes])
	print("  beams fired at a fighter whose own beam wasn't out (the first of a pair), by what came of them:")
	for k in _sorted(tally):
		print("    %4d  %s" % [tally[k], k])
	print("  beams fired as an answer (the rival's beam was out), by what came of them:")
	for k in _sorted(answers):
		print("    %4d  %s" % [answers[k], k])


func _sorted(d: Dictionary) -> Array:
	var ks: Array = d.keys()
	ks.sort_custom(func(x, y): return int(d[x]) > int(d[y]))
	return ks


func _matchCause(r: Dictionary) -> String:
	if int(r.met) >= 0:
		return "met"
	if not trial:
		if bool(r.answered):
			return "answered, no clash (" + String(r.out) + ")"
		return "no answer (its draw, or under 40 ki: %s)" % ("could pay" if float(r.kiD) >= 40.0 else "couldn't pay")
	if bool(r.answer):
		return "an answer itself: " + ("its rival's beam gone first" if int(r.dFire) < 0 else "no meeting")
	if int(r.dStart) < 0 and int(r.dFire) < 0:
		if bool(r.fb):
			return "no answer: its fire-back drawn but never started"
		return "no answer: its draw said " + ("step out" if bool(r.so) else "no")
	if int(r.dTaken) >= 0 and int(r.dFire) < 0:
		return "taken by their beam" if int(r.touch) >= 0 and int(r.touch) <= int(r.dTaken) else "taken (other)"
	if int(r.dFire) < 0:
		var what: String = "its fire-back" if bool(r.fb) else ("its own beam, already charging at their fire" if bool(r.dHolding) else "its own beam")
		if int(r.dEndHold) < 0:
			return "answer started, never fired: " + what + ", still held as their beam ended"
		return "answer started, never fired: " + what + ", ended with no fire" + (" (" + String(r.words) + ")" if String(r.words) != "" else "")
	if not bool(r.aLitAtDFire):
		return "dark"
	if bool(r.passed):
		return "passed"
	if String(r.ex) != "":
		return "exchange (" + String(r.ex) + ")"
	if bool(r.bothOut):
		return "out"
	return "geometry"
