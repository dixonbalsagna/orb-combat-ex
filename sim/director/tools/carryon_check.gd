extends SceneTree
## carryon-fx (Game Design section 6 item 6, 2026-12-01: the carry-on stays, but it must be seen): the "carry_on" cues VFX draws the trial
## beam's carry-on by. The trial forced on; a stage-3 beam fired by the stick from 600 over the ground at a rival standing 3,000 off, so its
## front stops at the ground short of him and the carry-on runs on toward the old beam's length.
##   straight  one start where the front stopped (x, y), along its line (ux, uy), with its far end (x1, y1, k), its pace (dur 0.22 s), its
##             hit half-width (w) and stage (n); one end a pace later; no cut
##   cut       the beam's life ended mid-carry: a cut, source "life", where it got to (k short of the start's), and no end
##   held      a held stream: one start, source "stream", no hand-over (its segments spend along one line), one end
##   turned    a stream steered from the release: hand-overs while it runs, each from an older line to a newer one, starting elsewhere,
##             with less of the pace left, before its end
## Ends on the verdict line.
##   godot --headless --path . --script res://sim/director/tools/carryon_check.gd

var failed: int = 0


func _init() -> void:
	SimInputData.load_and_apply()
	DirBeamSpace.setForce(1)
	var pace: float = SimBeamSeg.PACE
	# --- straight
	var st: Dictionary = _shot(false, 0, false)
	var s0: Array = _of(st.cues, "start")
	var e0: Array = _of(st.cues, "end")
	print("      straight: %s" % _say(st))
	_expect(s0.size() == 1 and e0.size() == 1 and _of(st.cues, "cut").is_empty(), "a straight beam's carry-on: one start and one end, no cut (%d, %d)" % [s0.size(), e0.size()])
	if s0.size() == 1:
		var c: Dictionary = s0[0]
		_expect(String(c.source) == "beam" and absf(SimWrap.sdx(float(c.x), float(st.stopX))) < 1.0 and absf(float(c.y) - float(st.stopY)) < 1.0,
			"its start is where the front stopped (%.0f, %.0f against %.0f, %.0f), source %s" % [float(c.x), float(c.y), float(st.stopX), float(st.stopY), String(c.source)])
		_expect(absf(float(c.dur) - pace) < 1e-6 and float(c.k) > 0.0 and absf(float(c.w) - float(st.hw)) < 1e-6 and int(c.n) == int(st.stage),
			"its pace %.2f s, its far end %.0f on, as wide as the beam (w %.0f against %.0f), its stage %d" % [float(c.dur), float(c.k), float(c.w), float(st.hw), int(c.n)])
		_expect(absf(SimWrap.sdx(float(c.x), float(c.x1)) - float(c.ux) * float(c.k)) < 1.0 and absf((float(c.y1) - float(c.y)) - float(c.uy) * float(c.k)) < 1.0,
			"its far end lies along its line (x1, y1 = x, y + u k)")
		if e0.size() == 1:
			var dt: int = int(e0[0].tick) - int(c.tick)
			_expect(absf(float(dt) - pace * DirData.TICKS_PER_SEC) <= 2.0, "its end comes a pace later (%d ticks)" % dt)
	# --- cut
	var ct: Dictionary = _shot(false, 0, true)
	var cs: Array = _of(ct.cues, "start")
	var cc: Array = _of(ct.cues, "cut")
	print("      cut: %s" % _say(ct))
	_expect(cs.size() == 1 and cc.size() == 1 and _of(ct.cues, "end").is_empty() and cc.size() == 1 and String(cc[0].source) == "life" and float(cc[0].k) > 0.0 and float(cc[0].k) < float(cs[0].k),
		"its life ending mid-carry cuts it: one cut, source life, %.0f of %.0f on, and no end" % [float(cc[0].k) if cc.size() == 1 else -1.0, float(cs[0].k) if cs.size() == 1 else -1.0])
	# --- held stream
	var hs: Dictionary = _shot(true, 0, false)
	print("      held stream: %s" % _say(hs))
	var hstart: Array = _of(hs.cues, "start")
	_expect(bool(hs.segs) and hstart.size() == 1 and String(hstart[0].source) == "stream" and _of(hs.cues, "handover").is_empty() and _of(hs.cues, "end").size() == 1,
		"a held stream: one start (source stream), no hand-over, one end")
	# --- turned stream
	var ts: Dictionary = _shot(true, 12, false)
	print("      turned stream: %s" % _say(ts))
	var hv: Array = _of(ts.cues, "handover")
	var tstart: Array = _of(ts.cues, "start")
	var tend: Array = _of(ts.cues, "end") + _of(ts.cues, "cut")
	var ok: bool = bool(ts.segs) and tstart.size() == 1 and not hv.is_empty()
	var last: float = pace
	for h in hv:
		ok = ok and int(h.from) < int(h.to) and float(h.dur) < last + 1e-9 and int(h.tick) >= int(tstart[0].tick)
		ok = ok and (tend.is_empty() or int(h.tick) <= int(tend[0].tick))
		last = float(h.dur)
	_expect(ok, "a turned stream hands its carry-on over while it runs: %d hand-over(s), each from an older line to a newer, with less of the pace left" % hv.size())
	if not hv.is_empty() and tstart.size() == 1:
		_expect(absf(SimWrap.sdx(float(hv[hv.size() - 1].x), float(tstart[0].x))) > 0.5 or absf(float(hv[hv.size() - 1].y) - float(tstart[0].y)) > 0.5, "and the newest line starts elsewhere than the first")
	DirBeamSpace.setForce(-1)
	print("CARRY ON: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _expect(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		failed += 1


func _of(cues: Array, phase: String) -> Array:
	return cues.filter(func(c): return String(c.text) == phase)


func _say(r: Dictionary) -> String:
	var out: Array = []
	for c in r.cues:
		out.append("%s@%d k%.0f dur%.2f%s" % [String(c.text), int(c.tick), float(c.k), float(c.dur), (" %d>%d" % [int(c.from), int(c.to)]) if String(c.text) == "handover" else ""])
	return ", ".join(out)


## The stick's beam intent at tick t of its hold (holdT ticks, then released, steering to sector `steer` after), aimed at the rival.
func _stick(S: SimState, f, o, t: int, holdT: int, steer: int) -> SimIntent:
	var a := SimIntent.new()
	if t > holdT:
		a.rsAim = steer
		return a
	a.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
	a.rsMask = DirStick.RB
	a.stanceMask = DirStick.RB
	a.rsAim = DirBeamSpace.sectorTo(S, f, o)
	if t == 0:
		a.rsStart = true
		a.rsHeld = true
	elif t < holdT:
		a.rsHeld = true
	else:
		a.rsRelease = true
	return a


## A stage-3 beam from 600 over the ground at a rival standing 3,000 off; seg the stream; steer its sector after the release; cut: its life
## ends 3 ticks after its carry-on starts. Returns its carry_on cues and the beam's facts at its first one.
func _shot(seg: bool, steer: int, cut: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"intro": false, "beamSeg": seg})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.act.v2 = true
		f.hp = 1.0e9
		f.ki = 100.0
		f.tier = 4.0
		if "power" in f:
			f.power = 100.0
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var ay: float = WorldTerrain.groundY(S, A.x, A.z) + 600.0
	var dx: float = SimWrap.wrap(A.x + 3000.0)
	for _k in range(40):
		A.y = ay
		D.x = dx
		D.y = WorldTerrain.groundY(S, dx, D.z) + 2.0
		for f in S.fighters:
			f.vx = 0.0
			f.vy = 0.0
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	var holdT: int = int(DirBeamMove.cfg().stageTicks[2]) + 2
	var r := {"cues": [], "segs": false, "stopX": NAN, "stopY": NAN, "hw": 0.0, "stage": 0}
	for t in range(holdT + 300):
		SimCore.step(S, [_stick(S, A, D, t, holdT, steer), SimIntent.new()])
		var b = DirSigAfter._main(S, A)
		if b != null:
			r.segs = bool(r.segs) or bool(b.segOn)
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "carry_on":
				r.cues.append({"text": String(e.text), "source": String(e.source), "tick": int(e.tick), "x": float(e.x), "y": float(e.y), "ux": float(e.ux), "uy": float(e.uy),
					"x1": float(e.x1), "y1": float(e.y1), "k": float(e.k), "dur": float(e.dur), "w": float(e.w), "n": int(e.n), "from": float(e.from), "to": float(e.to)})
				if String(e.text) == "start" and b != null:
					r.hw = b.hw
					r.stage = b.stage
					r.stopX = SimWrap.wrap(b.ox + b.ux * b.len)
					r.stopY = b.oy + b.uy * b.len
					if cut:
						b.life = b.t + 3.0 * SimConst.DT
		S.out.fx.clear()
		S.out.feed.clear()
		if b == null and t > holdT + 20:
			break
	SimCore.dispose(S)
	return r
