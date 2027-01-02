extends SceneTree
## Pile-On for two with four enemies (data/fight/horde.json "places" 4 with swarm.enabled; DirSwarmFour; docs/design/swarm.md section 4, "How four are dealt"). Scripted players play stretches of it, and
## every row is read from the match itself. Each rule has a control: the same with that one rule left out (DirSwarm.skipForTests) has to break its row.
##   godot --headless --path . --script res://sim/director/tools/swarm_four_check.gd

const BH: float = 75.0
const TICKS: int = 2100

var failed: int = 0


func _ok(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	if not good:
		failed += 1


## The scripted player: presses at its nearest enemy every 15 ticks (every fourth a heavy), and flies at one out of reach. It never guards or dodges.
func _pad(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	var M = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if not f.out and f.hd.phase != 6 and S.horde.mark[k] == s and (M == null or DirBands.dist(A, f) < DirBands.dist(A, M)):
			M = f
	if M == null or A.out or A.hd.phase != 2:
		return i
	if DirBands.dist(A, M) > 4.0 * BH:
		i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
		i.my = clampf((M.y - A.y) / 300.0, -1.0, 1.0)
	elif (t + 7 * s) % 15 == 0:
		i.sig = (t / 15) % 4 == 3
		i.light = not i.sig
	return i


func _match(seed_: int, two: bool, places: int, level: String = "medium", pace: String = "") -> SimState:
	DirSwarm.setForce(1)
	DirSwarm.skipForTests = ""
	var S := SimCore.createSim()
	var su := {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": level, "waves": 3, "intro": false, "planet": 5, "planetGen": 3, "places": places}
	if pace != "":
		su["pace"] = pace
	SimCore.newMatch(S, seed_, {"p1": false, "p2": not two}, su)
	return S


func _up(S: SimState, k: int) -> bool:
	var f = S.fighters[k]
	return not f.out and f.hd.kind != 0 and f.hd.phase >= 1 and f.hd.phase <= 5


func _ups(S: SimState) -> int:
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		n += 1 if _up(S, k) else 0
	return n


## How far f is from the nearest player who hasn't left.
func _off(S: SimState, f) -> float:
	var d: float = INF
	for s in range(SimHorde.seats):
		if not S.fighters[s].out:
			d = minf(d, DirBands.dist(f, S.fighters[s]) / BH)
	return d


## One stretch. then_: what happens at tick 400: "" nothing; "down", the second player falls to the next blow; "left", it leaves; "joins", it comes in then, having been away.
## back: the second player is put on its feet again once the one who leaves is gone. alone: with one leaving, the others are taken away and nobody is left to come.
func _play(seed_: int, skip: String = "", then_: String = "", two: bool = true, places: int = 4, back: bool = false, alone: bool = false) -> Dictionary:
	var S := _match(seed_, two and then_ != "joins", places)
	DirSwarm.skipForTests = skip
	var r := {"most": 0, "field": 0, "over": 0, "ticks": 0, "fourth": 0, "swings": 0, "lone": 0, "chosen": 0, "few": 0, "gone": 0, "goneNear": INF, "goneAfter": 0, "without": 0, "crosses": 0, "hitNear": 1 << 20,
		"nearTicks": 0, "pairTicks": 0, "used": 0, "usedFirst": 0, "usedNext": 0, "slots": 0, "backMost": 0, "stays": 0, "staySwings": 0, "cleared": 0, "faces": 0}
	var hit: Dictionary = {}      # an enemy's body -> the run's tick it was last hit
	var chosen: Dictionary = {}   # a leaver's body -> the run's tick it was chosen on
	var bare: Array = [0, 0]      # for how many of the run's ticks each player has had nobody while the other has two who only wait near by
	var backUp: bool = false
	var ins: Array = []
	ins.resize(S.fighters.size())
	for t in range(TICKS):
		if S.horde.over != 0:
			break
		for s in range(2):
			S.fighters[s].brink = false
			S.fighters[s].hp = 0.0 if s == 1 and then_ == "down" and t >= 400 and S.horde.lone == 0 and S.horde.size2 == 1 else S.fighters[s].maxhp
			ins[s] = _pad(S, s, t)
		if t == 400 and (then_ == "left" or then_ == "joins"):
			SimCore.toggleAI(S, 1)
		if then_ == "joins" and t == 900:   # the wave ends here, so the next one can be looked at
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				if not S.fighters[k].out:
					DirHorde._away(S, k, "down")
			S.horde.mix = PackedInt32Array([0, 0, 0])
			S.horde.up = 0
			DirHorde._cleared(S)
		var marks: Array = Array(S.horde.mark)
		var who: Array = Array(S.fighters)
		var were: Dictionary = {}
		var fars: Dictionary = {}
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			were[k] = _up(S, k)
			fars[k] = _off(S, S.fighters[k])
		var ups0: int = _ups(S)
		var run: int = S.horde.t
		var lone0: int = S.horde.lone
		SimCore.step(S, ins)
		r.ticks += 1
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if e.kind == "horde_wind":
				r.swings += 1
				var f = S.fighters[int(e.actor)]
				if S.horde.lone == 1 and (DirSwarmFour.leaving(f) or _dealt(S, S.horde.mark[int(e.actor)]) > 3):
					r.fourth += 1
				r.staySwings += 1 if r.stays > 0 else 0
			elif e.kind == "horde_gone":
				r.gone += 1
				r.goneNear = minf(r.goneNear, fars[int(e.actor)])
				r.goneAfter = maxi(r.goneAfter, S.horde.t - int(chosen.get(who[int(e.actor)], S.horde.t)))
				if back and not backUp:
					backUp = true
					S.fighters[1].hd.phase = 2
			elif e.kind == "horde_blow" and e.text == "land":
				for k in range(SimHorde.seats, S.fighters.size()):
					if String(S.fighters[k].keys) == String(e.source):
						hit[S.fighters[k]] = S.horde.t
		r.lone += 1 if S.horde.lone == 1 else 0
		r.field = maxi(r.field, _ups(S))
		if backUp and S.horde.lone == 1:
			r.backMost = maxi(r.backMost, _ups(S))
		for s in range(2):
			var n: int = _dealt(S, s)
			r.most = maxi(r.most, n)
			r.over += 1 if n > 3 else 0
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if _up(S, k) and not were[k]:   # (a new enemy, in a body that was somebody else's)
				hit.erase(f)
				chosen.erase(f)
			if f.hd.phase == 5 and not f.out:
				hit[f] = S.horde.t
			if k >= SimHorde.seats + 3 and not f.out:
				r.used += 1
				r.usedFirst += 1 if S.horde.wave == 1 else 0
				r.usedNext += 1 if S.horde.wave > 1 else 0
			if DirSwarmFour.leaving(f) and not f.out:
				if not chosen.has(f):
					chosen[f] = S.horde.t
					r.chosen += 1
					r.few += 1 if ups0 < 4 else 0
					if alone:
						for j in range(SimHorde.seats, SimHorde.placeEnd()):
							if j != k and not S.fighters[j].out:
								DirHorde._away(S, j, "down")
						S.horde.mix = PackedInt32Array([0, 0, 0])
						S.horde.up = 1
				r.faces += 1 if f.vx * f.face > 0.0 else 0
			elif chosen.has(f) and not f.out and f.hd.phase <= 5:
				r.stays += 1
			if were[k] and _up(S, k) and who[k] == f and marks[k] != S.horde.mark[k] and lone0 == 0 and S.horde.lone == 0 and S.fighters[marks[k]].hd.phase == 2:
				r.crosses += 1
				if hit.has(f):
					r.hitNear = mini(r.hitNear, S.horde.t - int(hit[f]))
		r.cleared += 1 if S.horde.rest > 0 else 0
		if S.horde.t != run:
			_bare(S, bare, r)
			_near(S, r)
		S.out.fx.clear()
		S.out.feed.clear()
	for f in S.fighters:
		for w in [DirSwarmFour.W_PAY4, DirSwarmFour.W_ALONE, DirSwarmFour.W_SHUT, DirSwarmFour.W_GONE, DirSwarmFour.W_HIT]:
			if f.hd.kind == 0 and w < 207 or f.hd.kind != 0 and w > 206:
				continue   # (each number is used on a player or on an enemy, and the other may hold something else there)
			r.slots += 1 if DirHorde._tg(f, w) != 0 else 0
	SimCore.dispose(S)
	DirSwarm.skipForTests = ""
	return r


func _dealt(S: SimState, s: int) -> int:
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		n += 1 if _up(S, k) and S.horde.mark[k] == s and not DirSwarmFour.leaving(S.fighters[k]) else 0
	return n


## The longest a player has nobody in the fight while the other has two or more who only wait, both within 20 bh of the one without.
func _bare(S: SimState, bare: Array, r: Dictionary) -> void:
	for s in range(2):
		var here: int = 0
		var spare: int = 0
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if not _up(S, k) or f.hd.phase < 2:
				continue
			if S.horde.mark[k] == s:
				here += 1
			elif f.hd.phase == 2 and DirSwarm._idle(f) and DirBands.dist(f, S.fighters[s]) <= 20.0 * BH:
				spare += 1
		var open: bool = S.horde.rest == 0 and S.horde.lone == 0 and S.horde.size2 == 1 and here == 0 and spare >= 2
		bare[s] = int(bare[s]) + 1 if open else 0
		r.without = maxi(r.without, int(bare[s]))


## For how many ticks two who only wait, of different players, are within 1.5 bh of each other.
func _near(S: SimState, r: Dictionary) -> void:
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		for j in range(k + 1, SimHorde.placeEnd()):
			var f = S.fighters[k]
			var g = S.fighters[j]
			if _up(S, k) and _up(S, j) and f.hd.phase == 2 and g.hd.phase == 2 and S.horde.mark[k] != S.horde.mark[j] and DirSwarm.post(S, k) >= 0 and DirSwarm.post(S, j) >= 0:
				r.pairTicks += 1
				r.nearTicks += 1 if DirBands.dist(f, g) < 1.5 * BH else 0


## Stretches one after another from seed a on, until done says it has seen enough, n at the most; what they read, put together: the sums, and the worst where that's what counts.
func _some(a: int, n: int, done: Callable, skip: String = "", then_: String = "", back: bool = false, alone: bool = false) -> Dictionary:
	var all: Dictionary = {"n": 0}
	for s in range(a, a + n):
		var r: Dictionary = _play(s, skip, then_, true, 4, back, alone)
		all.n += 1
		for w in r:
			if not all.has(w):
				all[w] = r[w]
			elif w in ["most", "field", "without", "goneAfter", "backMost"]:
				all[w] = maxi(all[w], r[w])
			elif w in ["hitNear", "goneNear"]:
				all[w] = minf(all[w], r[w])
			else:
				all[w] += r[w]
		if done.call(all):
			break
	return all


func _init() -> void:
	var d: Dictionary = SimHorde.data()
	print("as found in the data: the swarm %s, places %d, roofs %s, flight slots %s" % [d.swarm.enabled, int(d.places), DirHorde.roofOn(), bool(d.get("flight", {}).get("enabled", false))])
	# two players, both up
	var on: Dictionary = _some(21, 4, func(a): return a.n >= 4)
	_ok(on.field == 4 and on.used > 600 and on.swings > 40, "two players have four enemies on the field (%d at the most; the fourth place is used on %d ticks of %d; %d swings)" % [on.field, on.used, on.ticks, on.swings])
	_ok(on.over == 0 and on.most <= 3, "never more than three at one player, on any tick, dealt or there (%d ticks; %d at the most)" % [on.over, on.most])
	var c: Dictionary = _some(21, 4, func(a): return a.over > 0, "three")
	_ok(c.over > 0, "  control, all dealt to one: %d ticks" % c.over)
	# nobody stays without
	_ok(on.without <= 120, "nobody stays without for over 2 s while the other has two who only wait near by (%d ticks at the longest; %d came over in %d matches)" % [on.without, on.crosses, on.n])
	var x: Dictionary = _some(21, 12, func(a): return a.crosses >= 3)
	_ok(x.crosses > 0 and x.hitNear > 60, "one that was hit in the last 60 ticks never comes over (%d came over in %d matches, %s)" % [x.crosses, x.n, "none of them ever hit" if x.hitNear >= 1 << 20 else "the soonest %d ticks after" % int(x.hitNear)])
	# ... both staged: in play the cases are too rare for a control
	var by: Array = [_comes("", false), _comes("crossing", false), _comes("", true), _comes("hit", true), _comes("", false, 30.0)]
	_ok(by[0] == 60 and by[1] == -1, "staged, with three who only wait beside them: one comes over after %d ticks; control, that left out: %d (never)" % [by[0], by[1]])
	_ok(by[2] > 60 + 30 and by[3] == 60, "  ... all three hit at tick 30: after %d; control, that left out: %d" % [by[2], by[3]])
	_ok(by[4] == -1, "  ... all three 30 body heights away: %d (never)" % by[4])
	print("     (no bar: two who wait for different players are nearer than 1.5 body heights on %d of %d ticks)" % [on.nearTicks, on.pairTicks])
	# a player goes down
	var down: Dictionary = _some(31, 12, func(a): return a.gone >= 3, "", "down", true)
	_ok(down.lone > 0 and down.over == 0 and down.fourth == 0, "a player goes down: never four at the other (%d ticks of %d), and the fourth starts no swing (%d)" % [down.over, down.lone, down.fourth])
	c = _some(31, 12, func(a): return a.fourth > 0, "leave", "down")
	_ok(c.fourth > 0 and c.over > 0, "  control, nobody leaves: %d swings with four at one player, %d ticks" % [c.fourth, c.over])
	_ok(down.gone > 0 and down.goneNear >= 30.0 - 1.0, "one flies off and is gone only where nobody sees it (%d of %d chosen, in %d matches; %.1f body heights off or more; %d ticks at the longest)" % [down.gone, down.chosen, down.n, down.goneNear, down.goneAfter])
	print("     (it looks the way it flies on %d ticks)" % down.faces)
	c = _some(31, 12, func(a): return a.gone > 0 and a.goneNear < 29.0, "atonce", "down")
	_ok(c.goneNear < 29.0, "  control, taken away at once: %.1f" % c.goneNear)
	_ok(down.chosen > 0 and down.few == 0, "one leaves only when there are four (%d of %d with fewer)" % [down.few, down.chosen])
	c = _some(31, 20, func(a): return a.few > 0, "limit", "down")
	_ok(c.few > 0, "  control, that left out: %d of %d, in %d matches" % [c.few, c.chosen, c.n])
	_ok(down.backMost > 0 and down.backMost <= 3, "a player who is up again in the same wave finds three (%d at the most)" % down.backMost)
	var last: Dictionary = _some(31, 12, func(a): return a.staySwings > 0, "", "down", false, true)
	_ok(last.chosen > 0 and last.gone == 0 and last.stays > 0 and last.staySwings > 0, "the last enemy of a wave stays and fights (%d chosen, %d gone, %d swings after)" % [last.chosen, last.gone, last.staySwings])
	c = _some(31, 12, func(a): return a.gone > 0, "stay", "down", false, true)
	_ok(c.gone > 0, "  control, that left out: %d gone" % c.gone)
	var left: Dictionary = _some(31, 6, func(a): return a.gone > 0, "", "left")
	_ok(left.lone > 0 and left.over == 0 and left.fourth == 0 and left.gone > 0, "a player leaves the match: the same (%d ticks with four, %d swings by the fourth, %d gone)" % [left.over, left.fourth, left.gone])
	# who joins, and one player
	var joins: Dictionary = _play(41, "", "joins")
	_ok(joins.usedFirst == 0 and joins.usedNext > 0 and joins.field == 4, "a friend who joins during a wave: the fourth comes with the next one (%d ticks in the first, %d after)" % [joins.usedFirst, joins.usedNext])
	var one: Dictionary = _play(42, "", "", false)
	_ok(one.used == 0 and one.field == 3 and one.swings > 20 and one.chosen == 0, "one player: the fourth place is never used (%d ticks of %d), three at the most (%d), %d swings" % [one.used, one.ticks, one.field, one.swings])
	var three: Dictionary = _play(21, "", "", true, 3)
	_ok(three.slots == 0 and three.field == 3 and three.swings > 20 and on.slots > 0, "with three places none of this is written (%d slots; with four, %d)" % [three.slots, on.slots])
	_numbers(d.swarm)
	DirSwarm.setForce(-1)
	print("SWARM FOUR CHECK: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


## The numbers: what a blow takes with two up and with one; the rest with slower attacks; and the side the fourth place's enemy is owed.
func _numbers(sw: Dictionary) -> void:
	var was: Array = sw.damageMulTwo.medium
	sw.damageMulTwo.medium = [3.0]
	var S := _match(51, true, 4)
	for t in range(240):
		SimCore.step(S, _still(S))
		S.out.fx.clear()
		S.out.feed.clear()
	var f = S.fighters[SimHorde.seats]
	var a: float = DirSwarm.damage(S, f)
	S.fighters[1].hd.phase = 7
	var b: float = DirSwarm.damage(S, f)
	S.fighters[1].hd.phase = 2
	sw.damageMulTwo.medium = was
	_ok(b > 0.0 and absf(a - 3.0 * b) < 0.001, "a blow has a number of its own while two are up (%.2f), and one player's from the blow after one goes down (%.2f)" % [a, b])
	var P = S.fighters[1]
	var before: int = DirSwarm._g(P, DirSwarm.W_LAST)
	DirSwarm._owes(P, SimHorde.seats + 3, 2)
	var owed: int = DirSwarm._owed(P, SimHorde.seats + 3)
	var kept: bool = DirSwarm._g(P, DirSwarm.W_LAST) == before
	DirSwarm._owes(P, SimHorde.seats + 3, 0)
	_ok(owed == 2 and kept and DirSwarm._owed(P, SimHorde.seats + 3) == 0, "the fourth place has its own note of where the beaten one flew (%d), and nothing else is written over" % owed)
	SimCore.dispose(S)
	var four: Array = _rests("slower", 4)
	var few: Array = _rests("slower", 3)
	var plain: Array = _rests("", 4)
	_ok(four.min() >= 15 and four.max() <= 25 and few.max() <= 13 and plain.max() <= 13, "on Easy with slower attacks an enemy's own rest is about 20 ticks with four (%d to %d), 10 with three (%d to %d) and without slower attacks (%d to %d)" % [four.min(), four.max(), few.min(), few.max(), plain.min(), plain.max()])


## The second player has nobody, and the first three who only wait, `off` body heights from the second: after how many of the run's ticks one comes over; -1 not within 200. hit: all three are struck at tick 30.
func _comes(skip: String, hit: bool, off: float = 5.0) -> int:
	var S := _match(53, true, 4)
	for t in range(240):
		SimCore.step(S, _still(S))
		S.out.fx.clear()
		S.out.feed.clear()
	DirSwarm.skipForTests = skip
	S.horde.rest = 0
	S.horde.size2 = 1
	S.horde.lone = 0
	for s in range(2):
		S.fighters[s].hd.phase = 2
		S.fighters[s].hd.at = 0
		DirHorde._ts(S.fighters[s], DirSwarmFour.W_ALONE, 0)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		f.out = k == SimHorde.seats + 3
		f.hd.kind = 1
		f.hd.phase = 2
		f.pr = null
		f.x = SimWrap.wrap(S.fighters[1].x + (off + float(k)) * BH)
		f.y = S.fighters[1].y
		f.z = S.fighters[1].z
		S.horde.mark[k] = 0
		for w in [DirSwarm.W_START, DirSwarm.W_STEP, DirSwarmFour.W_GONE, DirSwarmFour.W_HIT]:
			DirHorde._ts(f, w, 0)
	var came: int = -1
	for n in range(200):
		if hit and n == 30:
			for k in range(SimHorde.seats, SimHorde.seats + 3):
				DirSwarmFour.wasHit(S, S.fighters[k])
		DirSwarmFour._cross(S)
		if Array(S.horde.mark).slice(SimHorde.seats, SimHorde.seats + 3).has(1):
			came = n
			break
		S.horde.t += 1
	SimCore.dispose(S)
	DirSwarm.skipForTests = ""
	return came


## Nobody presses anything.
func _still(S: SimState) -> Array:
	var ins: Array = []
	ins.resize(S.fighters.size())
	ins[0] = SimIntent.new()
	ins[1] = SimIntent.new()
	return ins


func _rests(pace: String, places: int) -> Array:
	var S := _match(52, true, places, "easy", pace)
	var out: Array = []
	for t in range(60):
		SimCore.step(S, _still(S))
		out.append(DirSwarm._rest(S, S.fighters[SimHorde.seats]))
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return out
