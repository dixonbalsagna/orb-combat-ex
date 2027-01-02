extends SceneTree
## A beam fired with no direction goes at the rival (DirBeamAim.holding; Controls' record docs/controls/runs/f6a728cb/). The stick's sector 0 is
## both "right" and "no direction"; with no direction locked at the hold's start (rsDir 0) and the stick at rest (rsAim 0) it is no aim, a shot
## at him, whichever side he's on. With beamPlays.front.aim on (main), through the real input hub, rival 12 bodies away in the air. Rows:
##   - the shared keyboard's two halves, the strike key held with no direction: at him with the rival on either side (no beam_wide, the window
##     opens), and the held aim stays none;
##   - a pad (Arena, the strike button bound to R3 in Remap: Accessibility's one-stick form), the left stick at rest: the same;
##   - the negative controls, a real aim still goes where it's aimed: the movement held away from a rival on the left (keyboard), and a pad's
##     right stick pushed right (sector 0 with a direction) at a rival on the left, both wide; the right stick pushed toward him, at him;
##   - front.aim off: nothing is aimed, nothing goes wide;
##   - the computer's own stick hold (ownMove.ai) points at its rival: in its matches every beam from a hold goes at him, the rival on either
##     side, and its held aim is the sector toward him. It plays seeds from 1 until there's a beam from a hold on each side, at most
##     SEED_CAP; none on a side by then is a FAIL, and so is any wide beam.
##   godot --headless --path . --script res://sim/director/tools/neutral_aim_check.gd
## Ends on the verdict line "NEUTRAL AIM: N check(s) failed".

var fails: int = 0
const SEED_CAP: int = 18   # the computer's matches: seeds from 1 until a beam from a hold on each side (box-turn-world, 2026-12-02: 6 seeds gave 1)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


## One beam held 50 ticks and let go. dev: "kb0"/"kb1" (the shared keyboard's halves), "pad" (the strike button, R3), "padrs" (the right stick).
## dir: "none", "toward", "away". {wide, window, fire, aims: the held aims seen (B_AIM), slot}.
func _beam(dev: String, rivalLeft: bool, dir: String) -> Dictionary:
	var hub := SimInputHub.new()
	hub.set_humans(true, true)
	var slot: int = 0
	if dev == "kb1":
		slot = 1
	elif dev == "pad" or dev == "padrs":
		hub.pad_button(0, "rb", true)   # the pad joins and holds the energy layer
		slot = hub.slot_pad.find(0)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 31, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false})
	for _t in range(5):
		SimCore.step(S, [null, null])
	var A = S.fighters[slot]
	var D = S.fighters[1 - slot]
	var off: float = -12.0 * 75.0 if rivalLeft else 12.0 * 75.0
	var x1: float = SimWrap.wrap(A.x + off)
	A.y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, x1)) + 600.0
	D.y = A.y
	D.x = x1
	for f in [A, D]:
		f.ki = 100.0
		f.vx = 0.0
		f.vy = 0.0
	S.out.fx.clear()
	var keys: Dictionary = {"kb0": {"mode": "KeyE", "strike": "KeyB", "left": "KeyA", "right": "KeyD"}, "kb1": {"mode": "KeyO", "strike": "BracketLeft", "left": "KeyJ", "right": "KeyL"}}
	var sx: float = 0.0   # the direction held, on the screen: -1 left, 1 right
	if dir != "none":
		sx = (-1.0 if rivalLeft else 1.0) * (1.0 if dir == "toward" else -1.0)
	var r := {"wide": false, "window": false, "fire": false, "aims": {}, "slot": slot}
	for t in range(150):
		if dev.begins_with("kb"):
			var k: Dictionary = keys[dev]
			if t == 4:
				hub.key(k["mode"], true)
			if t == 10:
				if sx != 0.0:
					hub.key(k["left"] if sx < 0.0 else k["right"], true)
				hub.key(k["strike"], true)
			if t == 60:
				hub.key(k["strike"], false)
			if t == 64 and sx != 0.0:
				hub.key(k["left"] if sx < 0.0 else k["right"], false)
		elif dev == "pad":
			if t == 10:
				hub.pad_stick(0, sx, 0.0)
				hub.pad_button(0, "r3", true)
			if t == 60:
				hub.pad_button(0, "r3", false)
			if t == 64:
				hub.pad_stick(0, 0.0, 0.0)
		else:
			if t == 10:
				hub.pad_stick_right(0, sx, 0.0)
			if t == 60:
				hub.pad_stick_right(0, 0.0, 0.0)
		var i0: SimIntent = hub.intent(0)
		var i1: SimIntent = hub.intent(1)
		if SimCore.step(S, [i0, i1]):
			hub.consumed()
		if DirStick._g(A, DirStick.ST_ON) == 3:
			r.aims[DirBeamAim._g(A, DirBeamAim.B_AIM)] = true
		for e in S.out.fx:
			if String(e.type) == "cue" and int(e.actor) == slot:
				if String(e.kind) == "beam_wide":
					r.wide = true
				elif String(e.kind) == "beam_fire":
					r.fire = true
					if not S.beams.is_empty():
						r["dx"] = float(S.beams[-1].ux)
			if String(e.type) == "cue" and String(e.kind) == "beam_window":
				r.window = true
		S.out.fx.clear()
	SimCore.dispose(S)
	return r


## The computer's stick holds in AI matches (seeds from 1 until a beam from a hold on each side, at most SEED_CAP; 5,400 ticks each): each
## beam from a hold, its rival's side, wide or not, and whether
## every held aim, on a tick its input holds the stick, was within the aim assist (front.aim.assistDeg) of the sector toward its rival as the tick
## started (DirBeamSpace.sectorTo): a beam thrown there goes at him.
func _computer() -> void:
	var n: Dictionary = {"left": 0, "right": 0}
	var wide: int = 0
	var off: int = 0
	var held: int = 0
	var sd: int = 0
	while sd < SEED_CAP and (int(n.left) == 0 or int(n.right) == 0):
		sd += 1
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": true, "p2": true}, {"intro": false})
		var ticks: Array = [0, 0]
		for _t in range(5400):
			var pre: Array = [DirBeamSpace.sectorTo(S, S.fighters[0], S.fighters[1]) + 1, DirBeamSpace.sectorTo(S, S.fighters[1], S.fighters[0]) + 1]   # where it aims this tick: at the rival as the tick starts
			SimCore.step(S, [null, null])
			for a in [0, 1]:
				var f = S.fighters[a]
				if DirStick._g(f, DirStick.ST_ON) == 3 and DirBeamAim._g(f, DirBeamAim.B_AIM) != 0:
					ticks[a] += 1
				if DirStick._g(f, DirStick.ST_ON) == 3 and f.input != null and bool(f.input.rsHeld) and DirBeamAim._g(f, DirBeamAim.B_AIM) != 0:
					held += 1   # (a tick its input holds the stick: a hold waiting on the gate sends no aim, and its held aim stays)
					var want: int = int(pre[a])
					var got: int = DirBeamAim._g(f, DirBeamAim.B_AIM)
					if float(absi(((got - want) % 32 + 48) % 32 - 16)) * 11.25 > float(DirBeamAim.cfg().assistDeg):
						off += 1
						print("        seed %d tick %d: fighter %d held aim %d, toward its rival %d" % [sd, S.tick, a, got - 1, want - 1])
			for e in S.out.fx:
				if String(e.type) == "cue" and String(e.kind) == "beam_fire" and ticks[int(e.actor)] > 0:
					var a2: int = int(e.actor)
					var side: String = "right" if SimWrap.sdx(S.fighters[a2].x, S.fighters[1 - a2].x) >= 0.0 else "left"
					n[side] += 1
					for e2 in S.out.fx:
						if String(e2.type) == "cue" and String(e2.kind) == "beam_wide" and int(e2.actor) == a2:
							wide += 1
					ticks[a2] = 0
			S.out.fx.clear()
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
	print("      the computer's stick holds, AI matches, seeds 1 to %d (cap %d): beams from a hold at a rival on its left %d, on its right %d; wide %d; held-aim ticks %d, of them not toward its rival %d" % [sd, SEED_CAP, int(n.left), int(n.right), wide, held, off])
	ok(int(n.left) > 0 and int(n.right) > 0 and wide == 0 and held > 0 and off == 0, "the computer's stick hold points at its rival: every beam from a hold goes at him, on either side (%d left, %d right), and its held aim is within the aim assist of him" % [int(n.left), int(n.right)])


func _say(dev: String, rivalLeft: bool, dir: String, r: Dictionary) -> String:
	var aims: Array = (r.aims as Dictionary).keys()
	aims.sort()
	return "%s (slot %d), rival %s, %s: fired %s, %s, held aims (sector+1, 0 none) %s" % [dev, int(r.slot), "left" if rivalLeft else "right", "no direction" if dir == "none" else dir, str(r.fire), "WIDE" if r.wide else ("at him (the window opens)" if r.window else "no window"), str(aims)]


func _init() -> void:
	SimInputData.load_and_apply()
	DirStick.setForce(1)
	DirBeamSpace.setForce(0)   # these rows read the window: the beam before the readable one (beamPlays.space)
	ok(DirBeamAim.on() and DirBeamPlay.stationary(), "front.aim is on (main's data): the beam goes where the stick aims")
	# The pad's strike button: unbound on Arena by default, bound to R3 in Remap (an optional row), for both slots.
	SimInputData.clear_overrides()
	var a: Dictionary = SimInputData.preset("arena")
	var rb: Dictionary = SimInputRemap.rebind(a, "strike_key", null, 0, ["pad:r3"])
	ok(bool(rb["ok"]), "Remap binds the pad's strike button to R3")
	for s in [0, 1]:
		SimInputData.set_overrides("arena", SimInputRemap.diff(a, rb["preset"]), s)
	# --- no direction: at him, on either side
	var allAt: bool = true
	for dev in ["kb0", "kb1", "pad"]:
		for left in [true, false]:
			var r: Dictionary = _beam(dev, left, "none")
			print("      " + _say(dev, left, "none", r))
			allAt = allAt and bool(r.fire) and not bool(r.wide) and bool(r.window) and (r.aims as Dictionary).keys() == [0]
	ok(allAt, "no direction held (the shared keyboard's two halves, the pad's strike button with the left stick at rest): the beam goes at him with the rival on either side, never wide, and the held aim stays none")
	# --- the negative controls: a real aim still goes where it's aimed
	var away0: Dictionary = _beam("kb0", true, "away")
	var away1: Dictionary = _beam("kb1", true, "away")
	var padAway: Dictionary = _beam("pad", true, "away")
	var rsRight: Dictionary = _beam("padrs", true, "away")
	var rsToward: Dictionary = _beam("padrs", true, "toward")
	for pr in [["kb0", "away", away0], ["kb1", "away", away1], ["pad", "away", padAway], ["padrs", "away", rsRight], ["padrs", "toward", rsToward]]:
		print("      " + _say(pr[0], true, pr[1], pr[2]))
	ok(bool(away0.wide) and bool(away1.wide) and bool(padAway.wide), "negative control: the direction held away from a rival on the left (both keyboard halves, and the pad's strike button with the left stick) still aims right, and the beam goes wide")
	ok(bool(rsRight.wide) and (rsRight.aims as Dictionary).has(1), "negative control: a pad's right stick pushed right (sector 0, with a direction) at a rival on the left is still a real right: it goes wide")
	ok(bool(rsToward.fire) and not bool(rsToward.wide), "... and pushed toward him, it goes at him")
	# --- front.aim off
	DirBeamAim.setForce(0)
	var offL: Dictionary = _beam("kb0", true, "none")
	var offA: Dictionary = _beam("kb0", true, "away")
	DirBeamAim.setForce(-1)
	print("      front.aim off: " + _say("kb0", true, "none", offL) + "; " + _say("kb0", true, "away", offA))
	ok(not bool(offL.wide) and not bool(offA.wide) and (offL.aims as Dictionary).keys() == [0] and (offA.aims as Dictionary).keys() == [0], "front.aim off: nothing is aimed and nothing goes wide")
	SimInputData.clear_overrides()
	# --- the same promise on the readable beam, read from its line: at the rival on either side; held away, away from him
	DirBeamSpace.setForce(1)
	for s in [0, 1]:   # the rows above put the pad's strike button away again
		SimInputData.set_overrides("arena", SimInputRemap.diff(a, rb["preset"]), s)
	var at: bool = true
	var off: bool = true
	for dev in ["kb0", "kb1", "pad"]:
		for left in [true, false]:
			var r: Dictionary = _beam(dev, left, "none")
			at = at and bool(r.fire) and float(r.get("dx", 0.0)) * (-1.0 if left else 1.0) > 0.0 and (r.aims as Dictionary).keys() == [0]
		var w: Dictionary = _beam(dev, true, "away")
		off = off and bool(w.fire) and float(w.get("dx", 0.0)) > 0.0
	ok(at, "readable beam, no direction held: it goes at the rival on either side, and the held aim stays none")
	ok(off, "readable beam, control: a direction held away from a rival on the left goes right, away from him")
	DirBeamSpace.setForce(-1)
	SimInputData.clear_overrides()
	DirStick.setForce(-1)
	_computer()
	print("NEUTRAL AIM: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
