extends SceneTree
## Pile-On as a swarm (data/fight/horde.json "swarm", off on main; DirSwarm; docs/design/swarm.md). Whole stretches of Pile-On are played by a scripted player, and every swing and every post is read from
## the match. Each rule has a control: the same stretch with that one rule left out (DirSwarm.skipForTests, or its own number in the data) has to break its row.
##   godot --headless --path . --script res://sim/director/tools/swarm_check.gd

const BH: float = 75.0
const TICKS: int = 2100

var failed: int = 0
var box: Dictionary = {}


var roams: bool = false   # _pad: every second it dashes off for 10 ticks, up and to one side and the other by turns
var flies: bool = false   # _play: with the flight slots, whatever the data says


func _ok(good: bool, what: String) -> void:
	print(("ok   " if good else "FAIL ") + what)
	if not good:
		failed += 1


## The scripted player: presses at the nearest enemy every 15 ticks (every fourth a heavy) and flies at one out of reach. It never guards or dodges.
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
	if roams and t % 60 < 10:
		i.mx = 1.0 if (t / 60) % 2 == 0 else -1.0
		i.my = 1.0 if (t / 120) % 2 == 0 else -1.0
		i.dash = true
		return i
	if DirBands.dist(A, M) > 4.0 * BH:
		i.mx = SimMathx.jsign(SimWrap.sdx(A.x, M.x))
		i.my = clampf((M.y - A.y) / 300.0, -1.0, 1.0)
	elif (t + 7 * s) % 15 == 0:
		i.sig = (t / 15) % 4 == 3
		i.light = not i.sig
	return i


## One stretch, and what every row reads from it. arm: 1 the swarm, 0 not. whole: the players are kept on their feet. forms: the
## first player has a form ready every 5 s, and takes it.
func _play(seed_: int, arm: int, two: bool, level: String, skip: String = "", pace: String = "", whole: bool = true, forms: bool = false) -> Dictionary:
	DirSwarm.setForce(arm)
	DirSwarm.skipForTests = skip
	var S := SimCore.createSim()
	var su := {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": level, "waves": 3, "intro": false, "planet": 5, "planetGen": 3}
	if flies:
		su["hordeFlight"] = true   # (a beaten body flies on beside the one that comes in for it, so which way it went can be seen; off in main's data)
	if pace != "":
		su["pace"] = pace
	SimCore.newMatch(S, seed_, {"p1": false, "p2": not two}, su)
	var r := {"n": 0, "near": 1 << 20, "least": 1 << 20, "leastBehind": 1 << 20, "rear": 0, "rearNear": 1 << 20, "by": {}, "seats": {}, "both": 0, "shared": 0, "held": {}, "changes": 0, "changeNear": 1 << 20,
		"cuts": 0, "moved": 0, "cutBad": 0, "cutNear": 1 << 20, "wait": 0, "came": 0, "slots": false, "hits": 0, "ends": {}, "downs": 0, "feed": 0, "struck": 0,
		"early": 1 << 20, "other": 0, "turned": 0, "unseen": 0, "startedOut": 0, "threes": 0, "changed": 0, "heldHit": 0, "heldWind": 0, "off": 0, "afterLeast": 1 << 20,
		"ticks": 0, "kinds": {}, "cameRight": 0, "cameKnown": 0, "afterDown": 0, "waitAll": 0, "frozen": 0, "landNear": 1 << 20, "sides": 0, "beside": 0, "hangs": 0, "hangLeast": 1 << 20,
		"waitFar": 0, "sets": 0, "timed": 0, "setsTwo": 0, "hungLeast": 1 << 20, "stayMost": 0, "farWinds": 0, "beaten": 0}
	var due: Array = [[-10000], [-10000]]    # the ticks of the last six blows at each seat
	var rear: Array = [-10000, -10000]
	var landed: Array = [-10000, -10000]     # the last tick a blow came due at each seat, whatever became of it
	var cut: Array = [-10000, -10000]
	var change: Array = [-10000, -10000]
	var last: Array = [[], []]               # the last two blows of each player that landed: [tick, whose]
	var post: Dictionary = {}
	var waits: Dictionary = {}
	var dec: Dictionary = {}                 # an enemy's slot -> what was decided, by the run's own ticks (a hit-stop doesn't count): [when, its warning's start, how long it's shown, whose, whether two blows
	                                         # running on another enemy came before it, the body's kind]
	var starts_: Array = [[], []]            # each player's last swings decided: [the tick the warning starts, the direction from the player, the enemy's slot]
	var row: Array = [0, 0]                  # how long three have stood on the side a player faces
	var was: Dictionary = {}                 # a place -> who stands in it
	var came: Dictionary = {}                # a place -> the side the one it comes in for had flown to: 1, -1, or 0 not known here
	var from: Dictionary = {}                # a place -> [who, the side it first stood on]
	var free: int = -1                       # the first tick the first player moves again after a change of form
	var said: int = 0
	var trail: Dictionary = {}               # an enemy's slot -> its last 14 ticks, a line each
	var ins: Array = []
	ins.resize(S.fighters.size())
	for t in range(TICKS):
		if S.horde.over != 0:
			break
		for s in range(2 if two else 1):
			if whole:
				S.fighters[s].hp = S.fighters[s].maxhp
				S.fighters[s].brink = false
			elif s == 0 and t >= 300 and r.downs == 0:
				S.fighters[s].hp = 0.0   # (on the last legs from 5 s in: the next blow that lands puts this player down)
			ins[s] = _pad(S, s, t)
		if forms and t % 300 == 200:
			var A = S.fighters[0]
			A.act.formReady = true
			if SimForms.has(S, A):
				A.form.ready = maxi(1, A.form.ready)
		if forms and t % 300 >= 200:
			ins[0] = SimIntent.new()
			ins[0].transform = S.fighters[0].act.formReady
		var run: int = S.horde.t
		var before: Array = [last[0].slice(-2), last[1].slice(-2)]   # (a choice is made on what landed up to the tick before)
		SimCore.step(S, ins)
		r.ticks += 1
		r.frozen += 1 if S.horde.t == run else 0
		for e in S.out.fx:
			if e.type == "transform" and int(e.actor) == 0:
				r.changed += 1
				free = S.tick + int(round(float(e.dur) * 60.0))
			if e.type != "cue":
				continue
			var k: int = int(e.actor)
			if e.kind == "horde_off":
				r.off += 1
			if e.kind == "horde_pack" and e.text == "hit" and k == 0 and S.tick <= free:
				r.heldHit += 1
			if e.kind == "horde_pack":
				var to: int = k if k < SimHorde.seats else (0 if String(S.fighters[0].keys) == e.source else 1)
				r.landNear = mini(r.landNear, S.horde.t - int(landed[to]))   # (the run's own ticks: a hit-stop between two blows keeps nobody apart)
				landed[to] = S.horde.t
			if e.kind == "horde_blow" and e.text == "land" and k < SimHorde.seats:
				r.struck += 1
				last[k].append([S.tick, String(e.source)])
			elif e.kind == "horde_carry":   # (a body that's broken flies on in another slot, under that slot's name: the next blow on it is still a blow on the same one)
				for l in last:
					for b in l:
						if b[1] == String(S.fighters[int(e.text)].keys):
							b[1] = String(S.fighters[k].keys)
							r.moved += 1
			elif e.kind == "horde_pack":
				r.ends[e.text] = int(r.ends.get(e.text, 0)) + 1
			elif e.kind == "horde_down":
				r.downs += 1
			elif e.kind == "horde_wind" and arm == 1:
				var p: int = 0 if String(S.fighters[0].keys) == e.text else 1
				var at: int = S.tick + int(e.n)
				r.afterDown += 1 if r.downs > 0 else 0
				r.n += 1
				r.by[e.cause] = int(r.by.get(e.cause, 0)) + 1
				r.seats[p] = int(r.seats.get(p, 0)) + 1
				var slot: int = k   # where it was decided: one that's beaten on the very tick its warning starts flies on in another slot, and that tick's cues name the new one (SimHorde.carry)
				if k >= SimHorde.placeEnd():
					for o in S.out.fx:
						if o.type == "cue" and o.kind == "horde_carry" and int(o.actor) == k:
							slot = int(o.text)
							r.beaten += 1
				var c: Array = dec.get(slot, [S.horde.t, 0, 0, -1, false, S.fighters[k].hd.kind, 0])   # (as it stood at the end of the tick before)
				r.early = mini(r.early, S.horde.t - int(c[0]))
				var turned: bool = (e.source == "behind") != (int(c[6]) == 1)   # (it got behind the player since, or isn't any more: then its blow may come later than it was given, never sooner)
				r.turned += 1 if turned else 0
				r.other += 0 if int(c[1]) == S.horde.t and (int(c[2]) == int(e.n) or (turned and int(e.n) > int(c[2]))) and int(c[3]) == p else 1
				r.farWinds += 1 if bool(waits.get("g%d" % slot, false)) else 0
				var near_: int = 1 << 20   # (to the nearest of the last six, before it or after: of two decided on one tick, the one due later may start first)
				for o in due[p]:
					near_ = mini(near_, absi(at - int(o)))
				var q = S.fighters[p]
				r.startedOut += 0 if _inBox(S, S.fighters[k], q, sqrt(pow(S.fighters[k].vx - q.vx, 2.0) + pow(S.fighters[k].vy - q.vy, 2.0)) * SimConst.DT / BH) else 1   # (give or take the tick it starts in)
				if p == 0 and free >= 0:
					r.heldWind += 1 if S.tick <= free else 0
					r.afterLeast = mini(r.afterLeast, at - free) if at > free else r.afterLeast
				if skip == "" and said < 3 and int(SimHorde.data().play.leadTicks) == 8 and (S.horde.t - int(c[0]) < 8 or near_ < int(SimHorde.data().play.spacingTicks)):
					said += 1   # (what a red row needs: the last ticks of that enemy and its player, as they stood at each tick's end)
					print("     WHY seed %d %s %s, tick %d, run %d: enemy %d (%s) starts, shown for %d, why '%s'; the last ones due at %s, this one at %d; noted as decided %s" % [seed_, level, pace, S.tick, S.horde.t, k, S.fighters[k].keys, int(e.n), str(e.get("cause")), str(due[p]), at, str(dec.get(slot, "never"))])
					for l in trail.get(slot, []):
						print("         " + l)
				r.near = mini(r.near, near_)
				due[p] = (due[p] + [at]).slice(-6)
				if e.source == "behind":
					r.rear += 1
					r.leastBehind = mini(r.leastBehind, int(e.n))
					r.rearNear = mini(r.rearNear, at - int(rear[p]))
					rear[p] = at
				else:
					r.least = mini(r.least, int(e.n))
					var kind: String = SimHorde.KINDS[int(c[5])]
					r.kinds[kind] = mini(int(r.kinds.get(kind, 1 << 20)), int(e.n))
				if e.cause == "cut_in":
					r.cuts += 1
					r.cutNear = mini(r.cutNear, S.tick - int(cut[p]))
					cut[p] = S.tick
					r.cutBad += 0 if c[4] else 1
				if e.cause == "payback":
					r.came += 1
					if int(came.get(k, 0)) != 0:
						r.cameKnown += 1
						r.cameRight += 1 if from.has(k) and int(from[k][1]) == int(came[k]) else 0
			elif e.kind == "horde_wind":
				r.n += 1
		if not two:   # who comes in for whom: the body that stood in that place, and which way it flies
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if was.has(k) and was[k] != f and S.fighters.has(was[k]) and absf(was[k].vx) > 60.0:
					came[k] = 1 if was[k].vx > 0.0 else -1
				elif was.has(k) and was[k] != f:
					came[k] = 0   # (not known here)
				was[k] = f
				if f.out:
					if from.has(k) and from[k][0] == f:
						came[k] = 0   # (it's beaten and nobody took its place: not known here)
					from.erase(k)
				elif f.hd.phase == 1 and not from.has(k):
					from[k] = [f, 1 if SimWrap.sdx(S.fighters[0].x, f.x) > 0.0 else -1]
		for k in range(SimHorde.seats, SimHorde.placeEnd()):   # how long each hangs open, in the run's own ticks: the openings that end by themselves, not by a blow
			var f = S.fighters[k]
			var n: int = int(waits.get("o%d" % k, 0))
			if f.hd.phase == 4 and not f.out:
				waits["o%d" % k] = n + (1 if S.horde.t != run else 0)
				continue
			if n > 0 and f.hd.phase == 2 and not f.out:
				r.hangs = maxi(r.hangs, n)
				r.hangLeast = mini(r.hangLeast, n)
			waits["o%d" % k] = 0
		if arm == 1:
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				var line: Array = trail.get_or_add(k, [])
				line.append("tick %d run %d: %s out %s phase %d at %d ready %d, mark %d, start %d land %d to %d how %d; player phase %d blow %d due %d, clock %d" % [S.tick, S.horde.t, f.keys, f.out, f.hd.phase, f.hd.at, f.hd.ready,
					S.horde.mark[k], DirSwarm._g(f, DirSwarm.W_START) - 1, DirSwarm._g(f, DirSwarm.W_LAND), DirSwarm._g(f, DirSwarm.W_TO) - 1, DirSwarm._g(f, DirSwarm.W_HOW), S.fighters[0].hd.phase, S.fighters[0].hd.at,
					S.fighters[0].hd.due, DirSwarm._g(S.fighters[0], DirSwarm.W_OFF) - 1])
				if line.size() > 14:
					line.pop_front()
		r.feed += S.out.feed.filter(func(l): return l.tag.ends_with(" SWARM")).size()
		for s in range(2 if two else 1):
			var held: Dictionary = {}
			var up: int = 0
			var way: int = 0   # how many of this player's are stepping into the picture
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if f.out or S.horde.mark[k] != s:
					continue
				up += 1 if f.hd.phase == 3 or f.hd.phase == 4 else 0
				var st: int = DirSwarm._g(f, DirSwarm.W_START) if arm == 1 else 0
				var starts: int = st - 1 - (S.tick - S.horde.t)
				if st == 0:
					dec.erase(k)
				elif S.horde.t != run and (not dec.has(k) or int(dec[k][1]) != starts):
					var l: Array = before[s]
					dec[k] = [S.horde.t, starts, DirSwarm._g(f, DirSwarm.W_LAND) - (st - 1), DirSwarm._g(f, DirSwarm.W_TO) - 1,
						l.size() >= 2 and l[-1][1] == l[-2][1] and l[-1][0] - l[-2][0] <= int(DirSwarm.cfg().cutIn.withinTicks) and l[-1][1] != String(f.keys), f.hd.kind, DirSwarm._g(f, DirSwarm.W_REAR)]
					var a: float = rad_to_deg(atan2(f.y - S.fighters[s].y, SimWrap.sdx(S.fighters[s].x, f.x)))
					for o in starts_[s]:
						if o[2] != k and absi(st - 1 - int(o[0])) < int(DirSwarm.cfg().sameSide.ticks):
							r.sides += 1
							r.beside += 1 if absf(wrapf(a - float(o[1]), -180.0, 180.0)) < float(DirSwarm.cfg().sameSide.deg) - 10.0 else 0   # (less than on the tick it's chosen: the two fly on for the rest of it)
					starts_[s].append([st - 1, a, k])
					r.unseen += 0 if _inBox(S, f, S.fighters[s], 1.0) else 1
				if arm != 1 or f.hd.phase < 2 or f.hd.phase > 5:
					post.erase(k)
					for w in [k, "s%d" % k, "b%d" % k, "t%d" % k]:
						waits[w] = 0
					waits["f%d" % k] = false
					continue
				var live: int = 1 if S.horde.t != run else 0
				var out_: bool = _hangs(S, k)   # its post is outside the picture: it has to step in
				waits["g%d" % k] = out_
				var still: bool = f.hd.phase == 2 and DirBands.dist(f, S.fighters[s]) <= 8.0 * BH and not (DirHorde.inRear(f, S.fighters[s]))
				waits[k] = int(waits.get(k, 0)) + 1 if still else 0
				waits["f%d" % k] = still and (out_ or bool(waits.get("f%d" % k, false)))
				if waits["f%d" % k]:
					r.waitFar = maxi(r.waitFar, int(waits[k]))
				else:
					r.wait = maxi(r.wait, int(waits[k]))
				var goes: int = 1 if DirSwarm._g(f, DirSwarm.W_STEP) != 0 else 0
				way += goes
				if goes == 1 and int(waits.get("s%d" % k, 0)) == 0:   # it sets off
					r.sets += 1
					if DirSwarm._g(f, DirSwarm.W_COMES) != s + 1 and S.tick - (DirSwarm._g(f, DirSwarm.W_SINCE) - 1) < int(DirSwarm._lv(DirSwarm.cfg().waitTicks)):
						r.timed += 1   # (the others pay a beaten friend back, or have waited past the bar: no time is asked of them)
						r.hungLeast = mini(r.hungLeast, int(waits.get("b%d" % k, 0)))
				waits["s%d" % k] = goes
				var hung: int = int(waits.get("b%d" % k, 0))   # (30 ticks of it stand, however near the player comes after)
				if goes == 1 or f.hd.phase != 2:
					hung = 0
				elif DirBands.dist(f, S.fighters[s]) >= (_far(S, k) - 1.01) * BH:
					hung += live
				elif hung < 30:
					hung = 0
				waits["b%d" % k] = hung
				waits["t%d" % k] = int(waits.get("t%d" % k, 0)) + live if goes == 1 and DirSwarm._g(f, DirSwarm.W_THERE) == 1 else 0
				r.stayMost = maxi(r.stayMost, int(waits["t%d" % k]))
				waits["a%d" % k] = int(waits.get("a%d" % k, 0)) + 1 if f.hd.phase == 2 else 0
				r.waitAll = maxi(r.waitAll, int(waits["a%d" % k]))
				var n: int = DirSwarm.spot(S, k)
				if n < 0:
					continue
				r.shared += 1 if held.has(n) else 0
				held[n] = true
				var name_: String = DirSwarm.POSTS[n % 6]
				r.held[name_] = int(r.held.get(name_, 0)) + 1
				if post.has(k) and post[k] != n and int(post[k]) / 6 == n / 6:   # (not the new deal when the player turns round)
					r.changes += 1
					r.changeNear = mini(r.changeNear, S.tick - int(change[s]))
					change[s] = S.tick
				post[k] = n
			r.both += 1 if up >= 2 else 0
			r.setsTwo += 1 if way >= 2 else 0
			var side: Array = [0, 0]
			for n in held:
				side[int(n) / 6] += 1 if DirSwarm.ROW.has(int(n) % 6) else 0
			row[s] = int(row[s]) + 1 if maxi(side[0], side[1]) >= 3 else 0
			r.threes = maxi(r.threes, int(row[s]))
		for f in S.fighters:
			for w in range(DirSwarm.W_CUT, DirSwarm.W_APART + 1):   # (its own numbers, by what they hold: others keep theirs past these, so the block's length says nothing)
				r.slots = r.slots or DirSwarm._g(f, w) != 0
		S.out.fx.clear()
		S.out.feed.clear()
	r.hash = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	DirSwarm.skipForTests = ""
	DirSwarm.setForce(-1)
	return r


## Those who set off into the picture, over as many matches as it takes (12 at the most) until two of them had to hang back first; for the control (least 0) until one did so for under 30 ticks.
## In a single match it can happen that each of them had waited past the bar, and then nothing is timed.
func _sets(least: int) -> Dictionary:
	var all: Dictionary = {"n": 0, "sets": 0, "timed": 0, "setsTwo": 0, "hungLeast": 1 << 20, "stayMost": 0}
	for s in range(11, 23):
		var m: Dictionary = _play(s, 1, false, "medium")
		all.n += 1
		all.sets += m.sets
		all.timed += m.timed
		all.setsTwo += m.setsTwo
		all.hungLeast = mini(all.hungLeast, m.hungLeast)
		all.stayMost = maxi(all.stayMost, m.stayMost)
		if (least > 0 and all.timed >= 2) or (least == 0 and all.hungLeast < 30):
			break
	return all


## Whether a swing whose warning starts on that tick (plus 1) is among the last ones at player P.
func _ring(P, at_: int) -> bool:
	return range(DirSwarm.RING).any(func(n): return DirSwarm._g(P, DirSwarm.W_RING + n * 3) == at_)


## The first of six stretches that breaks with that rule left out, as it goes with every rule on and as it goes without that one: [with, without].
func _breaks(skip: String, broken: Callable) -> Array:
	var c: Dictionary = {}
	for s in range(11, 17):
		c = _play(s, 1, false, "medium", skip)
		if broken.call(c):
			return [_play(s, 1, false, "medium"), c]
	return [c, c]


## How far from its player enemy k's post is, in body heights, as the file has it; and whether that's outside the box.
func _far(S: SimState, k: int) -> float:
	var n: int = DirSwarm.post(S, k)
	return Vector2(DirSwarm.cfg().posts[DirSwarm.POSTS[n]].at[0], DirSwarm.cfg().posts[DirSwarm.POSTS[n]].at[1]).length() if n >= 0 else 99.0


func _hangs(S: SimState, k: int) -> bool:
	var n: int = DirSwarm.post(S, k)
	return n >= 0 and absf(float(DirSwarm.cfg().posts[DirSwarm.POSTS[n]].at[0])) > float(DirSwarm.cfg().seen["apart" if DirSwarm._g(S.fighters[S.horde.mark[k]], DirSwarm.W_APART) == 1 else "near"].asideBh)


## Whether f is in the box a player can see (swarm.seen as the file has it), give or take slack body heights.
func _inBox(_S: SimState, f, P, slack: float) -> bool:
	var c: Dictionary = box["apart" if DirSwarm._g(P, DirSwarm.W_APART) == 1 else "near"]
	var x: float = absf(SimWrap.sdx(P.x, f.x)) / BH
	var y: float = (f.y - P.y) / BH
	return x <= float(c.asideBh) + slack and y <= float(c.upBh) + slack and y >= -float(c.downBh) - slack


## The places themselves, for a player standing still at that height over the ground and facing right: {open: names, top and bottom: how far above it any of them lies, behind: the smallest angle from straight
## behind, near: the nearest}, in body heights and degrees.
## town: over the first house a roof send may be aimed at instead, at that height over its roof, for each of the three places of the pack.
func _places(bh: float, town: bool = false) -> Dictionary:
	DirSwarm.setForce(1)
	var most: int = int(DirSwarm.cfg().stepIn.fromPack)
	DirSwarm.cfg().stepIn.fromPack = 0   # (where each place is, however many are on the player)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "waves": 1, "intro": false, "planet": 5, "planetGen": 3, "places": 3})
	var ins: Array = []
	ins.resize(S.fighters.size())
	for t in range(200):
		SimCore.step(S, ins)
	var P = S.fighters[0]
	var r := {"open": [], "top": -99.0, "bottom": 99.0, "behind": 999.0, "near": 99.0, "house": false, "stepNear": 99.0, "stepOut": -99.0, "steps": 0}
	DirHorde._ts(P, DirHorde.T_RNEAR, 0)   # (no house near)
	P.y += bh * BH - DirFinish.over(S, P)
	if town:
		for i in range(S.buildings.size()):
			if WorldBrunt.roofTarget(S.buildings[i]):
				P.x = S.buildings[i].x
				DirHorde._ts(P, DirHorde.T_RNEAR, i + 1)
				P.y = DirHorde._roofTop(S, P) + bh * BH
				r.house = DirHorde.roofOn()
				break
	P.face = 1.0
	DirSwarm._s(P, DirSwarm.W_AHEAD, 1)
	DirSwarm._s(P, DirSwarm.W_HIGH, 1 if DirFinish.over(S, P) >= float(DirSwarm.cfg().high.fromBh) * BH else 0)
	for j in range(DirSwarm.POSTS.size() * (SimHorde.places if town else 1)):
		var n: int = j % DirSwarm.POSTS.size()
		var k: int = SimHorde.seats + j / DirSwarm.POSTS.size()
		if not DirSwarm._open(S, P, n, k):
			continue
		if not r.open.has(DirSwarm.POSTS[n]):
			r.open.append(DirSwarm.POSTS[n])
		for u in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			var to: PackedFloat64Array = DirSwarm.at(S, P, n, u, k, 1)
			var x: float = (to[0] - P.x) / BH
			var y: float = (to[1] - P.y) / BH
			r.top = maxf(r.top, y)
			r.bottom = minf(r.bottom, y)
			r.near = minf(r.near, sqrt(x * x + y * y))
			if x < 0.0:
				r.behind = minf(r.behind, rad_to_deg(atan2(absf(y), -x)))
			for apart in [0, 1]:   # where a step in from it ends: how near, and by how much outside the box
				DirSwarm._s(P, DirSwarm.W_APART, apart)
				if DirSwarm._outside(S, P, n, k):
					var c: Dictionary = DirSwarm.cfg().seen["apart" if apart == 1 else "near"]
					var v: PackedFloat64Array = DirSwarm._within(S, P, to, S.fighters[k].z)
					x = (v[0] - P.x) / BH
					y = (v[1] - P.y) / BH
					r.steps += 1
					r.stepNear = minf(r.stepNear, sqrt(x * x + y * y))
					r.stepOut = maxf(r.stepOut, maxf(absf(x) - float(c.asideBh), maxf(y - float(c.upBh), -float(c.downBh) - y)))
			DirSwarm._s(P, DirSwarm.W_APART, 0)
	DirSwarm.cfg().stepIn.fromPack = most
	SimCore.dispose(S)
	DirSwarm.setForce(-1)
	return r


## The longest an enemy in reach may wait on that level: the bar, then the lead, the last of the same side's gap, and two rounds of choosing.
func _most(sw: Dictionary, level: String) -> int:
	return int(sw.waitTicks[level]) + 8 + int(sw.sameSide.ticks) + 2 * int(sw.everyTicks)


## The pack's three (the staged matches name three places, whatever the data has) stand ready in three places round the player, on three sides, nothing decided and nothing owed; the one in place late (-1: nobody) has waited past the bar.
func _line_up(S: SimState, P, late: int) -> void:
	var at_: Array = [[2.25, 0.3], [1.0, 2.8], [4.8, -0.5]]
	P.hd.phase = 2
	P.hd.ready = 0
	P.vx = 0.0
	P.vy = 0.0
	for n in range(DirSwarm.RING):
		DirSwarm._s(P, DirSwarm.W_RING + n * 3, 0)
	for w in [DirSwarm.W_SN, DirSwarm.W_LAST, DirSwarm.W_CUT, DirSwarm.W_FORM]:
		DirSwarm._s(P, w, 0)
	for n in range(SimHorde.places):
		var f = S.fighters[SimHorde.seats + n]
		f.out = false
		f.hd.phase = 2
		f.hd.ready = 0
		f.x = SimWrap.wrap(P.x + P.face * float(at_[n][0]) * BH)
		f.y = P.y + float(at_[n][1]) * BH
		f.vx = 0.0
		f.vy = 0.0
		S.horde.mark[SimHorde.seats + n] = 0
		for w in [DirSwarm.W_START, DirSwarm.W_COMES, DirSwarm.W_CUTS, DirSwarm.W_HOW, DirSwarm.W_AGAIN, DirSwarm.W_STEP, DirSwarm.W_THERE]:
			DirSwarm._s(f, w, 0)
		DirSwarm._s(f, DirSwarm.W_POST, [2, 4, 6][n])   # (off, above, far: none of them close ahead)
		DirSwarm._s(f, DirSwarm.W_SEAT, 1)
		DirSwarm._s(f, DirSwarm.W_SIDE, DirSwarm._g(P, DirSwarm.W_AHEAD))
		DirSwarm._s(f, DirSwarm.W_BACK, S.tick + 1 - int(DirSwarm.cfg().stepIn.backTicks))
		DirSwarm._s(f, DirSwarm.W_SINCE, S.tick + 1 - (int(DirSwarm.cfg().waitTicks.medium) + 1 if n == late else 10))


## How many swings are decided on.
func _decided(S: SimState) -> int:
	return range(SimHorde.seats, SimHorde.placeEnd()).filter(func(k): return DirSwarm.startsAt(S.fighters[k]) >= 0).size()


## What may come between a choice and its blow, one thing at a time, on the same three. Each entry is what the rows read.
func _between() -> Dictionary:
	DirSwarm.setForce(1)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "waves": 1, "intro": false, "planet": 5, "planetGen": 3, "places": 3})
	var ins: Array = []
	ins.resize(S.fighters.size())
	for t in range(200):
		SimCore.step(S, ins)
	var P = S.fighters[0]
	var k: int = SimHorde.seats
	var f = S.fighters[k]
	var g = S.fighters[k + 1]
	var r := {}
	# payback: [decided on, owed (1), paid (-1, 0)] after: a blow before its warning; its warning; a change of form during it; its next swing's warning
	_line_up(S, P, -1)
	DirSwarm._s(f, DirSwarm.W_COMES, 1)
	DirSwarm._decide(S, f, P, 4)
	f.hd.phase = 5
	DirSwarm._due(S, k)
	r.hit = [DirSwarm.startsAt(f), DirSwarm._g(f, DirSwarm.W_COMES)]
	f.hd.phase = 2
	DirSwarm._decide(S, f, P, 2)   # (past the bar: told as that, and owed all the same)
	S.tick += DirSwarm.lead()
	DirSwarm._due(S, k)
	r.shown = [f.hd.phase, DirSwarm._g(f, DirSwarm.W_COMES)]
	DirSwarm.changes(S, P, 48)
	r.form = [f.hd.phase, DirSwarm._g(f, DirSwarm.W_COMES)]
	for n in range(2):
		DirSwarm._decide(S, f, P, 1)
		S.tick += DirSwarm.lead()
		DirSwarm._due(S, k)
		f.hd.phase = 2
	r.paid = DirSwarm._g(f, DirSwarm.W_COMES)
	# ... at the one who's owed it, and not at the other
	_line_up(S, P, -1)
	DirSwarm._s(f, DirSwarm.W_COMES, 2)
	DirSwarm.arrived(S, f)
	r.other = _decided(S)
	_line_up(S, P, -1)
	DirSwarm._s(f, DirSwarm.W_COMES, 1)
	DirSwarm.arrived(S, f)
	r.own = _decided(S)
	# the cut-in: one pair of blows on the first of them, and the second is past the bar: [how many it brings, whether its turn is used up], after a tick more, after a blow on the one who comes, after a
	# change of form, after a second pair, and after the one who comes is felled
	for w in ["hit", "form", "again", "fell"]:
		_line_up(S, P, 1)
		_pair(S, P, k)
		DirSwarm._pick(S, P, 0, false)
		S.tick += 1
		DirSwarm._pick(S, P, 0, false)
		var one: Array = [_decided(S), DirSwarm._g(g, DirSwarm.W_HOW), DirSwarm._g(P, DirSwarm.W_CUT) > 0]
		if w == "hit":
			g.hd.phase = 5
			DirSwarm._due(S, k + 1)
		elif w == "form":
			DirSwarm.changes(S, P, 48)
		elif w == "fell":
			DirHorde._away(S, k + 1, "dropped")
		else:
			_pair(S, P, k)
			DirSwarm._pick(S, P, 0, false)
		r["cut_" + w] = one + [_decided(S), DirSwarm._g(P, DirSwarm.W_CUT) > 0]
	# a turn from behind: [taken, there again] when the one who'd use it is struck before its warning
	_line_up(S, P, -1)
	f.x = SimWrap.wrap(P.x - P.face * 2.5 * BH)
	f.y = P.y
	DirSwarm._decide(S, f, P, 1)
	r.behind = [P.hd.ready > S.tick]
	DirHorde._spoil(S, f)
	r.behind.append(P.hd.ready <= S.tick)
	# one decided on, and the player flies off before its warning: [decided on, holds its side], then after the player went, then with the player staying
	for w in ["gone", "stays"]:
		_line_up(S, P, 1)
		DirSwarm._decide(S, f, P, 1)
		var at_: int = DirSwarm._g(f, DirSwarm.W_START)
		r[w] = [at_ > 0 and _ring(P, at_)]
		S.tick += DirSwarm.lead()
		P.x = SimWrap.wrap(P.x - (6.0 * BH if w == "gone" else 0.0) * signf(SimWrap.sdx(P.x, f.x)))
		DirSwarm._due(S, k)
		r[w].append_array([f.hd.phase, DirSwarm.startsAt(f) >= 0, _ring(P, at_)])
	# ... and with a second one decided on for the same tick, from another side: both sides stay held
	_line_up(S, P, 1)
	DirSwarm._decide(S, f, P, 1)
	DirSwarm._decide(S, g, P, 4)
	var same: int = DirSwarm._g(g, DirSwarm.W_START)
	DirSwarm.off(S, f)
	r.twin = [range(DirSwarm.RING).filter(func(n): return DirSwarm._g(P, DirSwarm.W_RING + n * 3) == same).size(), DirSwarm.startsAt(g) == same - 1, DirSwarm.startsAt(f)]
	# a swing at the other player than the one it owes
	_line_up(S, P, -1)
	DirSwarm._s(f, DirSwarm.W_COMES, 2)
	DirSwarm._decide(S, f, P, 1)
	S.tick += DirSwarm.lead()
	DirSwarm._due(S, k)
	r.owes = [f.hd.phase, DirSwarm._g(f, DirSwarm.W_COMES)]
	# a hit that holds the fight for 12 ticks: how far the gap to the next blow from behind moves, once it's told, and once more with nothing new
	_line_up(S, P, -1)
	DirSwarm._held(S)
	P.hd.ready = S.tick + 50
	var was: int = P.hd.ready
	S.tick += 12
	DirSwarm._held(S)
	r.gap = [P.hd.ready - was]
	DirSwarm._held(S)
	r.gap.append(P.hd.ready - was)
	# the two boxes, by how far off the other player is: how far to either side each shows; then with that one down, and gone
	var Q = S.fighters[1]
	var q0: Array = [Q.out, Q.x, Q.y, Q.hd.phase]
	r.boxes = []
	r.sees = []
	Q.y = P.y
	var far_: float = float(DirSwarm.cfg().seen.apartBh) + 1.0
	var near_: float = float(DirSwarm.cfg().seen.togetherBh) - 1.0
	var mid_: float = (far_ + near_) / 2.0
	for d in [[4.0, 2, false], [far_, 2, false], [mid_, 2, false], [near_, 2, false], [mid_, 2, false], [far_, 7, false], [far_, 2, true]]:
		Q.x = SimWrap.wrap(P.x + float(d[0]) * BH)
		Q.hd.phase = d[1]
		Q.out = d[2]
		DirSwarm._apart(S, P, 0)
		r.boxes.append(float(DirSwarm.box(P).asideBh))
	for d in [4.0, far_]:   # ... and whether one 4.25 to the side may be chosen
		_line_up(S, P, -1)
		Q.out = false
		Q.x = SimWrap.wrap(P.x + d * BH)
		DirSwarm._apart(S, P, 0)
		f.x = SimWrap.wrap(P.x + P.face * 4.25 * BH)
		r.sees.append(DirSwarm._seen(f, P))
	Q.out = q0[0]
	Q.x = q0[1]
	Q.y = q0[2]
	Q.hd.phase = q0[3]
	DirSwarm._apart(S, P, 0)
	# the one who hangs back (place 2, far): sets off, is called off and may not set off again at once; then whether it may strike with the player beside it: after its time at its own distance, without,
	# and after waiting past the bar; then, on its way in, whether it's there: from behind the player, from over the player, along its line
	var g2 = S.fighters[k + 2]
	_line_up(S, P, -1)
	P.y += 6.0 * BH   # (clear of any house)
	for n in range(SimHorde.places):
		S.fighters[k + n].y += 6.0 * BH
		S.fighters[k + n].hd.ready = 0 if n == 2 else S.tick + 100000
	g2.x = SimWrap.wrap(P.x + P.face * 6.5 * BH)
	g2.y = P.y
	DirSwarm._steps(S, P, 0)
	r.again = [DirSwarm._g(g2, DirSwarm.W_STEP) != 0]
	DirSwarm._goesBack(g2)
	DirSwarm._steps(S, P, 0)
	r.again.append(DirSwarm._g(g2, DirSwarm.W_STEP) != 0)
	r.comes = []
	for c in [[true, 10], [false, 10], [false, 1000]]:
		DirSwarm._s(g2, DirSwarm.W_BACK, S.tick + 1 - 30 if c[0] else 0)
		DirSwarm._s(g2, DirSwarm.W_SINCE, S.tick + 1 - int(c[1]))
		g2.x = SimWrap.wrap(P.x + P.face * 3.0 * BH)
		DirSwarm._stepping(S, k + 2)
		r.comes.append(DirSwarm._may(S, g2, P))
	r.line = []
	for at_ in [[-3.0, 0.0], [0.5, 2.8], [4.5, 0.0]]:
		DirSwarm._s(g2, DirSwarm.W_STEP, S.tick + 40)
		DirSwarm._s(g2, DirSwarm.W_THERE, 0)
		g2.x = SimWrap.wrap(P.x + P.face * float(at_[0]) * BH)
		g2.y = P.y + float(at_[1]) * BH
		DirSwarm._stepping(S, k + 2)
		r.line.append(DirSwarm._g(g2, DirSwarm.W_THERE) == 1)
	DirSwarm._goesBack(g2)
	P.y -= 6.0 * BH
	# one who stands in the player: out to the front, whichever way the player faces
	r.front = []
	P.y += 6.0 * BH   # (clear of any house)
	for way in [1.0, -1.0]:
		P.face = way
		_line_up(S, P, -1)
		f.x = P.x
		f.y = P.y
		f.hd.at = S.tick
		DirSwarm._s(f, DirSwarm.W_GO, 1)
		var i := SimIntent.new()
		DirSwarm._in(S, f, P, i)
		r.front.append(i.mx * way > 0.0)
	# two blows running on the first, and the others still have 20 ticks of their rest left as a warning would start: how many cut in with 32 of 60 behind them, the same with no part of the rest let off, and
	# with the rest only just begun (40 of 48 left)
	r.half = []
	var mul: float = float(DirSwarm.cfg().cutIn.restMul)
	for c in [[0.5, 20, 32], [1.0, 20, 32], [0.5, 40, 0]]:
		_line_up(S, P, -1)
		_pair(S, P, k)
		DirSwarm.cfg().cutIn.restMul = c[0]
		for n in range(SimHorde.places):
			S.fighters[k + n].hd.ready = S.tick + DirSwarm.lead() + int(c[1])
			DirSwarm._s(S.fighters[k + n], DirSwarm.W_SINCE, S.tick + 1 - int(c[2]))
		DirSwarm._pick(S, P, 0, false)
		r.half.append(_decided(S))
	DirSwarm.cfg().cutIn.restMul = mul
	# three on the player, the third far out; then the second falls: whether the far place is open before and after, and where the third is sent; and the same with the rule left out
	r.few = []
	for skip in ["", "back"]:
		_line_up(S, P, -1)
		DirSwarm.skipForTests = skip
		var n5: int = DirSwarm.POSTS.find("far")
		var row: Array = [DirSwarm._open(S, P, n5, k + 2)]
		S.fighters[k + 1].hd.phase = 7
		row.append(DirSwarm._open(S, P, n5, k + 2))
		DirSwarm._s(P, DirSwarm.W_CHG, 0)
		DirSwarm._posts(S, P, 0)
		row.append(DirSwarm.POSTS[DirSwarm.post(S, k + 2)])
		r.few.append(row)
	DirSwarm.skipForTests = ""
	# the player turns between the choice and the warning (or doesn't): [does it begin, the mark, the ticks it's shown, is the turn from behind taken, what its blow does from 1 bh off on the side it began
	# on, why it missed], and the same with the place not asked again. Last, as the blows hurt the player.
	r.side = {}
	for skip in ["", "label", "space"]:
		for w in ["gets behind", "gets behind, no turn", "no longer behind"]:
			_line_up(S, P, -1)
			P.hd.due = 0
			if w == "no longer behind":
				P.face = -P.face
				P.hd.due = S.tick + DirSwarm.lead() + DirSwarm.warning(S, f.hd.kind, true) - int(SimHorde.data().play.spacingTicks)   # (one before it, as near as may be, that's been beaten since)
			var prior: int = P.hd.due
			DirSwarm._decide(S, f, P, 1)
			S.tick += DirSwarm.lead()
			P.face = -P.face
			if w == "gets behind, no turn":
				P.hd.ready = S.tick + 100
			var turn: int = P.hd.ready
			S.out.fx.clear()
			DirSwarm.skipForTests = skip
			DirSwarm._due(S, k)
			DirSwarm.skipForTests = ""
			var got: Array = [f.hd.phase == 3, "", f.hd.at - S.tick, P.hd.ready > S.tick and P.hd.ready != turn, "", "", f.hd.at - prior]
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_wind":
					got[1] = String(e.source)
			if f.hd.phase == 3:
				S.tick = f.hd.at
				f.x = SimWrap.wrap(P.x + signf(SimWrap.sdx(P.x, f.x)) * BH)
				f.y = P.y
				P.hp = P.maxhp
				S.out.fx.clear()
				DirHorde._strike(S, f)
				for e in S.out.fx:
					if e.type == "cue" and String(e.kind) == "horde_pack":
						got[4] = String(e.text)
						got[5] = str(e.get("reason"))
			r.side[w + skip] = got
	r.warns = [DirSwarm.warning(S, f.hd.kind, false), DirSwarm.warning(S, f.hd.kind, true)]
	SimCore.dispose(S)
	DirSwarm.setForce(-1)
	return r


## The third of the pack hangs back outside the picture, rested, and the player stands still high over the ground; the others rest (both: the first is outside too, and rested). What it does, in the run's ticks from
## there: off, in, warn: when it sets off, when it's inside, when its warning begins (-1 never); x: how far to the side it stood then; stays: how long it was inside with no warning; far: how far off it was at the
## end; at_once: ticks on which two were on their way in. hold: once it's inside the player can't be struck.
func _hang(skip: String, both: bool = false, hold: bool = false) -> Dictionary:
	DirSwarm.setForce(1)
	DirSwarm.skipForTests = skip
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "waves": 1, "intro": false, "planet": 5, "planetGen": 3, "places": 3})
	var ins: Array = []
	ins.resize(S.fighters.size())
	var P = S.fighters[0]
	for t in range(1200):   # (until all three are in, and none of them swings)
		P.hp = P.maxhp
		SimCore.step(S, ins)
		if t >= 200 and range(SimHorde.seats, SimHorde.placeEnd()).all(func(k): return not S.fighters[k].out and S.fighters[k].hd.phase == 2 and S.fighters[k].rush == null):
			break
	P.y += 8.0 * BH   # (clear of any house)
	_line_up(S, P, -1)
	var g = S.fighters[SimHorde.seats + 2]
	g.x = SimWrap.wrap(P.x + P.face * 6.5 * BH)
	g.y = P.y - BH
	for n in range(SimHorde.places):
		var f = S.fighters[SimHorde.seats + n]
		DirSwarm._s(f, DirSwarm.W_BACK, 0)
		f.hd.ready = 0 if n == 2 or (both and n == 0) else S.tick + 100000
	if both:
		S.fighters[SimHorde.seats].x = SimWrap.wrap(P.x + P.face * 4.25 * BH)
		S.fighters[SimHorde.seats].y = P.y - BH
	var r := {"off": -1, "in": -1, "warn": -1, "x": 0.0, "stays": 0, "far": 0.0, "at_once": 0, "first": -1}
	for t in range(400):
		P.hp = P.maxhp
		SimCore.step(S, ins)
		var on: int = 0
		for n in [0, 2]:
			on += 1 if DirSwarm._g(S.fighters[SimHorde.seats + n], DirSwarm.W_STEP) != 0 else 0
		r.at_once += 1 if on >= 2 else 0
		r.first = t if r.first < 0 and S.fighters[SimHorde.seats].hd.phase == 3 else r.first
		if r.off < 0 and DirSwarm._g(g, DirSwarm.W_STEP) != 0:
			r.off = t
			if hold:
				DirSwarm._s(P, DirSwarm.W_FORM, S.tick + 100000)   # (from its setting off on: on the tick it gets there it may be chosen already)
		if DirSwarm._g(g, DirSwarm.W_THERE) == 1 and g.hd.phase == 2:
			r.stays += 1
			r["in"] = t if r["in"] < 0 else r["in"]
		if r.warn < 0 and g.hd.phase == 3:
			r.warn = t
			r.x = absf(SimWrap.sdx(P.x, g.x)) / BH
		S.out.fx.clear()
		S.out.feed.clear()
		if r.warn >= 0 and (not both or r.first >= 0):
			break
	r.far = DirBands.dist(g, P) / BH
	SimCore.dispose(S)
	DirSwarm.skipForTests = ""
	DirSwarm.setForce(-1)
	return r


## Player P has just struck the enemy in place k twice running.
func _pair(S: SimState, P, k: int) -> void:
	DirSwarm._s(P, DirSwarm.W_SB, k + 1)
	DirSwarm._s(P, DirSwarm.W_SN, 2)
	DirSwarm._s(P, DirSwarm.W_ST, S.tick + 1)
	DirSwarm._s(P, DirSwarm.W_CUT, 0)


## Three enemies stand ready, in three places round the player, the same moment 40 times with other draws: the one that attacked last has waited past the bar. How often it's chosen: [times, of how many].
func _waited(skip: String) -> Array:
	DirSwarm.setForce(1)
	DirSwarm.skipForTests = skip
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, {"p1": false, "p2": true}, {"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium", "waves": 1, "intro": false, "planet": 5, "planetGen": 3, "places": 3})
	var ins: Array = []
	ins.resize(S.fighters.size())
	for t in range(200):
		SimCore.step(S, ins)
	var P = S.fighters[0]
	var got: Array = [0, 0]
	for t in range(40):
		S.horde.t += 1
		_line_up(S, P, 0)
		DirSwarm._s(P, DirSwarm.W_LAST, SimHorde.seats + 1)
		DirSwarm._pick(S, P, 0, true)
		for n in range(SimHorde.places):
			if DirSwarm.startsAt(S.fighters[SimHorde.seats + n]) >= 0:
				got[1] += 1
				got[0] += 1 if n == 0 else 0
	SimCore.dispose(S)
	DirSwarm.skipForTests = ""
	DirSwarm.setForce(-1)
	return got


func _init() -> void:
	SimInputData.load_and_apply()
	var d: Dictionary = SimHorde.data()
	print("as found in the data: the swarm %s, the rear third %s, roofs (row roof_send) %s, flight slots (row fall_flight) %s" % [d.swarm.enabled, d.play.rear.enabled, WorldBrunt.roofOn(), SimHorde.flightOn_])
	var rear0: bool = d.play.rear.enabled
	var on0: bool = d.swarm.enabled
	d.play.rear.enabled = true   # (the rear third's rule, as the trial has it)
	d.swarm.enabled = false
	var sw: Dictionary = d.swarm
	box = sw.seen
	var space: int = int(d.play.spacingTicks)
	var likes0: Dictionary = sw.likes
	var hang: Dictionary = {"fodder": ["close", "far", "above", "off", "shoulder", "below"], "bruiser": ["off", "far", "above", "close", "shoulder", "below"], "speedster": ["shoulder", "above", "below", "off", "close", "far"]}   # (for the rows about the one who hangs back: somebody has to)
	# off: as it was
	var off: Dictionary = _play(11, -1, false, "medium")
	_ok(off.n > 0 and not off.slots and off.feed == 0, "off: the pack plays (%d swings), and the swarm writes no number and no line of its own" % off.n)
	d.erase("swarm")
	var bare: Dictionary = _play(11, -1, false, "medium")
	d["swarm"] = sw
	_ok(bare.hash == off.hash, "off: the match ends in the same state as with no such block in the data (%s)" % off.hash)
	var on: Dictionary = _play(11, 1, false, "medium")
	_ok(on.hash != off.hash and on.slots and on.feed > 0, "  control: on, it ends in another, writes its numbers, and says who was chosen (%d lines)" % on.feed)
	_ok(_play(11, 1, false, "medium").hash == on.hash, "on: the same seed plays the same match again")
	var below: Array = []   # the first setup in which somebody waited below the player
	# more at once, at every level and both paces
	for lv in [["easy", ""], ["easy", "slower"], ["medium", ""], ["hard", ""]]:
		var a: Dictionary = on if lv[0] == "medium" else _play(11, 1, false, lv[0], "", lv[1])
		var b: Dictionary = off if lv[0] == "medium" else _play(11, 0, false, lv[0], "", lv[1])
		var w: Dictionary = sw.warningTicks.slower if lv[1] == "slower" else sw.warningTicks.normal
		var name_: String = lv[0] + (", slower attacks" if lv[1] != "" else "")
		_ok(a.both * b.ticks > b.both * a.ticks and a.both > 0, "%s: two or more are at the player at once for %.0f in 100 of the time (off, %.0f); %d swings in %d ticks, %d in %d" % [name_, 100.0 * a.both / a.ticks, 100.0 * b.both / b.ticks, a.n, a.ticks, b.n, b.ticks])
		_ok(a.kinds.keys().all(func(x): return int(a.kinds[x]) >= int(w[x])), "%s: each kind shows its swing for its own time or longer %s" % [name_, JSON.stringify(a.kinds)])
		var due: int = 0
		for x in a.ends:
			due += int(a.ends[x])
		_ok(int(a.ends.get("hit", 0)) * 4 >= due and due > 0, "%s: of the blows that come due on a player who never guards, a quarter or more land (%s)" % [name_, JSON.stringify(a.ends)])
		if below.is_empty() and lv[1] == "" and int(a.held.get("below", 0)) > 0:   # (the slower set is a copy of its own: a post shut here isn't shut there)
			below = [lv[0], lv[1], int(a.held.below)]
		_ok(a.n > 0 and a.least >= int(w.fodder) and (a.rear == 0 or a.leastBehind >= int(w.behind)), "%s: every swing is shown for %d ticks or more (%d), from the rear third %d (%s)" % [name_, int(w.fodder), a.least, int(w.behind), str(a.leastBehind) if a.rear > 0 else "none came from there"])
		_ok(a.near >= space and a.landNear >= space, "%s: no two blows at one player are due nearer than %d ticks (%d), or come nearer (%d)" % [name_, space, a.near, a.landNear])
		_ok(a.startedOut == 0, "%s: no warning starts with the enemy outside the picture (%d of %d)" % [name_, a.startedOut, a.n])
		_ok(a.shared == 0 and a.held.size() >= 3, "%s: no two enemies hold one post; held: %s" % [name_, JSON.stringify(a.held)])
		_ok(a.changes > 0 and a.changeNear >= int(sw.change.restTicks), "%s: one at a time changes post, %d ticks apart or more (%d; %d changes)" % [name_, int(sw.change.restTicks), a.changeNear, a.changes])
		_ok(a.waitFar <= _most(sw, lv[0]) + 60, "%s: one that has to step into the picture waits a second longer at the most (%d ticks; %d set off, %d swings by such)" % [name_, a.waitFar, a.sets, a.farWinds])
		_ok(a.wait > 0 and a.wait <= _most(sw, lv[0]), "%s: nobody in reach waits longer than %d ticks (%d; with those held back behind the player or out of reach, %d; %d swings came by this rule)" % [name_, _most(sw, lv[0]), a.wait, a.waitAll, int(a.by.get("waited", 0))])
	# each rule left out
	var two_: Array = _breaks("space", func(x): return x.near < space)
	_ok(two_[0].near >= space and two_[0].landNear >= space and two_[1].near < space, "no two blows due nearer than %d ticks (%d, and %d as they come); control, the spacing left out: %d" % [space, two_[0].near, two_[0].landNear, two_[1].near])
	var c: Dictionary = {}
	c = _play(11, 1, false, "medium", "warning")
	_ok(c.least < int(sw.warningTicks.normal.fodder), "  control, the warnings left out: %d ticks" % c.least)
	c = _play(11, 1, false, "medium", "share")
	_ok(c.shared > 0, "  control, the posts shared: %d ticks with two on one" % c.shared)
	sw.likes = hang   # (far is the third place ahead, and by their own likes nobody cares for it)
	two_ = _breaks("row", func(x): return x.threes > 0)
	sw.likes = likes0
	_ok(on.threes == 0 and two_[0].threes == 0 and two_[1].threes > 0, "never three on the side the player faces (%d ticks running at the most); control, that left out: %d" % [two_[0].threes, two_[1].threes])
	two_ = _breaks("side", func(x): return x.beside > 0)
	_ok(on.sides > 0 and on.beside == 0 and two_[0].beside == 0 and two_[1].beside > 0, "two from the same side start %d ticks apart or more: of %d pairs nearer than that, %d were; control, that left out: %d" % [int(sw.sameSide.ticks), on.sides, on.beside + two_[0].beside, two_[1].beside])
	var w0: Array = _waited("")
	var w1: Array = _waited("wait")
	_ok(w0[1] >= 30 and w0[0] == w0[1] and w1[0] < w1[1], "one that has waited past the bar goes first, whatever its score: %d times of %d; control, that left out: %d of %d" % [w0[0], w0[1], w1[0], w1[1]])
	# first decided, then shown
	var ahead: int = int(load("res://net/lan.gd").get_script_constant_map()["LAN_AHEAD"])
	_ok(int(d.play.leadTicks) >= ahead, "who attacks is decided %d ticks before its warning starts, no less than another PC's input can be late (%d)" % [int(d.play.leadTicks), ahead])
	_ok(on.n > 0 and on.early >= int(d.play.leadTicks) and on.other == 0, "every swing was decided %d ticks before or more (%d), and came on the tick, at the player and with the blow it was decided on (%d of them beaten on that very tick); %d of %d had got behind the player since or were no longer there, and came no sooner than they were given" % [int(d.play.leadTicks), on.early, on.beaten, on.turned, on.n])
	d.play.leadTicks = 2
	c = _play(11, 1, false, "medium")
	d.play.leadTicks = 8
	_ok(c.early < 8, "  control, decided 2 ticks before: %d" % c.early)
	SimHorde.wholeFight = true   # (hold.wholeFight: a hit holds everybody, as in a duel; off in the data, so nothing holds a Pile-On today)
	var stops: Dictionary = _play(11, 1, false, "medium")
	c = _play(11, 1, false, "medium", "freeze")
	SimHorde.wholeFight = false
	_ok(on.frozen == 0 and stops.frozen > 0 and stops.other == 0 and stops.least >= int(sw.warningTicks.normal.fodder) and stops.landNear >= space and (c.other > 0 or c.least < int(sw.warningTicks.normal.fodder) or c.landNear < space),
		"  ... and if a hit ever holds the whole fight (%d ticks of it here, %d in the game), that shortens nothing (%d, %d apart); control, those ticks counted: %d came out otherwise, the shortest shown for %d, two blows %d apart" % [stops.frozen, on.frozen, stops.least, stops.landNear, c.other, c.least, c.landNear])
	_ok(on.unseen == 0, "nobody is chosen outside the box the player can see (%d)" % on.unseen)
	roams = true
	two_ = _breaks("late", func(x): return x.startedOut > 0)
	roams = false
	_ok(on.startedOut == 0 and two_[0].startedOut == 0 and two_[1].startedOut > 0, "one that would start outside it, the player having flown on since, is called off (%d of %d); control, that left out: %d of %d" % [two_[0].startedOut, two_[0].n, two_[1].startedOut, two_[1].n])
	var seen: Dictionary = sw.seen
	sw.seen = {"near": {"asideBh": 30, "upBh": 30, "downBh": 30}, "apart": {"asideBh": 30, "upBh": 30, "downBh": 30}, "apartBh": sw.seen.apartBh, "togetherBh": sw.seen.togetherBh, "lookAgain": true}
	sw.likes = hang
	var wide: Dictionary = _breaks("", func(x): return x.unseen > 0)[1]
	sw.likes = likes0
	sw.seen = seen
	_ok(wide.unseen > 0, "  control, with a box of 30 to every side: %d" % wide.unseen)
	# the places
	var flat: Dictionary = _places(1.0)
	var air: Dictionary = _places(3.5)
	var up: Dictionary = _places(7.0)
	_ok(flat.open.has("above") and not flat.open.has("below") and air.open.has("below"), "near the ground nobody waits below (%s); 3.5 body heights up somebody may (%s)" % [", ".join(flat.open), ", ".join(air.open)])
	_ok(not up.open.has("above") and up.top <= 0.05 and up.bottom >= -2.05 and flat.top > 2.5, "7 body heights up every place is level with the player or up to 2 lower (%.2f to %.2f); near the ground up to %.2f above" % [up.bottom, up.top, flat.top])
	_ok(minf(flat.behind, minf(air.behind, up.behind)) > float(d.play.rear.coneDeg), "no place lies in the rear third: the nearest to it is %.0f degrees from straight behind (the third ends at %.0f)" % [minf(flat.behind, minf(air.behind, up.behind)), float(d.play.rear.coneDeg)])
	_ok(minf(flat.near, minf(air.near, up.near)) >= 1.99, "... nor nearer the player than 2 body heights (%.2f)" % minf(flat.near, minf(air.near, up.near)))
	var at0: Array = sw.posts.shoulder.at
	sw.posts.shoulder.at = [-2.1, 2.1]
	var low: Dictionary = _places(1.0)
	sw.posts.shoulder.at = at0
	_ok(low.behind < float(d.play.rear.coneDeg), "  control, over the shoulder at 45 degrees: %.0f" % low.behind)
	# ... over a town (with the roofs' own switch on, off in main's data: without it a house is ground like any other)
	var roof0: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(true)
	var t4: Dictionary = _places(4.0, true)
	var t6: Dictionary = _places(6.0, true)
	var t3: Dictionary = _places(1.0, true)
	_ok(t4.house and t6.house and t3.house and not t4.open.is_empty() and not t3.open.is_empty(), "a house to stand over, and places open round the player there (%d, %d and %d)" % [t3.open.size(), t4.open.size(), t6.open.size()])
	_ok(t4.bottom + 4.0 >= 2.95 and t6.bottom + 6.0 >= 2.95 and t3.bottom >= -0.05, "over a town nobody waits lower than 3 body heights above the roof, or than a player who's lower: %.2f and %.2f over it, and %.2f under the player" % [t4.bottom + 4.0, t6.bottom + 6.0, -t3.bottom])
	_ok(not t4.open.has("below") and t6.open.has("below"), "  below the player only from 5 over the roof (4: %s; 6: %s)" % [", ".join(t4.open), ", ".join(t6.open)])
	WorldBrunt.setRoof(roof0)
	_ok(minf(t4.behind, minf(t6.behind, t3.behind)) > float(d.play.rear.coneDeg), "  and none in the rear third: %.0f degrees" % minf(t4.behind, minf(t6.behind, t3.behind)))
	# a change of form
	var held: Dictionary = {"changed": 0, "heldHit": 0, "heldWind": 0, "off": 0, "afterLeast": 1 << 20}
	var bare2: Dictionary = {"heldHit": 0, "heldWind": 0}
	for s in [11, 12, 13]:
		var a: Dictionary = _play(s, 1, false, "hard", "", "", true, true)
		for k in ["changed", "heldHit", "heldWind", "off"]:
			held[k] += a[k]
		held.afterLeast = mini(held.afterLeast, a.afterLeast)
		var b: Dictionary = _play(s, 1, false, "hard", "form", "", true, true)
		bare2.heldHit += b.heldHit
		bare2.heldWind += b.heldWind
	_ok(held.changed >= 3 and held.heldHit == 0 and held.heldWind == 0 and held.off > 0, "no blow of theirs lands on a player who's changing form (%d changes), none starts, and %d broke off" % [held.changed, held.off])
	_ok(held.afterLeast >= int(sw.warningTicks.normal.fodder), "the first blow after it has its whole warning from when the player can move (%d ticks)" % held.afterLeast)
	_ok(bare2.heldHit > 0 and bare2.heldWind > 0, "  control, that left out: %d land and %d start" % [bare2.heldHit, bare2.heldWind])
	# the cut-in
	var cuts: Dictionary = {"cuts": 0, "cutBad": 0, "cutNear": 1 << 20}
	for s in range(11, 17):   # (until two have come in one stretch)
		c = on if s == 11 else _play(s, 1, false, "medium")
		cuts.cuts += c.cuts
		cuts.cutBad += c.cutBad
		cuts.cutNear = mini(cuts.cutNear, c.cutNear)
		if cuts.cutNear < TICKS:
			break
	_ok(cuts.cuts > 1 and cuts.cutBad == 0 and cuts.cutNear < TICKS and cuts.cutNear >= int(sw.cutIn.restTicks[0]), "%d cut-ins, every one after two blows running on another enemy (%d weren't), %d ticks apart or more (%d)" % [cuts.cuts, cuts.cutBad, int(sw.cutIn.restTicks[0]), cuts.cutNear])
	sw.cutIn.enabled = false
	c = _play(11, 1, false, "medium")
	sw.cutIn.enabled = true
	_ok(c.cuts == 0 and c.struck > 1, "  control, switched off: %d, with %d blows landed" % [c.cuts, c.struck])
	# payback
	flies = true
	var fly: Dictionary = _play(11, 1, false, "medium")
	flies = false
	_ok(on.came > 0 and fly.cameKnown > 0 and fly.cameRight == fly.cameKnown, "payback: %d who came in for a beaten one swung first thing; with beaten ones in flight %d did, and of %d whose way was seen, %d came from the side it flew to" % [on.came, fly.came, fly.cameKnown, fly.cameRight])
	c = _play(11, 1, false, "medium", "payback")
	_ok(c.came == 0, "  control, left out: %d" % c.came)
	# between the choice and the blow
	var b3: Dictionary = _between()
	_ok(b3.hit == [-1, 1] and b3.form == [2, 1] and b3.shown == [3, -1] and b3.paid == 0, "payback stays owed when a blow calls the swing off before its warning (%s) or a change of form breaks it off (%s); its warning pays it (%s), for good (%d)" % [b3.hit, b3.form, b3.shown, b3.paid])
	_ok(b3.other == 0 and b3.own == 1, "payback goes at the player who beat the one before, not at the other: %d swings at the other, %d at the one" % [b3.other, b3.own])
	_ok(b3.cut_hit == [1, 2, true, 0, false] and b3.cut_form == [1, 2, true, 0, false] and b3.cut_fell == [1, 2, true, 0, false], "one pair of blows brings one, past the bar too, and its turn is there again when that one is hit (%s) or felled (%s) before its warning, or its swing broken off (%s)" % [b3.cut_hit, b3.cut_fell, b3.cut_form])
	_ok(b3.cut_again == [1, 2, true, 2, true], "  control, a second pair: another one comes (%s)" % [b3.cut_again])
	_ok(b3.behind == [true, true], "the turn from behind is there again when the one who'd take it is struck before its warning (%s)" % [b3.behind])
	_ok(b3.owes == [3, 2], "a swing at the other player pays nothing back: still owed (%s)" % [b3.owes])
	_ok(b3.gap == [12, 12], "a hit that holds the fight for 12 ticks moves the gap between blows from behind along, once (%s)" % [b3.gap])
	_ok(b3.front == [true, true], "one who stands in the player goes out to the front, whichever way the player faces (%s)" % [b3.front])
	_ok(b3.boxes == [5.0, 3.0, 3.0, 5.0, 5.0, 3.0, 5.0], "the picture shows 5 body heights to either side alone or with the two together, 3 with them apart: from %d on, until they're nearer than %d; one who's down counts, one who's gone doesn't (%s)" % [int(sw.seen.apartBh), int(sw.seen.togetherBh), b3.boxes])
	_ok(b3.sees == [true, false], "  one who stands 4.25 to the side may be chosen with them together, and not with them apart (%s)" % [b3.sees])
	# the step into the picture
	_ok(b3.gone == [true, 2, false, false] and b3.stays == [true, 3, false, true], "called off, it's rested and free, and its side is too (%s); with the player staying it starts (%s)" % [b3.gone, b3.stays])
	var sd: Dictionary = b3.side
	_ok(sd["gets behind"][0] and sd["gets behind"][1] == "behind" and sd["gets behind"][2] >= int(b3.warns[1]) and sd["gets behind"][3] and sd["gets behind"][4] == "hit", "the player turns away before the warning shows: it's marked, shown for %d ticks or more, takes the turn from behind, and its blow lands (%s)" % [int(b3.warns[1]), sd["gets behind"]])
	_ok(not sd["gets behind, no turn"][0], "  with the turn from behind not free it doesn't begin (%s)" % [sd["gets behind, no turn"]])
	_ok(sd["no longer behind"][0] and sd["no longer behind"][1] == "" and sd["no longer behind"][2] >= int(b3.warns[0]) and not sd["no longer behind"][3], "  the player turns to face it: no mark, the ordinary time (%d) or more, and the turn from behind is there again (%s)" % [int(b3.warns[0]), sd["no longer behind"]])
	_ok(sd["no longer behind"][6] >= space and sd["no longer behindspace"][6] < space, "  ... and its blow is due no sooner than it was given at the choice, so %d ticks after the one before, even if that one was beaten and never came; control, that left out: %d" % [sd["no longer behind"][6], sd["no longer behindspace"][6]])
	_ok(sd["gets behindlabel"][1] == "" and sd["gets behindlabel"][4] == "miss" and sd["gets behindlabel"][5] == "rear" and sd["gets behind, no turnlabel"][0] and sd["no longer behindlabel"][1] == "behind", "  control, the place not asked again: unmarked from behind, and the blow misses by rule (%s); it begins with no turn free (%s); marked in front (%s)" % [sd["gets behindlabel"], sd["gets behind, no turnlabel"], sd["no longer behindlabel"]])
	_ok(b3.twin == [2, true, -1], "with two due on one tick, calling one off leaves the other's side held (%s)" % [b3.twin])
	_ok(b3.again == [true, false], "one who's called back from its step has to hang back again before the next (%s)" % [b3.again])
	_ok(b3.comes == [true, false, true], "the player who flies up to one who hangs back is struck at from there, if it had its half a second out there or has waited past the bar (%s)" % [b3.comes])
	_ok(b3.line == [false, false, true], "one on its way in is there only on its own line, not behind the player or overhead (%s)" % [b3.line])
	_ok(b3.half == [1, 0, 0], "one who cuts in may leave the last half of its rest out (%d), not more (%d); control, the whole rest asked for: %d" % [b3.half[0], b3.half[2], b3.half[1]])
	_ok(b3.few[0][0] and not b3.few[0][1] and b3.few[0][2] != "far" and b3.few[1] == [true, true, "far"], "nobody hangs back while fewer than three are on the player: one is beaten, and the third is sent from far to %s (%s); control, that left out: %s" % [b3.few[0][2], b3.few[0], b3.few[1]])
	var h: Dictionary = _hang("")
	_ok(h.off >= 30 and h["in"] > h.off and h.warn > h["in"] and h.warn - h["in"] <= 30 and h.x > 4.0 and h.x <= 5.0, "one who hangs back steps in to strike: half a second at its own distance (%d ticks), on its way in for %d, and its warning begins %d ticks later, %.2f body heights to the side" % [h.off, h["in"] - h.off, h.warn - h["in"], h.x])
	var h0: Dictionary = _hang("step")
	_ok(h0.off < 0 and h0.warn < 0, "  control, without the step it never strikes (%d)" % h0.warn)
	h = _hang("", false, true)
	_ok(h.stays == 30 and h.warn < 0 and h.far > 5.5, "  one whose warning can't begin stays for 30 ticks (%d) and goes back out (%.2f body heights off)" % [h.stays, h.far])
	sw.stepIn.stayTicks = 60
	h = _hang("", false, true)
	sw.stepIn.stayTicks = 30
	_ok(h.stays == 60, "  control, 60 in the data: %d" % h.stays)
	sw.seen.near.asideBh = 3
	h = _hang("", true)
	h0 = _hang("one", true)
	sw.seen.near.asideBh = 5
	_ok(h.at_once == 0 and h.first >= 0 and h.off >= h.first and h.warn > h.off and h0.at_once > 0, "  of two, the second sets off once the first has begun its warning (%d, %d), never both on their way in (%d ticks); control, that left out: %d" % [h.first, h.off, h.at_once, h0.at_once])
	sw.likes = hang
	var far_: Dictionary = _sets(30)
	_ok(far_.timed > 0 and far_.setsTwo == 0 and far_.hungLeast >= 30 and far_.stayMost <= 30, "  in play: %d set off in %d matches, never two at once (%d); the %d who had to hang back first did for %d ticks or more; %d inside at the most" % [far_.sets, far_.n, far_.setsTwo, far_.timed, far_.hungLeast, far_.stayMost])
	sw.stepIn.backTicks = 0
	c = _sets(0)
	sw.stepIn.backTicks = 30
	sw.likes = likes0
	_ok(c.timed > 0 and c.hungLeast < 30, "  control, no time at their own distance asked for: %d (%d of them, in %d matches)" % [c.hungLeast, c.timed, c.n])
	_ok(minf(flat.stepNear, minf(air.stepNear, up.stepNear)) >= 1.99 and maxf(flat.stepOut, maxf(air.stepOut, up.stepOut)) <= 0.0 and flat.steps > 0 and up.steps > 0, "  a step ends inside the box, and no nearer than 2 body heights (%.2f; %.2f inside it or more)" % [minf(flat.stepNear, minf(air.stepNear, up.stepNear)), -maxf(flat.stepOut, maxf(air.stepOut, up.stepOut))])
	sw.stepIn.insideBh = -1
	var past: Dictionary = _places(3.5)
	sw.stepIn.insideBh = 0.25
	_ok(past.stepOut > 0.0, "  control, a step that ends a body height short: %.2f outside" % past.stepOut)
	_ok(_play(11, 1, false, "medium", "kept").hash == on.hash, "the same match with every place worked out afresh each time it's asked for")
	# a post left out
	sw.posts.below["enabled"] = false
	c = _play(11, 1, false, below[0] if not below.is_empty() else "medium", "", below[1] if not below.is_empty() else "")
	sw.posts.below.erase("enabled")
	_ok(not below.is_empty() and not c.held.has("below") and c.held.size() >= 3, "the post below the player can be left out: held %s (the same stretch with it: %s)" % [JSON.stringify(c.held), str(below)])
	# the opening
	sw.openTicks.medium = 36
	c = _play(11, 1, false, "medium")
	sw.openTicks.medium = 24
	_ok(on.hangs == 24 and on.hangLeast == 24 and c.hangs == 36 and c.hangLeast == 36 and stops.hangLeast == 24, "an enemy hangs open after its swing for the swarm's own number: %d to %d ticks at 24, %d to %d at 36; with hits that hold the fight, %d or more" % [on.hangLeast, on.hangs, c.hangLeast, c.hangs, stops.hangLeast])
	# the rear third
	var behind: int = 0
	var nearest: int = 1 << 20
	var nearest0: int = 1 << 20
	for s in [11, 12, 13]:
		var a: Dictionary = _play(s, 1, false, "hard")
		behind += a.rear
		nearest = mini(nearest, a.rearNear)
		nearest0 = mini(nearest0, _play(s, 1, false, "hard", "gap").rearNear)
	var want: int = int(sw.rearGapTicks.hard)
	_ok(behind > 3 and nearest >= want, "no two blows from the rear third at one player nearer than %d ticks (%d of them, %d)" % [want, behind, nearest])
	_ok(nearest0 < want, "  control, that gap left out: %d" % nearest0)
	DirSwarm.setForce(1)
	var g1: int = DirHorde.rearGap()
	DirSwarm.setForce(0)
	var g0: int = DirHorde.rearGap()
	DirSwarm.setForce(-1)
	_ok(g1 == int(sw.rearGapTicks[DirHorde.level()]) and g0 == int(d.play.rear.gapTicks[DirHorde.level()]), "the rear third's gap is the swarm's own while it's on (%d), the lanes' without it (%d)" % [g1, g0])
	# two players, and a run in which the player can fall
	var pair: Dictionary = _play(21, 1, true, "medium")
	_ok(int(pair.seats.get(0, 0)) > 5 and int(pair.seats.get(1, 0)) > 5 and pair.near >= space and pair.least >= int(sw.warningTicks.normal.fodder) and pair.shared == 0 and pair.setsTwo == 0,
		"two players: each is swung at (%d and %d), and the rules hold for each (%d ticks apart at the least, shown for %d; %d set off to step in, never two at once)" % [int(pair.seats.get(0, 0)), int(pair.seats.get(1, 0)), pair.near, pair.least, pair.sets])
	sw.damageMul.hard = [6]
	sw.damageMulTwo.hard = [6]   # (the number while two are up)
	var falls: Dictionary = _play(22, 1, true, "hard", "", "", false)
	sw.damageMul.hard = [1]
	sw.damageMulTwo.hard = [1]
	_ok(falls.downs > 0 and falls.afterDown > 0 and falls.near >= space and falls.shared == 0, "a player goes down in the middle of it (%d), %d swings follow, and the rules still hold (%d ticks apart)" % [falls.downs, falls.afterDown, falls.near])
	d.play.rear.enabled = rear0
	d.swarm.enabled = on0
	print("SWARM CHECK: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)
