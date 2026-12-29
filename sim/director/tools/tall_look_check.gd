extends SceneTree
## What stops a brawl's slow turn when tall land stands in front (data/director/swing.json brawl.tallMore, off; DirSwing._tallStops; docs/world/ring-any-angle/game-design.md
## section 9). It sets the switch itself.
##   land    the planet turned 40 degrees with both fighters high over one spot, no fight. The land in front is read all along it before the turn starts, and the rule must say the
##           same on every tick of it: at a spot where tall land stands in front and no more of it comes, one where more comes, one with none, and one where the ground is high
##   fights  a player pressing X and Y at a computer on planet 7, three touch-downs, with it off and on: every stop the look makes
##   godot --headless --path . --script res://sim/director/tools/tall_look_check.gd [-- --only=land,fights] [--negative-control]
## --negative-control: the switch stays off where a row turns it on. The rows about the rule must fail then: exit 0 when they do.

const BH: float = 75.0
const TURN: float = 40.0
const PLANETS: Array = [7, 9, 4, 5]
const TICKS: int = 900
const SKY: float = 9000.0

var fails: int = 0
var control: bool = false


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	fails += 0 if c else 1


## A row about the rule: with the switch left off, it must fail.
func rule(c: bool, what: String) -> void:
	if control:
		ok(not c, "without the rule this row fails: " + what)
	else:
		ok(c, what)


func _set_rule(on: bool, from_fight: bool = true) -> void:
	DirSwing.cfg().brawl["tallMore"] = {"enabled": on and not control, "fromFight": from_fight}


func _init() -> void:
	var only: PackedStringArray = ["land", "fights"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
		elif a == "--negative-control":
			control = true
	SimInputData.load_and_apply()
	print("      as the data has it: %s; tall: %s" % [str(DirSwing.cfg().brawl.get("tallMore", {}).get("enabled", "none")), str(DirSwing.cfg().tall)])
	if only.has("land"):
		_land()
	if only.has("fights"):
		_fights()
	print("TALL LOOK: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


# ----------------------------------------------------------------------------------------------------------------------------- the land

## Both fighters high over x, half a body height either side, at rest.
func _put(S: SimState, x: float) -> void:
	for s in range(2):
		var f = S.fighters[s]
		f.x = SimWrap.wrap(x + (float(s) - 0.5) * BH)
		f.y = SKY
		f.vx = 0.0
		f.vy = 0.0


func _match(planet: int) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 2, {"p1": false, "p2": false}, {"planet": planet, "touch": 2, "planetGen": 3, "intro": false, "horde": false, "walls": false, "swing": "full"})
	return S


## The height tall is measured from: the ground at the frame's point (0 over the sea), or the sea.
func _ground(P, fr: Dictionary, from_fight: bool) -> float:
	return maxf(0.0, WorldField.heightBake(P, fr.M[0], fr.M[1], fr.M[2])) if from_fight else 0.0


## The land in front along the turn from x, `parts` looks a degree, before it starts.
func _shares(S: SimState, x: float, way: float, from_fight: bool, parts: int) -> Array:
	var P = DirSwing._planet(S)
	var fr: Dictionary = DirSwing._frame(S, x)
	var g: float = _ground(P, fr, from_fight)
	var out: Array = []
	for d in range(int(TURN) * parts + 1):
		out.append(DirSwing._tallAhead(S, P, fr, way * float(d) / float(parts), g))
	return out


## The first degree at which there's more than at the start, or -1.
func _more_at(sh: Array) -> float:
	for d in range(sh.size()):
		if float(sh[d]) > float(sh[0]):
			return TURN * float(d) / float(sh.size() - 1)
	return -1.0


## One turn from x: [the ticks it ran, the ticks on which today's rule says stop, the ticks on which the new one does, the first degree of those (-1 none),
## the ticks on which the new one says something else than the land read before the turn].
func _turn(S: SimState, x: float, way: float, from_fight: bool) -> Array:
	_put(S, x)
	var P = DirSwing._planet(S)
	var px: float = SimSwing._pivot(S)
	var fr: Dictionary = DirSwing._frame(S, px)
	var g: float = _ground(P, fr, from_fight)
	var start: float = DirSwing._tallAhead(S, P, fr, 0.0, g)
	var out: Array = [0, 0, 0, -1.0, 0]
	if not SimSwing.ask(S, {"deg": way * TURN, "cause": "brawl"}):
		return out
	for _t in range(1200):
		_put(S, px)
		SimSwing.tick(S)
		S.tick += 1
		if not S.swing.active:
			break
		var done: float = SimSwing.at(S.swing, S.swing.tau)
		_set_rule(false)
		var was: bool = DirSwing._tallStops(S)
		_set_rule(true, from_fight)
		var now: bool = DirSwing._tallStops(S)
		out[0] += 1
		out[1] += int(was)
		out[2] += int(now)
		if now and float(out[3]) < 0.0:
			out[3] = done
		out[4] += int(now != (DirSwing._tallAhead(S, P, fr, way * done, g) > start))
	return out


## The first spot and way of turning on PLANETS that `fits` says yes to, handed the land in front by degree from the sea and from the fight: [planet, x, way], or [].
func _find(fits: Callable) -> Array:
	for p in PLANETS:
		var S: SimState = _match(p)
		for k in range(int(SimConst.W / 300.0)):
			var x: float = SimWrap.wrap(float(k) * 300.0)
			for way in [1.0, -1.0]:
				if fits.call(_shares(S, x, way, false, 1), _shares(S, x, way, true, 1)) and fits.call(_shares(S, x, way, false, 8), _shares(S, x, way, true, 8)):
					SimCore.dispose(S)
					return [p, x, way]
		SimCore.dispose(S)
	return []


func _land() -> void:
	print("-- land")
	var stands := func(_sea: Array, own: Array) -> bool:
		return float(own[0]) > 0.0 and _more_at(own) < 0.0 and own.all(func(v): return float(v) > 0.0)
	var comes := func(_sea: Array, own: Array) -> bool:
		return float(own[0]) > 0.0 and _more_at(own) >= 10.0 and _more_at(own) <= 30.0
	var none := func(sea: Array, own: Array) -> bool:
		return sea.max() == 0.0 and own.max() == 0.0
	var high := func(sea: Array, own: Array) -> bool:
		return _more_at(sea) >= 5.0 and own.max() == 0.0
	var cases: Array = [["tall land in front, and no more of it comes", stands], ["tall land in front, and more comes", comes], ["none in front, and none comes", none],
		["high ground: land that's tall over the sea comes, and none that's tall over the fight", high]]
	for q in range(cases.size()):
		var at: Array = _find(cases[q][1])
		if at.is_empty():
			ok(false, "%s: no such spot on planets %s, so this shows nothing" % [cases[q][0], str(PLANETS)])
			continue
		var S: SimState = _match(int(at[0]))
		var r: Array = _turn(S, float(at[1]), float(at[2]), true)
		SimCore.dispose(S)
		var said: String = "%s (planet %d at %.0f, turning %s): %d ticks, today's rule stops it on %d, the new one on %d, first at %.1f degrees" % [cases[q][0], at[0], at[1],
			"forward" if float(at[2]) > 0.0 else "back", r[0], r[1], r[2], r[3]]
		if int(r[0]) < 100:
			ok(false, said + ": it never turned, so this shows nothing")
			continue
		match q:
			0:
				rule(int(r[1]) == int(r[0]) and int(r[2]) == 0 and int(r[4]) == 0, said)
			1:
				rule(int(r[1]) > 0 and int(r[2]) > 0 and float(r[3]) >= 9.0 and float(r[3]) <= 31.0 and int(r[4]) == 0, said + "; it says what the land read beforehand says, but for %d" % r[4])
			2:
				ok(int(r[1]) == 0 and int(r[2]) == 0, said)
			3:
				rule(int(r[1]) > 0 and int(r[2]) == 0, said)
				if control:
					continue   # (with no tall land over the sea at the start, today's rule and the new one say the same here)
				S = _match(int(at[0]))
				var sea: Array = _turn(S, float(at[1]), float(at[2]), false)
				SimCore.dispose(S)
				ok(int(sea[2]) > 0 and float(sea[3]) >= 4.0 and int(sea[4]) == 0, "the same spot with tall measured from the sea (fromFight off): the new rule stops it on %d, first at %.1f degrees" % [sea[2], sea[3]])


# ----------------------------------------------------------------------------------------------------------------------------- the fights

## Camera's player from swing_still_check: up to the other fighter, a heavy every 96 ticks and lights between.
func _press(S: SimState, t: int) -> SimIntent:
	var i := SimIntent.new()
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	i.mode = 0
	i.mx = signf(dx) if absf(dx) > 90.0 else 0.0
	i.heavy = t >= 20 and t % 96 == 0
	i.light = t >= 20 and t % 96 >= 12 and t % 6 == 0
	return i


## One fight: [degrees turned by brawl turns, the stops the look made, those with no more tall land in front than when the turn began].
func _fight(planet: int, touch: int, on: bool) -> Array:
	_set_rule(on)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 2, {"p1": false, "p2": true}, {"planet": planet, "touch": touch, "planetGen": 3, "intro": false, "horde": false, "swing": "full"})
	var out: Array = [0.0, 0, 0]
	for t in range(TICKS):
		for f in S.fighters:
			f.hp = f.maxhp
			f.ki = maxf(f.ki, 60.0)
		var slow: bool = S.swing.active and String(S.swing.cause) == "brawl" and not DirSwing._resting(S.swing)
		var more: bool = false
		var any: bool = false
		var every: int = int(DirSwing.cfg().brawl.tallEvery)
		var due: bool = DirBrawl._now(S) % every == 0
		if slow:   # read before the tick: a rest starts its plan afresh
			var P = DirSwing._planet(S)
			var fr: Dictionary = DirSwing._frame(S, SimSwing._pivot(S))
			var g: float = _ground(P, fr, true)
			more = DirSwing._tallAhead(S, P, fr, 0.0, g) > DirSwing._tallAhead(S, P, fr, -S.swing.way * SimSwing.at(S.swing, S.swing.tau), g)
			any = DirSwing._tallAhead(S, P, fr, 0.0) > 0.0
		SimCore.step(S, [_press(S, t), null])
		S.out.fx.clear()
		S.out.feed.clear()
		if String(S.swing.cause) == "brawl" and S.swing.active:
			out[0] += float(S.swing.rate) / 60.0
		if slow and S.swing.active and DirSwing._resting(S.swing) and DirSwing.restRule(S) == "" and S.swing.nextDeg == 0.0 and (due or DirBrawl._now(S) % every == 0) and (any or more):
			out[1] += 1
			out[2] += int(not more)
	SimCore.dispose(S)
	return out


func _fights() -> void:
	print("-- fights")
	var sum: Array = [[0.0, 0, 0], [0.0, 0, 0]]
	for planet in [7, 4, 5, 9]:   # the first where the look has something to stop; none: the row goes red
		for touch in [1, 2, 3]:
			for on in [0, 1]:
				var r: Array = _fight(planet, touch, on == 1)
				print("      planet %d, touch-down %d, %s: %.1f degrees of slow turning, the look stopped %d, %d of them with no more tall land in front than when they began" % [planet, touch, "on" if on == 1 else "off",
					r[0], r[1], r[2]])
				for q in range(3):
					sum[on][q] += r[q]
		if int(sum[0][2]) > 0:
			break
	ok(int(sum[0][2]) > 0, "off, the look stops turns with no more tall land in front than when they began: %d of %d" % [sum[0][2], sum[0][1]])
	rule(int(sum[1][2]) == 0 and float(sum[1][0]) > float(sum[0][0]) + 15.0, "on, it stops none of those (%d of %d), and the slow turns get further: %.0f degrees against %.0f" % [sum[1][2], sum[1][1],
		sum[1][0], sum[0][0]])
