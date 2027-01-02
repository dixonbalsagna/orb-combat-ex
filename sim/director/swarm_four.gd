class_name DirSwarmFour
extends RefCounted
## Four enemies on the field when two play (Game Design, docs/design/swarm.md section 4, "How four are dealt"). With three, each of two players had nobody at them nearly half of the time.
## On while the swarm is (DirSwarm) and the match has more enemy places than three: data/fight/horde.json "places", 3 on main. At three nothing here runs and no slot is written.
##  - The places past the third stay empty unless the wave began with two players in: so never for one player, and from the next wave on for a friend who joins during one.
##  - Whoever comes in goes to the player with fewer. Never more than three are at one player.
##  - Nobody stays without: a player with no enemy for crossTicks gets the nearest one that only waits, if the other has two or more and it's within crossBh. Never one that was hit in the last hitTicks.
##  - Once a player is down or has left, three are left at the other from that tick. An empty place is shut first; with four still up, the one of those who only wait that's furthest away turns and flies off.
##    It attacks nobody, is gone once it's out of anybody's picture (goneBh), and comes off the wave. Until it's chosen, the enemies of the player who's down don't turn to the other. The last enemy of a wave
##    stays and fights.
##  - Two enemies of different players don't wait within besideBh of each other: the one that took its post later takes another.
## State: integers beside DirSwarm's, in the same block.

# on a seat (DirSwarm has 180 to 206):
const W_PAY4: int = 207    # DirSwarm.W_PAY for the places past the third, two bits each
const W_ALONE: int = 208   # since when it has had no enemy, on the run's clock, plus 1; 0 it has one
const W_SHUT: int = 209    # on the first seat: the places that stay empty until the next wave, a bit each
# on an enemy (DirSwarm has 180 to 197):
const W_GONE: int = 198    # 1 it's leaving
const W_HIT: int = 199     # when it was last hit, on the run's clock, plus 1
const W_TOOK: int = 200    # when it took its post, on the run's clock, plus 1


static func cfg() -> Dictionary:
	return DirSwarm.cfg().four


static func on(S: SimState) -> bool:
	return S.hordePlaces > SimHorde.PLACES and DirSwarm.on()


static func _without(what: String) -> bool:   # (swarm_four_check's controls: the rule left out)
	return DirSwarm.skipForTests == what


# ---- the places ----

## Whether enemy place k stays empty for now.
static func shut(S: SimState, k: int) -> bool:
	if S.hordePlaces <= SimHorde.PLACES:
		return false
	var i: int = k - SimHorde.seats
	if not DirSwarm.on() or S.horde.size2 == 0:
		return i >= SimHorde.PLACES
	return (DirHorde._tg(DirHorde._keeper(S), W_SHUT) >> i) & 1 == 1


static func _shuts(S: SimState, k: int) -> void:
	var K = DirHorde._keeper(S)
	DirHorde._ts(K, W_SHUT, DirHorde._tg(K, W_SHUT) | (1 << (k - SimHorde.seats)))


static func wave(S: SimState) -> void:
	if on(S):
		DirHorde._ts(DirHorde._keeper(S), W_SHUT, 0)


## Whether the enemy in place k is up and in this fight: coming in, waiting, swinging, open or reeling, and not leaving.
static func live(S: SimState, k: int) -> bool:
	var f = S.fighters[k]
	return not f.out and f.hd.kind != 0 and f.hd.phase >= 1 and f.hd.phase <= 5 and not leaving(f)


## How many of them are at seat s, or on their way to it; here: only those that have arrived.
static func at(S: SimState, s: int, here: bool = false) -> int:
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		n += 1 if live(S, k) and S.horde.mark[k] == s and (not here or S.fighters[k].hd.phase >= 2) else 0
	return n


## Whether one more may go at seat s.
static func room(S: SimState, s: int) -> bool:
	return not on(S) or _without("three") or at(S, s) < SimHorde.PLACES


## Whom the enemy that comes in goes to, or one whose player went down: the player with fewer; on a tie the one whose latest blow was due longest ago, then the lower seat (DirHorde._markFor's order).
static func markFor(S: SimState) -> int:
	var best: int = -1
	var bn: int = 0
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out or P.hd.phase == 7:
			continue
		var n: int = at(S, s)
		if best < 0 or (not _without("three") and (n < bn or (n == bn and P.hd.due < S.fighters[best].hd.due))):
			best = s
			bn = n
	return maxi(0, best)


## Past the leash enemy f goes to the other player only when that one has fewer, and it wasn't hit just now.
static func mayTurn(S: SimState, f, from: int, to: int) -> bool:
	return not on(S) or _without("three") or (at(S, to) < at(S, from) and not _sore(S, f))


# ---- once a tick, before the marks are read (DirHorde.tick) ----

static func tick(S: SimState) -> void:
	if not on(S):
		return
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if not S.fighters[k].out and S.fighters[k].hd.phase == 5:
			wasHit(S, S.fighters[k])
	_three(S)
	_leaves(S)
	_cross(S)


static func wasHit(S: SimState, f) -> void:
	if on(S):
		DirHorde._ts(f, W_HIT, S.horde.t + 1)


## Whether enemy f was hit within the last hitTicks.
static func _sore(S: SimState, f) -> bool:
	var h: int = DirHorde._tg(f, W_HIT)
	return h != 0 and S.horde.t + 1 - h <= int(cfg().hitTicks) and not _without("hit")


## Whether enemy k only waits: no swing of its own on its way, not hit just now, in nobody's hands, and no player's blow on its way to it.
static func _waits(S: SimState, k: int) -> bool:
	var f = S.fighters[k]
	if not live(S, k) or f.hd.phase != 2 or not DirSwarm._idle(f) or f.pr != null or _sore(S, f):
		return false
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if not P.out and P.hd.at != 0 and DirHorde._blowBody(S, P) == f:
			return false
	return true


## The places that aren't shut.
static func _places(S: SimState) -> int:
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		n += 0 if shut(S, k) else 1
	return n


## A player of a wave for two is down or has left, and one more than three may still be on the field.
static func _over(S: SimState) -> bool:
	return S.horde.lone == 1 and S.horde.size2 == 1 and not _without("leave") and _places(S) > SimHorde.PLACES


## Whether the enemies of a player who's down keep their mark for now: until the one who leaves is chosen.
static func holds(S: SimState) -> bool:
	return on(S) and _over(S)


## How many will fly off the field: what a wave for two that goes on for one loses from those still to come is so much less (DirHorde._lone).
static func owed(S: SimState) -> int:
	if not on(S) or not _over(S):
		return 0
	var n: int = 0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		n += 1 if live(S, k) else 0
	return maxi(0, n - SimHorde.PLACES)


## Three places from now on: an empty one is shut, or a beaten one's; with everybody up, the furthest of those who only wait flies off.
static func _three(S: SimState) -> void:
	while _over(S):
		var k: int = -1
		for j in range(SimHorde.seats, SimHorde.placeEnd()):
			if not shut(S, j) and not live(S, j) and not _without("limit"):
				k = j
		if k < 0:
			k = _furthest(S)
			if k < 0:
				return   # (nobody only waits: the first one that will)
			var f = S.fighters[k]
			DirHorde._ts(f, W_GONE, 1)
			DirSwarm._goesBack(f)
			DirSwarm._s(f, DirSwarm.W_POST, 0)
			SimEvents.feed(S, "SWARM", String(f.keys) + " flies off: three are enough for one")
		_shuts(S, k)


## Of the enemies who only wait, the one furthest from the nearest player who's up; the lower slot on a tie; -1 none.
static func _furthest(S: SimState) -> int:
	var best: int = -1
	var far: float = -1.0
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		if shut(S, k) or not _waits(S, k):
			continue
		var d: float = _toNearest(S, S.fighters[k], false)
		if d > far:
			far = d
			best = k
	return best


## How far f is from the nearest player; downToo: one who's down counts as well (the picture is shared with them).
static func _toNearest(S: SimState, f, downToo: bool) -> float:
	var d: float = INF
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if not P.out and (downToo or P.hd.phase != 7):
			d = minf(d, DirBands.dist(f, P))
	return d


# ---- the one who leaves ----

static func leaving(f) -> bool:
	return DirHorde._tg(f, W_GONE) == 1


static func _leaves(S: SimState) -> void:
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or not leaving(f) or f.hd.phase > 5:
			continue
		if S.horde.up <= 1 and not _without("stay"):
			DirHorde._ts(f, W_GONE, 0)   # the last one of the wave: it turns back and fights
			SimEvents.feed(S, "SWARM", String(f.keys) + " comes back: nobody else is left")
		elif f.hd.phase == 2 and (_toNearest(S, f, true) >= float(cfg().goneBh) * DirBands.BH or _without("atonce")):
			DirHorde.leaves(S, k)


## Its stick: straight away from its player, flat out, a little upward (DirSwarm.play).
static func fly(S: SimState, f, P, i: SimIntent) -> void:
	var x: float = SimWrap.sdx(P.x, f.x)
	i.mx = 1.0 if x > 0.0 or (x == 0.0 and f.face > 0.0) else -1.0
	i.my = 0.25
	DirWalls.steer(S, f, i)


# ---- nobody stays without ----

static func _cross(S: SimState) -> void:
	var t: int = S.horde.t + 1
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out or P.hd.phase != 2 or S.horde.rest > 0 or S.horde.size2 == 0 or S.horde.lone == 1 or at(S, s, true) > 0:
			DirHorde._ts(P, W_ALONE, 0)
			continue
		if DirHorde._tg(P, W_ALONE) == 0:
			DirHorde._ts(P, W_ALONE, t)
		if t - DirHorde._tg(P, W_ALONE) < int(cfg().crossTicks) or at(S, s) > 1 or _without("crossing"):
			continue
		var best: int = -1
		var bd: float = float(cfg().crossBh) * DirBands.BH
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			if S.horde.mark[k] == s or not _waits(S, k) or at(S, S.horde.mark[k], true) < 2:
				continue
			var d: float = DirBands.dist(S.fighters[k], P)
			if d <= bd and (best < 0 or d < bd):
				bd = d
				best = k
		if best >= 0:
			S.horde.mark[best] = s   # (its post with the other is free from this tick: DirSwarm._due)
			SimEvents.feed(S, P.name + " SWARM", String(S.fighters[best].keys) + " comes over: nobody was there")


# ---- two players' enemies side by side ----

static func took(S: SimState, f) -> void:
	if on(S):
		DirHorde._ts(f, W_TOOK, S.horde.t + 1)


## Whether an enemy of another player waits within besideBh of player P's post n. held: enemy k stands there already, and only those who took theirs before it count.
static func beside(S: SimState, P, n: int, k: int, held: bool) -> bool:
	if not on(S) or _without("beside"):
		return false
	var s: int = S.fighters.find(P)
	var w: PackedFloat64Array = DirSwarm._rests(S, P, n, k)
	var mine: int = DirHorde._tg(S.fighters[k], W_TOOK)
	var kept = DirSwarm._m   # (what was worked out for P's own enemies doesn't hold for the other player's)
	DirSwarm._m = null
	var near: bool = false
	for j in range(SimHorde.seats, SimHorde.placeEnd()):
		var q: int = S.horde.mark[j]
		if near or j == k or q == s or not live(S, j) or S.fighters[j].hd.phase != 2 or DirSwarm.post(S, j) < 0 or S.fighters[q].out:
			continue
		var its: int = DirHorde._tg(S.fighters[j], W_TOOK)
		if held and (its > mine or (its == mine and j > k)):
			continue
		var v: PackedFloat64Array = DirSwarm._rests(S, S.fighters[q], DirSwarm.post(S, j), j)
		near = SimDetMath.hypot(SimWrap.sdx(SimWrap.wrap(w[0]), SimWrap.wrap(v[0])), w[1] - v[1]) < float(cfg().besideBh) * DirBands.BH
	DirSwarm._m = kept
	return near
