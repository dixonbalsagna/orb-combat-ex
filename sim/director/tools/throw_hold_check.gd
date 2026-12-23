extends SceneTree
## The throw holds the line (swing.json throwHold, off; the Executive Producer's brief of 22 December 2026; docs/director/pending/throw-hold): from the tick a throw along the ground is let go until the body
## has stopped, the ring doesn't turn under them. The real press, held to the top on a rival who does nothing, with the throw's own switch on.
##   - the ring turning at a brawl's rate as the stick is let go, tiers 1 to 4, both ways: it only slows from the next tick on, stands still from the blow's hit-stop (every throw has one) to the stop, and
##     turns nothing from 10 ticks after the release (docs/world/ring-any-angle/game-design.md section 17)
##   - no swing starts from the release to the stop, whatever asks (a chase, a form's pause, a brawl, a jolt, a launch, each asked every tick); one asked the tick after the stop does
##   - one that was waiting for the running swing's rest, asked before the release, is dropped
##   - another blow that sends the body on ends it; so does mostTicks, for a body that never comes to rest
##   - a rival in the air as the stick is let go and as the blow lands holds nothing, and a blow that misses lets go of the line at once
##   - two pairs: on the one line they share, a throw in either fight holds it for both; once they've parted, only its own. (Their marks are set by hand here: no throw is thrown.)
##   - with nobody thrown, a match is the same to the bit with it on and off; in Pile-On too
##   - control, the switch off: the same presses turn more than 1 degree under the slide, and what asks is taken
##   godot --headless --path . --script res://sim/director/tools/throw_hold_check.gd [-- --ci]
## --ci: fewer throws. Ends on the verdict line.

const BH: float = 75.0
const ASKS: Array = [["chase", 40.0], ["form", 60.0], ["brawl", 30.0], ["small", 1.5], ["launch", 25.0]]
var fails: int = 0
var spots: Array = []   # [x, the way]


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	var ci: bool = "--ci" in OS.get_cmdline_user_args()
	DirStick.throwForce = 1
	var cap: int = int(DirSwing.cfg().throwHold.mostTicks)
	var each: int = 2 if ci else 6
	for hold in [1, 0]:
		DirSwing.holdForce = hold
		var n: int = 0
		var good: int = 0
		var most: float = 0.0
		var up: float = 0.0
		var spin: int = 0
		var late: int = 0
		var longest: int = 0
		for tier in range(1, 5):
			for k in range(each):
				var r: Dictionary = _throw(k, tier, {"turn": 60.0 if k % 2 == 0 else -60.0})
				print("      hold %d, tier %d, %s: turned %.3f from the release to the landing, %.3f from there to the stop (the slide %d ticks), %.3f from 10 ticks after the release; the landing's hit-stop %d ticks" % [hold, tier, "right" if r.way > 0.0 else "left", r.before, r.slide, r.ticks, r.late, r.froze])
				n += 1 if r.thrown else 0
				good += 1 if r.thrown and r.slide == 0.0 and r.late == 0.0 else 0
				spin += 1 if r.turning else 0
				late += 1 if r.froze > 0 else 0
				most = maxf(most, r.slide)
				up = maxf(up, r.jump)
				longest = maxi(longest, r.whole)
		if hold == 1:
			ok(n == 4 * each and spin == n and good == n, "the ring turning as the stick is let go: %d of %d thrown, %d of them with it turning, %d turn nothing from the blow's landing to the stop, nor from 10 ticks after the release (the most %.3f)" % [n, 4 * each, spin, good, most])
			ok(late == n, "... and the landing has a hit-stop for the line to end in: %d of %d" % [late, n])
			ok(longest > 0 and longest < cap, "... and all of them stop before the hold's longest: %d ticks at most from the throw's landing, of %d" % [longest, cap])
			ok(up <= 0.001, "... and its rate only falls (the most it rose in a tick %.4f degrees a second)" % up)
		else:
			ok(n == 4 * each and spin == n and good == 0 and most > 2.0, "control, the switch off: %d of %d turn nothing, the most %.2f" % [good, n, most])
	for hold in [1, 0]:
		DirSwing.holdForce = hold
		var asked: int = 0
		var took: int = 0
		var after: int = 0
		var n: int = 0
		for q in range(ASKS.size()):
			var r: Dictionary = _throw(q, 1 + q % 4, {"asks": ASKS[q]})
			asked += r.asked
			took += r.took
			after += 1 if r.after else 0
			n += 1 if r.thrown else 0
		if hold == 1:
			ok(n == ASKS.size() and asked > 100 and took == 0, "a chase, a form's pause, a brawl, a jolt and a launch asked every tick from the release to the stop: %d of %d taken, in %d throws" % [took, asked, n])
			ok(after == n, "... and the tick after the stop: %d of %d taken" % [after, n])
		else:
			ok(took > 0, "control, the switch off: %d of %d taken" % [took, asked])
	for hold in [1, 0]:
		DirSwing.holdForce = hold
		var r: Dictionary = _throw(0, 3, {"turn": 60.0, "saved": -40.0})
		if hold == 1:
			ok(r.thrown and r.waiting and not r.came, "one waiting for the running swing's rest as the stick is let go: dropped")
		else:
			ok(r.waiting and r.came, "control, the switch off: it comes")
	DirSwing.holdForce = 1
	var c: Dictionary = _throw(1, 3, {"caught": 12})
	ok(c.thrown and c.heldAt and not c.heldThen, "another blow takes the body 12 ticks into its way: held before it, not after")
	c = _throw(1, 3, {"never": true})
	ok(c.thrown and c.released > 0 and absi(c.released - cap) <= 1, "a body that never comes to rest: the line is held %d ticks from the landing (%d at most)" % [c.released, cap])
	c = _throw(0, 2, {"up": 3.0})
	ok(c.sent and c.fam == "across" and c.heldTicks == 0, "a rival 3 bh up: sent %s, held for %d ticks" % [c.fam, c.heldTicks])
	c = _throw(0, 2, {"gone": 12.0})
	ok(not c.sent and c.heldTicks > 0 and c.stillHeld == 0, "a blow that misses: held for %d ticks, and not once it's over" % c.heldTicks)
	_pairs()
	for h in [false, true]:
		var a: Array = []
		for hold in [0, 1]:
			DirSwing.holdForce = hold
			a.append(_quiet(h, 600 if ci else 1500))
		ok(a[0] == a[1], "%s with nobody thrown: the same with it on and off" % ("Pile-On" if h else "computer against computer"))
	DirSwing.holdForce = -1
	DirStick.throwForce = -1
	print("THROW HOLD: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## Open ground: 45 bh ahead of there, no step over 16 degrees, no sea and no building.
func _find(S: SimState) -> void:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for i in range(int(SimConst.W / 80.0)):
		if spots.size() >= 6:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if spots.size() % 2 == 0 else -1.0
		if not spots.is_empty() and absf(SimWrap.sdx(float(spots[-1][0]), x)) <= 1500.0:
			continue
		var fine: bool = true
		for q in range(-2, 14):
			var a: float = SimWrap.wrap(x + d * float(q) * 256.0)
			if WorldTerrain.seaAt(S, a) or absf(WorldTerrain.groundY(S, SimWrap.wrap(a + d * 256.0)) - WorldTerrain.groundY(S, a)) > steep:
				fine = false
				break
		if fine and WorldStructures.near(S, SimWrap.wrap(x + d * 1700.0), 2200.0).is_empty():
			spots.append([x, d])
	if spots.is_empty():
		print("FAIL  no open place on this planet: nothing can be thrown")
		print("THROW HOLD: 1 check(s) failed")
		OS.kill(OS.get_process_id())   # (quit() waits for a frame, and this is still the first)


## The line's own axis: it moves by exactly as much as the ring turns, whatever point it turns about.
func _axis(S: SimState) -> Vector3:
	var f = S.frame
	return Vector3(f.ty * f.pz - f.tz * f.py, f.tz * f.px - f.tx * f.pz, f.tx * f.py - f.ty * f.px)


## One full hold toward. o: turn, the swing kept running until the release (degrees a time); saved, one asked against it just before; asks, [cause, degrees] asked every tick from the release on; caught, ticks into the
## flight at which another blow takes the body; never, the body is kept flying; up, the rival's height (bh); gone, they're carried this far off (bh) between the release and the blow.
func _throw(k: int, tier: int, o: Dictionary) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11 + k, {"p1": false, "p2": false}, {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true]})
	if spots.is_empty():
		_find(S)
	var sp: Array = spots[k % spots.size()]
	var way: float = sp[1]
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
	A.tier = float(tier)
	var at: float = sp[0]
	D.x = at
	A.x = SimWrap.wrap(at - way * 95.0)
	A.y = WorldTerrain.groundY(S, A.x)
	var r: Dictionary = {"way": way, "sent": false, "fam": "", "thrown": false, "turning": false, "before": 0.0, "slide": 0.0, "ticks": 0, "jump": 0.0, "late": 0.0, "froze": 0, "asked": 0, "took": 0, "after": false, "waiting": false, "came": false,
		"heldAt": false, "heldThen": true, "released": -1, "heldTicks": 0, "stillHeld": 0, "whole": 0}
	var letGo: int = -1
	var up: float = float(o.get("up", 0.0)) * BH
	var ax: Vector3 = _axis(S)
	var was: float = 0.0
	var flew: int = -1
	var touch: int = -1
	var cause: String = ""
	for t in range(1400):
		if flew < 0 and D.state != "launched":
			if letGo >= 0 and t == letGo + 1 and o.has("gone"):
				at = SimWrap.wrap(at + way * float(o.gone) * BH)
			D.x = at
			D.y = WorldTerrain.groundY(S, at) + up
			D.vx = 0.0
			D.vy = 0.0
			A.vx = 0.0
			A.vy = 0.0
			A.ki = 100.0
		if letGo < 0 and t > 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= 60):
			letGo = t
			r.turning = S.swing.active and S.swing.rate > 0.0
			if o.has("saved"):
				SimSwing.ask(S, {"deg": float(o.saved), "cause": "launch"})
				r.waiting = S.swing.nextDeg != 0.0
				cause = String(S.swing.cause)
		if letGo < 0 and o.has("turn") and not S.swing.active:
			SimSwing.ask(S, {"deg": float(o.turn), "cause": "brawl"})
		var i := SimIntent.new()
		if letGo < 0 or t == letGo:
			i.rsDir = SimStrikeRead.RIGHT if way > 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 60 or letGo >= 0 else 0
			i.rsStart = t == 0
			i.rsHeld = letGo < 0
			i.rsRelease = t == letGo
		if o.has("never") and D.state == "launched":   # kept in the air, and in their flight
			D.y = WorldTerrain.groundY(S, D.x) + 6.0 * BH
			D.vy = 0.0
			D.launchT = minf(D.launchT, 0.3)
		if flew >= 0 and t == flew + int(o.get("caught", -1)):
			r.heldAt = DirStick.lineHeld(S)
			DirSwing.atLaunch(S, A, D, 0.0)
			DirSwing.atPlanned(S, {})
			r.heldThen = DirStick.lineHeld(S)
			break
		SimCore.step(S, [i, SimIntent.new()])
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send" and int(e.actor) == 0:
				r.sent = true
				r.fam = String(e.source)
				r["sentAt"] = S.tick
		S.out.fx.clear()
		S.out.feed.clear()
		var now: Vector3 = _axis(S)
		var turned: float = rad_to_deg(ax.angle_to(now)) if ax != now else 0.0
		ax = now
		var held: bool = DirStick.lineHeld(S)
		if letGo >= 0:
			r.heldTicks += 1 if held else 0
			if t > letGo:
				r.jump = maxf(r.jump, S.swing.rate - was)
			if t > letGo + 10:
				r.late += turned
			if o.has("saved") and S.swing.active and String(S.swing.cause) == "launch":
				r.came = true
			if not r.sent or S.tick == r.sentAt:   # (the landing's own tick turns before its blow is read)
				r.before += turned
			else:
				r.slide += turned
				r.froze += 1 if S.dirS.stop > 0.0 and touch < 0 else 0
			if o.has("asks") and (D.state == "launched" or flew < 0):
				r.asked += 1
				if SimSwing.ask(S, {"deg": o.asks[1], "cause": o.asks[0], "blow": o.asks[0] == "small"}):
					r.took += 1
					SimSwing.rest(S, 1)
		was = S.swing.rate
		if flew < 0 and D.state == "launched":
			flew = t
			r.thrown = r.fam == "throw"
		if flew >= 0 and touch < 0 and (D.jContacts > 0 or D.slide != 0.0):
			touch = t
		if o.has("never") and r.thrown and r.released < 0 and not held:
			r.released = S.tick - r.sentAt
			break
		if flew >= 0 and D.state != "launched":
			r.ticks = t - touch
			r.whole = S.tick - r.sentAt + 1
			SimSwing.rest(S, 1)
			for _q in range(3):
				SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			r.after = SimSwing.ask(S, {"deg": 20.0, "cause": "chase"})
			break
		if letGo >= 0 and flew < 0 and t > letGo + 240:   # (it missed)
			r.stillHeld = 1 if held else 0
			break
	SimCore.dispose(S)
	return r


## Two fights, the thrown body in each seat in turn, then only let go at.
func _pairs() -> void:
	var one: int = 0
	var two: int = 0
	var free: int = 0
	var none: int = 0
	for q in range(8):
		var S := SimCore.createSim()
		SimCore.newMatch(S, 31, {"p1": false, "p2": false, "p3": false, "p4": false}, {"intro": false, "fights": 2, "cross": true, "horde": false, "rings": true})
		for _t in range(5):
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), SimIntent.new(), SimIntent.new()])
		var i: int = (q / 2) % 2
		none += 1 if not DirStick.lineHeld(S) else 0
		SimStage.enter(S, i)
		var f = S.fighters[q % 2]
		if q < 4:
			f.state = "launched"
			DirHorde._ts(f, DirHorde.T_TW, S.tick + 1)
			DirHorde._ts(f, DirHorde.T_TL, f.launchN + 1)
		else:
			DirHorde._ts(f, DirHorde.T_US, 1)
		for w in range(2):
			SimStage.enter(S, w)
			one += 1 if DirStick.lineHeld(S) else 0
		SimStage.enter(S, 0)
		if SimRings.part(S):
			for w in range(2):
				SimStage.enter(S, w)
				two += 1 if w == i and DirStick.lineHeld(S) else 0
				free += 1 if w != i and not DirStick.lineHeld(S) else 0
		SimStage.enter(S, 0)
		SimCore.dispose(S)
	ok(none == 8 and one == 16, "two pairs on one line, the thrown body or the thrower in each of the four seats: held from either fight in %d of 16, and in none before it" % one)
	ok(two == 8 and free == 8, "... and once they've parted, two rings: its own fight's line is held in %d of 8, the other's is free in %d of 8" % [two, free])


func _quiet(horde: bool, ticks: int) -> String:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": true, "p2": true}, {"intro": false, "horde": horde, "planet": 7, "touch": 3, "planetGen": 3, "v2": [true, true]})
	for _t in range(ticks):
		SimCore.step(S, [null, null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var h: Dictionary = SimHash.stateHash(S)
	SimCore.dispose(S)
	return str(h)
