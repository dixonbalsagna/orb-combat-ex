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
##   - a computer match with the stream on replays bit for bit through text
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
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, {"intro": false, "beamSeg": seg})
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


## A computer match on the arena with the trial and the stream on, recorded and played back through text: [ok, segment beams seen].
func _replay(seed: int) -> Array:
	var R := SimCore.createSim()
	var rec := SimReplay.recorder(R, seed, {"p1": true, "p2": true}, {"world": "arena", "intro": false, "beamSeg": true})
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


func _initialize() -> void:
	_run_all.call_deferred()


func _run_all() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--ci":
			ci = true
	SimInputData.load_and_apply()
	if not SimBeamSeg.errors().is_empty():
		print("FAIL  beamseg.json did not load: %s" % "; ".join(SimBeamSeg.errors()))
		print("BEAM SEGMENTS: 1 check(s) failed")
		quit(1)
		return
	ok(not SimBeamSeg.enabled(), "the stream is off on main (data/fight/beamseg.json enabled false); cap %d, turn %.0f and %.0f degrees a second" % [SimBeamSeg.maxSeg, SimBeamSeg.turnPlain, SimBeamSeg.turnTop])
	DirBeamSpace.setForce(1)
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
	# --- replays, and the cap everywhere
	var reps: Array = []
	var repOk: bool = true
	var repSegs: int = 0
	for sd in ([71] if ci else [71, 72]):
		var rp: Array = _replay(sd)
		repOk = repOk and bool(rp[0])
		repSegs += int(rp[1])
		reps.append("seed %d: %s, %d stream beams%s" % [sd, "replays" if bool(rp[0]) else "DIFFERS", int(rp[1]), "" if rp[2] == "" else " (" + String(rp[2]) + ")"])
	ok(repOk and repSegs > 0, "a computer match with the stream on replays bit for bit through text (%s)" % "; ".join(reps))
	ok(capOver == 0 and maxSeen > 0 and maxSeen <= 60, "the segment count never exceeds the cap or the hold, in every row and the computer matches (the most %d; over on %d ticks)" % [maxSeen, capOver])
	DirBeamSpace.setForce(-1)
	print("\nbeam_segments_check: %s (%d checks)" % ["passed" if fails == 0 else "%d failed" % fails, checks])
	print("BEAM SEGMENTS: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
