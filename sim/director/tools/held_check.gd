extends SceneTree
## Pile-On's held X (Game Design, docs/design/rulings-2026-12-20.md section 2b; sim/director/horde.gd _heldStep; horde.json blow.held): the pace
## and the worth of its blows, what stops it, that a mash always breaks an enemy sooner, and section 2b's rows on whole matches. Every rule row
## has its control: the switch off, a tap, or the rule bent.
##   godot --headless --path . --script res://sim/director/tools/held_check.gd [-- --only=pace,taps,...]
##   ... -- --pads [--seeds=7,11,...] [--two] [--level=medium]   a reading, not a gate: the pad that only holds X against the pads that only mash it
## Ends on the verdict line.

const BH: float = 75.0
const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const VIEW_SEEDS: Array = [7, 11, 23, 3, 5, 13, 17, 19]
const KINDS: Array = ["", "fodder", "bruiser", "speedster"]

var failed: int = 0
var only: Array = []
var _base: Dictionary = {}   # two seats or one -> [the match, its snapshot]


func _init() -> void:
	WorldPin.oldOpening()
	var pads: bool = false
	var seeds: Array = VIEW_SEEDS
	var two: bool = false
	var level: String = "medium"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a == "--pads":
			pads = true
		elif a.begins_with("--seeds="):
			seeds = []
			for q in a.substr(8).split(","):
				seeds.append(int(q))
		elif a == "--two":
			two = true
		elif a.begins_with("--level="):
			level = a.substr(8)
	DirHorde.setHeldForce(1)
	if pads:
		_pads(seeds, two, level)
		quit(0)
		return
	DirInterrupt.data().target.enabled = true   # the kept target, hold to go, the knock, the toughness by wave and the finish, as Orb plays it
	DirInterrupt.data().target.hold.enabled = true
	DirHorde.setKnockForce(1)
	DirHorde.setToughForce(1)
	DirHorde.setChargeForce(1)
	DirFinish.force = 1
	for r in [["pace", _pace], ["taps", _taps], ["worth", _worth], ["mash", _mash], ["stops", _stops], ["goes_first", _goesFirst], ["cap", _cap], ["ground", _ground], ["ground_open", _groundOpen], ["shrug", _shrug], ["said", _said], ["off", _off], ["matches", _matches]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	for k in _base:
		SimCore.dispose(_base[k][0])
	print("      (%d s)" % (Time.get_ticks_msec() / 1000))
	print("HELD: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	print(("ok    " if good else "FAIL  ") + what)
	if not good:
		failed += 1


# --------------------------------------------------------------------------------------------------------------------------- staging

## Seat 0 and one body of `kind`, `gap` body heights ahead, `h` over the ground, in wave `wave`: every lane shut, so it never swings. `more`: other
## bodies, as [kind, gap]. worth below 0: what a body of its kind arrives with in that wave.
func _scene(kind: int = 1, worth: float = 1000.0, gap: float = 1.0, wave: int = 1, two: bool = false, h: float = 12.0, more: Array = []) -> SimState:
	if not _base.has(two):   # one match for each number of seats, played 40 ticks once; every scene starts from its snapshot
		var B := SimCore.createSim()
		SimCore.newMatch(B, 21, {"p1": false, "p2": not two}, PLAYS.duplicate(true))
		for _t in range(40):
			SimCore.step(B, [SimIntent.new(), SimIntent.new() if two else null, null, null, null])
		_base[two] = [B, NetSnapshot.take(B)]
	var S: SimState = _base[two][0]
	NetSnapshot.restore(S, _base[two][1])
	var R = S.horde
	R.rest = 0
	R.wave = wave
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	var A = S.fighters[0]
	A.y = _top(S, A.x) + h * BH
	A.face = 1.0
	A.state = "free"
	A.rush = null
	A.vx = 0.0
	A.vy = 0.0
	A.ki = 100.0
	var all: Array = [[kind, gap]] + more
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < all.size():
			var kd: int = int(all[n][0])
			SimHorde.fresh(S, k, String(SimHorde.packCfg(kd).fighter), SimWrap.wrap(A.x + float(all[n][1]) * BH), A.y)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = kd
			f.hd.worth = worth if n == 0 and worth >= 0.0 else DirHorde._arriveWorth(S, kd, SimHorde.packCfg(kd))
			f.hd.phase = 5
			f.hd.t = S.tick + 1000000
			f.vx = 0.0
			f.vy = 0.0
			f.face = -1.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if S.fighters[k].out:
			S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	if two:
		S.fighters[1].x = SimWrap.wrap(A.x + 60000.0)
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _top(S: SimState, x: float) -> float:
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(x + float(j) * 100.0)))
	return top


## X down from tick `from` for `n` ticks.
func _x(t: int, from: int, n: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.light = t == from
	i.lightHeld = t >= from and t < from + n
	return i


## Plays `pad` (a Callable: the tick from 0 -> an intent) for `ticks`, the seat kept whole. The record: lands [tick, slot, half], throws (the
## flurry's blows: [tick, number, body, distance in body heights]), cues [tick, kind, text, source, event], spent (what each blow took off body `W`).
func _play(S: SimState, pad: Callable, ticks: int, each: Callable = Callable()) -> Dictionary:
	var r := {"lands": [], "throws": [], "cues": [], "spent": [], "press": S.tick + 1}
	var A = S.fighters[0]
	var W = S.fighters[SimHorde.seats]
	var n0: int = DirHorde._tg(A, DirHorde.H_N)
	for t in range(ticks):
		A.hp = A.maxhp
		A.brink = false
		var i: SimIntent = pad.call(t)
		var w0: float = W.hd.worth
		var ins: Array = [i, null, null, null, null]
		if S.fighters[1].ai == null:
			ins[1] = SimIntent.new()
		SimCore.step(S, ins)
		if t == 0:
			r.press = S.tick
		var n: int = DirHorde._tg(A, DirHorde.H_N)
		if n >= 2 and n != n0:
			var M = S.fighters[DirHorde._tg(A, DirHorde.H_K) - 1]
			r.throws.append([S.tick, n, M, DirBands.dist(A, M) / BH])
		n0 = n
		var half: bool = false
		for e in S.out.fx:
			if e.type != "cue":
				continue
			r.cues.append([S.tick, String(e.kind), String(e.text), String(e.source), e])
			if int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) == "half":
				half = true
			elif int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) == "land":
				r.lands.append([S.tick, String(e.source), half])
				r.spent.append(snappedf(w0 - W.hd.worth, 0.0001))
				w0 = W.hd.worth
		if each.is_valid():
			each.call(S, t)
		S.out.fx.clear()
		S.out.feed.clear()
	return r


func _cues(r: Dictionary, kind: String, text: String = "*") -> Array:
	return r.cues.filter(func(c): return c[1] == kind and (text == "*" or c[2] == text))


## Each landing's ticks from the press (from the first landing with `first`).
func _from(r: Dictionary, first: bool = false) -> Array:
	return r.lands.map(func(l): return int(l[0]) - (int(r.lands[0][0]) if first else int(r.press)))


# ------------------------------------------------------------------------------------------------------------------------------ rows

## The pace: one on one's, from the press up close, and the same gaps from the first landing after a lunge or a held fly-in.
func _pace() -> void:
	var bu: Dictionary = DirBrawl.cfg().burst
	var want: Array = [int(DirBrawl.cfg().light.contactTicks)]
	for l in bu.lands:
		want.append(int(l))
	while want.size() < 14:
		want.append(int(want[-1]) + int(bu.floorGap))
	var r: Dictionary = _play(_scene(), func(t): return _x(t, 0, 105), 130)
	_ok(_from(r) == want, "pace: X held 105 ticks beside an enemy lands at %s after the press (one on one's burst, then its floor pace: %s)" % [str(_from(r)), str(want)])
	var gaps: Array = want.map(func(v): return int(v) - int(want[0]))
	var rl: Dictionary = _play(_scene(1, 1000.0, 6.0), func(t): return _x(t, 0, 105), 130)
	_ok(int(rl.lands[0][0]) - int(rl.press) > 6 and _from(rl, true) == gaps.slice(0, rl.lands.size()) and rl.lands.size() >= 9, "pace: after a lunge from 6 bh (landed %d ticks after the press) the same gaps count from that landing: %s" % [int(rl.lands[0][0]) - int(rl.press), str(_from(rl, true))])
	var rf: Dictionary = _play(_scene(1, 1000.0, 26.0), func(t): return _x(t, 0, 260), 280)
	var went: bool = not _cues(rf, "horde_hold", "go").is_empty()
	_ok(went and rf.lands.size() >= 9 and _from(rf, true).slice(0, 9) == gaps.slice(0, 9), "pace: a held fly-in from 26 bh (flew: %s) arrives with its blow and the flurry follows it, the same gaps: %s" % [str(went), str(_from(rf, true).slice(0, 9))])


## QA's first row: a press let go inside 16 ticks is one blow, near and after a lunge; let go later, it isn't.
func _taps() -> void:
	var more: Array = []
	var fewest: int = 99
	for gap in [1.0, 6.0]:
		for n in range(1, 17):
			var r: Dictionary = _play(_scene(1, 1000.0, gap), func(t): return _x(t, 0, n), 60)
			if r.lands.size() != 1 or not _cues(r, "burst").is_empty():
				more.append([gap, n, r.lands.size()])
		var past: Dictionary = _play(_scene(1, 1000.0, gap), func(t): return _x(t, 0, 40), 60)
		fewest = mini(fewest, past.lands.size())
	_ok(more.is_empty(), "taps: X let go inside 16 ticks throws one blow, at 1 bh and after a lunge, 32 presses of 1 to 16 ticks (more than one: %s)" % str(more))
	_ok(fewest >= 2, "taps, the control: X held 40 ticks throws at least %d" % fewest)
	var last: Dictionary = _play(_scene(), func(t): return _x(t, 0, 21), 60)
	_ok(_from(last) == [2, 18, 22], "taps: let go with a blow already on its way, that blow lands and it's the last: %s" % str(_from(last)))


## The worth of each blow: the first two a tap each, then rate a tick of the gap; a grunt's half for quick lights, and a bruiser's guard, on top.
func _worth() -> void:
	var rate: float = float(SimHorde.data().blow.held.rate)
	var want: Array = [1.0, 1.0]
	for g in [4, 4, 5, 6, 8, 11, 8, 8]:
		want.append(snappedf(rate * float(g), 0.0001))
	var f: Dictionary = _play(_scene(), func(t): return _x(t, 0, 80), 84)
	_ok(f.spent.slice(0, 10) == want, "worth: a small enemy takes %s from a held X's blows (section 2b: 1, 1, then %.2f a tick of the gap)" % [str(f.spent.slice(0, 10)), rate])
	var half: Array = want.map(func(v): return v)
	for n in range(2, half.size()):
		half[n] = snappedf(float(half[n]) * float(SimHorde.data().blow.flurry.worth), 0.0001)
	for kd in [2, 3]:
		var g: Dictionary = _play(_scene(kd, 1000.0), func(t): return _x(t, 0, 80), 84)
		_ok(g.spent.slice(0, 10) == half, "worth: a %s takes half from the third blow on, as from quick taps: %s" % [KINDS[kd], str(g.spent.slice(0, 10))])
	var b: Dictionary = _play(_scene(2, 1000.0, 1.0, 5), func(t): return _x(t, 0, 80), 84, func(S, _t): S.fighters[SimHorde.seats].face = -1.0)
	var full: int = 0
	for n in range(b.spent.size()):
		if float(b.spent[n]) > float(half[mini(n, half.size() - 1)]) * float(SimHorde.data().toughByWave.guard.share) + 0.0002:
			full += 1
	_ok(b.spent.size() >= 10 and full == 0, "worth: a guarding bruiser (wave 5, from in front) halves them again: %s" % str(b.spent.slice(0, 10)))
	var tap: Dictionary = _play(_scene(), func(t): return _x(t, 0, 2), 20)
	_ok(tap.spent == [1.0], "worth, the control: a tap takes %s" % str(tap.spent))


## The ticks until the scene's body breaks, or -1.
func _breaks(S: SimState, pad: Callable, cap: int = 3600) -> int:
	var A = S.fighters[0]
	for t in range(cap):
		A.hp = A.maxhp
		A.brink = false
		SimCore.step(S, [pad.call(t), SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		var over: bool = false
		for e in S.out.fx:
			if e.type == "cue" and (String(e.kind) == "horde_break" or String(e.kind) == "horde_fall"):
				over = true
		S.out.fx.clear()
		S.out.feed.clear()
		if over:
			return t
	return -1


## QA's second row: nothing breaks sooner to a held X than to X tapped every 12 ticks, by kind and wave, one player or two; and the control, the
## rate at one on one's 0.085, where something does.
func _mash() -> void:
	var held: Dictionary = SimHorde.data().blow.held
	var rate: float = float(held.rate)
	for arm in [rate, 0.075, 0.085]:
		held["rate"] = arm
		var sooner: Array = []
		var least: float = INF
		var lk: String = ""
		var n: int = 0
		var told: Array = []
		for kd in ([1, 2, 3] if arm == rate else [1]):   # (the other rates on small enemies alone: every tap on one counts whole)
			for two in [false, true]:
				for wave in range(1, 13):
					var h: int = _breaks(_scene(kd, -1.0, 1.0, wave, two), func(t): return _x(t, 0, 100000))
					var m: int = _breaks(_scene(kd, -1.0, 1.0, wave, two), func(t): return _x(t, (t / 12) * 12, 3))
					n += 1
					if h >= 0 and (m < 0 or h < m):
						sooner.append("%s wave %d%s: %d against %d" % [KINDS[kd], wave, " two" if two else "", h, m])
					var q: float = float(h) / float(m) if h >= 0 and m > 0 else INF
					if q < least:
						least = q
						lk = "%s, wave %d, %s: held %d ticks, tapped %d" % [KINDS[kd], wave, "two players" if two else "one", h, m]
					if wave in [1, 6, 12] and not two:
						told.append("%s w%d %d/%d" % [KINDS[kd], wave, h, m])
		if arm == rate:
			_ok(n == 72 and sooner.is_empty(), "mash: of %d (3 kinds, waves 1 to 12, one player and two) none breaks sooner to a held X than to X tapped every 12 ticks; the closest %.2f times as long (%s); held/tapped: %s" % [n, least, lk, ", ".join(PackedStringArray(told))])
		elif arm > 0.08:
			_ok(not sooner.is_empty(), "mash, the control: at one on one's rate of %.3f, %d of %d do (%s)" % [arm, sooner.size(), n, str(sooner.slice(0, 3))])
		else:
			print("      (at the most the ruling allows, %.3f: %d sooner, the closest %.2f times as long)" % [arm, sooner.size(), least])
	held["rate"] = rate


## What stops it: a hit on the player, at once; the enemy past 1.5 bh or gone; and it never moves on to someone else.
func _stops() -> void:
	DirSwarm.setForce(0)   # (nobody but the staged enemy swings here: the swarm has no lanes, so shutting those doesn't keep it still)
	# a hit: an enemy's own blow lands on tick 30. With horde.json spoils on (docs/design/swarm.md section 3) a small one stops nothing, and a bruiser's does
	for q in [[1, "a small enemy's"], [3, "a fast one's"], [2, "a bruiser's"]]:
		DirHorde.setSpoilsForce(1)
		var U: SimState = _scene(1, 1000.0, 1.0, 1, false, 12.0, [[int(q[0]), -1.0]])
		var s: Dictionary = _play(U, func(t): return _x(t, 0, 100), 120, func(Q, t):
			if t == 28:
				var f = Q.fighters[SimHorde.seats + 1]
				f.x = SimWrap.wrap(Q.fighters[0].x + 0.9 * BH)
				f.y = Q.fighters[0].y
				f.hd.phase = 3
				f.hd.at = Q.tick + 2)
		var hit: Array = _cues(s, "horde_pack", "hit")
		var on: int = s.throws.filter(func(p): return not hit.is_empty() and int(p[0]) > int(hit[0][0])).size()
		var end: Array = _cues(s, "burst", "end")
		if int(q[0]) == 2:
			_ok(hit.size() == 1 and on == 0 and end.size() == 1 and String(end[0][4].cause) == "hit", "stops, spoils on: %s blow ends the flurry (%d blows after it)" % [q[1], on])
		else:
			_ok(hit.size() == 1 and on >= 5 and end.size() == 1 and String(end[0][4].cause) == "letgo", "stops, spoils on: %s blow lands and the flurry goes on till X is let go (%d blows after it, ended by %s)" % [q[1], on, String(end[0][4].cause) if end.size() == 1 else "-"])
	DirHorde.setSpoilsForce(0)   # (the rows below: the rule as it was)
	var S: SimState = _scene(1, 1000.0, 1.0, 1, false, 12.0, [[1, -1.0]])
	var hitAt: Array = [-1]
	var r: Dictionary = _play(S, func(t): return _x(t, 0, 200), 120, func(Q, t):
		if t == 28:
			var f = Q.fighters[SimHorde.seats + 1]
			f.x = SimWrap.wrap(Q.fighters[0].x + 0.9 * BH)   # (from in front: a blow from behind is held back in a build with play.rear on)
			f.y = Q.fighters[0].y
			f.hd.phase = 3
			f.hd.at = Q.tick + 2)
	for c in _cues(r, "horde_pack", "hit"):
		hitAt[0] = int(c[0])
	var late: int = r.throws.filter(func(q): return int(q[0]) > int(hitAt[0])).size()
	var ends: Array = _cues(r, "burst", "end")
	_ok(int(hitAt[0]) > 0 and late == 0 and ends.size() == 1 and int(ends[0][0]) == int(hitAt[0]) and String(ends[0][4].cause) == "hit" and r.lands.filter(func(l): return int(l[0]) > int(hitAt[0])).is_empty(),
		"stops: a pack blow lands %d ticks in, and the flurry ends on that tick; X still down for 90 more throws nothing (%d blows after it)" % [int(hitAt[0]) - int(r.press), late])
	# X pressed again starts another
	var again: Dictionary = _play(S, func(t): return _x(t, 0, 60), 70)
	_ok(again.lands.size() >= 6, "stops: pressed again, it goes again (%d blows in 60 ticks)" % again.lands.size())
	# past the reach: the enemy is moved off mid-gap
	for off in [1.4, 1.6]:
		S = _scene()
		r = _play(S, func(t): return _x(t, 0, 200), 100, func(Q, t):
			if t >= 9 and t < 17:
				var f = Q.fighters[SimHorde.seats]
				f.x = SimWrap.wrap(Q.fighters[0].x + off * BH)
				f.y = Q.fighters[0].y)
		var why: String = String(_cues(r, "burst", "end")[0][4].cause) if not _cues(r, "burst", "end").is_empty() else "-"
		if off < 1.5:
			_ok(r.lands.size() >= 9, "stops, the control: with the enemy put %.1f bh off in the longest gap each blow still steps in (%d blows)" % [off, r.lands.size()])
		else:
			_ok(r.lands.size() == 1 and r.throws.is_empty(), "stops: put %.1f bh off, no blow follows the first (%d landed, %s)" % [off, r.lands.size(), why])
	# gone: it breaks and a partner finishes it, or it's felled: here the body is taken away with another enemy standing right there
	S = _scene(1, 1000.0, 1.0, 1, false, 12.0, [[1, 1.2]])
	r = _play(S, func(t): return _x(t, 0, 200), 100, func(Q, t):
		if t == 30:
			DirHorde._away(Q, SimHorde.seats, "check"))
	var other: int = r.throws.filter(func(q): return q[2] != S.fighters[SimHorde.seats]).size()
	var after: int = r.throws.filter(func(q): return int(q[0]) - int(r.press) > 31).size()
	_ok(other == 0 and after == 0, "stops: its enemy gone, it ends, with another enemy 1.2 bh off (blows at someone else: %d; after it had gone: %d)" % [other, after])
	# falls by the flurry's own blows, the juggle off as on main: the next enemy is left alone
	S = _scene(1, 2.2, 1.0, 1, false, 12.0, [[1, 1.2]])
	S.jugOn = false
	r = _play(S, func(t): return _x(t, 0, 200), 100)
	var names: Dictionary = {}
	for l in r.lands:
		names[l[1]] = true
	_ok(names.size() == 1 and r.lands.size() == 3, "stops: the juggle off, its enemy falls to the third blow and X still down touches nobody else (%d blows, on %d enemies)" % [r.lands.size(), names.size()])
	S.jugOn = true
	var o := _scene()
	var last: Array = []
	for n in [1, 0]:   # the blow of a flurry that goes on, and of one its own blow has just ended
		DirHorde._ts(o.fighters[0], DirHorde.H_AT, 0)
		DirHorde._ts(o.fighters[0], DirHorde.H_N, n)
		o.fighters[0].input = _x(0, 0, 100)
		DirHorde._heldLanded(o, o.fighters[0], o.fighters[SimHorde.seats], 1, true)
		last.append(DirHorde._tg(o.fighters[0], DirHorde.H_AT) != 0)
	_ok(last == [true, false], "stops: a blow that ends the flurry itself (the last of the run) starts nothing more as it lands (%s)" % str(last))
	DirSwarm.setForce(-1)
	DirHorde.setSpoilsForce(-1)


## Anything else pressed goes first, on its own tick: the flurry's blow on the way is called off, and X does nothing until pressed again.
func _goesFirst() -> void:
	var cases: Array = [
		["Y", func(i): i.heavy = true; i.heavyHeld = true],
		["B", func(i): i.sig = true; i.sigHeld = true],
		["a dodge", func(i): i.dodge = true],
		["a guard", func(i): i.guard = true; i.guardPress = true],
		["RB", func(i): i.mode = 1],
		["A", func(i): i.context = true],
	]
	for c in cases:
		var bad: Array = []
		var acted: int = 0
		for at in range(17, 33):   # on every tick of the fast part: with a blow on its way, and between two
			var S: SimState = _scene()
			var pad := func(t):
				var i: SimIntent = _x(t, 0, 200)
				if t == at:
					(c[1] as Callable).call(i)
				return i
			var r: Dictionary = _play(S, pad, 80)
			var pt: int = int(r.press) + at
			var later: int = r.throws.filter(func(q): return int(q[0]) >= pt).size()
			var e: Array = _cues(r, "burst", "end")
			if later > 0 or (not e.is_empty() and int(e[0][0]) != pt):
				bad.append([at, later, int(e[0][0]) - int(r.press) if not e.is_empty() else -1])
			match String(c[0]):
				"Y":
					acted += 1 if r.cues.any(func(q): return q[1] == "horde_blow" and q[2] == "start" and int(q[0]) == pt) else 0
				"B":
					acted += 1 if r.cues.any(func(q): return q[1] == "horde_charge" and q[2] == "start" and int(q[0]) == pt) else 0
				_:
					acted += 1
		_ok(bad.is_empty() and acted == 16, "goes first: %s on each of 16 ticks of a held X ends it on that tick, with no blow of it after, and acts at once (%d of 16; wrong: %s)" % [String(c[0]), acted, str(bad.slice(0, 4))])
	var S2: SimState = _scene()
	var re: Dictionary = _play(S2, func(t): return _x(t, 0, 25) if t < 27 else _x(t, 27, 60), 120)
	_ok(_from(re).slice(0, 4) == [2, 18, 22, 26] and re.lands.any(func(l): return int(l[0]) - int(re.press) == 29) and re.lands.any(func(l): return int(l[0]) - int(re.press) == 45), "goes first: X let go and pressed again is a new flurry from that press: %s" % str(_from(re)))


## In the air: each blow is one of the 6 catches, and at the cap it stops; it never throws the finish, and the next press does.
func _cap() -> void:
	for h in [12.0, 4.0]:
		var S: SimState = _scene(1, 1.5, 1.0, 1, false, h)
		var up: Callable = func(Q, _t):   # (kept off the ground, so the cap and not a landing ends it)
			for k in range(SimHorde.seats, Q.fighters.size()):
				var M = Q.fighters[k]
				if DirHorde.broken(M):
					M.y = maxf(M.y, _top(Q, M.x) + 3.0 * BH)
		var r: Dictionary = _play(S, func(t): return _x(t, 0, 400), 110, up)
		var catches: int = _cues(r, "horde_juggle").size()
		var fins: int = _cues(r, "horde_finish").size() + _cues(r, "horde_slam").size()
		var ends: Array = _cues(r, "burst", "end")
		_ok(_cues(r, "horde_break").size() == 1 and catches == int(SimHorde.data().juggle.capBlows) and fins == 0 and ends.size() == 1 and String(ends[0][4].cause) == "cap",
			"cap: from %d bh up it breaks to a held X, takes %d catches (the cap's %d) and it stops there (%s), with no finish thrown in 110 ticks of X down" % [int(h), catches, int(SimHorde.data().juggle.capBlows), String(ends[0][4].cause) if not ends.is_empty() else "never"])
	var S3: SimState = _scene(1, 1.5)
	var stopped: Array = [-1]
	var pad := func(t):
		if stopped[0] < 0 and t > 20 and DirHorde._tg(S3.fighters[0], DirHorde.H_N) == 0:
			stopped[0] = t
		return _x(t, 0, 400) if stopped[0] < 0 or t < stopped[0] + 4 else _x(t, int(stopped[0]) + 6, 3)
	var rb: Dictionary = _play(S3, pad, 160)
	_ok(_cues(rb, "horde_finish").size() + _cues(rb, "horde_slam").size() == 1, "cap, the control: X pressed again finishes it (%d finish)" % (_cues(rb, "horde_finish").size() + _cues(rb, "horde_slam").size()))


## On the ground: a held X's blow is one of the 3 ground blows, then the air's rule; the body is never kept for good.
func _ground() -> void:
	var S: SimState = _scene(1, 1.5, 1.0, 1, false, 0.0)
	var A = S.fighters[0]
	A.y = SimFighter.floorFor(S, A, A.x, 0.0)
	var M = S.fighters[SimHorde.seats]
	M.y = SimFighter.floorFor(S, M, M.x, 0.0)
	var r: Dictionary = _play(S, func(t): return _x(t, 0, 600), 600)
	var down: Array = _cues(r, "horde_fall", "down")
	var hops: int = _cues(r, "horde_bounce").filter(func(c): return c[2] != "land").size()
	_ok(_cues(r, "horde_break").size() == 1 and down.size() == 1 and hops <= int(SimHorde.data().juggle.ground.blows) and _cues(r, "horde_finish").is_empty(),
		"ground: a held X at a body on the ground: broken, %d catches, %d ground blows (at most %d), down by itself %d ticks after the press, no finish thrown" % [_cues(r, "horde_juggle").size(), hops, int(SimHorde.data().juggle.ground.blows), (int(down[0][0]) - int(r.press)) if not down.is_empty() else -1])


## ... and X held from the moment it lies open: the press is one of the ground blows, and the flurry carries it on by the air's rule.
func _groundOpen() -> void:
	var S: SimState = _scene(1, 1.0, 1.0, 1, false, 0.0)
	var A = S.fighters[0]
	A.y = SimFighter.floorFor(S, A, A.x, 0.0)
	S.fighters[SimHorde.seats].y = SimFighter.floorFor(S, S.fighters[SimHorde.seats], S.fighters[SimHorde.seats].x, 0.0)
	var open: Array = [-1]
	var pad := func(t):
		if t < 3:
			return _x(t, 0, 2)
		if open[0] < 0:
			for k in range(SimHorde.seats, S.fighters.size()):
				if DirHorde.broken(S.fighters[k]) and DirHorde._tg(S.fighters[k], DirHorde.T_JG) != 0:
					open[0] = t
		return _x(t, int(open[0]), 500) if open[0] >= 0 else SimIntent.new()
	var r: Dictionary = _play(S, pad, 600)
	var hops: int = _cues(r, "horde_bounce").filter(func(c): return c[2] != "land").size()
	_ok(open[0] > 0 and hops >= 1 and hops <= int(SimHorde.data().juggle.ground.blows) and _cues(r, "horde_juggle").size() >= 1 and _cues(r, "horde_fall", "down").size() == 1 and _cues(r, "horde_finish").is_empty(),
		"ground: X held at one that lies open: %d ground blows (at most %d), %d catches after them, down by itself, no finish thrown" % [hops, int(SimHorde.data().juggle.ground.blows), _cues(r, "horde_juggle").size()])


## A bruiser or a speedster that has begun its swing shrugs the flurry off, and hits. That ends the flurry; with horde.json spoils on a speedster's is a small one and doesn't (the control is the same scene with it off).
func _shrug() -> void:
	DirSwarm.setForce(0)
	for v in [0, 1]:
		DirHorde.setSpoilsForce(v)
		for kd in [2, 3]:
			var S: SimState = _scene(kd, 1000.0)
			var r: Dictionary = _play(S, func(t): return _x(t, 0, 200), 90, func(Q, t):
				if t == 30:
					var f = Q.fighters[SimHorde.seats]
					f.hd.phase = 3
					f.hd.at = Q.tick + int(SimHorde.packCfg(kd).blow.windup))
			var hits: Array = _cues(r, "horde_pack", "hit")
			var ends: Array = _cues(r, "burst", "end")
			var n: int = _cues(r, "horde_shrug").size()
			var on: int = r.throws.filter(func(q): return not hits.is_empty() and int(q[0]) > int(hits[0][0])).size()
			var who: String = "bruiser" if kd == 2 else "speedster"
			if v == 1 and kd == 3:
				_ok(n > 0 and hits.size() == 1 and ends.is_empty() and on >= 3, "shrug, spoils on: a %s that began its swing shrugs %d blows of a held X and its own lands (%d), and the flurry goes on (%d blows after it, 3 at least; %d ends, 0)" % [who, n, hits.size(), on, ends.size()])
			else:
				_ok(n > 0 and hits.size() == 1 and ends.size() == 1 and String(ends[0][4].cause) == "hit", "shrug, spoils %s: a %s that began its swing shrugs %d blows of a held X and its own lands (%d), which ends it (%d blows after it)" % ["on" if v == 1 else "off", who, n, hits.size(), on])
	DirHorde.setSpoilsForce(-1)
	DirSwarm.setForce(-1)


## What it says: one burst "start" (n, the tick its next blow lands) and one "end" (k, the blows thrown) a flurry, the seat its actor; the press's
## own blow alone has a horde_blow "start"; the lighter hit from the third blow on, with a guard's kind left to the guard.
func _said() -> void:
	var r: Dictionary = _play(_scene(), func(t): return _x(t, 0, 50), 80)
	var st: Array = _cues(r, "burst", "start")
	var en: Array = _cues(r, "burst", "end")
	_ok(st.size() == 1 and en.size() == 1 and int(st[0][4].actor) == 0 and int(st[0][0]) - int(r.press) == 16 and int(st[0][4].n) - int(r.press) == 18 and st[0][3] == "x" and int(en[0][4].k) == r.lands.size() and int(en[0][4].actor) == 0,
		"said: burst start %d ticks after the press with n its next landing (%d), burst end with k %d, the %d blows thrown" % [int(st[0][0]) - int(r.press), int(st[0][4].n) - int(r.press), int(en[0][4].k), r.lands.size()])
	var starts: int = _cues(r, "horde_blow", "start").size() + _cues(r, "horde_blow", "air").size() + _cues(r, "horde_lunge").size()
	var halves: Array = r.lands.map(func(l): return l[2])
	_ok(starts == 1 and halves.slice(0, 2) == [false, false] and not halves.slice(2).has(false), "said: one horde_blow start, the press's own, and no air or lunge; the lighter hit from the third blow on: %s" % str(halves))
	var tap: Dictionary = _play(_scene(), func(t): return _x(t, 0, 8), 40)
	_ok(_cues(tap, "burst").is_empty(), "said, the control: a tap says no burst")
	# at a broken body each blow draws its piece from the picker, never one of the last two
	var S: SimState = _scene(1, 1.5)
	var pcs: Array = []
	var last: Array = [0]
	_play(S, func(t): return _x(t, 0, 200), 70, func(Q, _t):
		var A = Q.fighters[0]
		if DirHorde.heldBlow(A) != 0 and DirHorde.heldBlow(A) != last[0]:
			last[0] = DirHorde.heldBlow(A)
			var p: String = DirHorde.pressPiece(Q, A)
			if p != "":
				pcs.append(p))
	var rep: int = 0
	for q in range(pcs.size()):
		if pcs.slice(maxi(0, q - 2), q).has(pcs[q]):
			rep += 1
	_ok(pcs.size() >= 5 and rep == 0, "said: at a broken body each blow has its own piece from the picker, none the same as either of the last two: %s" % str(pcs))


## The switch off: a held X is one blow, no slot is written, and every rule above is the control's.
func _off() -> void:
	DirHorde.setHeldForce(0)
	var S: SimState = _scene()
	var size: Array = [0]
	var r: Dictionary = _play(S, func(t): return _x(t, 0, 100), 110, func(Q, _t):
		for q in [DirHorde.H_AT, DirHorde.H_N, DirHorde.H_K]:
			if DirHorde._tg(Q.fighters[0], q) != 0:
				size[0] += 1)
	_ok(r.lands.size() == 1 and _cues(r, "burst").is_empty() and size[0] == 0, "off: X held 100 ticks lands one blow (%d), no burst, no slot written (%d)" % [r.lands.size(), size[0]])
	DirHorde.setHeldForce(1)


# ------------------------------------------------------------------------------------------------------------------------ whole matches

class Pad:
	var kind: String = "hold"   # hold: X alone, held until it has stopped; mash: X alone, tapped every `every` ticks; odd: held X mixed with every other press
	var every: int = 10
	var seat: int = 0
	var seed: int = 1
	var from: int = -1000        # the tick X went down
	var until: int = 0           # odd: the tick it comes up
	var next: int = 0


func _near(S: SimState, a):
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6 or (M.hd.phase == 8 and DirHorde._gone(M)):
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


## A pad's intent: it flies to its target (the nearest without one) and presses X there. Never defends, never aims.
func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7:
		p.from = -1000
		return i
	var M = _near(S, a)
	if DirHorde.targetOn() and DirHorde.hasTarget(a):
		var T = S.fighters[S.horde.mark[p.seat]]
		if not T.out and T.hd.phase != 6 and not DirHorde._gone(T):
			M = T
	if M == null:
		return i
	var d: float = DirBands.dist(a, M)
	if d > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = d > 1500.0
	var reach: bool = d <= DirHorde.lungeReach(S)
	match p.kind:
		"mash":
			if t >= p.next and reach:
				p.from = t
				p.next = t + p.every
			if t - p.from < 3:
				i.light = t == p.from
				i.lightHeld = true
		"hold":
			if p.from >= 0 and t - p.from > 6 and a.hd.at == 0 and DirHorde._tg(a, DirHorde.H_N) == 0:   # it has stopped (or the switch is off): a new press, 6 ticks later
				p.from = -1000
				p.next = t + 6
			if p.from < 0 and t >= p.next and reach:
				p.from = t
			if p.from >= 0:
				i.light = t == p.from
				i.lightHeld = true
		"odd":
			var u: float = SimRng.keyed(p.seed, "held.odd", t)
			if t >= p.until and t >= p.next and reach:
				p.from = t
				p.until = t + 1 + int(u * 90.0)
				p.next = p.until + 2 + int(u * 7.0)
			if t < p.until:
				i.light = t == p.from
				i.lightHeld = true
				var v: float = SimRng.keyed(p.seed, "held.odd.other", t)
				if t > p.from:
					if v < 0.004:
						i.heavy = true
					elif v < 0.008:
						i.sig = true
					elif v < 0.012:
						i.dodge = true
					elif v < 0.016:
						i.guard = true
						i.guardPress = true
					elif v < 0.030:
						i.mx = 1.0 if v < 0.023 else -1.0
	return i


## QA's third row on whole matches: two seats with odd pads (X held for 1 to 90 ticks, with a Y, a B, a dodge, a guard or a push now and then).
func _matches() -> void:
	for v in [0, 1]:   # horde.json spoils off, where every hit ends a flurry, and on, where a small enemy's doesn't
		DirHorde.setSpoilsForce(v)
		_matchesAt(v)
	DirHorde.setSpoilsForce(-1)


## Is the pack body with these keys one whose blow is small?
func _small(S: SimState, keys: String) -> bool:
	for k in range(SimHorde.seats, S.fighters.size()):
		if String(S.fighters[k].keys) == keys and S.fighters[k].hd != null:
			return SimHorde.KINDS[S.fighters[k].hd.kind] in SimHorde.data().spoils.small
	return false


func _matchesAt(v: int) -> void:
	var tot := {"small": 0, "gone": 0, "most": 0.0, "throws": 0, "afterHit": 0, "afterUp": 0, "afterPress": 0, "second": 0, "far": 0, "finish": 0, "claims": 0, "runs": 0, "ends": 0, "blows": 0, "kSum": 0}
	var why: Dictionary = {}
	for seed in [7, 11]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": false}, PLAYS.duplicate(true).merged({"aiLevel": "medium"}, true))
		var pads: Array = []
		var on: Array = []   # a seat's flurry as this check follows it: [its body, X's press tick, stopped by, blows]
		for s in range(2):
			var p := Pad.new()
			p.kind = "odd"
			p.seat = s
			p.seed = seed * 31 + s
			pads.append(p)
			on.append({"body": null, "n": 0, "bar": false})
		for t in range(3600):
			var ins: Array = [null, null, null, null, null]
			for p in pads:
				ins[p.seat] = _intent(S, p, t)
			var was: Array = S.fighters.map(func(f): return [f, f.x, f.y])   # where each body was before this tick
			SimCore.step(S, ins)
			for s in range(2):
				var A = S.fighters[s]
				var o: Dictionary = on[s]
				var i: SimIntent = ins[s]
				var n: int = DirHorde._tg(A, DirHorde.H_N)
				if i.light:
					o.bar = false   # X pressed: a new one may run
					o.little = false
					o.body = null
				var other: bool = i.heavy or i.sig or i.dodge or i.guard
				if other:
					o.bar = true
				if n >= 2 and n != int(o.n):   # a blow of the flurry thrown on this tick
					tot.throws += 1
					var M = S.fighters[DirHorde._tg(A, DirHorde.H_K) - 1]
					if o.body == null:
						o.body = M
					elif o.body != M:
						tot.second += 1
					if o.bar:
						tot.afterHit += 1
					elif o.get("little", false):
						tot.small += 1
					if not i.lightHeld:
						tot.afterUp += 1
					if M.out:
						tot.gone += 1   # it came down in this same tick, after the throw, and is put away far above (SimHorde.park): no distance to read
					else:
						tot.most = maxf(tot.most, DirBands.dist(A, M) / BH)
					if not M.out and DirBands.dist(A, M) > 1.5 * BH + 0.01:
						tot.far += 1
						var told: String = ""
						for w in was:
							if w[0] == A or w[0] == M:
								told += "; %s %s, moved %.1f units in this tick, its speed asks for %.1f" % ["the player" if w[0] == A else "the enemy", w[0].state, SimDetMath.hypot(SimWrap.sdx(w[1], w[0].x), w[0].y - w[2]), SimDetMath.hypot(w[0].vx, w[0].vy) * SimConst.DT]
						for e in S.out.fx:
							if e.type == "cue" and (int(e.actor) == s or int(e.actor) == S.fighters.find(M)):
								told += "; %s %s (%d)" % [e.kind, e.text, int(e.actor)]
						print("      far: seed %d, tick %d, seat %d, blow %d, %.3f bh as the tick ended%s" % [seed, t, s, n, DirBands.dist(A, M) / BH, told])
					if DirHorde._tg(M, DirHorde.T_JC) == s + 1 or DirHorde.willSlam(S, A):
						tot.claims += 1
				o.n = n
				for e in S.out.fx:
					if e.type != "cue":
						continue
					if String(e.kind) == "horde_pack" and String(e.text) == "hit" and int(e.actor) == s:
						if v == 1 and _small(S, String(e.source)):
							o.little = true
						else:
							o.bar = true
					elif String(e.kind) == "burst" and int(e.actor) == s:
						if String(e.text) == "start":
							tot.runs += 1
						else:
							tot.ends += 1
							tot.kSum += int(e.k)
							why[String(e.cause)] = int(why.get(String(e.cause), 0)) + 1
			S.out.fx.clear()
			S.out.feed.clear()
			if SimCore.ended(S):
				break
		SimCore.dispose(S)
	_ok(tot.throws >= 200 and tot.runs >= 40, "matches, spoils %s: two seats, two seeds: %d flurries, %d blows of theirs (%s)" % ["on" if v == 1 else "off", tot.runs, tot.throws, str(why)])
	_ok(tot.afterHit == 0 and tot.second == 0 and tot.far == 0 and tot.claims == 0 and tot.afterUp == 0, "matches, spoils %s: held blows after a hit that ends them or another press %d, at a second enemy %d, from past 1.5 bh %d, that finish a body %d, thrown with X up %d" % ["on" if v == 1 else "off", tot.afterHit, tot.second, tot.far, tot.claims, tot.afterUp])
	_ok(tot.most > 0.5 and tot.gone * 20 <= tot.throws, "matches, spoils %s: the distance was read at %d of %d held blows, the furthest from %.2f bh (over 0.5, or nothing is read); %d at one that came down in the same tick (1 in 20 at most)" % ["on" if v == 1 else "off", tot.throws - tot.gone, tot.throws, tot.most, tot.gone])
	var unseen: int = int(tot.kSum) - int(tot.ends) - int(tot.throws)   # a blow thrown on the very tick a pack blow landed: this check sees the slots after the tick, and the flurry is over by then
	_ok(tot.runs - tot.ends >= 0 and tot.runs - tot.ends <= 2 and unseen >= 0 and unseen <= int(why.get("hit", 0)), "matches, spoils %s: every flurry that began was said to end (%d and %d), and its count is the blows thrown (%d; %d seen, %d on the tick a hit ended them)" % ["on" if v == 1 else "off", tot.runs, tot.ends, int(tot.kSum) - int(tot.ends), tot.throws, unseen])
	if v == 1:
		_ok(tot.small >= 10, "matches, spoils on: %d held blows come after a small enemy's hit (10 at least: with the switch off none may, the row above there)" % tot.small)


## QA's fourth and fifth rows, a reading: the pad that only holds X, and the pads that only mash it at 6 and 5 a second, on each seed.
func _pads(seeds: Array, two: bool, level: String) -> void:
	for arm in [["hold", 0], ["mash", 10], ["mash", 12]]:
		var clears: int = 0
		var t1: Array = []
		var b1: Array = []
		var ends: Array = []
		for seed in seeds:
			var S := SimCore.createSim()
			SimCore.newMatch(S, int(seed), {"p1": false, "p2": not two}, WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": level}, int(seed), true))
			var pads: Array = []
			for s in range(2 if two else 1):
				var p := Pad.new()
				p.kind = arm[0]
				p.every = int(arm[1])
				p.seat = s
				p.seed = int(seed) * 31 + s
				pads.append(p)
			var hp0: float = 0.0
			for p in pads:
				hp0 += S.fighters[p.seat].hp
			var row := {"seed": seed, "wave1": -1, "lost1": -1.0, "waves": [], "over": 0, "end": 0, "downs": 0, "burst": 0, "blows": 0}
			var lost: float = 0.0
			var hpWas: Array = pads.map(func(p): return S.fighters[p.seat].hp)
			for t in range(DirHorde.capTicksOf(S) + 600):
				var ins: Array = [null, null, null, null, null]
				for p in pads:
					ins[p.seat] = _intent(S, p, t)
				SimCore.step(S, ins)
				for q in range(pads.size()):
					var hp: float = S.fighters[pads[q].seat].hp
					lost += maxf(0.0, float(hpWas[q]) - hp)
					hpWas[q] = hp
				for e in S.out.fx:
					if e.type != "cue":
						continue
					match String(e.kind):
						"horde_rest", "horde_over":
							if String(e.text) != "down" and String(e.text) != "time":   # a wave cleared, the last by the run's end
								row.waves.append([snappedf(float(S.horde.t) / 60.0, 0.1), snappedf(lost, 1.0)])
						"horde_down":
							row.downs += 1
						"burst":
							row.burst += 1 if String(e.text) == "start" else 0
						"horde_blow":
							row.blows += 1 if String(e.text) == "land" else 0
				if row.wave1 < 0 and not row.waves.is_empty():
					row.wave1 = S.horde.t
					row.lost1 = lost
					clears += 1
				S.out.fx.clear()
				S.out.feed.clear()
				if S.horde.over != 0:
					break
			row.over = S.horde.over
			row.end = snappedf(float(S.horde.t) / 60.0, 0.1)
			row["wave"] = S.horde.wave
			row["lost"] = snappedf(lost, 1.0)
			t1.append(row.wave1)
			b1.append(row.lost1)
			ends.append(row)
			print("HELDPAD " + JSON.stringify({"pad": arm[0], "every": arm[1], "two": two, "level": level}.merged(row)))
			SimCore.dispose(S)
		t1.sort()
		b1.sort()
		print("HELDSUM %s %d %s: wave 1 cleared %d of %d, median %.1f s, body lost in it %.0f" % [arm[0], arm[1], "two players" if two else "one player", clears, seeds.size(), float(t1[t1.size() / 2]) / 60.0, float(b1[b1.size() / 2])])
