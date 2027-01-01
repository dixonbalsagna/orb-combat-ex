extends SceneTree
## A clinch's throw up or down as a flight (data/director/interrupts.json grapple.throw.fly, off; DirGrapple._letFly, _fly, _flyEnd, _flyOut, _keep). One on one, both by hand: a catch on a guard, two pummels on the
## pulse, and the throw goes the way the stick points. Each throw is played with the switch on and, as its control, off: off, the thrown one is there in one tick.
##   godot --headless --path . --script res://sim/director/tools/throw_fly_check.gd

const BH: float = 75.0
const MOST: float = 80.0      # units: the most a throw may move them in a tick
const THROWS: Array = [["up", 1, 0.0], ["down onto the ground from 2.5 body heights", 3, 2.5], ["down in the air from 9 body heights", 3, 9.0], ["down from standing", 3, 0.0]]

var failed: int = 0


func _init() -> void:
	DirInterrupt.setGrabChargeForce(1)
	for t in THROWS:
		_throw(t[0], t[1], t[2])
	_cut()
	_rolled()
	_same()
	_kept()
	_dodge()   # last: it pins the hand-made arena
	DirGrapple.flyForTests = -1
	DirInterrupt.setGrabChargeForce(-1)
	print("THROW FLIGHT: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


func _stage(up: float) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"horde": false, "intro": false, "v2": [true, true]})
	var flat: Dictionary = load("res://sim/world/tools/find_ground.gd").soil(S, 0.0)
	if not flat.ok:
		print("  read  no open ground: %s; the throws are played where the match starts" % String(flat.why))
	var P = S.fighters[0]
	var C = S.fighters[1]
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	P.x = float(flat.x) if flat.ok else P.x
	C.x = SimWrap.wrap(P.x + float(DirData.contact().offset))
	P.y = maxf(SimFighter.floorFor(S, P, P.x, P.z), SimFighter.floorFor(S, C, C.x, C.z)) + up * BH
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## Plays the clinch to its throw and on until the opening's stagger, at most 160 ticks. at: called once after each step of the way, with how many it has taken
## and the thrower's next input; false stops the run there. (The hit-stop of a blow at the release holds the first step.)
func _play(S: SimState, q: int, on, at: Callable = Callable()) -> Dictionary:
	DirGrapple.flyForTests = -1 if on == null else (1 if on else 0)   # null: as the data has it
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r: Dictionary = {"t0": -1, "end": -1, "text": "", "there": -1, "step": 0.0, "way": 0.0, "flown": 0, "free": 0, "stun": 0, "y": 0.0, "endY": 0.0, "hp": C.hp, "thrower": 0.0, "let": -1, "blow": -1, "line": 0, "kind": 0, "floor": 0.0, "rest": 0.0}
	var full: float = float(DirGrapple.cfg().throw.upBh) * BH
	for t in range(260):
		var i := SimIntent.new()
		if DirGrapple.flies(C):
			var n: int = int(round((full - float(DirGrapple._g(C, DirGrapple.PULSE)) / 16.0) / DirGrapple.flyStep()))
			var fresh: bool = n != r.flown
			r.flown = n
			r.free += 0 if C.state == "locked" else 1
			if fresh and at.is_valid() and not at.call(n, i):
				return r
		var j := SimIntent.new()
		j.guard = r.t0 < 0
		var ct: int = S.tick + 1 - int(r.t0) if r.t0 >= 0 else -999
		i.context = i.context or t == 2 or ct == 20 or ct == 40
		if ct == 20 or ct == 40:
			i.my = 1.0 if q == 1 else -1.0
		var y0: float = C.y
		var hp0: float = C.hp
		var px: float = P.x
		var py: float = P.y
		SimCore.step(S, [i, j])
		var gone: bool = false
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "grapple_clinch" and String(e.text) == "start" and r.t0 < 0:
				r.t0 = S.tick
			elif String(e.kind) == "grapple_end" and r.end < 0:
				r.end = S.tick
				r.text = String(e.text)
				r.endY = C.y
			elif String(e.kind) == "stagger" and String(e.text).begins_with("thrown_"):
				gone = true
		S.out.fx.clear()
		S.out.feed.clear()
		if r.t0 >= 0 and r.let < 0 and (gone or DirGrapple.flies(C)):
			r.let = S.tick
		if r.let >= 0 and r.blow < 0 and C.hp < hp0:
			r.blow = S.tick
		if r.t0 >= 0 and (gone or DirGrapple.flies(C) or r.flown > 0):
			r.step = maxf(r.step, absf(C.y - y0))
			r.way += C.y - y0
			r.thrower = maxf(r.thrower, SimDetMath.hypot(SimWrap.sdx(px, P.x), P.y - py))
		if gone:
			r.there = S.tick
			r.stun = C.stunTicks
			r.y = C.y
			r.floor = SimFighter.floorFor(S, C, C.x, C.z)
			var under: float = SimFighter.floorFor(S, P, P.x, P.z)
			r.rest = maxf(r.floor, P.y) if P.y <= under + 0.5 else r.floor   # later in the tick a brawl on a slope lifts the lower one level with the one who stands higher (brawl.gd's tick)
			r.hp -= C.hp
			r.line = DirBrawl._g(P, DirBrawl.LINE)
			r.kind = DirBrawl._g(P, DirBrawl.KIND)
			return r
	return r


func _throw(what: String, q: int, up: float) -> void:
	var on: Dictionary = _play(_stage(up), q, true)
	var off: Dictionary = _play(_stage(up), q, false)
	var full: float = float(DirGrapple.cfg().throw.upBh) * BH
	var text: String = "thrown_up" if q == 1 else "thrown_down"
	_ok(on.there >= 0 and off.there >= 0 and on.text == text and off.text == text, "%s: the throw and its opening came, on and off (%s, %s)" % [what, on.text, off.text])
	if on.there < 0 or off.there < 0:
		return
	var ground: bool = q == 3 and up * BH < full
	_ok(on.step <= MOST, "  its longest step %.1f units (%.0f at most), %.1f units in all" % [on.step, MOST, on.way])
	_ok(on.thrower <= MOST, "  and the thrower isn't set anywhere: the longest step %.1f units" % on.thrower)
	if up > 0.0 or q == 1:
		_ok(off.step > 2.0 * MOST, "  control, the switch off: %.1f units in one tick" % off.step)
		_ok(on.flown >= 1 and on.free == 0, "  locked on every tick of its way (%d steps before the last, %d ticks not locked)" % [on.flown, on.free])
	_ok(absf(on.way - off.way) <= 2.0, "  it ends where it did: %.1f units on, %.1f off" % [on.way, off.way])
	_ok(on.stun == off.stun and on.stun >= 10, "  the opening is as long, counted from there: stunned for %d ticks on, %d off" % [on.stun, off.stun])
	_ok(absf(on.hp - off.hp) < 0.01 and on.hp > 0.0, "  the blow is worth the same, once: %.2f on, %.2f off" % [on.hp, off.hp])
	_ok(on.blow == (on.there if ground else on.let), "  the blow comes %s (tick %d; let go on %d, there on %d)" % ["as it strikes the ground" if ground else "at the release", on.blow, on.let, on.there])
	if ground:
		_ok(on.end == on.there and on.stun == int(DirGrapple.cfg().throw.bury) and absf(on.y - on.rest) <= 1.0, "  the cue comes as it strikes the ground (cue on tick %d, there on %d, a bury's %d ticks), and it ends the tick on it, or level with a thrower who stands higher on the slope (%.1f units off; its own ground %.1f under it)" % [on.end, on.there, on.stun, on.y - on.rest, on.y - on.floor])


## The exchange ends while it's on its way: it flies on at that speed as a sent body, up at throw.fly.cutUp at most; and a press the thrower made meanwhile waits in the
## director's queue, or has started. Control: with nothing ending it, it is never sent.
func _cut() -> void:
	for q in [1, 3]:
		var S: SimState = _stage(9.0)
		var C = S.fighters[1]
		var stop: Callable = func(n: int, _i: SimIntent) -> bool: return n < 2
		var r: Dictionary = _play(S, q, true, stop)
		if r.flown < 2:
			_ok(false, "the exchange ended on its way %s: the throw never flew" % ("up" if q == 1 else "down"))
			continue
		var y := SimIntent.new()
		y.heavy = true
		SimCore.step(S, [y, SimIntent.new()])
		if not DirGrapple.flies(C):
			_ok(false, "the exchange ended on its way: it was there already")
			continue
		DirBrawl.end(S, S.dirS.ex, "apart")
		var v: float = float(DirGrapple.cfg().throw.fly.cutUp) if q == 1 else DirGrapple.flyStep() / SimConst.DT
		var vy: float = C.vy * (1.0 if q == 1 else -1.0)
		_ok(C.state == "launched" and vy >= 0.9 * v and vy <= 1.1 * v, "the exchange ended on its way %s: a sent body (%s), %.0f units a second (%.0f)" % ["up" if q == 1 else "down", C.state, C.vy, v])
		var P = S.fighters[0]
		_ok(P.act.queue.size() == 1 or (S.dirS.ex != null and S.dirS.ex.A == P), "  the press made on its way isn't lost (%d waiting, %s)" % [P.act.queue.size(), "an exchange on" if S.dirS.ex != null else "none on"])


## Rolled back to the middle of the way and played again: the same state, 60 ticks on. The other branch, one press different, must not be the same.
func _rolled() -> void:
	var S: SimState = _stage(9.0)
	var stop: Callable = func(n: int, _i: SimIntent) -> bool: return n < 2
	var r: Dictionary = _play(S, 3, true, stop)
	if r.flown < 2:
		_ok(false, "a rollback on its way: the throw never flew")
		return
	var snap = NetSnapshot.take(S)
	var h: Array = []
	for k in range(3):
		if k > 0:
			NetSnapshot.restore(S, snap)
			SimField.bindStep(S)
		for t in range(60):
			var i := SimIntent.new()
			i.light = k == 2 and t == 6
			SimCore.step(S, [i, SimIntent.new()])
		h.append(SimHash.stateHash(S))
	_ok(h[0] == h[1], "a rollback on its way ends the same, 60 ticks on")
	_ok(h[2] != h[0], "  control: with one press more it doesn't")


## The switch adds nothing by itself: a whole clinch with it off, against the data's own setting when that is off. On, the same clinch ends in another state.
func _same() -> void:
	var h: Array = []
	for v in [0, 1]:
		var S: SimState = _stage(0.0)
		_play(S, 1, v == 1)
		h.append(SimHash.stateHash(S))
	var own: bool = bool(DirGrapple.cfg().throw.get("fly", {}).get("enabled", false))
	var S2: SimState = _stage(0.0)
	_play(S2, 1, null)
	_ok(SimHash.stateHash(S2) == h[1 if own else 0], "with nothing set the throw goes by the data (%s)" % ("on" if own else "off"))
	_ok(h[0] != h[1], "  control: on and off differ")


## X, then Y, pressed while it's on its way: nothing before it is there, and on that tick the Y, the newer one. Control: with no press the thrower's line is empty on that tick.
func _kept() -> void:
	var early: Array = [0]
	for pressed in [true, false]:
		var S: SimState = _stage(9.0)
		var P = S.fighters[0]
		var press: Callable = func(n: int, i: SimIntent) -> bool:
			i.light = pressed and n == 2
			i.heavy = pressed and n == 3
			early[0] += 1 if DirBrawl._g(P, DirBrawl.LINE) != 0 else 0
			return true
		var r: Dictionary = _play(S, 1, true, press)
		if r.there < 0 or r.flown < 3:
			_ok(false, "a press on its way: the throw never flew the whole way (%d steps)" % r.flown)
			continue
		if pressed:
			_ok(r.line != 0 and r.kind == DirBrawl.MEDIUM and early[0] == 0, "X, then Y, pressed on its way: the Y begins on the tick it's there (line %d, blow %d; %d before)" % [r.line, r.kind, early[0]])
		else:
			_ok(r.line == 0, "  control: no press, no blow (line %d)" % r.line)


## A signature beam dodged in time (beam_front_check's way there): the hop up takes a few ticks, and the dodger is free from the same tick and drifts the same.
func _dodge() -> void:
	DirBeamSpace.setForce(0)
	WorldPin.arena()
	DirBeamPlay.setFrontForce(1)
	var on: Dictionary = _dodged(true)
	var off: Dictionary = _dodged(false)
	DirBeamPlay.setFrontForce(-1)
	DirBeamSpace.setForce(-1)
	_ok(on.at >= 0 and off.at >= 0, "a beam dodged in time, on and off (ticks %d and %d)" % [on.at, off.at])
	if on.at < 0 or off.at < 0:
		return
	_ok(on.step <= MOST, "  the hop's longest step %.1f units (%.0f at most)" % [on.step, MOST])
	_ok(off.step >= 290.0, "  control, the switch off: %.1f units in one tick" % off.step)
	_ok(on.free == off.free and on.free >= 0, "  free to move from the same tick: %d after the dodge on, %d off" % [on.free, off.free])
	var apart: float = 0.0
	for k in range(mini(on.x.size(), off.x.size())):
		apart = maxf(apart, absf(SimWrap.sdx(on.x[k], off.x[k])))
	_ok(apart <= 0.5 and absf(on.rise - off.rise) <= 5.0, "  and in the same place 12 ticks on: %.2f units apart on the way, %.1f up on, %.1f off" % [apart, on.rise, off.rise])


func _dodged(on: bool) -> Dictionary:
	DirGrapple.flyForTests = 1 if on else 0
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": false}, {"horde": false, "intro": false, "v2": [true, true]})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
	D.x = SimWrap.wrap(A.x + 9000.0)
	D.y = A.y
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[DirBeamMove.stageCount(A) - 1]) + 2
	var due: int = -1
	var from: float = 0.0
	var r: Dictionary = {"at": -1, "step": 0.0, "free": -1, "x": [], "rise": 0.0}
	for t in range(hold + 500):
		var i := SimIntent.new()
		if t <= hold:
			i.rsStart = t == 0
			i.rsHeld = t < hold
			i.rsRelease = t == hold
			i.rsMask = DirStick.RB
			i.stanceMask = DirStick.RB
			i.rsDir = SimStrikeRead.RIGHT
			i.rsAim = DirBeamSpace.sectorTo(S, A, D)
		var j := SimIntent.new()
		j.dodge = due >= 0 and S.tick == due - 6
		var y0: float = D.y
		SimCore.step(S, [i, j])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "beam_window" and String(e.text) == "start":
				due = S.tick + int(e.n)
			elif e.type == "banner" and String(e.text) == "DODGED":
				r.at = S.tick
				from = y0
		S.out.fx.clear()
		S.out.feed.clear()
		if r.at < 0:
			continue
		r.step = maxf(r.step, absf(D.y - y0))
		r.x.append(D.x)
		r.rise = D.y - from
		if r.free < 0 and D.state == "free":
			r.free = S.tick - r.at
		if r.x.size() > 12:
			break
	return r
