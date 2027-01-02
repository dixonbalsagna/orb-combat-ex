extends SceneTree
## A tapped B in Pile-On lands as it's let go (docs/design/what-a-charge-buys.md; data/fight/horde.json quickTap, off on main; sim/director/quick_tap.gd):
##   godot --headless --path . --script res://sim/director/tools/quick_tap_check.gd [-- --only=ticks,far,apart,mix,strikes,broken,whom,lying,flying,beam,beamstick,chase,runs] [-- --ticks=3600]
## Staged: seat 0 in the air and an enemy a body height ahead, held still and never worn down. A B held for every length from 1 tick to 47: the tick it lands. Pads that tap B at every pace: how far
## apart two land. What goes ahead of a B that's kept, and what calls it off. Which strike it is, for both fighters. Each has its control, the switch off. Then whole runs with a pad that only taps B.

const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "bodyHit": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0
const FODDER: int = 1

var fails: int = 0
var checks: int = 0
var only: Array = []
var most: int = 3600


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


func _init() -> void:
	WorldPin.oldOpening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a.begins_with("--ticks="):
			most = int(a.substr(8))
	print("quickTap in this tree's data: %s" % str(SimHorde.data().get("quickTap", {})))
	DirBeamMove.setForce(1)
	DirBeamMove.setStrikeForce(1)
	DirHorde.setChargeForce(1)
	DirHorde.setSpoilsForce(1)
	DirHorde.setHeldForce(1)
	DirHorde.setToughForce(1)
	DirHorde.setKnockForce(0)
	DirSwarm.setForce(0)
	SimHorde.data().charge["landsOnRelease"] = true
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	ok(DirHorde.chargeOn() and DirBeamMove.strikeOn() and DirHorde.spoilsOn() and DirFinish.cfg().has("landing") and SimHorde.data().has("quickTap"), "the crowd's charges and their flashes are on for this check")
	for r in [["ticks", _ticks], ["far", _far], ["apart", _apart], ["mix", _mix], ["strikes", _strikes], ["broken", _brokenOne], ["whom", _whom], ["lying", _lyingOpen], ["flying", _flyingOpen], ["beam", _afterBeam], ["beamstick", _afterStick], ["chase", _chase], ["runs", _runs]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	DirQuickTap.setForce(-1)
	print("QUICK TAP: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 or checks < 2 else 0)


## Seat 0 high over the ground with its flashes in reach, one enemy x bh ahead (and one at `second`, if that isn't 0), held still; the lanes shut and nobody else to come. who: the fighter.
func _stage(x: float = 1.0, who: String = "", second: float = 0.0) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": true}, PLAYS.duplicate(true))
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 1000000
	if who != "":
		SimHorde.fresh(S, 0, who, S.fighters[0].x, S.fighters[0].y)
		S.fighters[0].hd.phase = 2
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	_still(A)
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n == 0 or (n == 1 and second != 0.0):
			SimHorde.fresh(S, k, String(SimHorde.packCfg(FODDER).fighter), SimWrap.wrap(A.x + (x if n == 0 else second) * BH), A.y)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = FODDER
			f.hd.worth = 500.0
			f.face = -1.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


func _still(f) -> void:
	f.state = "free"
	f.rush = null
	f.vx = 0.0
	f.vy = 0.0
	f.stunTicks = 0
	f.hd.at = 0
	f.hd.t = 0
	f.hd.buf = 0


## Plays `pad` ([from, to, button]: down from tick `from` up to and not at `to`; "B", "X", "Y", "dodge", "guard") for n ticks, the switch v, the enemy put back x bh ahead each tick while no blow is on its
## way. {lands: [tick, weight, flash], pieces: [tick, id], off: ticks a blow was called off}.
func _play(v: int, pad: Array, n: int, x: float = 1.0, who: String = "") -> Dictionary:
	DirQuickTap.setForce(v)
	var S := _stage(x, who)
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var r := {"lands": [], "pieces": [], "off": []}
	for t in range(n):
		A.ki = 100.0
		A.power = 100.0
		A.hp = A.maxhp
		M.hd.worth = 500.0
		M.hd.phase = 5
		M.hd.t = S.tick + 1000000
		M.state = "free"
		M.vx = 0.0
		M.vy = 0.0
		if A.hd.at == 0:
			M.rush = null
			M.x = SimWrap.wrap(A.x + x * BH)
			M.y = A.y
		var i := SimIntent.new()
		i.mode = 0
		for p in pad:
			var down: bool = t >= int(p[0]) and t < int(p[1])
			var edge: bool = t == int(p[0])
			match String(p[2]):
				"B":
					i.sig = i.sig or edge
					i.sigHeld = i.sigHeld or down
				"X":
					i.light = i.light or edge
					i.lightHeld = i.lightHeld or down
				"Y":
					i.heavy = i.heavy or edge
					i.heavyHeld = i.heavyHeld or down
				"dodge":
					i.dodge = i.dodge or edge
				"guard":
					i.guardPress = i.guardPress or edge
					i.guard = i.guard or down
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue" or int(e.actor) != 0:
				continue
			if String(e.kind) == "horde_blow" and String(e.text) == "land":
				r.lands.append([t, String(e.weight), int(e.stage)])
			elif String(e.kind) == "horde_blow" and String(e.text) == "off":
				r.off.append(t)
			elif String(e.kind) == "horde_b_piece":
				r.pieces.append([t, String(e.text)])
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	DirQuickTap.setForce(-1)
	return r


func _first(r: Dictionary) -> int:
	return int(r.lands[0][0]) if r.lands.size() > 0 else -1


## Every length of a press, from 1 tick to past the third flash: the tick it lands, from the press.
func _ticks() -> void:
	var on: Array = []
	var off: Array = []
	for h in range(1, 48):
		on.append(_first(_play(1, [[0, h, "B"]], h + 40)))
		off.append(_first(_play(0, [[0, h, "B"]], h + 40)))
	print("  held 1 to 47 ticks, lands so many after the press: on %s" % str(on))
	print("  ... off %s" % str(off))
	var c: Dictionary = SimHorde.data().quickTap
	var tens: int = on.slice(0, 10).filter(func(t): return t >= 0 and t <= 14).size()
	ok(tens == 10 and off.slice(0, 10).all(func(t): return t >= 29), "a tap of 1 to 10 ticks lands within 14 of the press in %d of 10 (10); off (the control) %d at the soonest (29 or more)" % [tens, off.slice(0, 10).min()])
	var right: bool = range(1, 12).all(func(h): return on[h - 1] == maxi(int(c.pressTicks), h + int(c.releaseTicks)))
	ok(right, "... each at the later of %d after the press and %d after the let-go" % [int(c.pressTicks), int(c.releaseTicks)])
	var back: int = range(1, on.size()).filter(func(k): return on[k] < on[k - 1]).size()
	var was: int = range(1, off.size()).filter(func(k): return off[k] < off[k - 1]).size()
	ok(back == 0 and not on.has(-1) and was >= 1, "a longer press never lands sooner: %d of 46 steps do (0); off (the control) %d" % [back, was])


## Out of reach: the lunge's flight comes on top, as long as today's.
func _far() -> void:
	for x in [4.0, 9.0]:
		var on: int = _first(_play(1, [[0, 3, "B"]], 120, x))
		var off: int = _first(_play(0, [[0, 3, "B"]], 120, x))
		var near: int = _first(_play(1, [[0, 3, "B"]], 60))
		ok(on > near and on < off, "%.0f bh off, a tap of 3 lands %d ticks after the press: %d of them the flight; off %d" % [x, on, on - near, off])


## How near each other two land, [the least gap, how many landed], for a pad's presses.
func _gaps(r: Dictionary) -> Array:
	var least: int = 1000
	var b: Array = r.lands.filter(func(l): return l[1] == "heavy" and l[2] <= 1)
	for k in range(1, b.size()):
		least = mini(least, int(b[k][0]) - int(b[k - 1][0]))
	return [least, b.size()]


func _apart() -> void:
	var apart: int = int(SimHorde.data().quickTap.apartTicks)
	var bad: int = 0
	var n: int = 0
	var few: Array = []
	var was: int = 1000
	for every in [5, 7, 9, 12, 16, 20, 27, 33]:
		for hold in [3, 13]:
			if hold >= every - 1:
				continue
			var pad: Array = range(0, 560, every).map(func(t): return [t, t + hold, "B"])
			var on: Array = _gaps(_play(1, pad, 620))
			var off: Array = _gaps(_play(0, pad, 620))
			n += 1
			bad += 1 if on[0] < apart else 0
			was = mini(was, off[0])
			few.append("every %d held %d: %d land, %d apart (off %d, %d)" % [every, hold, on[1], on[0], off[1], off[0]])
			if on[1] < 560 / maxi(every, apart + hold + 4) - 1:
				bad += 1   # (a kept one waits for its tick and for the button: as many land as that leaves room for)
	print("  " + "; ".join(few))
	ok(bad == 0 and was < apart, "a pad that taps B at %d paces: two land less than %d ticks apart in %d of them (0), and none goes unheard; off (the control) %d at the nearest" % [n, apart, bad, was])


## A B let go too soon after the last one is kept; what goes ahead of it, and what calls it off.
func _mix() -> void:
	var apart: int = int(SimHorde.data().quickTap.apartTicks)
	var two: Array = [[0, 3, "B"], [16, 19, "B"]]
	var r: Dictionary = _play(1, two, 90)
	ok(r.lands.size() == 2 and int(r.lands[1][0]) - int(r.lands[0][0]) == apart, "two quick taps: the second is kept and lands %d ticks after the first (%d)" % [int(r.lands[1][0]) - int(r.lands[0][0]) if r.lands.size() == 2 else -1, apart])
	for b in ["X", "Y"]:
		var w: Dictionary = _play(1, two + [[21, 23, b]], 90)
		var alone: Dictionary = _play(1, [[0, 3, "B"], [21, 23, b]], 90)
		ok(w.lands.size() == 3 and alone.lands.size() == 2 and w.lands[1] == alone.lands[1] and w.lands[2][1] == "heavy" and int(w.lands[2][0]) - int(w.lands[0][0]) >= apart, "%s pressed while a B is kept lands on tick %s, as with none kept (%s); the B comes after it, on %s" % [b, str(w.lands[1][0]) if w.lands.size() > 1 else "-", str(alone.lands[1][0]) if alone.lands.size() > 1 else "-", str(w.lands[2][0]) if w.lands.size() > 2 else "-"])
	var mash: Dictionary = _play(1, two + range(20, 110, 6).map(func(t): return [t, t + 2, "X"]), 140)
	var bs: Array = mash.lands.filter(func(l): return l[1] == "heavy")
	ok(bs.size() == 2 and int(bs[1][0]) - int(bs[0][0]) >= apart and int(bs[1][0]) - int(bs[0][0]) <= apart + 16 and mash.lands.size() >= 5, "X mashed all the while: the kept B still comes, %d ticks after the first (%d, and no more than one X later), among %d blows" % [int(bs[1][0]) - int(bs[0][0]) if bs.size() == 2 else -1, apart, mash.lands.size()])
	var c: Dictionary = _play(1, [[0, 3, "B"], [14, 44, "B"]], 90)
	ok(c.lands.size() == 2 and int(c.lands[1][2]) == 2 and int(c.lands[1][0]) == 48, "a charge to the second flash right after a tap lands 4 ticks after its let-go, on %s (48)" % (str(c.lands[1][0]) if c.lands.size() > 1 else "-"))
	var f: Dictionary = _play(1, two + [[21, 120, "X"]], 130)
	ok(f.off.size() == 1 and int(f.off[0]) > 19 and int(f.off[0]) <= 19 + int(SimHorde.data().quickTap.keepTicks) + 2 and f.lands.filter(func(l): return l[1] == "heavy").size() == 1 and f.lands.size() >= 6, "X held for its flurry all the while: the kept B doesn't come long after, it's dropped and said on tick %s (at most %d after its let-go on 19); %d blows landed" % [str(f.off), int(SimHorde.data().quickTap.keepTicks), f.lands.size()])
	for b in ["dodge", "guard"]:
		var g: Dictionary = _play(1, two + [[22, 24, b]], 90)
		ok(g.lands.size() == 1 and g.off.size() == 1, "a %s while a B is kept calls it off: %d land (1)" % [b, g.lands.size()])
	DirQuickTap.setForce(1)
	var S := _stage()
	var A = S.fighters[0]
	DirQuickTap.pressed(S, A)
	DirHorde._ts(A, DirQuickTap.T_LAST, S.tick + 1)
	var kept: bool = DirQuickTap.keeps(S, A, S.fighters[SimHorde.seats], 3, 0, 3) and DirHorde._tg(A, DirQuickTap.T_KEPT) != 0
	DirHorde._down(S, A)
	ok(kept and DirHorde._tg(A, DirQuickTap.T_KEPT) == 0, "a player who goes down loses a kept one")
	SimCore.dispose(S)
	DirQuickTap.setForce(-1)


## Which strike a tap is, for each fighter: picked on the press's own tick, from their own list, and not one of the last two; a hold that becomes a charge uses none up.
func _strikes() -> void:
	for who in ["PROTAGONIST", "RIVAL"]:
		var pad: Array = range(20).map(func(k): return [k * 40, k * 40 + 3, "B"])
		var r: Dictionary = _play(1, pad, 840, 1.0, who)
		var ids: Array = r.pieces.map(func(p): return p[1])
		var own: Array = []
		for p in DirRecipe.rec().pools.get(String(DirRecipe.cfg().get("recipes", {}).get("fighters", {}).get(who, who.to_lower())), {}).get(DirQuickTap.POOL, []):
			own.append(String(p.id))
		var kinds := {}
		var twice: int = 0
		for k in range(ids.size()):
			kinds[ids[k]] = true
			twice += 1 if k > 0 and ids[k] == ids[k - 1] else 0
			twice += 1 if k > 1 and ids[k] == ids[k - 2] else 0
		ok(ids.size() == 20 and r.pieces.map(func(p): return p[0]) == pad.map(func(p): return p[0]) and kinds.size() >= 5 and twice == 0 and own.size() >= 5 and ids.all(func(q): return own.has(q)), "%s, 20 taps: %d strikes said, each on its press's tick, %d different ones of the %d in the list (5 at least), one of the last two again %d times (0)" % [who, ids.size(), kinds.size(), own.size(), twice])
	DirQuickTap.setForce(1)
	var S := _stage()
	var A = S.fighters[0]
	for h in [3, 30]:
		var was: int = DirHorde._tg(A, DirQuickTap.T_P0)
		for t in range(90):
			A.ki = 100.0
			A.power = 100.0
			S.fighters[SimHorde.seats].hd.worth = 500.0
			var i := SimIntent.new()
			i.mode = 0
			i.sig = t == 0
			i.sigHeld = t < h
			SimCore.step(S, [i, null, null, null, null])
		var now: int = DirHorde._tg(A, DirQuickTap.T_P0)
		ok((now != was) == (h == 3), "a B held %d ticks: the last strike remembered is %s (a tap uses one up, a charge none)" % [h, "a new one" if now != was else "the one before"])
	SimCore.dispose(S)
	DirQuickTap.setForce(-1)


## At an enemy already broken open a B keeps the ticks it has, and doesn't wait for the last one.
func _brokenOne() -> void:
	var got: Array = []
	for v in [1, 0]:
		DirQuickTap.setForce(v)
		var S := _stage()
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		DirHorde._break(S, A, M, 1, 0)
		if v == 1:
			DirHorde._ts(A, DirQuickTap.T_LAST, S.tick + 1)
		var at: int = -1
		var open: bool = DirHorde.broken(M)
		for t in range(60):
			var i := SimIntent.new()
			i.mode = 0
			i.sig = t == 0
			i.sigHeld = t < 3
			SimCore.step(S, [i, null, null, null, null])
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) in ["land", "whiff"] and at < 0:
					at = t
			S.out.fx.clear()
			S.out.feed.clear()
		got.append([open, at])
		SimCore.dispose(S)
		DirQuickTap.setForce(-1)
	ok(got[0][0] and got[0] == got[1] and int(got[0][1]) > 0, "a tap at one broken open lands %d ticks after the press, as with the switch off (%d)" % [got[0][1], got[1][1]])


## Steps S with a pad ([from, to, button, mx]) for n ticks, nothing held still: [tick, "land" or "whiff", whom by its keys] of seat 0's blows.
func _watch(S: SimState, pad: Array, n: int) -> Array:
	var out: Array = []
	for t in range(n):
		S.fighters[0].ki = 100.0
		var i := SimIntent.new()
		i.mode = 0
		for p in pad:
			var down: bool = t >= int(p[0]) and t < int(p[1])
			if String(p[2]) == "B":
				i.sig = i.sig or t == int(p[0])
				i.sigHeld = i.sigHeld or down
			elif String(p[2]) == "X":
				i.light = i.light or t == int(p[0])
				i.lightHeld = i.lightHeld or down
			if t >= int(p[0]) - 2 and t <= int(p[1]) + 1:
				i.mx = float(p[3])
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) in ["land", "whiff"]:
				out.append([t, String(e.text), String(e.source)])
		S.out.fx.clear()
		S.out.feed.clear()
	return out


## Whether a B waits is asked of the enemy it goes at, not of the one that's marked: one broken open and one standing, either marked, the stick at either; a B has just landed. At the broken one it comes
## at once, at the standing one it's kept, and an X pressed on tick 8 lands on the tick it would have without the B, the stick moved the same way in both. The standing one is 1 bh off, where the left stick
## never picks another target (target.tradeBh), and then past that, where it may. Beside it, without a verdict, the X alone with the stick at rest until its own press, as this row was compared first.
func _whom() -> void:
	for far in [false, true]:
		var off: float = float(DirHorde._tc().tradeBh) + 1.5 if far else 1.0
		var bad: int = 0
		var n: int = 0
		var saw := {true: 0, false: 0}
		var turned := {true: 0, false: 0}   # ... with the stick's choice another than the mark: kept with the broken one marked, at once with the standing one marked
		for marked in [0, 1]:
			for mx in [1.0, -1.0, 0.0]:
				var got: Array = []
				for pad in [[[0, 3, "B", mx], [8, 10, "X", mx]], [[0, 3, "stick", mx], [8, 10, "X", mx]], [[8, 10, "X", mx]]]:
					DirQuickTap.setForce(1)
					var S := _two(marked, off)
					var A = S.fighters[0]
					if got.is_empty():
						_watch(S, pad.slice(0, 1), 5)
					got.append([DirHorde._tg(A, DirQuickTap.T_KEPT) != 0, A.hd.at != 0, DirHorde.broken(DirHorde._blowBody(S, A)) if A.hd.at != 0 else false])
					SimCore.dispose(S)
					var S2 := _two(marked, off)
					got[got.size() - 1].append(_watch(S2, pad, 60))
					SimCore.dispose(S2)
				var kept: bool = got[0][0]
				var atBroken: bool = got[0][1] and got[0][2]
				n += 1
				saw[kept] += 1
				turned[kept] += 1 if kept == (marked == 0) else 0
				var xs: Array = range(2).map(func(k): return got[k][3][0] if got[k][3].size() > 0 else [])
				var right: bool = kept != atBroken and (kept or got[0][1]) and (not kept or (xs[0] == xs[1] and xs[0].size() > 0))
				bad += 0 if right else 1
				print("  the standing one %.1f bh off, the %s one marked, the stick at %.0f: the B %s; blows %s; the X alone, the stick the same %s; the X alone, the stick at rest before it %s" % [off, "broken" if marked == 0 else "standing", mx, "is kept" if kept else ("goes at the broken one" if atBroken else "is in hand for a standing one"), str(got[0][3]), str(got[1][3]), str(got[2][3])])
		ok(bad == 0 and saw[true] >= 1 and saw[false] >= 1, "a B just after another, the standing one %.1f bh off, %d ways to point and mark: it waits in hand for a standing enemy, or holds up the X, in %d (0); kept in %d, at once in %d (both seen)" % [off, n, bad, saw[true], saw[false]])
		if far:
			ok(turned[true] + turned[false] >= 1, "... and the stick chose another than the marked one in %d kept and %d at once (some)" % [turned[true], turned[false]])
	# one lying on the ground, 0 to 32 ticks after it came down, the player beside it on either side
	var same: bool = true
	var lands: int = 0
	var scenes: int = 0
	# (a body lies 30 ticks and a B takes 31 to land, so none lands on one with the stick at rest, the finish on or off: what juggle.pressKeeps mends, and its own rows are _lyingOpen's. Here that switch is off)
	DirHorde.setKeepForce(0)
	for q in [[0, 0], [0, 4], [0, 8], [0, 16], [0, 32], [1, 0], [1, 4], [1, 8], [1, 16], [1, 32]]:
		var wait: int = q[1]
		DirFinish.force = q[0]
		for side in [-1.0, 1.0]:
			var on: Array = _lying(1, wait, side)
			var was: Array = _lying(0, wait, side)
			print("  the finish %s, one lying on the ground for %d ticks, the player %.0f bh beside it: %s; the switch off %s" % ["on" if q[0] == 1 else "off", wait, side, str(on), str(was)])
			if not on[0] and not was[0]:
				continue   # (up, or beaten, by then)
			scenes += 1
			same = same and on == was
			if was[1].size() > 0 and was[1][0][1] == "land":
				lands += 1
	ok(scenes >= 2 and same, "a tap at one lying on the ground, the stick at rest, %d scenes: the same as with the switch off" % scenes)
	ok(scenes >= 2 and lands == 0, "... and today's B lands on one lying there in %d of them (0: it comes a tick late, juggle.pressKeeps)" % lands)
	DirHorde.setKeepForce(-1)
	DirFinish.force = -1
	DirQuickTap.setForce(-1)

# ------------------------------------------------------------------------------------------- an enemy lying open as you press (juggle.pressKeeps)

## One broken open that came down `wait` ticks ago, seat 0 `side` bh beside it: [the match, it's still lying there broken open, its body (with the flight slots on it's no longer in the place it was broken in)].
func _down(wait: int, side: float) -> Array:
	var S := _stage()
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	DirHorde._break(S, A, M, 1, 0)
	var since: int = -1
	for _t in range(400):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if not DirHorde.broken(M):
			break
		if since >= 0 or DirHorde._onGround(M):
			since += 1
		if since >= wait:
			break
	A.x = SimWrap.wrap(M.x + side * BH)
	A.y = SimFighter.floorFor(S, A, A.x, A.z)
	A.face = -side
	_still(A)
	S.horde.mark[0] = S.fighters.find(M)
	S.out.fx.clear()
	S.out.feed.clear()
	return [S, since >= wait and DirHorde.broken(M) and DirHorde._onGround(M), M]


## A tap of `who` with the stick at `at` at that one, the switch v. spoil: the tick the blow is spoiled on, as a hit on the player would; -1 never. got: the blow got off at it; end: "land", "whiff" or "";
## t: that tick; own: the tick its own window closes; gone: the tick it was no longer there; others: ticks past its own window in which a second player could have hit it.
func _atLying(v: int, who: String, at: Array, wait: int, side: float, spoil: int = -1) -> Dictionary:
	DirHorde.setKeepForce(v)
	var d: Array = _down(wait, side)
	var S: SimState = d[0]
	var A = S.fighters[0]
	var M = d[2]
	var r := {"got": false, "end": "", "t": -1, "own": DirHorde._tg(M, DirHorde.T_JG) - 1 - S.tick, "gone": -1, "others": 0}
	if d[1]:
		for t in range(70):
			A.ki = 100.0
			var i := SimIntent.new()
			i.mode = 0
			var down: bool = t < 3
			match who:
				"B":
					i.sig = t == 0
					i.sigHeld = down
				"Y":
					i.heavy = t == 0
					i.heavyHeld = down
				_:
					i.light = t == 0
					i.lightHeld = down
			if t <= 4:
				i.mx = float(at[0])
				i.my = float(at[1])
			if t == spoil:
				A.hd.at = 0
				A.hd.t = 0
				A.rush = null
			SimCore.step(S, [i, null, null, null, null])
			if t <= 5 and A.hd.at != 0 and DirHorde._blowBody(S, A) == M and DirHorde.broken(M) and DirHorde._onGround(M):
				r.got = true
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) in ["land", "half", "whiff"] and String(r.end) == "":
					r.end = "whiff" if String(e.text) == "whiff" else "land"
					r.t = t
			S.out.fx.clear()
			S.out.feed.clear()
			if r.end != "":
				break
			if not DirHorde.broken(M) or M.out:
				r.gone = t if r.gone < 0 else r.gone
			elif t > int(r.own) and DirHorde._jugOk(M):
				r.others += 1
	SimCore.dispose(S)
	return r


## juggle.pressKeeps.lying: an enemy lying open as you press stays open to that blow until it arrives. Every weight, the stick at rest, up, down, away and toward; the control is the switch off. Then a blow that's
## spoiled: it holds nobody any longer. And a second player's blow finds it closed at its own time.
func _lyingOpen() -> void:
	DirQuickTap.setForce(0)
	DirFinish.force = 1
	for who in ["B", "X", "Y"]:
		var ways: Array = [["at rest", 0.0, 0.0], ["up", 0.0, 1.0], ["down", 0.0, -1.0], ["away", -1.0, 0.0], ["toward", 1.0, 0.0]]
		for w in (ways if who == "B" else [ways[0], ways[4]]):
			var n: int = 0
			var on: int = 0
			var off: int = 0
			var says: Array = []
			for wait in ([0, 8, 24] if who == "B" else [0, 24]):
				for side in [-1.0, 1.0]:
					var at: Array = [float(w[1]) * -side, w[2]]   # (away and toward, from the side the player stands on)
					var a: Dictionary = _atLying(1, who, at, wait, side)
					var b: Dictionary = _atLying(0, who, at, wait, side)
					says.append("%d: %s %d, off %s %d" % [wait, a.end, a.t, b.end, b.t])
					if not a.got:
						continue
					n += 1
					on += 1 if a.end == "land" else 0
					off += 1 if b.end == "land" else 0
			var least: int = 4 if who == "B" else 2
			var control: bool = off == 0 if who == "B" and w[0] != "toward" else true
			ok(n >= least and on == n and control, "a tap of %s at one lying on the ground, the stick %s: it lands in %d of %d that got off; the switch off %d%s (lying for: the blow, its tick) %s" % [who, w[0], on, n, off, " (0)" if who == "B" and w[0] != "toward" else "", "; ".join(says)])
	var late: int = 0
	var others: int = 0
	var held: int = 0
	var m: int = 0
	for wait in [16, 24]:
		for side in [-1.0, 1.0]:
			var q: Dictionary = _atLying(1, "B", [0.0, 0.0], wait, side, 20)
			if not q.got or int(q.own) >= 19:
				continue
			m += 1
			held += 1 if int(q.gone) >= 20 else 0
			late += 1 if int(q.gone) < 0 or int(q.gone) > 21 else 0
			others += int(q.others)
	ok(m >= 2 and held == m and late == 0, "a B at one lying there, spoiled on its 20th tick, past the enemy's own time: in %d scenes it lay there until then in %d (all), and longer in %d (0)" % [m, held, late])
	ok(m >= 2 and others == 0, "... and in that time a second player could have hit it on %d ticks (0)" % others)
	DirHorde.setKeepForce(-1)
	DirFinish.force = -1
	DirQuickTap.setForce(-1)


## juggle.pressKeeps.flying, off: the same for one broken open and still in the air. An X from `gap` bh away, `at` ticks after the break: [the blow's end, its tick, the body's way until then].
func _atFlying(v: int, at: int, gap: float) -> Array:
	DirHorde.setKeepForce(v)
	var S := _stage()
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	DirHorde._break(S, A, M, 1, 0)
	var way: Array = []
	var end: Array = ["", -1, way, true]
	for t in range(at + 60):
		if t == at:
			if not DirHorde.broken(M) or DirHorde._onGround(M) or not DirHorde._jugOk(M):
				break
			A.x = SimWrap.wrap(M.x - gap * BH)
			A.y = M.y
			A.face = 1.0
			_still(A)
			S.horde.mark[0] = S.fighters.find(M)
		A.ki = 100.0
		var i := SimIntent.new()
		i.mode = 0
		i.light = t == at
		i.lightHeld = t >= at and t < at + 3
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if t >= at and e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) in ["land", "half", "whiff"]:
				end[0] = "whiff" if String(e.text) == "whiff" else "land"
				end[1] = t
		S.out.fx.clear()
		S.out.feed.clear()
		if end[1] >= 0:
			break
		way.append([M.x, M.y])
		end[3] = not DirHorde._onGround(M)
	SimCore.dispose(S)
	return end


func _flyingOpen() -> void:
	DirQuickTap.setForce(0)
	DirFinish.force = 1
	var n: int = 0
	var on: int = 0
	var off: int = 0
	var bent: int = 0
	for at in [26, 32, 38, 44]:
		for gap in [3.0, 8.0, 12.0]:
			var a: Array = _atFlying(2, at, gap)
			var b: Array = _atFlying(0, at, gap)
			print("  an X %d ticks after the break, %.0f bh away: %s %d%s; the switch off %s %d" % [at, gap, a[0], a[1], "" if a[3] else " (it had come down)", b[0], b[1]])
			if a[1] < 0 or b[1] < 0:
				continue
			n += 1
			on += 1 if a[0] == "land" else 0
			off += 1 if b[0] == "land" else 0
			for k in range(mini(a[2].size(), b[2].size())):
				if a[2][k] != b[2][k]:
					bent += 1
					break
	ok(n >= 6 and on == n and off < n, "an X at one still flying open: it lands in %d of %d (all); the switch off %d (fewer)" % [on, n, off])
	ok(n >= 6 and bent == 0, "... and until the blow lands the body flies the very way it does with the switch off, in all but %d (0)" % bent)
	DirHorde.setKeepForce(-1)
	DirFinish.force = -1
	DirQuickTap.setForce(-1)

# --------------------------------------------------------------------------------------------------- the leap after a beam (beams.after)

## One enemy broken open by `how` (beam: seat 0's own; partner: the other seat's beam; blow: seat 0's blow), sent along +x and a little up. `at` ticks on, seat 0 is put `gap` bh behind it, level, and taps X.
## sw: the switch. {reach: how far seat 0's leap at that one goes, units; got: a blow got off at it; end: "land", "whiff" or ""; t: that tick; way: the body's way from the break; mine: seat 0's from the
## press; over: how far its longest step went past the longest a leap may take, units}.
func _afterAt(sw: int, how: String, at: int, gap: float) -> Dictionary:
	DirHorde.setAfterForce(sw)
	var S := _stage()
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var along := PackedFloat64Array([0.96, 0.28])
	if how == "blow":
		DirHorde._break(S, A, M, 2, 0, -1, along)
	else:
		DirHorde._break(S, A, M, 2, 0, -1, along, "beam", 1, 900.0)
		if how == "partner" and sw == 1:
			DirHorde._ts(M, DirHorde.T_BB, 2)
	var r := {"reach": 0.0, "got": false, "end": "", "t": -1, "way": [], "mine": [], "over": -INF}
	for t in range(at + 60):
		if t == at:
			A.x = SimWrap.wrap(M.x - gap * BH)
			A.y = M.y
			A.face = 1.0
			_still(A)
			S.horde.mark[0] = S.fighters.find(M)
			r.reach = DirHorde.leapReach(S, A, M)
		A.ki = 100.0
		var i := SimIntent.new()
		i.mode = 0
		i.light = t == at
		i.lightHeld = t >= at and t < at + 3
		var x: float = A.x
		var y: float = A.y
		var pace: float = SimDetMath.hypot(M.vx, M.vy)
		SimCore.step(S, [i, null, null, null, null])
		if t >= at:
			var most: float = (DirHorde._lungeSpeed(S) + minf(DirHorde._lungeSpeed(S), maxf(pace, SimDetMath.hypot(M.vx, M.vy)))) * SimConst.DT
			r.over = maxf(r.over, SimDetMath.hypot(SimWrap.sdx(x, A.x), A.y - y) - most)
			if A.hd.at != 0 and DirHorde._tg(A, DirHorde.T_JB) > 0 and S.fighters[DirHorde._tg(A, DirHorde.T_JB) - 1] == M:
				r.got = true
		for e in S.out.fx:
			if t >= at and e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow" and String(e.text) in ["land", "half", "whiff"] and String(r.end) == "":
				r.end = "whiff" if String(e.text) == "whiff" else "land"
				r.t = t
		S.out.fx.clear()
		S.out.feed.clear()
		if r.end != "":
			break
		r.way.append([M.x, M.y])
		if t >= at:
			r.mine.append([A.x, A.y])
	SimCore.dispose(S)
	return r


## beams.after: after a beam of yours broke an enemy open, your leap at that one reaches reachBh until it lies on the ground. Everybody else is as far as ever, the switch off is today's game, nobody jumps, and
## the body flies its own way.
func _afterBeam() -> void:
	DirQuickTap.setForce(0)
	var want: float = float(SimHorde.data().beams.after.reachBh) * BH
	var S := _stage()
	var today: float = DirHorde.lungeReach(S)
	DirHorde.setAfterForce(1)
	var stands: float = DirHorde.leapReach(S, S.fighters[0], S.fighters[SimHorde.seats])
	SimCore.dispose(S)
	var n: int = 0
	var bad := {"got": 0, "off": 0, "blow": 0, "partner": 0, "reach": 0, "bent": 0, "twice": 0}
	var over: float = -INF
	var all: Array = []
	# From just past today's leap to 19 bh. Today's leap is the lunge's own speed for its 20 ticks: 15.6 bh with a lunge of 3,500 units a second (everything on, as Orb plays), 17.8 with the 4,000 of main's data, where 17 bh is in reach of any leap.
	var near: float = today / BH + 0.3
	var gaps: Array = [near, 0.5 * (near + 19.0), 19.0]
	for at in [10, 18]:
		for gap in gaps:
			var on: Dictionary = _afterAt(1, "beam", at, gap)
			var again: Dictionary = _afterAt(1, "beam", at, gap)
			var off: Dictionary = _afterAt(0, "beam", at, gap)
			var blow: Dictionary = _afterAt(1, "blow", at, gap)
			var partner: Dictionary = _afterAt(1, "partner", at, gap)
			n += 1
			bad.got += 0 if on.got and on.end == "land" else 1
			bad.off += 1 if off.got else 0
			bad.blow += 1 if blow.got else 0
			bad.partner += 1 if partner.got else 0
			bad.reach += 0 if on.reach == want and off.reach == today and blow.reach == today and partner.reach == today else 1
			for k in range(mini(on.way.size(), off.way.size())):
				if on.way[k] != off.way[k]:
					bad.bent += 1
					break
			bad.twice += 0 if str(on) == str(again) and on.mine == again.mine and on.way == again.way else 1
			over = maxf(over, on.over)
			all.append([on.way, on.mine, on.t])
			print("  an X %d ticks after the break, %.1f bh away: %s %d; the switch off %s; broken by a blow %s; by the partner's beam %s" % [at, gap, on.end, on.t, off.got, blow.got, partner.got])
	ok(want > today and bad.reach == 0 and stands == today, "the leap at one your beam broke open reaches %.1f units; at one a blow or the partner's beam broke, at one standing, and with the switch off, today's %.4f (%d wrong)" % [want, today, bad.reach])
	ok(n >= 6 and near < 18.9 and bad.got == 0, "an X from %.1f to 19 bh at one your beam broke open gets off and lands in all but %d of %d (0)" % [near, bad.got, n])
	ok(bad.off == 0 and bad.blow == 0 and bad.partner == 0, "... and none gets off with the switch off (%d), at one a blow broke (%d), at one the partner's beam broke (%d)" % [bad.off, bad.blow, bad.partner])
	ok(bad.bent == 0 and over <= 1.0, "... nobody jumps: the longest step is %.2f units past the longest a leap may take (1 at most), and the body flies the very way it does with the switch off in all but %d (0)" % [over, bad.bent])
	ok(bad.twice == 0, "... and the same again gives the same to the last bit in all but %d (0). To compare with another PC: %s" % [bad.twice, Marshalls.raw_to_base64(var_to_bytes(all)).sha256_text().substr(0, 12)])
	DirHorde.setAfterForce(1)
	S = _stage()
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	DirHorde._break(S, A, M, 2, 0, -1, PackedFloat64Array([0.96, 0.28]), "beam", 1, 900.0)
	var up: int = 0
	var short: int = 0
	var lay: int = -1
	var then: float = 0.0
	for t in range(600):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if not DirHorde.broken(M) or M.out:
			break
		if DirHorde._onGround(M):
			lay = t
			then = DirHorde.leapReach(S, A, M)
			break
		up += 1
		short += 0 if DirHorde.leapReach(S, A, M) == want else 1
	SimCore.dispose(S)
	ok(up >= 20 and short == 0 and lay >= 0 and then == today, "it's so for all of its %d ticks in the air (short in %d), and today's again as it lies on the ground (tick %d, %.1f units)" % [up, short, lay, then])
	DirHorde.setAfterForce(-1)
	DirQuickTap.setForce(-1)

## beams.after: one enemy stands `near` bh in front, another that seat 0's own beam broke open flies `far` bh off, `deg` degrees up from the first. The stick goes at the standing one, or (at broken) at the other, with the mark on the
## broken one or not, and `w` (1 X, 2 Y, 3 B) is tapped. Whom the blow started at: "stands", "broken" or "nobody".
func _stickAt(w: int, near: float, far: float, deg: float, marked: bool, broken: bool) -> String:
	var S := _stage(1.0, "", near)
	var A = S.fighters[0]
	var F = S.fighters[SimHorde.seats + 1]
	F.hd.phase = 5
	F.hd.worth = 500.0
	var M = S.fighters[SimHorde.seats]
	DirHorde._break(S, A, M, 2, 0, -1, PackedFloat64Array([0.96, 0.28]), "beam", 1, 900.0)
	var cx: float = SimDetMath.cos(deg * SimMathx.PI / 180.0)
	var cy: float = SimDetMath.sin(deg * SimMathx.PI / 180.0)
	var got: String = "nobody"
	for t in range(16):
		if t <= 3:
			_still(A)
			S.horde.mark[0] = S.fighters.find(M if marked else F)
			DirHorde._ts(A, DirHorde.T_BLOW, 0)
		if t <= (6 if w == 3 else 3):   # (a B goes as it's let go, at 6: they're where the row says until then)
			F.x = SimWrap.wrap(A.x + near * BH)
			F.y = A.y
			M.x = SimWrap.wrap(A.x + far * BH * cx)
			M.y = A.y + far * BH * cy
		A.ki = 100.0
		var i := SimIntent.new()
		i.mode = 0
		i.mx = cx if broken else 1.0
		i.my = cy if broken else 0.0
		i.light = w == 1 and t == 3
		i.heavy = w == 2 and t == 3
		i.sig = w == 3 and t == 3
		i.lightHeld = w == 1 and t >= 3 and t < 6
		i.heavyHeld = w == 2 and t >= 3 and t < 6
		i.sigHeld = w == 3 and t >= 3 and t < 6
		SimCore.step(S, [i, null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		var k: int = DirHorde._tg(A, DirHorde.T_BLOW) - 1
		if t >= 3 and k >= 0 and A.hd.at != 0:
			got = "broken" if S.fighters[k] == M else ("stands" if S.fighters[k] == F else "nobody")
			break
	SimCore.dispose(S)
	return got


## With the longer leap on, the stick at a standing enemy still means that one (Game Design, 2 January 2027).
func _afterStick() -> void:
	DirQuickTap.setForce(0)
	DirHorde.setAfterForce(1)
	var n: int = 0
	var wrong: Array = []
	var m: int = 0
	var off: Array = []
	for w in [1, 2, 3]:
		for p in [[5.0, 16.5], [10.0, 19.0], [14.5, 21.5]]:
			for deg in [0.0, 4.0, 10.0, 30.0, 90.0, 180.0]:
				for marked in [true, false]:
					var who: String = _stickAt(w, p[0], p[1], deg, marked, false)
					n += 1
					if who != "stands":
						wrong.append("%s %.1f/%.1f bh, %d deg%s: %s" % [["X", "Y", "B"][w - 1], p[0], p[1], int(deg), ", marked" if marked else "", who])
			for deg in [30.0, 90.0, 180.0]:
				var at: String = _stickAt(w, p[0], p[1], deg, false, true)
				m += 1
				if at != "broken":
					off.append("%s %.1f/%.1f bh, %d deg: %s" % [["X", "Y", "B"][w - 1], p[0], p[1], int(deg), at])
	ok(wrong.is_empty(), "the stick at one standing 5 to 14.5 bh off, one your beam broke open flying 16.5 to 21.5 bh off, at 0 to 180 degrees between them, marked or not: X, Y and B go at the standing one in all but %d of %d (0) %s" % [wrong.size(), n, str(wrong)])
	ok(off.is_empty(), "... and with the stick at the broken one they go at that one in all but %d of %d (0) %s" % [off.size(), m, str(off.slice(0, 8))])
	DirHorde.setAfterForce(-1)
	DirQuickTap.setForce(-1)


## One broken open 1 bh in front, one standing `off` bh behind, a B has just landed.
func _two(marked: int, off: float) -> SimState:
	var S := _stage(1.0, "", -off)
	var F = S.fighters[SimHorde.seats + 1]
	F.hd.phase = 5
	F.hd.worth = 500.0
	var M = S.fighters[SimHorde.seats]
	M.hd.phase = 5
	DirHorde._break(S, S.fighters[0], M, 1, 0)
	S.horde.mark[0] = S.fighters.find(M if marked == 0 else F)   # (the enemy, not its place: with the flight slots on, one that's broken open flies on in another slot, and its old place is empty)
	DirHorde._ts(S.fighters[0], DirQuickTap.T_LAST, S.tick + 1)
	return S


## A tap of B at one broken open that came down `wait` ticks ago, from `side` bh beside it: [it's still lying there broken open, the blows].
func _lying(v: int, wait: int, side: float) -> Array:
	DirQuickTap.setForce(v)
	var S := _stage()
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	DirHorde._break(S, A, M, 1, 0)
	var since: int = -1
	for _t in range(400):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if not DirHorde.broken(M):
			break
		if since >= 0 or DirHorde._onGround(M):
			since += 1
		if since >= wait:
			break
	var lies: bool = since >= wait and DirHorde.broken(M) and DirHorde._onGround(M)
	A.x = SimWrap.wrap(M.x + side * BH)
	A.y = SimFighter.floorFor(S, A, A.x, A.z)
	A.face = -side
	_still(A)
	S.horde.mark[0] = S.fighters.find(M)
	if v == 1:
		DirHorde._ts(A, DirQuickTap.T_LAST, S.tick + 1)
	var r: Array = [lies, _watch(S, [[0, 3, "B", 0.0]], 60) if lies else []]
	SimCore.dispose(S)
	return r


## The flight after one a last hit sent (the chase on): the same ticks as with the switch off, and the next quick B counts from its blow.
func _chase() -> void:
	DirPileChase.force = 1
	var got: Array = []
	var from: int = 0
	for v in [1, 0]:
		DirQuickTap.setForce(v)
		var S := _stage()
		var A = S.fighters[0]
		DirHorde._break(S, A, S.fighters[SimHorde.seats], 1, 0)
		var t0: int = S.tick
		got.append(_watch(S, [[0, 3, "B", 1.0], [30, 33, "B", 1.0]], 110))
		if v == 1:
			from = DirHorde._tg(A, DirQuickTap.T_LAST) - 1 - t0
		SimCore.dispose(S)
	DirQuickTap.setForce(-1)
	DirPileChase.force = -1
	ok(got[0].size() == 2 and got[0] == got[1] and absi(from - int(got[0][1][0])) <= 1, "a last hit, then B again to fly after it: blows %s, as with the switch off (%s); the next quick B counts from tick %d" % [str(got[0]), str(got[1]), from])


## Whole runs, a pad that only taps B at its mark every 12 ticks, Medium: how far apart two land, and how many it beats.
func _runs() -> void:
	var lv: String = DirAI.level
	DirSwarm.setForce(1)
	var sum: Array = []
	for v in [0, 1]:
		var s := {"lands": 0, "near": 0, "beat": 0, "ticks": 0, "low": 0}
		for p in [7, 4]:
			DirQuickTap.setForce(v)
			var S := SimCore.createSim()
			SimCore.newMatch(S, 21 + p, {"p1": false, "p2": true}, PLAYS.merged({"aiLevel": "medium", "planet": p, "planetSize": "big", "waves": 3}, true))
			var A = S.fighters[0]
			var last: int = -1000
			for t in range(most):
				A.hp = A.maxhp
				A.brink = false
				A.ki = 100.0
				var M = S.fighters[S.horde.mark[0]]
				var open: bool = A.hd.at != 0 and DirHorde.broken(DirHorde._blowBody(S, A))
				var i := SimIntent.new()
				i.mode = 0
				i.sig = t % 12 == 0
				i.sigHeld = t % 12 < 3
				if DirBands.dist(A, M) > 3.0 * BH:
					i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
					i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
				SimCore.step(S, [i, null, null, null, null])
				s.ticks += 1
				for e in S.out.fx:
					if e.type != "cue":
						continue
					if String(e.kind) == "horde_blow" and String(e.text) == "land" and int(e.actor) == 0:
						s.lands += 1
						s.near += 1 if t - last < int(SimHorde.data().quickTap.apartTicks) and not open else 0
						last = t
					elif String(e.kind) == "horde_break":
						s.beat += 1
				S.out.fx.clear()
				S.out.feed.clear()
				if S.horde.over != 0:
					break
			SimCore.dispose(S)
			DirQuickTap.setForce(-1)
		sum.append(s)
		print("  a pad that only taps B, the switch %s: %d ticks, %d blows landed, %d enemies broken open (%.1f a minute), %d at a standing one less than %d ticks after the last" % ["on" if v == 1 else "off", s.ticks, s.lands, s.beat, float(s.beat) * 3600.0 / maxf(1.0, s.ticks), s.near, int(SimHorde.data().quickTap.apartTicks)])
	DirSwarm.setForce(0)
	DirAI.level = lv
	ok(sum[1].lands >= 20 and sum[1].near == 0, "two whole runs: %d of %d blows at a standing enemy came too soon after the last (0)" % [sum[1].near, sum[1].lands])
