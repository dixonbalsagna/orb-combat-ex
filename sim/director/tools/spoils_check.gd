extends SceneTree
## What a pack blow spoils in Pile-On (docs/design/swarm.md section 3; horde.json spoils, off on main):
##   godot --headless --path . --script res://sim/director/tools/spoils_check.gd [-- --only=charges,crowd,flight,letgo,taps,guard,runs,mash] [-- --ticks=2400]
## The staged rows put one pack blow at a time on a player who charges B, the right stick's strike or a beam, or taps, and read the tick of every flash, what was thrown and what it cost. Each
## has its control: the switch off, which has to lose it. Then whole runs at big planets 7, 4, 5 and 9 on Easy, Easy with slower attacks and Medium, off and on, for section 5's two charge rows:
## nothing ended by a small blow, and the second flash within 42 ticks of the press in 9 of 10 charges no big blow landed on.
## Two questions of the Executive Producer's: three small enemies at once slow a charge and never stop it (crowd), and a small blow never shields a player from a big one's in the same few ticks
## (crowd, and flight: a held press flying at its target).
## And the guard against the player's own blows (section 8, the same switch): down while one is on its way, up again by itself, up at once at a fresh press, and no cover for tapping X.
## A held X, the hold that aims the last hit and a grab have their rows where they live: held_check.gd stops, finish_check.gd cut, open_hand_check.gd hit.

const PLAYS: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "juggle": true, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}
const BH: float = 75.0
const B: String = "B"
const STICK: String = "the stick"
const BEAM: String = "a beam"
const X: String = "a tap of X"
const SHOT: String = "a shot"   # RB with Y, charged while it's held
const Y: String = "a tap of Y"
const DRIVER: String = "the Driver"   # RB with B, charged while B is held; RB itself comes up after 3 ticks
const FODDER: int = 1
const BRUISER: int = 2
const SPEEDSTER: int = 3

var fails: int = 0
var checks: int = 0
var only: Array = []
var most: int = 2400   # a run's ticks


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
	print("spoils in this tree's data: %s; charge.shrugsLight %s, landsOnRelease %s" % [str(SimHorde.data().get("spoils", {})), str(SimHorde.data().charge.get("shrugsLight")), str(SimHorde.data().charge.get("landsOnRelease"))])
	SimHorde.data().charge["shrugsLight"] = false   # the control is the rule as it is on main: any blow that lands ends it
	for f in [DirBeamSpace, DirBeamMove, DirBeamAim]:
		f.setForce(1)
	DirBeamMove.setStrikeForce(1)
	DirHorde.setBeamsForce(1)
	DirHorde.setChargeForce(1)
	DirHorde.setHeldForce(1)
	ok(DirBeamSpace.on() and DirBeamMove.on() and DirBeamMove.strikeOn() and DirHorde.beamsOn() and DirHorde.chargeOn() and DirHorde.heldOn(), "the crowd's beams and charges, the plain hold's flashes and the held X are on for this check")
	for r in [["charges", _charges], ["crowd", _crowd], ["flight", _flight], ["letgo", _letgo], ["taps", _taps], ["guard", _guard], ["dodge", _dodge], ["runs", _runs], ["mash", _mash]]:
		if only.is_empty() or only.has(r[0]):
			print("-- " + r[0])
			(r[1] as Callable).call()
	print("SPOILS: %d check(s), %d failed" % [checks, fails])   # (the gate's verdict line)
	quit(1 if fails > 0 or checks < 2 else 0)


# --------------------------------------------------------------------------------------------------------------------------- staging

## Seat 0 in the air, a bruiser 1 bh ahead that never swings and can't be worn down, and the one that hits, 9 bh off; the lanes shut and nobody else to come. bodies 3: another that hits beside it.
func _stage(bodies: int = 2) -> SimState:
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
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	A.state = "free"
	A.rush = null
	A.vx = 0.0
	A.vy = 0.0
	A.stunTicks = 0
	A.hd.at = 0
	A.hd.t = 0
	A.hd.buf = 0
	A.power = 100.0   # (three flashes at the first form)
	for n in range(SimHorde.places):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies:
			SimHorde.fresh(S, k, String(SimHorde.packCfg(BRUISER).fighter), SimWrap.wrap(A.x + (1.0 if n == 0 else 9.0) * BH), A.y)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = BRUISER
			f.hd.worth = 500.0
			f.face = -1.0
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		S.fighters[k].hd.t = S.tick + 1000000   # no place refills
	S.horde.mark[0] = SimHorde.seats
	DirHorde._ts(A, DirHorde.T_ON, 1)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## The pad on tick t of pressing `how` for `hold` ticks, at body M.
func _press(S: SimState, how: String, t: int, hold: int, M) -> SimIntent:
	var A = S.fighters[0]
	var i := SimIntent.new()
	i.mode = 0
	if t < 0 or t > hold or how == "":
		return i
	if how == X:
		i.light = t == 0
		i.lightHeld = t < hold
	elif how == Y or how == SHOT:
		i.heavy = t == 0
		i.heavyHeld = t < hold
		i.mode = 1 if how == SHOT else 0
	elif how == B or how == DRIVER:
		i.sig = t == 0
		i.sigHeld = t < hold
		if how == DRIVER and t <= 3:
			i.mode = 1
			i.stanceMask |= DirStick.RB
	else:
		i.rsStart = t == 0
		i.rsHeld = t < hold
		i.rsRelease = t == hold
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, M.x) >= 0.0 else SimStrikeRead.LEFT
		if how == BEAM:
			i.rsMask = DirStick.RB
			i.stanceMask |= DirStick.RB
			i.rsAim = DirBeamSpace.sectorTo(S, A, M)
	return i


## `how` pressed on tick 0 and held `hold` ticks, and the pack blows `hits` on the player, [tick, kind], each landing inside that tick's step as a real one does. flash: every change of the
## flashes, [tick, flash]; thrown: what landed or was fired, by its flash (-1 nothing); landed and took: the blows on the player and the body they cost; kept: "shrug" said; hand: the blow was
## still to come as the first hit landed. Two hits on one tick are two enemies' blows, landing in the order they're given.
## lb: the tick LB goes down and stays (-1000 never; 20 ticks run before the press); front: a guard that covers only the front (a control); up: the ticks its guard is up after; guarded, blocked:
## the blows it took, as an ordinary guard and as a perfect block; rb: the ticks RB stays down after a shot has gone; land: the tick what was thrown landed or fired. A hit's third and fourth say from where, in bh (0.6 ahead).
func _play(how: String, hold: int, hits: Array, brink: bool = false, lb: int = -1000, front: bool = false, rb: int = 0) -> Dictionary:
	var pair: bool = hits.any(func(h): return hits.filter(func(g): return int(g[0]) == int(h[0])).size() > 1)
	var S := _stage(3 if pair else 2)
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var by: Array = [S.fighters[SimHorde.seats + 1]] + ([S.fighters[SimHorde.seats + 2]] if pair else [])
	var r := {"flash": [], "thrown": -1, "lost": false, "landed": 0, "took": 0.0, "kept": 0, "hand": false, "down": false, "up": [], "said": [], "guarded": 0, "blocked": 0, "land": -1}
	for t in range(-20 if lb > -1000 else 0, hold + 60):
		A.ki = 100.0
		A.hp = A.maxhp
		A.brink = false
		for f in [M] + by:
			f.hd.phase = 5
			f.hd.t = S.tick + 1000000
			f.hd.at = 0
		for N in by:
			N.x = SimWrap.wrap(A.x + 9.0 * BH)
			N.y = A.y
		var nth: int = 0
		for h in hits:
			if t == int(h[0]):
				var N = by[nth]
				nth += 1
				A.brink = brink
				S.horde.mark[S.fighters.find(N)] = 0
				N.hd.kind = int(h[1])
				N.hd.phase = 3
				N.hd.at = S.tick + 1
				N.x = SimWrap.wrap(A.x + A.face * (float(h[2]) if h.size() > 2 else 0.6) * BH)   # in reach, in front unless the row says
				N.y = A.y + (float(h[3]) if h.size() > 3 else 0.0) * BH
				r.hand = r.hand or A.hd.at > S.tick + 1 or DirBeamMove.pending(A)
		var hp0: float = A.hp
		var i: SimIntent = _press(S, how, t, hold, M)
		if lb > -1000 and t >= lb:
			i.guard = not (lb < 0 and t >= 0 and ((how == SHOT and t <= hold + rb) or (how == DRIVER and t <= 3)))   # (RB takes the guard away while it's down, and gives it back with no press: layout.gd)
			i.guardPress = t == lb
			if front and hits.any(func(h): return int(h[0]) == t and h.size() > 2 and float(h[2]) < 0.0):
				i.guard = false
			if how == SHOT and lb >= 0:
				i.mode = 0   # (the newest of the shoulder buttons counts; Y stays down)
			if lb > 0 and lb < hold and (how == STICK or how == BEAM):   # (the right stick's reader, strike_read.gd: LB ends the charge on its own tick and the hold is over; let go already, there's nothing to end)
				i.rsCancel = t == lb
				i.rsHeld = false
				i.rsRelease = false
		var shot: bool = DirInterrupt.gi(A, DirInterrupt.BLAST_LEFT) > 0
		SimCore.step(S, [i, null, null, null, null])
		if shot and DirInterrupt.gi(A, DirInterrupt.BLAST_LEFT) == 0 and not S.out.fx.any(func(e): return e.type == "cue" and String(e.kind) == "blast_cancel"):
			r.thrown = 0
			r.land = t
		if A.act.guardSince >= 0 and A.stance == 1.0:
			r.up.append(t)
		if DirHorde.guardDown(S, A):
			r.said.append(t)
		r.took += maxf(0.0, hp0 - A.hp)
		r.down = r.down or A.hd.phase == 7
		for e in S.out.fx:
			if e.type != "cue" or int(e.actor) != 0:
				continue
			match String(e.kind):
				"stick_stage":
					r.flash.append([t, int(e.text)])
				"horde_pack":
					r.landed += 1 if String(e.text) == "hit" else 0
					r.guarded += 1 if String(e.text) == "guarded" else 0
					r.blocked += 1 if String(e.text) == "blocked" else 0
				"horde_charge":
					r.kept += 1 if String(e.text) == "shrug" else 0
					r.lost = r.lost or String(e.text) == "spoiled"
				"stick_refused":
					r.lost = r.lost or (String(e.text) == "beam" and String(e.source) == "taken")
				"beam_stage", "driver_fire":
					r.thrown = int(e.text)
					r.land = t
				"horde_blow":
					if String(e.text) == "land" and r.thrown < 0:
						r.thrown = maxi(0, int(e.stage))
						r.land = t
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return r


# --------------------------------------------------------------------------------------------------------------------------- the staged rows

## The three charges, held past their third flash. Flash ticks are read against the same charge with nobody hitting: f1, f2 and f3, 12, 28 and 46 ticks in.
func _charges() -> void:
	for how in [B, STICK, BEAM]:
		DirHorde.setSpoilsForce(1)
		var free: Dictionary = _play(how, 80, [])
		var f: Array = free.flash.map(func(q): return int(q[0]))
		var good: bool = f.size() == 3 and f[1] - f[0] == 16 and f[2] - f[0] == 34 and free.thrown == 3 and free.landed == 0
		ok(good, "%s, nobody hits: the flashes at %s, thrown at %d (3)" % [how, str(free.flash), free.thrown])
		if not good:
			continue
		var f1: int = f[0]
		var f2: int = f[1]
		var f3: int = f[2]
		var row: Array = [   # what, the hits, the flashes the page's words give, worked out by hand
			["a fodder's, 6 ticks before the first flash", [[f1 - 6, FODDER]], [[f1 + 6, 1], [f2 + 6, 2], [f3 + 6, 3]]],
			["a fodder's on the press's third tick: no further back than the press", [[f1 - 9, FODDER]], [[f1 + 3, 1], [f2 + 3, 2], [f3 + 3, 3]]],
			["a fodder's 8 ticks after the first flash", [[f1 + 8, FODDER]], [[f1, 1], [f2 + 6, 2], [f3 + 6, 3]]],
			["a speedster's there", [[f1 + 8, SPEEDSTER]], [[f1, 1], [f2 + 6, 2], [f3 + 6, 3]]],
			["a fodder's 2 ticks after a flash: no further back than the flash", [[f1 + 2, FODDER]], [[f1, 1], [f2 + 2, 2], [f3 + 2, 3]]],
			["two, 6 ticks apart: one sets it back", [[f1 + 7, FODDER], [f1 + 13, FODDER]], [[f1, 1], [f2 + 6, 2], [f3 + 6, 3]]],
			["two, 12 ticks apart: both do", [[f1 + 7, FODDER], [f1 + 19, FODDER]], [[f1, 1], [f2 + 12, 2], [f3 + 12, 3]]],
			["a fodder's with the third flash in hand", [[f3 + 3, FODDER]], [[f1, 1], [f2, 2], [f3, 3]]]]
		for w in row:
			DirHorde.setSpoilsForce(0)
			var off: Dictionary = _play(how, 80, w[1])
			DirHorde.setSpoilsForce(1)
			var on: Dictionary = _play(how, 80, w[1])
			var n: int = (w[1] as Array).size()
			ok(on.flash == w[2] and on.thrown == 3 and not on.lost and on.landed == n and on.kept == n,
				"%s, %s: it goes on, the flashes at %s (%s), thrown at %d (3), \"shrug\" said %d (%d)" % [how, w[0], str(on.flash), str(w[2]), on.thrown, on.kept, n])
			ok(on.took > 0.0 and absf(on.took - off.took) < 0.001 and off.landed == n, "... and hurts as ever: %.2f of the body, %.2f with the switch off" % [on.took, off.took])
			ok(off.lost and off.thrown == -1, "... the control, the switch off: the charge is lost (%s), nothing thrown (%d)" % [str(off.lost), off.thrown])
		for w in [["8 ticks after the first flash", f1 + 8], ["a tick before the second", f2 - 1]]:
			for v in [0, 1]:
				DirHorde.setSpoilsForce(v)
				var big: Dictionary = _play(how, 80, [[w[1], BRUISER]])
				ok(big.landed == 1 and big.lost and big.thrown == -1, "%s, a bruiser's %s, the switch %s: lost (%s), nothing thrown (%d)" % [how, w[0], "on" if v == 1 else "off", str(big.lost), big.thrown])
		for w in [["as the second flash shows", f2, [[f1, 1], [f2, 2], [f2, 1], [f2 + 16, 2], [f2 + 34, 3]]], ["2 ticks after the third", f3 + 2, [[f1, 1], [f2, 2], [f3, 3], [f3 + 2, 2], [f3 + 20, 3]]]]:
			DirHorde.setSpoilsForce(0)
			var bigOff: Dictionary = _play(how, 80, [[w[1], BRUISER]])
			DirHorde.setSpoilsForce(1)
			var bigOn: Dictionary = _play(how, 80, [[w[1], BRUISER]])
			ok(bigOn.flash == w[2] and not bigOn.lost and bigOn.landed == 1 and bigOn.thrown == 3, "%s, a bruiser's %s: it drops one flash and goes on, %s (%s), thrown at %d (3)" % [how, w[0], str(bigOn.flash), str(w[2]), bigOn.thrown])
			ok(bigOff.lost and bigOff.thrown == -1, "... the control, the switch off: lost (%s), nothing thrown (%d)" % [str(bigOff.lost), bigOff.thrown])
		DirHorde.setSpoilsForce(1)
		DirHorde.setGraceForce(0)
		var fell: Dictionary = _play(how, 80, [[f2 + 4, FODDER]], true)
		DirHorde.setGraceForce(-1)
		ok(fell.down and fell.thrown == -1, "%s, a small blow that puts the player down: down (%s), nothing thrown (%d)" % [how, str(fell.down), fell.thrown])
	DirHorde.setSpoilsForce(-1)


## Three small enemies at once, each swinging every 12 ticks, so one lands every 4; and the worst any number of them can do. A charge goes back at most 6 ticks in 12, so it always climbs: with no
## hits its flashes come 12, 28 and 46 ticks in, at worst 18, 46 and 76. Then a small blow with a big one: on the same tick, in either order, and 3 ticks before it. Never better than the big one alone.
func _crowd() -> void:
	var spoils: Dictionary = SimHorde.data().spoils
	var every: int = int(spoils.everyTicks)
	for how in [B, STICK, BEAM]:
		DirHorde.setSpoilsForce(1)
		var free: Dictionary = _play(how, 110, [])
		var f: Array = free.flash.map(func(q): return int(q[0]))
		ok(f.size() == 3 and f[1] - f[0] == 16 and f[2] - f[0] == 34 and free.thrown == 3, "%s held 110 ticks, nobody hits: the flashes at %s, thrown at %d (3)" % [how, str(free.flash), free.thrown])
		if f.size() != 3:
			continue
		var f1: int = f[0]
		var f2: int = f[1]
		var three: Array = []
		for n in range(26):
			three.append([f1 - 9 + 4 * n, [FODDER, SPEEDSTER, FODDER][n % 3]])   # (from the charge's third tick)
		var on: Dictionary = _play(how, 110, three)
		var want: Array = [[f1 + 3, 1], [f1 + 25, 2], [f1 + 51, 3]]
		ok(on.flash == want and on.thrown == 3 and not on.lost and on.landed == 26, "%s, three small enemies at once, a blow every 4 ticks: every flash still comes, later: %s (%s), thrown at %d (3), blows landed %d (26)" % [how, str(on.flash), str(want), on.thrown, on.landed])
		DirHorde.setSpoilsForce(0)
		var off: Dictionary = _play(how, 110, three)
		ok(off.lost and off.flash.is_empty(), "... the control, the switch off: lost (%s), no flash (%s)" % [str(off.lost), str(off.flash)])
		DirHorde.setSpoilsForce(1)
		spoils["everyTicks"] = 1
		var often: Dictionary = _play(how, 110, three)
		spoils["everyTicks"] = every
		ok(often.flash.is_empty() and often.landed == 26, "... the control, every blow setting it back (everyTicks 1): it never flashes (%s)" % str(often.flash))
		var worst: Dictionary = _play(how, 110, [11, 27, 39, 57, 69].map(func(q): return [f1 - 12 + q, FODDER]))
		want = [[f1 + 6, 1], [f1 + 34, 2], [f1 + 64, 3]]
		ok(worst.flash == want and worst.thrown == 3, "... and small blows as badly timed as they can be: %s (%s)" % [str(worst.flash), str(want)])
		for w in [["8 ticks after the first flash", f1 + 8], ["as the second flash shows", f2]]:
			var alone: Dictionary = _play(how, 80, [[w[1], BRUISER]])
			for v in [["a small one first on the same tick", [[w[1], FODDER], [w[1], BRUISER]]], ["a small one just after it on the same tick", [[w[1], BRUISER], [w[1], FODDER]]]]:
				var both: Dictionary = _play(how, 80, v[1])
				ok(both.flash == alone.flash and both.lost == alone.lost and both.thrown == alone.thrown and both.landed == 2 and both.took > alone.took,
					"%s, a bruiser's blow %s, %s: as the bruiser's alone: %s (%s), lost %s (%s), thrown at %d (%d), and both hurt (%.2f, over %.2f)" % [how, w[0], v[0], str(both.flash), str(alone.flash), str(both.lost), str(alone.lost), both.thrown, alone.thrown, both.took, alone.took])
			ok(alone.lost == (int(w[1]) == int(f1) + 8), "... alone it %s (lost %s)" % ["ends the charge" if int(w[1]) == int(f1) + 8 else "costs one flash", str(alone.lost)])
		var near: Dictionary = _play(how, 80, [[f2 - 2, FODDER], [f2 + 1, BRUISER]])
		ok(near.lost and near.thrown == -1, "%s, a small blow 3 ticks before a bruiser's that would have cost one flash: the charge is short of that flash now, and lost (%s)" % [how, str(near.lost)])
	DirHorde.setSpoilsForce(-1)


## A held X whose target is 28 bh off (the kept target's hold, interrupts.json target.hold; off on main): it flies there after hold.ticks. A small blow lets it go on, a big one ends it, and the two on
## one tick end it too, in either order: before it has taken off, and on its way. (The hit mark is the time of the last hit, so two on a tick leave one mark: before the take-off nothing else tells.)
func _flight() -> void:
	var t: Dictionary = DirInterrupt.data().target
	var was: Array = [t.enabled, t.hold.enabled]
	t.enabled = true
	t.hold.enabled = true
	DirHorde.setHeldForce(0)   # (near or far, a held X is this hold's)
	var n: int = int(t.hold.ticks)
	var none: Array = _fly([], 4, n + 10)
	ok(not none[0] and none[2], "a held X, its target 28 bh off, nobody hits: not flying at tick 4 (%s), flying at tick %d (%s)" % [str(none[0]), n + 10, str(none[2])])
	for w in [["a small one", [FODDER], true], ["a bruiser's", [BRUISER], false], ["a small one, then a bruiser's on the same tick", [FODDER, BRUISER], false], ["a bruiser's, then a small one on the same tick", [BRUISER, FODDER], false]]:
		for at in [4, n + 4]:
			for v in [1, 0]:
				DirHorde.setSpoilsForce(v)
				var got: Array = _fly(w[1], at, n + 10)
				var on: bool = bool(w[2]) and v == 1
				ok(got[0] == (at > n) and got[1] == (w[1] as Array).size() and got[2] == on, "... hit by %s %s, the switch %s: blows landed %d, flying at tick %d %s (%s)" % [w[0], "on its way" if at > n else "before it takes off", "on" if v == 1 else "off", got[1], n + 10, str(got[2]), str(on)])
	DirHorde.setHeldForce(1)
	DirHorde.setSpoilsForce(-1)
	t.enabled = was[0]
	t.hold.enabled = was[1]


## The blows of `kinds` on tick `at` of a held X, read on tick `to`: [flying as they come, blows landed, flying at the end].
func _fly(kinds: Array, at: int, to: int) -> Array:
	var S := _stage(3)
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var out: Array = [false, 0, false]
	M.x = SimWrap.wrap(A.x + 28.0 * BH)
	for t in range(to):
		A.hp = A.maxhp
		A.brink = false
		M.hd.phase = 5
		M.hd.t = S.tick + 1000000
		M.hd.at = 0
		for n in range(2):
			var N = S.fighters[SimHorde.seats + 1 + n]
			N.hd.phase = 5
			N.hd.t = S.tick + 1000000
			N.hd.at = 0
			N.x = SimWrap.wrap(A.x - 12.0 * BH)   # (behind and far: the press never takes it for its target)
			N.y = A.y
			if t == at and n < kinds.size():
				S.horde.mark[S.fighters.find(N)] = 0
				N.hd.kind = int(kinds[n])
				N.hd.phase = 3
				N.hd.at = S.tick + 1
				N.x = SimWrap.wrap(A.x + A.face * 0.6 * BH)
		if t == at:
			out[0] = DirHorde._tg(A, DirHorde.T_GO) == 1
		var i := SimIntent.new()
		i.mode = 0
		i.light = t == 0
		i.lightHeld = true
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			out[1] += 1 if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_pack" and String(e.text) == "hit" else 0
		S.out.fx.clear()
		S.out.feed.clear()
	out[2] = DirHorde._tg(A, DirHorde.T_GO) == 1
	SimCore.dispose(S)
	return out


## Let go at the first flash and at the second, and hit 2 ticks later, before it lands or fires.
func _letgo() -> void:
	for how in [B, STICK, BEAM]:
		for flash in [1, 2]:
			var hold: int = 20 if flash == 1 else 36
			var got: Array = []
			for w in [[0, FODDER], [1, FODDER], [0, BRUISER], [1, BRUISER]]:
				DirHorde.setSpoilsForce(w[0])
				got.append(_play(how, hold, [[hold + 2, w[1]]]))
			ok(got.all(func(q): return q.hand and q.landed == 1), "%s let go at flash %d: each blow lands before it does (%s)" % [how, flash, str(got.map(func(q): return [q.hand, q.landed]))])
			ok(got[1].thrown == flash and got[0].thrown == -1, "... a small one: it goes on, thrown at %d (%d); the switch off, nothing (%d)" % [got[1].thrown, flash, got[0].thrown])
			ok(got[3].thrown == (2 if flash == 2 else -1) and got[2].thrown == -1, "... a bruiser's: %s, thrown at %d; the switch off, nothing (%d)" % ["it goes on" if flash == 2 else "it ends", got[3].thrown, got[2].thrown])
	DirHorde.setSpoilsForce(-1)


## A tap, hit before it lands: both blows land.
func _taps() -> void:
	for how in [X, Y, B]:
		var got: Array = []
		for w in [[0, FODDER], [1, FODDER], [1, SPEEDSTER], [1, BRUISER]]:
			DirHorde.setSpoilsForce(w[0])
			got.append(_play(how, 2, [[1 if how == X else 3, w[1]]]))   # (an X lands 2 ticks after its press; a tapped B is let go on tick 2)
		ok(got.all(func(q): return q.hand and q.landed == 1), "%s%s: each blow on the player lands before it does (%s)" % [how, " tapped" if how == B else "", str(got.map(func(q): return [q.hand, q.landed]))])
		ok(got[1].thrown == 0 and got[2].thrown == 0 and got[0].thrown == -1 and got[3].thrown == -1, "... a fodder's and a speedster's: both blows land (%d, %d); the control, the switch off: it's lost (%d); a bruiser's ends it (%d)" % [got[1].thrown, got[2].thrown, got[0].thrown, got[3].thrown])
	DirHorde.setSpoilsForce(-1)


## LB down all along, and a blow or a charge of the player's own; LB pressed in the middle of one; and LB alone against every kind of blow from every side.
func _guard() -> void:
	var back: int = int(SimHorde.data().spoils.guardBackTicks)
	var blast: bool = bool(DirBlast.data().get("enabled", false))
	DirBlast.data()["enabled"] = true
	DirDriver.setForce(1)
	for w in [[X, 3, 1], [Y, 3, 4], [B, 2, 10], [B, 36, 20], [STICK, 36, 20], [BEAM, 36, 20], [SHOT, 12, 0], [DRIVER, 36, 0]]:   # the press, its ticks, and a fodder's blow in the middle of it (a shot and the Driver: none)
		var shot: bool = w[0] in [SHOT, DRIVER]
		var what: String = "%s%s" % [w[0], "" if w[0] in [X, Y, SHOT] else (" tapped" if int(w[1]) < 12 else " held to its second flash")]
		var mid: Array = [] if shot else [[w[2], FODDER]]
		DirHorde.setSpoilsForce(0)
		var off: Dictionary = _play(w[0], w[1], mid, false, -15)
		DirHorde.setSpoilsForce(1)
		var on: Dictionary = _play(w[0], w[1], mid, false, -15)
		var ups: Array = on.up.filter(func(t): return t >= 0)
		var again: int = int(ups[0]) if not ups.is_empty() else -1
		var due: int = int(on.land) + back + (0 if shot else 1)   # (a shot leaves before the horde's tick, a blow lands inside it)
		ok(on.land >= 0 and on.up.has(-1) and (again == due or (w[0] == BEAM and again >= due)) and on.landed == mid.size() and on.guarded == 0,
			"%s with LB down: the guard is down from the press and up again at tick %d (%s%d: it landed or fired at %d)%s" % [what, again, "a beam pours first, so not before " if w[0] == BEAM else "", due, on.land, "" if mid.is_empty() else ", and a blow in between is a whole one (landed %d, guarded %d)" % [on.landed, on.guarded]])
		ok(on.said == range(0, again) and off.said.is_empty(), "... and guardDown says so on those ticks and no other (%d to %d); the switch off, never (%d)" % [on.said[0] if not on.said.is_empty() else -1, on.said[-1] if not on.said.is_empty() else -1, off.said.size()])
		if shot:
			ok(off.up.has(int(w[1]) + 1 if w[0] == SHOT else 4), "... the control, the switch off: it's up as RB comes up (%s)" % str(off.up.filter(func(t): return t >= 0).slice(0, 1)))
		else:
			ok(off.guarded == 1 and off.landed == 0 and off.up.has(int(w[2])), "... the control, the switch off: the guard stays up through it and takes the blow (landed %d, guarded %d)" % [off.landed, off.guarded])
		if again < 0 or again + 1 >= int(w[1]) + 60:
			ok(false, "... the guard comes back inside the row's %d ticks" % (int(w[1]) + 60))
			continue
		var late: Dictionary = _play(w[0], w[1], [[again + 1, FODDER]], false, -15)
		ok(late.guarded == 1 and late.blocked == 0 and late.landed == 0, "... and up again it's an ordinary guard, not a perfect block (guarded %d, blocked %d, landed %d)" % [late.guarded, late.blocked, late.landed])
	for v in [1, 0]:
		DirHorde.setSpoilsForce(v)
		var kept: Dictionary = _play(SHOT, 12, [[34, FODDER]], false, -15, false, 20)   # (RB up on tick 33, 8 past the guard's own return)
		ok(kept.up.has(33) and not kept.up.has(32) and kept.guarded == v and kept.blocked == 1 - v and kept.landed == 0, "a shot, and RB kept down 20 ticks after it, LB held all along, the switch %s: the guard RB gives back takes the next blow as %s (guarded %d, blocked %d)" % ["on" if v == 1 else "off", "an ordinary one" if v == 1 else "a fresh one, perfectly (the control)", kept.guarded, kept.blocked])
	# LB pressed in the middle of one. alone: whether the game without the rule throws it all the same (a tap that steps in is dropped by a guard press today, and so is a beam still held)
	for w in [[Y, 3, 5, false], [B, 2, 10, false], [B, 60, 20, true], [STICK, 60, 20, false], [DRIVER, 60, 20, false], [BEAM, 60, 20, false], [BEAM, 60, 40, false], [BEAM, 36, 38, true], [SHOT, 30, 12, true]]:
		DirHorde.setSpoilsForce(0)
		var off: Dictionary = _play(w[0], w[1], [], false, w[2])
		DirHorde.setSpoilsForce(1)
		var on: Dictionary = _play(w[0], w[1], [[int(w[2]) + 12, FODDER]], false, w[2])   # (past the perfect block's window, so the blow is taken and nobody falls)
		ok(on.thrown == -1 and on.up.has(int(w[2])) and on.up.size() == int(w[1]) + 60 - int(w[2]) and on.landed == 0 and on.guarded == 1,
			"LB pressed %d ticks into %s (%d held): nothing thrown (%d), the guard up on that tick and from then on (%d ticks of %d), the next blow taken on it (landed %d, guarded %d)" % [w[2], w[0], w[1], on.thrown, on.up.size(), int(w[1]) + 60 - int(w[2]), on.landed, on.guarded])
		ok((off.thrown >= 0) == w[3], "... the switch off: %s (thrown at %d)" % ["the control, it's thrown all the same" if w[3] else "dropped as well, by the game's own rule", off.thrown])
	DirHorde.setSpoilsForce(1)
	var pours: Dictionary = _play(BEAM, 36, [], false, 50)
	ok(pours.land >= 0 and pours.land < 50 and not pours.up.has(50) and not pours.up.has(51), "LB pressed while a beam pours (fired at %d): it goes on, and the guard isn't up on that tick or the next (%s)" % [pours.land, str(pours.up.slice(0, 2))])
	DirBlast.data()["enabled"] = blast
	DirDriver.setForce(-1)
	var rear: bool = bool(SimHorde.data().play.rear.enabled)
	SimHorde.data().play.rear["enabled"] = false   # (an unwarned blow from behind misses by rule, guard or none: here it has to come)
	for kind in [FODDER, BRUISER, SPEEDSTER]:
		for v in [0, 1]:
			DirHorde.setSpoilsForce(v)
			var took: Array = [0, 0, 0]
			for arm in range(3):   # LB held; no guard; a guard that covers only the front
				for from in [[0.6, 0.0], [-0.6, 0.0], [0.0, 0.6], [0.0, -0.6]]:
					var r: Dictionary = _play("", 0, [[10, kind, from[0], from[1]], [18, kind, from[0], from[1]]], false, -1000 if arm == 1 else -15, arm == 2)
					took[arm] += int(r.guarded) if arm == 0 else int(r.landed)
			ok(took == [8, 8, 2], "a %s's blows, two 8 ticks apart, from ahead, behind, above and below, the switch %s: LB held takes %d of 8; the controls: no guard, %d of 8 land (8), a guard that covers only the front, %d (2)" % [SimHorde.KINDS[kind], "on" if v == 1 else "off", took[0], took[1], took[2]])
	SimHorde.data().play.rear["enabled"] = rear
	DirHorde.setSpoilsForce(-1)


## LT tapped on the ticks `taps` and fodder blows on the player at `hits`, [tick, bh ahead, bh above], from two bodies in turn; `how` pressed on tick `at` and held `hold` ticks; grab: the tick
## a grab's reach is put on them. landed and beaten: the ticks of the blows that hit and of those the dodge took; clean: the most hd.dgOk was; size: how many of the seat's slots there are at the end.
func _dodges(taps: Array, hits: Array, how: String = "", at: int = 0, hold: int = 3, grab: int = -1000) -> Dictionary:
	var S := _stage(3)
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	var by: Array = [S.fighters[SimHorde.seats + 1], S.fighters[SimHorde.seats + 2]]
	var r := {"landed": [], "beaten": [], "clean": 0, "size": 0}
	for t in range(int(hits[-1][0]) + 2):
		A.ki = 100.0
		A.hp = A.maxhp
		A.brink = false
		for f in [M] + by:
			f.hd.phase = 5
			f.hd.t = S.tick + 1000000
			f.hd.at = 0
		for N in by:
			N.x = SimWrap.wrap(A.x + 9.0 * BH)
			N.y = A.y
		for n in range(hits.size()):
			if t == int(hits[n][0]):
				var N = by[n % 2]
				S.horde.mark[S.fighters.find(N)] = 0
				N.hd.kind = FODDER
				N.hd.phase = 3
				N.hd.at = S.tick + 1
				N.x = SimWrap.wrap(A.x + A.face * float(hits[n][1]) * BH)
				N.y = A.y + float(hits[n][2]) * BH
		if t == grab:
			DirOpenHand._s(A, DirOpenHand.G_TO, SimHorde.seats + 1)   # (M, 1 bh ahead)
			DirOpenHand._s(A, DirOpenHand.G_AT, S.tick + 2)
		var i: SimIntent = _press(S, how, t - at, hold, M)
		i.dodge = taps.has(t)
		SimCore.step(S, [i, null, null, null, null])
		r.clean = maxi(r.clean, int(A.hd.dgOk))
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_pack" and String(e.text) in ["hit", "dodged"]:
				(r.landed if String(e.text) == "hit" else r.beaten).append(t)
		S.out.fx.clear()
		S.out.feed.clear()
	r.size = A.act.dirI.size() - DirHorde._tb()
	SimCore.dispose(S)
	return r


## One dodge beats one attack (docs/design/swarm.md section 8). The blows come from both sides and from above, so the rule that an unwarned blow from behind misses is off here.
func _dodge() -> void:
	var cover: int = int(SimHorde.data().spoils.dodgeCoverTicks)
	var rear: bool = bool(SimHorde.data().play.rear.enabled)
	SimHorde.data().play.rear["enabled"] = false
	var blast: bool = bool(DirBlast.data().get("enabled", false))
	DirBlast.data()["enabled"] = true
	DirDriver.setForce(1)
	ok(cover == 24 and SimAct.dodgeWindow == 12 and int(SimHorde.data().play.dodgeAgainTicks) == 30, "the numbers these rows are written for: a cover of 24 ticks (%d), a dodge of 12 (%d), 30 between two clean ones (%d)" % [cover, SimAct.dodgeWindow, int(SimHorde.data().play.dodgeAgainTicks)])
	for w in [["a pincer", [[20, 0.6, 0.0], [28, -0.6, 0.0]], 8], ["a rush", [[20, 0.6, 0.0], [28, -0.6, 0.0], [36, 0.0, 0.6]], 12]]:
		var bad: Array = []
		var through: int = 0
		for d in range(12):
			DirHorde.setSpoilsForce(1)
			var on: Dictionary = _dodges([20 - d], w[1])
			if not on.landed.is_empty() or on.beaten.size() != w[1].size():
				bad.append([d, on.landed, on.beaten])
			DirHorde.setSpoilsForce(0)
			through += 1 if _dodges([20 - d], w[1]).landed.has(int(w[1][-1][0])) else 0
		ok(bad.is_empty(), "%s, 8 ticks between its blows: one tap of LT on each of the 12 ticks up to the first beats all of it (not: %s)" % [w[0], str(bad)])
		ok(through == int(w[2]), "... the control, the switch off: the last blow lands from %d of the 12 (%d)" % [through, int(w[2])])
	DirHorde.setSpoilsForce(0)
	var plain: Dictionary = _dodges([15, 40], [[20, 0.6, 0.0], [50, 0.6, 0.0]])
	ok(plain.landed == [50] and plain.clean == 1 and plain.size <= DirHorde.T_GB, "the switch off: a second tap 25 ticks after the first isn't clean (landed %s), and nothing of the rule is written (dgOk %d, %d slots)" % [str(plain.landed), plain.clean, plain.size])
	DirHorde.setSpoilsForce(1)
	var edge: Dictionary = _dodges([15], [[20, 0.6, 0.0], [44, 0.6, 0.0]])
	var past: Dictionary = _dodges([15], [[20, 0.6, 0.0], [45, 0.6, 0.0]])
	ok(edge.landed.is_empty() and edge.beaten == [20, 44] and past.landed == [45], "a blow 24 ticks after the one it beat is beaten (landed %s), one 25 after lands (%s)" % [str(edge.landed), str(past.landed)])
	var chain: Dictionary = _dodges([15], [[20, 0.6, 0.0], [40, 0.6, 0.0], [46, 0.6, 0.0]])
	ok(chain.beaten == [20, 40] and chain.landed == [46], "a blow the cover beats doesn't make it longer: beaten %s, landed %s" % [str(chain.beaten), str(chain.landed)])
	var next: Dictionary = _dodges([15, 40], [[20, 0.6, 0.0], [50, 0.6, 0.0], [70, 0.6, 0.0], [75, 0.6, 0.0]])
	ok(next.beaten == [20, 50, 70] and next.landed == [75], "after a dodge that beat a blow, a tap 25 ticks later is clean at once, with a cover of its own: beaten %s, landed %s" % [str(next.beaten), str(next.landed)])
	var idle: Dictionary = _dodges([0, 25], [[30, 0.6, 0.0]])
	ok(idle.landed == [30], "a tap 25 ticks after one that beat nothing isn't clean, as ever (landed %s)" % str(idle.landed))
	var two: Array = [[20, 0.6, 0.0], [40, 0.6, 0.0]]
	var bare: Dictionary = _dodges([15], two)
	ok(bare.beaten == [20, 40], "the next rows' control, nothing pressed: both blows are beaten (%s)" % str(bare.beaten))
	for w in [[X, 24, 3], [X, 40, 3], [Y, 24, 3], [B, 24, 2], [B, 24, 30], [STICK, 24, 30], [BEAM, 24, 30], [SHOT, 24, 3], [DRIVER, 24, 30], ["a grab", 36, 0]]:
		var r: Dictionary = _dodges([15], two, "" if w[0] == "a grab" else w[0], w[1], w[2], int(w[1]) if w[0] == "a grab" else -1000)
		ok(r.beaten == [20] and r.landed == [40], "%s on tick %d, held %d: the cover ends, and the blow on tick 40 lands (beaten %s, landed %s)" % [w[0], w[1], w[2], str(r.beaten), str(r.landed)])
	var mid: Dictionary = _dodges([22], [[28, 0.6, 0.0], [36, 0.6, 0.0]], B, 20, 30)
	ok(mid.beaten == [28] and mid.landed == [36], "a tap during a charge beats what its own 12 ticks beat and gives no cover (beaten %s, landed %s)" % [str(mid.beaten), str(mid.landed)])
	DirBlast.data()["enabled"] = blast
	DirDriver.setForce(-1)
	SimHorde.data().play.rear["enabled"] = rear
	DirHorde.setSpoilsForce(-1)


# --------------------------------------------------------------------------------------------------------------------------- whole runs

## A pad that flies at its target and presses in turn: a beam's charge, B's, the stick's, a held X, and a tap of each button.
const TURNS: Array = [[BEAM, 62], [X, 3], [B, 50], [Y, 3], [STICK, 50], [X, 45], [B, 3]]

func _run(extra: Dictionary, planet: int) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21 + planet, {"p1": false, "p2": true}, PLAYS.merged(extra, true).merged({"planet": planet, "planetSize": "big", "waves": 3}, true))
	var r := {"small": 0, "big": 0, "onCharge": 0, "charge": 0, "tap": 0, "x": 0, "asked": 0, "flash": 0, "ticks": 0, "slow": []}
	var A = S.fighters[0]
	var turn: int = 0
	var t0: int = 0
	var began: int = -1   # the tick the charge in hand was pressed
	var hitBig: bool = false
	var got: int = -1   # ticks from the press to its second flash
	for t in range(most):
		A.hp = A.maxhp
		A.brink = false
		A.ki = 100.0
		var M = S.fighters[S.horde.mark[0]]
		if t - t0 > int(TURNS[turn % TURNS.size()][1]) + 14:
			turn += 1
			t0 = t
		var w: Array = TURNS[turn % TURNS.size()]
		var i: SimIntent = _press(S, w[0], t - t0, int(w[1]), M)
		if DirBands.dist(A, M) > DirHorde.lungeReach(S) * 0.7:
			i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
			i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
		var held: bool = i.sigHeld or i.rsHeld
		var ch: bool = DirHorde._tg(A, DirHorde.T_CH) != 0 or (DirStick.beamHeld(A) and not DirBeamMove.pending(A))
		var at: int = A.hd.at if A.hd.at > S.tick + 1 else 0
		SimCore.step(S, [i, null, null, null, null])
		r.ticks += 1
		var small: int = 0
		var big: int = 0
		var own: bool = false   # a blow of the player's own landed, missed or was called off on this tick
		var next: bool = false   # ... or another was thrown
		var ended: bool = false   # a held X's flurry said a hit ended it
		for e in S.out.fx:
			if e.type != "cue" or int(e.actor) != 0:
				continue
			if String(e.kind) == "horde_pack" and String(e.text) == "hit":
				for f in S.fighters:
					if f.hd != null and String(f.keys) == String(e.source):
						big += 1 if f.hd.kind == BRUISER else 0
						small += 0 if f.hd.kind == BRUISER else 1
			elif String(e.kind) == "horde_blow" and String(e.text) in ["land", "whiff", "off"]:
				own = true
			elif String(e.kind) == "horde_blow" and String(e.text) == "start":
				next = true
			elif String(e.kind) == "burst" and String(e.text) == "end" and String(e.cause) == "hit":
				ended = true
		r.small += small
		r.big += big
		var now: bool = DirHorde._tg(A, DirHorde.T_CH) != 0 or DirStick.beamHeld(A)
		if ch and small > 0:
			r.onCharge += 1
		if small > 0 and big == 0:
			r.charge += 1 if ch and held and not now else 0
			r.tap += 1 if at != 0 and (A.hd.at == 0 or next) and not own else 0   # (a lunge still on its way may be due later than it was)
			r.x += 1 if ended else 0
		# the second flash: every charge held 42 ticks or more, or ended by a small blow, that no big one landed on
		if began < 0 and now and not ch:
			began = t
			hitBig = false
			got = -1
		if began >= 0:
			hitBig = hitBig or big > 0
			if got < 0 and DirBeamMove.stage(A) >= 2:
				got = t - began
			var by: bool = small > 0 and held and not now   # ended by the small blow
			if not now or not held:
				if not hitBig and (by or t - began >= 42):
					r.asked += 1
					r.flash += 1 if got >= 0 and got <= 42 else 0
					if got > 42 or (got < 0 and not by):
						r.slow.append(got)
				began = -1
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0:
			break
	SimCore.dispose(S)
	return r


func _runs() -> void:
	var lv: String = DirAI.level
	for st in [["Easy", {"aiLevel": "easy"}], ["Easy, slower attacks", {"aiLevel": "easy", "pace": "slower"}], ["Medium", {"aiLevel": "medium"}]]:
		var sum: Array = []
		for v in [0, 1]:
			DirHorde.setSpoilsForce(v)
			var s := {}
			for p in [7, 4, 5, 9]:
				var r: Dictionary = _run(st[1], p)
				print("  %s, big %d, the switch %s: %d ticks; blows landed %d small, %d big, %d small on a charge; ended by a small one: %d charges, %d taps or blows let go, %d held X; the second flash in 42 ticks %d of %d %s" % [
					st[0], p, "on" if v == 1 else "off", r.ticks, r.small, r.big, r.onCharge, r.charge, r.tap, r.x, r.flash, r.asked, str(r.slow)])
				for k in r:
					if k != "slow":
						s[k] = int(s.get(k, 0)) + int(r[k])
			sum.append(s)
		var off: Dictionary = sum[0]
		var on: Dictionary = sum[1]
		ok(off.charge > 0, "%s, the control, the switch off: small blows ended %d charges (some), %d taps or blows let go, %d held X" % [st[0], off.charge, off.tap, off.x])
		ok(on.charge + on.tap + on.x == 0 and on.onCharge >= 5, "%s: small blows ended %d charges, %d taps or blows let go, %d held X (0), with %d landed on a charge (5 at least)" % [st[0], on.charge, on.tap, on.x, on.onCharge])
		ok(on.asked >= 20 and on.flash * 10 >= on.asked * 9, "%s: the second flash within 42 ticks of the press in %d of %d charges no big blow landed on (9 in 10; 20 charges at least); the switch off %d of %d" % [st[0], on.flash, on.asked, off.flash, off.asked])
	DirHorde.setSpoilsForce(-1)
	DirAI.level = lv


## The body a pad loses that flies at its target and taps X every 8 ticks, LB down all along or not at all; it's refilled each tick, so nothing ends the run.
func _mashed(extra: Dictionary, planet: int, lb: bool) -> float:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21 + planet, {"p1": false, "p2": true}, PLAYS.merged(extra, true).merged({"planet": planet, "planetSize": "big", "waves": 3}, true))
	var A = S.fighters[0]
	var lost: float = 0.0
	for t in range(most):
		A.hp = A.maxhp
		A.brink = false
		var M = S.fighters[S.horde.mark[0]]
		var i := SimIntent.new()
		i.mode = 0
		i.light = t % 8 == 0
		i.lightHeld = t % 8 < 3
		i.guard = lb
		i.guardPress = lb and t == 0
		if DirBands.dist(A, M) > DirHorde.lungeReach(S) * 0.7:
			i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
			i.my = clampf((M.y - A.y) / 400.0, -1.0, 1.0)
		SimCore.step(S, [i, null, null, null, null])
		lost += maxf(0.0, A.maxhp - A.hp) / A.maxhp
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0:
			break
	SimCore.dispose(S)
	return lost * 100.0


## Section 8's bar for the pad that taps X behind a held guard: it loses at least 8 in 10 of what it loses without one. Also read with the guard back the tick after each blow: that alone isn't enough.
func _mash() -> void:
	var lv: String = DirAI.level
	var files: Array = [SimHorde._d.spoils, SimHorde._pacedData("slower").spoils]   # (a pace plays from its own copy of the file)
	var back: int = int(files[0].guardBackTicks)
	for st in [["Easy, slower attacks", {"aiLevel": "easy", "pace": "slower"}], ["Medium", {"aiLevel": "medium"}]]:
		var got: Array = []
		for w in [[1, false, back], [0, true, back], [1, true, 0], [1, true, back]]:
			DirHorde.setSpoilsForce(w[0])
			for f in files:
				f["guardBackTicks"] = w[2]
			var sum: float = 0.0
			for p in [7, 4, 5, 9]:
				sum += _mashed(st[1], p, w[1])
			got.append(sum)
		for f in files:
			f["guardBackTicks"] = back
		print("  %s, X every 8 ticks, body lost over four planets in 100ths: no guard %.1f; LB held, the switch off %.1f, on with the guard back at once %.1f, on %.1f" % [st[0], got[0], got[1], got[2], got[3]])
		if st[0] != "Medium" and got[0] <= 5.0:   # (Medium has to have something to read: the bar is judged there at least)
			print("  %s: nothing to read, without a guard it loses %.1f (over 5 to judge it)" % [st[0], got[0]])
			continue
		ok(got[0] > 5.0 and got[3] >= 0.8 * got[0], "%s, tapping X behind a held guard loses %.0f in 100 of what it loses without one (80 at least), which is %.1f (5 at least, or there is nothing to read)" % [st[0], 100.0 * got[3] / maxf(got[0], 0.001), got[0]])
		ok(got[1] < 0.6 * got[0], "... the control, the switch off: %.0f in 100 (under 60)" % [100.0 * got[1] / maxf(got[0], 0.001)])
	DirHorde.setSpoilsForce(-1)
	DirAI.level = lv
