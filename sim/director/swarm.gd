class_name DirSwarm
extends RefCounted
## Pile-On as a swarm (Game Design, docs/design/swarm.md; Orb, 1 January 2027: the enemies "should try to overwhelm the player with attacks", "rather than taking turns", "like clockwork").
## Behind data/fight/horde.json swarm.enabled, off on main. Off, nothing here runs, no slot is written, and the pack plays as it did: one circle on the match's clock, and lanes (DirHorde.aiInput, _lane).
##  - No lanes. Every enemy in reach may attack. Each has only its own rest after its own swing (restTicks), drawn a quarter shorter or longer, so no beat forms. Two from one side of
##    a player start at least sameSide.ticks apart.
##  - Posts, where the circle was. An enemy that isn't attacking holds a post: a place of its own round its player, each with a small movement of its own at a pace of its own. No two enemies of one
##    player hold the same post, and at most two stand on the side it faces. One of a player's enemies changes post at a time; when the player turns round they're dealt out again, each the nearest.
##  - The step into the picture. A post outside what the player's picture surely shows (seen) is for hanging back: from there nobody strikes. The one who holds it comes in along its own line to just inside, at
##    the pace it waits at, strikes from there and goes back. One at a time for each player (_steps).
##  - Who attacks. Every few ticks, for each player in seat order: one that has waited longest past waitTicks; else the best of the candidates, by whole-number scores.
##  - First decided, then shown. Who attacks, whom and from where is fixed play.leadTicks before its warning starts (startsAt), and only called off if that enemy is hit, down or gone, or its player is. So another PC's
##    late input never changes a warning that has already been heard (net/lan.gd LAN_AHEAD).
##  - A cut-in. The player strikes one enemy twice, and another comes from its own post. It has a rest of its own.
##  - Payback. The one that comes in for a beaten enemy comes from the side the beaten one flew to, and is chosen as it arrives.
##  - A change of form is respected: none of a player's own enemies lands a blow while the player is held in it, and what was under way breaks off.
## What stands (docs/design/swarm.md, "These stay"): a wind-up starts where its player can see it (seen), its warning is never shortened, no two blows land on one player within play.spacingTicks, a blow
## from the rear third is warned, and one at a time within rearGapTicks; 24 ticks open after a swing; one who waits is slow.
## State: integers in the horde's own block of act.dirI (DirHorde._tg, _ts), hashed with the rest. Draws are keyed on the match's seed and the run's tick, never from the match's stream.

# on a seat:
const W_CUT: int = 180     # the tick the next cut-in may begin, plus 1
const W_CHG: int = 181     # the tick the next change of post may begin, plus 1
const W_AHEAD: int = 182   # the way its enemies' posts take as ahead: 1 the way x grows, 2 the other; 0 not set yet
const W_RN: int = 183      # how many swings at it were decided: the next goes into W_RING at this one's place
const W_SB: int = 184      # the enemy it struck last, plus 1
const W_ST: int = 185      # ... when, plus 1
const W_SN: int = 186      # ... how many times running, each within cutIn.withinTicks of the last
const W_PAY: int = 187     # three of them, one a place: the side the enemy it beat there flew to, 1 the way x grows, 2 the other; 0 none
const W_LAST: int = 190    # the enemy that attacked it last, plus 1
const W_FORM: int = 191    # the first tick it moves again after a change of form, plus 1
const W_HIGH: int = 192    # 1 it's high up: nobody waits above it
const W_OFF: int = 193     # the match's ticks less the run's, plus 1: it grows while a blow's hit-stop (or a pause) holds everybody
const W_RING: int = 194    # RING times three: the last swings decided at it, each the tick its warning starts, plus 1, and where its enemy stood from the player, in units
const RING: int = 4
const W_APART: int = 206   # 1 the players are apart: the picture shows less to either side of each (seen.apart)
# on an enemy:
const W_POST: int = 180    # its post, by its number in POSTS, plus 1; 0 none
const W_SEAT: int = 181    # the seat that post is at, plus 1
const W_SINCE: int = 182   # when it came in or its last opening ended, plus 1
const W_MOVE: int = 183    # its movement's period, ticks
const W_PHASE: int = 184   # ... and where in it it began
const W_AGAIN: int = 185   # 1 after a swing of its own: it may take another post
const W_COMES: int = 186   # it came in for an enemy that seat beat, and hasn't attacked it yet: the seat, plus 1; less than 0 while the swing that pays it back is shown
const W_HOW: int = 187     # the swing in hand, or the last: by its number in HOW
const W_GO: int = 188      # 1 it's on its way in (the swing in hand)
const W_SIDE: int = 189    # the way that was ahead when it took its post (W_AHEAD's numbers): the post stays there
const W_START: int = 190   # a swing decided on: the tick its warning starts, plus 1; 0 none
const W_LAND: int = 191    # ... the tick its blow is due
const W_TO: int = 192      # ... the seat it's for, plus 1
const W_REAR: int = 193    # ... 1 from the rear third
const W_CUTS: int = 194    # ... 1 it used up the turn to cut in, whatever else spoke for it
const W_STEP: int = 195    # it steps into the picture to strike: the tick its warning must have begun by, plus 1 (it goes back otherwise); 0 it doesn't
const W_THERE: int = 196   # ... 1 it's there, and stays until its swing is over or it goes back
const W_BACK: int = 197    # since when it has been at its own distance, plus 1; 0 it hasn't, or it set off since; once that's stepIn.backTicks it stands, however near the player comes

const POSTS: Array = ["close", "off", "shoulder", "above", "below", "far"]
const ROW: Array = [0, 1, 5]   # the ones straight ahead: no more than rowMost of a player's enemies in these
const HOW: Array = ["", "single", "waited", "cut_in", "payback"]
const COAST: float = 0.0008   # the share of its speed a body with its stick at rest keeps after a second (DirHorde.COAST, SimFighter.stepFighter's own)


static var _force: int = -1   # tools and the trial: -1 the data's switch, 0 off, 1 on
static var skipForTests: String = ""   # swarm_check's negative controls alone: the rule left out ("space", "warning", "gap", "share", "payback", "row", "form", "freeze", "side", "wait", "step", "one", "kept", "late", "back")


static var _m = null   # while one player's turn in tick, or one enemy's place in play, is worked out: what was worked out already (the pack, a place, whether it's open, the roof). Nothing moves meanwhile. Never state


static func cfg() -> Dictionary:
	return SimHorde.data().get("swarm", {})


static func on() -> bool:
	return cfg().get("enabled", false) == true if _force < 0 else _force == 1


static func setForce(v: int) -> void:
	_force = v


static func _g(f, k: int) -> int:
	return DirHorde._tg(f, k)


static func _s(f, k: int, v: int) -> void:
	DirHorde._ts(f, k, v)


## A number of the match's level: {"easy", "medium", "hard"}.
static func _lv(d: Dictionary):
	return d[DirHorde.level()]


## 0 up to n - 1, for slot k on this tick.
static func _draw(S: SimState, what: String, n: int, k: int) -> int:
	return int(floor(SimRng.keyed(int(S.game.seed), what, S.horde.t * 64 + k) * float(n)))


# ---- the numbers Game Design's page sets ----

## The gap between two blows from the rear third at one player (DirHorde.rearGap, while this is on).
static func rearGap() -> int:
	return int(_lv(cfg().rearGapTicks))


## How long a swing of this kind is shown: the page's, and with the host's slower attacks the longer one. That is all "slower" does here: its gaps and its damage aren't read.
static func warning(S: SimState, kind: int, behind: bool) -> int:
	var c: Dictionary = cfg().warningTicks
	var by: Dictionary = c.slower if S.pace == "slower" else c.normal
	var w: int = int(by[SimHorde.KINDS[kind]])
	return maxi(w, int(by.behind)) if behind else w


## An enemy's own rest after its own swing: less with two players up, and a quarter shorter or longer by the seed.
static func _rest(S: SimState, f) -> int:
	var c: Dictionary = cfg().restTicks
	var two: bool = DirHorde.two(S)
	var n: int = int(_lv((c.fourSlower if DirSwarmFour.on(S) and S.pace == "slower" else c.two) if two else c.one))
	var part: int = int(round(float(n) * float(c.part)))
	return n - part + _draw(S, "swarm.rest", 2 * part + 1, S.fighters.find(f))


## What an enemy's blow takes: the file's own for its kind (never a pace set's), by the level and by how many waves the run has (the last number for a longer one). While two are up it has numbers of its own
## (damageMulTwo); it counts who is up at the blow itself, so the next one after a player goes down is one player's already.
static func damage(S: SimState, f) -> float:
	SimHorde.data()
	var by: Array = _lv(cfg().damageMulTwo if DirHorde.two(S) and DirHorde.ups(S) >= 2 else cfg().damageMul)
	return float(SimHorde._d.pack[SimHorde.KINDS[f.hd.kind]].blow.damage) * float(by[clampi(DirHorde.runCount(S) - 1, 0, by.size() - 1)])


## How long an enemy hangs open after its swing (DirHorde._strike, while this is on).
static func openTicks() -> int:
	return int(_lv(cfg().openTicks))


## How long before its warning starts who attacks is fixed.
static func lead() -> int:
	return int(SimHorde.data().play.leadTicks)


## The tick on which the warning of the swing decided for enemy f starts; -1 with none decided (it's swinging already, was hit, is down or gone). For Camera. Until then it waits at its post, or hangs open
## for a last few ticks after its swing before.
static func startsAt(f) -> int:
	return _g(f, W_START) - 1


# ---- what DirHorde tells ----

## Seat A's blow landed on enemy M.
static func struck(S: SimState, A, M) -> void:
	var m: int = S.fighters.find(M) + 1
	var again: bool = _g(A, W_SB) == m and S.tick - (_g(A, W_ST) - 1) <= int(cfg().cutIn.withinTicks)
	_s(A, W_SN, _g(A, W_SN) + 1 if again else 1)
	_s(A, W_SB, m)
	_s(A, W_ST, S.tick + 1)
	DirSwarmFour.wasHit(S, M)


## Seat A beat the enemy in place k (broke it open, or felled it), and it flies off: M, in the place it has now. With no speed across it counts as the side of A it's on.
static func beat(S: SimState, A, k: int, M) -> void:
	if A == null or A.hd == null or A.hd.kind != 0 or k < SimHorde.seats or k >= SimHorde.placeEnd():
		return
	if _g(A, W_SB) == k + 1:
		_s(A, W_SB, S.fighters.find(M) + 1)   # (the next blow on it is still a blow on the same one)
	var to: float = SimWrap.sdx(M.x, M.rush.px) if M.rush != null and M.rush.tgt == null else M.vx
	if absf(to) < 1.0:
		to = SimWrap.sdx(A.x, M.x)
	_owes(A, k, 1 if to >= 0.0 else 2)


## The side the enemy coming in at place k for player P comes from: where the last one P beat there flew; 0.0, nobody's (the first of a wave, or one that comes in for the other player).
static func side(S: SimState, P, k: int) -> float:
	var v: int = _owed(P, k)
	_forget(S, k)
	if v == 0 or not bool(cfg().payback.enabled) or skipForTests == "payback":
		return 0.0
	return 1.0 if v == 1 else -1.0


static func _forget(S: SimState, k: int) -> void:
	for s in range(SimHorde.seats):
		if _owed(S.fighters[s], k) != 0:
			_owes(S.fighters[s], k, 0)


## The side W_PAY has for place k at player P; the places past the third (DirSwarmFour) share a slot of their own, two bits each.
static func _owed(P, k: int) -> int:
	var i: int = k - SimHorde.seats
	return _g(P, W_PAY + i) if i < SimHorde.PLACES else (_g(P, DirSwarmFour.W_PAY4) >> (2 * (i - SimHorde.PLACES))) & 3


static func _owes(P, k: int, v: int) -> void:
	var i: int = k - SimHorde.seats
	if i < SimHorde.PLACES:
		_s(P, W_PAY + i, v)
		return
	var b: int = 2 * (i - SimHorde.PLACES)
	_s(P, DirSwarmFour.W_PAY4, (_g(P, DirSwarmFour.W_PAY4) & ~(3 << b)) | (v << b))


## A wave starts: nobody in it comes in for one of the last wave's.
static func wave(S: SimState) -> void:
	DirSwarmFour.wave(S)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		_forget(S, k)


## Enemy f's swing is over: it landed, missed or was spoiled. Its own rest counts from the end of its opening (open ticks from now).
static func over(S: SimState, f, open: int) -> void:
	_s(f, W_START, 0)
	_goesBack(f)
	var rest: int = S.tick + open + _rest(S, f)
	f.hd.ready = rest
	_s(f, W_SINCE, S.tick + open + 1)
	_s(f, W_AGAIN, 1)


## Enemy f has arrived beside its player: it takes a post, and with payback it attacks at once, or as soon as the rules let it.
static func arrived(S: SimState, f) -> void:
	f.hd.ready = S.tick
	_s(f, W_SINCE, S.tick + 1)
	var P = DirBrawl.rivalOf(S, f)
	_take(S, P, S.fighters.find(P), f)
	if _g(f, W_COMES) == S.fighters.find(P) + 1 and _may(S, f, P):   # (not at the other player, if it was sent there on its way in)
		_decide(S, f, P, 4)


## Player P begins to change form and is held still for that many ticks (DirExchange._transforms): every swing of its own enemies breaks off where it is, and costs them nothing. None starts again before
## P can move.
static func changes(S: SimState, P, ticks: int) -> void:
	if P.hd == null or P.hd.kind != 0 or skipForTests == "form":
		return
	_s(P, W_FORM, S.tick + ticks + 2)
	var s: int = S.fighters.find(P)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or S.horde.mark[k] != s:
			continue
		_goesBack(f)
		if f.hd.phase != 3 and _g(f, W_START) == 0:
			continue
		if _g(f, W_REAR) == 1:
			P.hd.ready = mini(P.hd.ready, S.tick)   # (its turn from behind wasn't used)
		if f.hd.phase == 3:
			f.hd.phase = 2
			f.hd.at = 0
			SimFx.cue(S, f, "horde_off", String(P.keys), "form")
			_s(f, W_COMES, absi(_g(f, W_COMES)))   # (what it came in to pay back is owed again)
		if _g(f, W_CUTS) == 1:
			_s(P, W_CUT, 0)
		f.hd.ready = S.tick
		_s(f, W_START, 0)


# ---- once a tick, before the pack's own loop (DirHorde.tick) ----

static func tick(S: SimState) -> void:
	_held(S)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		_due(S, k)
		_stepping(S, k)
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		if P.out or P.hd.phase != 2:
			continue
		_m = {} if skipForTests != "kept" else null
		_apart(S, P, s)
		var h: float = DirFinish.over(S, P) / DirBands.BH
		if h >= float(cfg().high.fromBh) or h <= float(cfg().high.backBh):
			_s(P, W_HIGH, 1 if h >= float(cfg().high.fromBh) else 0)
		var grid: bool = S.horde.t % int(cfg().everyTicks) == 0
		if grid:
			_ahead(S, P, s)
			_posts(S, P, s)
			_steps(S, P, s)
		if grid or _cutDue(S, P):
			_pick(S, P, s, grid)
	_m = null


## A blow's hit-stop holds everybody while the match's ticks go on: every swing decided on or under way moves on by as much, so its warning stays whole, it has its whole way in, and the blows stay as far
## apart; and so does the end of a change of form.
static func _held(S: SimState) -> void:
	for s in range(SimHorde.seats):
		var P = S.fighters[s]
		var off: int = S.tick - S.horde.t + 1
		var by: int = off - _g(P, W_OFF) if _g(P, W_OFF) != 0 else 0
		if by != 0 or _g(P, W_OFF) == 0:
			_s(P, W_OFF, off)
		if by <= 0 or skipForTests == "freeze":
			continue
		for w in [W_FORM, W_CUT, W_CHG]:
			if _g(P, w) - 1 > S.tick - by:
				_s(P, w, _g(P, w) + by)
		_s(P, W_ST, _g(P, W_ST) + by if _g(P, W_ST) != 0 else 0)
		var any: bool = false
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if not f.out and S.horde.mark[k] == s:   # (an opening, a rest and the wait, too)
				f.hd.t += by if f.hd.phase == 4 else 0
				f.hd.ready += by if f.hd.ready > S.tick - by else 0
				for w in [W_SINCE, W_STEP, W_BACK]:
					if _g(f, w) != 0:
						_s(f, w, _g(f, w) + by)
			if _g(f, W_START) != 0 and _g(f, W_TO) == s + 1:
				_s(f, W_START, _g(f, W_START) + by)
				_s(f, W_LAND, _g(f, W_LAND) + by)
			elif f.hd.phase == 3 and not f.out and S.horde.mark[k] == s:
				f.hd.at += by
			else:
				continue
			any = true
		for n in range(RING):
			if _g(P, W_RING + n * 3) - 1 > S.tick - by:
				_s(P, W_RING + n * 3, _g(P, W_RING + n * 3) + by)
		P.hd.due += by if any else 0
		P.hd.ready += by if P.hd.ready > S.tick - by else 0


## Enemy k's swing that was decided on: its warning starts on its tick. Called off if it was hit since, or it's down or gone, or its player is; or if its player has flown on meanwhile and it would start
## outside the picture.
static func _due(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	if _g(f, W_POST) != 0 and _g(f, W_SEAT) != S.horde.mark[k] + 1:
		_s(f, W_POST, 0)   # (it goes at the other player now: its post there is free for good)
	if _g(f, W_START) == 0:
		return
	var P = S.fighters[_g(f, W_TO) - 1]
	if f.out or (f.hd.phase != 2 and f.hd.phase != 4) or S.horde.mark[k] != _g(f, W_TO) - 1 or P.out or P.hd.phase != 2:
		off(S, f)
	elif S.tick >= _g(f, W_START) - 1 and f.hd.phase == 2:
		if bool(cfg().seen.lookAgain) and skipForTests != "late" and not (_inBox(f, P, 0.0) and _inBox(f, P, SimConst.DT)):
			off(S, f)
			return
		if not _sideAgain(S, f, P):
			off(S, f)
			return
		_s(f, W_START, 0)
		_start(S, f, P)


## The swing decided on for enemy f is called off before its warning, so nothing was shown: its player's turn from behind and the turn to cut in are there again. DirHorde._spoil asks it too, for one that's
## hit, felled or broken open: a body that's put away forgets what it was about to do.
static func off(S: SimState, f) -> void:
	if _g(f, W_START) == 0:
		return
	var P = S.fighters[_g(f, W_TO) - 1]
	var mine: Array = range(RING).filter(func(n): return _g(P, W_RING + n * 3) == _g(f, W_START))
	if mine.size() == 1:   # (nor does it keep another from that side waiting; with a second one due on the same tick it can't be told whose is whose, and both stay)
		_s(P, W_RING + int(mine[0]) * 3, 0)
	_s(f, W_START, 0)
	if _g(f, W_REAR) == 1:
		P.hd.ready = mini(P.hd.ready, S.tick)
	if _g(f, W_CUTS) == 1:
		_s(P, W_CUT, 0)


## Enemy k's step into the picture: it's there once it stands inside the box, and its warning has stayTicks from then to begin; else it goes back. So it does when it's hit, or its player is down or gone. And
## since when it has been at its own distance.
static func _stepping(S: SimState, k: int) -> void:
	var f = S.fighters[k]
	var n: int = post(S, k)
	var P = S.fighters[S.horde.mark[k]] if not f.out and S.horde.mark[k] >= 0 and S.horde.mark[k] < SimHorde.seats else null
	if _g(f, W_STEP) != 0 or _g(f, W_THERE) == 1:
		if P == null or (f.hd.phase != 3 and (f.hd.phase != 2 or n < 0 or P.out or P.hd.phase != 2)):
			_goesBack(f)
		elif _g(f, W_STEP) != 0 and _g(f, W_THERE) == 0 and _inBox(f, P, 0.0) and _onLine(S, f, P, n, k):
			_s(f, W_THERE, 1)
			_s(f, W_STEP, S.tick + int(cfg().stepIn.stayTicks) + 1)
		elif _g(f, W_STEP) != 0 and S.tick >= _g(f, W_STEP) - 1 and _g(f, W_START) == 0:
			_goesBack(f)
			_s(f, W_BACK, 0)
		return
	if P == null or n < 0 or f.hd.phase != 2:
		if _g(f, W_BACK) != 0:
			_s(f, W_BACK, 0)
	elif _back(f, P, n):
		if _g(f, W_BACK) == 0:
			_s(f, W_BACK, S.tick + 1)
	elif _g(f, W_BACK) != 0 and not _rested(S, f):
		_s(f, W_BACK, 0)


## Whether f is on the line its step comes in along, give or take 60 degrees seen from P: not behind or over P, on its way round to there.
static func _onLine(S: SimState, f, P, n: int, k: int) -> bool:
	var v: PackedFloat64Array = _within(S, P, _rests(S, P, n, k), f.z)
	var vx: float = v[0] - P.x
	var vy: float = v[1] - P.y
	var x: float = SimWrap.sdx(P.x, f.x)
	var y: float = f.y - P.y
	return x * vx + y * vy > 0.5 * SimDetMath.hypot(x, y) * SimDetMath.hypot(vx, vy)


static func _goesBack(f) -> void:
	for w in [W_STEP, W_THERE]:
		if _g(f, w) != 0:
			_s(f, w, 0)


## Whether enemy f is as far from P as post n is on open ground, less backBh.
static func _back(f, P, n: int) -> bool:
	var p: Dictionary = cfg().posts[POSTS[n]]
	return DirBands.dist(f, P) >= (SimDetMath.hypot(float(p.at[0]), float(p.at[1])) - float(cfg().stepIn.backBh)) * DirBands.BH


## One whose post is outside the picture sets off into it: the one who has waited longest, so late that its rest is over as it gets there, and not before it has been at its own distance for backTicks (one who pays
## a beaten friend back is only just coming in). The next sets off once the one before has begun its warning.
static func _steps(S: SimState, P, s: int) -> void:
	if skipForTests == "step":
		return
	var all: Array = _pack(S, s)
	for k in all:
		if _g(S.fighters[k], W_STEP) != 0 and skipForTests != "one":
			return
	for k in all:
		var f = S.fighters[k]
		var n: int = post(S, k)
		if f.hd.phase != 2 or n < 0 or not _idle(f) or not _outside(S, P, n, k) or not (_rested(S, f) or _g(f, W_COMES) == s + 1):
			continue
		if _inBox(f, P, 0.0) and _rested(S, f):
			continue   # (the player has come to it: it may strike from there)
		var to: PackedFloat64Array = _within(S, P, _rests(S, P, n, k), f.z)
		var way: int = _ticks(S, f, SimDetMath.hypot(SimWrap.sdx(f.x, SimWrap.wrap(to[0])), to[1] - f.y))
		var start: int = S.tick + way + lead()
		if start < maxi(f.hd.ready, _g(P, W_FORM) - 1) or _sided(f, P, start):
			continue   # (not rested yet by the time it's there, or another swing from that side is too near)
		_s(f, W_STEP, S.tick + way + int(cfg().stepIn.stayTicks) + 1)
		_s(f, W_BACK, 0)
		SimEvents.feed(S, P.name + " SWARM", String(f.keys) + " steps in from " + POSTS[n])
		return


## Whether enemy f has been at its own distance long enough to be seen hanging back, or has waited past the bar (so a player who keeps on its heels doesn't hold it off for good).
static func _rested(S: SimState, f) -> bool:
	if _g(f, W_BACK) != 0 and S.tick - (_g(f, W_BACK) - 1) >= int(cfg().stepIn.backTicks):
		return true
	return _g(f, W_SINCE) != 0 and S.tick - (_g(f, W_SINCE) - 1) >= int(_lv(cfg().waitTicks))


## Whether enemy f may strike from where it is: always from a post inside the picture; from one outside it only once it has stepped in, and in time; or when the player has come to where it hangs back.
static func _from(S: SimState, f, P, start: int) -> bool:
	if skipForTests == "step":
		return true
	if _g(f, W_STEP) != 0:
		return _g(f, W_THERE) == 1 and start <= _g(f, W_STEP) - 1
	var k: int = S.fighters.find(f)
	var n: int = post(S, k)
	return n < 0 or not _outside(S, P, n, k) or _rested(S, f) or _g(f, W_COMES) == S.fighters.find(P) + 1


## The way the posts take as ahead turns with the player, and they're dealt out again.
static func _ahead(S: SimState, P, s: int) -> void:
	var v: int = 1 if P.face >= 0.0 else 2
	if _g(P, W_AHEAD) != v:
		var was: int = _g(P, W_AHEAD)
		_s(P, W_AHEAD, v)
		if was != 0:
			for k in _pack(S, s):
				if S.fighters[k].hd.phase == 2 and _g(S.fighters[k], W_START) == 0:
					_goesBack(S.fighters[k])   # (on its way in, or there: it would come from behind now)
			_deal(S, P, s)


## Player s's enemies that are in the fight, whatever they're doing: those who have waited longest first, then the lower slot.
static func _pack(S: SimState, s: int) -> Array:
	if _m != null and _m.has("pack"):
		return _m.pack
	var out: Array = []
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if not f.out and f.hd.kind != 0 and f.hd.phase >= 2 and f.hd.phase <= 5 and S.horde.mark[k] == s and not DirSwarmFour.leaving(f):
			out.append(k)
	out.sort_custom(func(a, b): return _older(S, a, b))
	if _m != null:
		_m.pack = out
	return out


static func _older(S: SimState, a: int, b: int) -> bool:
	var ta: int = _g(S.fighters[a], W_SINCE)
	var tb: int = _g(S.fighters[b], W_SINCE)
	return ta < tb or (ta == tb and a < b)


## Whether enemy f may be sent to another post: not while its swing is decided on or under way, or it steps in for one.
static func _idle(f) -> bool:
	return f.hd.phase != 3 and _g(f, W_START) == 0 and _g(f, W_STEP) == 0


## Posts: one without a post takes the best free one; then one enemy at the most changes: one whose post is shut (a building stands there, or the player went up or came down), or one after its own swing.
static func _posts(S: SimState, P, s: int) -> void:
	var all: Array = _pack(S, s)
	for k in all:
		if post(S, k) < 0 or (_g(S.fighters[k], W_SIDE) != _g(P, W_AHEAD) and _idle(S.fighters[k])):   # (none yet, or one left over from before the player turned)
			_take(S, P, s, S.fighters[k])
	if S.tick < _g(P, W_CHG) - 1:
		return
	for want in [0, 1]:   # (a shut post first)
		for k in all:
			var f = S.fighters[k]
			if f.hd.phase != 2 or not _idle(f) or (want == 1 and _g(f, W_AGAIN) == 0) or (want == 0 and _open(S, P, post(S, k), k)):
				continue
			var had: int = post(S, k)
			_take(S, P, s, f)
			if post(S, k) != had:
				_s(P, W_CHG, S.tick + int(cfg().change.restTicks) + 1)
				return


## Enemy k's post at the seat it marks now, or -1.
static func post(S: SimState, k: int) -> int:
	var f = S.fighters[k]
	return _g(f, W_POST) - 1 if _g(f, W_SEAT) == S.horde.mark[k] + 1 else -1


## ... and where that is, one number for each of the twelve places (six, on either side): what no two share.
static func spot(S: SimState, k: int) -> int:
	var n: int = post(S, k)
	return n + (POSTS.size() if _g(S.fighters[k], W_SIDE) == 2 else 0) if n >= 0 else -1


## The posts other enemies of player s hold on the side that's ahead now (busy: only those of the ones who attack), and how many of those stand in the row: [post -> true, count].
static func _used(S: SimState, P, s: int, but: int, busy: bool = false) -> Array:
	var used: Dictionary = {}
	var row: int = 0
	for j in _pack(S, s):
		if j != but and post(S, j) >= 0 and _g(S.fighters[j], W_SIDE) == _g(P, W_AHEAD) and not (busy and _idle(S.fighters[j])):
			used[post(S, j)] = true
			row += 1 if ROW.has(post(S, j)) else 0
	return [{} if skipForTests == "share" else used, 0 if skipForTests == "row" or skipForTests == "share" else row]


## Enemy f takes the best post no other enemy of this player holds: what its kind likes (likes, the first best), less for the one it has just held, and a little by chance. Whole numbers; the earlier
## in its kind's list on a tie. A shut post counts for less than any open one, so there's always one: three enemies and six posts.
static func _take(S: SimState, P, s: int, f) -> void:
	var k: int = S.fighters.find(f)
	var c: Dictionary = cfg().score
	var likes: Array = cfg().likes[SimHorde.KINDS[f.hd.kind]]
	var held: int = post(S, k) if _g(f, W_SIDE) == _g(P, W_AHEAD) else -1
	var u: Array = _used(S, P, s, k)
	var best: int = -1
	var top: int = -(1 << 30)
	for i in range(likes.size()):
		var n: int = POSTS.find(likes[i])
		if u[0].has(n) or (ROW.has(n) and u[1] >= int(cfg().rowMost)) or not bool(cfg().posts[POSTS[n]].get("enabled", true)):
			continue
		var v: int = -int(c.like) * i + _draw(S, "swarm.post", int(c.chance) + 1, k * 8 + n)
		if not _clear(S, P, n, k):
			v -= 1000
		elif _few(S, P, n, k):
			v -= 500   # (with no place inside to be had, rather out there than in a house)
		elif n == held:
			v -= int(c.again)
		if v > top:
			top = v
			best = n
	_s(f, W_AGAIN, 0)
	if best == held and held >= 0:
		return
	_sets(S, P, s, f, best)


static func _sets(S: SimState, P, s: int, f, n: int) -> void:
	var k: int = S.fighters.find(f)
	_s(f, W_POST, n + 1)
	_s(f, W_SEAT, s + 1)
	_s(f, W_SIDE, _g(P, W_AHEAD))
	_s(f, W_AGAIN, 0)
	if _g(f, W_BACK) != 0 and not _back(f, P, n):
		_s(f, W_BACK, 0)   # (this one is further out: it hasn't hung there yet)
	var per: Array = cfg().moveTicks
	_s(f, W_MOVE, int(per[0]) + _draw(S, "swarm.move", int(per[1]) - int(per[0]) + 1, k))
	_s(f, W_PHASE, _draw(S, "swarm.phase", 64, k))
	SimFx.cue(S, f, "horde_post", POSTS[n] if n >= 0 else "", String(P.keys))   # (for the waiting poses)


## The player has turned round: the posts are dealt out again among those who aren't attacking, the nearest pair of an enemy and a post first, so nobody goes further than it has to.
static func _deal(S: SimState, P, s: int) -> void:
	var who: Array = _pack(S, s).filter(func(k): return _idle(S.fighters[k]))
	var pairs: Array = []   # [what it's sorted by: shut or not, then whole units off, then slot and post; slot; post]
	for k in who:
		var f = S.fighters[k]
		for n in range(POSTS.size()):
			if not bool(cfg().posts[POSTS[n]].get("enabled", true)):
				continue
			var to: PackedFloat64Array = _rests(S, P, n, k)
			var off: int = int(round(SimDetMath.hypot(SimWrap.sdx(f.x, SimWrap.wrap(to[0])), to[1] - f.y)))
			pairs.append([((0 if _open(S, P, n, k) else 1 << (30 if _clear(S, P, n, k) else 31)) + off) * 64 + k * 8 + n, k, n])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var done: Dictionary = {}
	var u: Array = _used(S, P, s, -1, true)   # (what those who attack hold on this side; the others' posts are on the side before)
	var taken: Dictionary = u[0]
	var row: int = u[1]
	for e in pairs:
		if done.has(e[1]) or taken.has(e[2]) or (ROW.has(e[2]) and row >= int(cfg().rowMost)):
			continue
		done[e[1]] = true
		taken[e[2]] = true
		row += 1 if ROW.has(e[2]) else 0
		_sets(S, P, s, S.fighters[e[1]], e[2])
	_s(P, W_CHG, S.tick + int(cfg().change.restTicks) + 1)


## How low player P's enemy k should wait, 0 to 1: high over the ground or the water everybody does, a little at first (high.fromBh to fullBh); over a town two of every three do (the fold's lean,
## DirHorde._leanRoof). So the pack brings a player down again.
static func _lower(S: SimState, P, k: int) -> float:
	if _m == null:
		return _lowest(S, P, k)
	if not _m.has(k):
		_m[k] = _lowest(S, P, k)
	return _m[k]


static func _lowest(S: SimState, P, k: int) -> float:
	var c: Dictionary = cfg().high
	var h: float = clampf((DirFinish.over(S, P) / DirBands.BH - float(c.fromBh)) / maxf(float(c.fullBh) - float(c.fromBh), 0.01), 0.0, 1.0)
	return 1.0 if h < 1.0 and DirHorde._foldSide(S, P, k) != 0.0 and not is_nan(DirHorde._leanRoof(S, P)) else h


## Where post n is round player P for its enemy k, at part u of its own movement (-1 to 1), ah the way that's ahead (W_AHEAD's numbers): [x, unwrapped, y]. Over the ground and the water; over a town no
## lower than the fold's floor over the roofs (roof.fold.floorBh), unless P is lower; and never nearer P than play.crowdBh's first number. A place under the player (atLow) only where there's room for it:
## lifted by a roof it would lie straight behind.
static func at(S: SimState, P, n: int, u: float, k: int, ah: int) -> PackedFloat64Array:
	var p: Dictionary = cfg().posts[POSTS[n]]
	var low: float = _lower(S, P, k)
	var way: float = -1.0 if ah == 2 else 1.0
	var z: float = S.fighters[k].z
	var v: PackedFloat64Array
	if p.has("atLow") and (_g(P, W_HIGH) == 1 or low > 0.0):
		v = _floored(S, P, z, way * (float(p.atLow[0]) + u * float(p.move[0])), float(p.atLow[1]) + u * float(p.move[1]))
		if v[2] == 0.0:
			return PackedFloat64Array([P.x + v[0], P.y + v[1]])
	v = _floored(S, P, z, way * (float(p.at[0]) + u * float(p.move[0])), float(p.at[1]) + u * float(p.move[1]) - (low * float(cfg().high.lowBh) if ROW.has(n) else 0.0))
	var r: float = float(SimHorde.data().play.crowdBh[0]) * DirBands.BH
	if v[0] * v[0] + v[1] * v[1] < r * r:
		v[0] = (1.0 if v[0] > 0.0 else -1.0) * sqrt(maxf(0.0, r * r - v[1] * v[1]))
	return PackedFloat64Array([P.x + v[0], P.y + v[1]])


## ... in the middle of its movement, on the side that's ahead now.
static func _rests(S: SimState, P, n: int, k: int) -> PackedFloat64Array:
	if _m == null:
		return at(S, P, n, 0.0, k, _g(P, W_AHEAD))
	var key: Array = [n, _lower(S, P, k), S.fighters[k].z]   # (all that one enemy's place differs by from another's)
	if not _m.has(key):
		_m[key] = at(S, P, n, 0.0, k, _g(P, W_AHEAD))
	return _m[key]


## What the picture is sure to show round player P: a box, in body heights to either side, up and down. Narrower while the players are apart.
static func box(P) -> Dictionary:
	return cfg().seen["apart" if _g(P, W_APART) == 1 else "near"]


## Whether player P and the others are apart: from apartBh on, until they're nearer than togetherBh. One who's down still counts (the picture is shared with them); one who has left doesn't.
static func _apart(S: SimState, P, s: int) -> void:
	var d: float = 0.0
	for q in range(SimHorde.seats):
		if q != s and not S.fighters[q].out:
			d = maxf(d, DirBands.dist(P, S.fighters[q]) / DirBands.BH)
	var v: int = 1 if d >= float(cfg().seen["togetherBh" if _g(P, W_APART) == 1 else "apartBh"]) else 0
	if v != _g(P, W_APART):
		_s(P, W_APART, v)


## Whether post n lies outside that box: who holds it has to step in to strike.
static func _outside(S: SimState, P, n: int, k: int) -> bool:
	var v: PackedFloat64Array = _rests(S, P, n, k)
	return _past(P, v[0] - P.x, v[1] - P.y)


static func _past(P, x: float, y: float) -> bool:
	var c: Dictionary = box(P)
	return absf(x) > float(c.asideBh) * DirBands.BH or y > float(c.upBh) * DirBands.BH or y < -float(c.downBh) * DirBands.BH


## Place v drawn in along its own line towards P to insideBh inside the box, and over the ground there.
static func _within(S: SimState, P, v: PackedFloat64Array, z: float) -> PackedFloat64Array:
	var c: Dictionary = box(P)
	var m: float = float(cfg().stepIn.insideBh)
	var x: float = v[0] - P.x
	var y: float = v[1] - P.y
	var part: float = minf(1.0, (float(c.asideBh) - m) * DirBands.BH / maxf(1.0, absf(x)))
	part = minf(part, (float(c.upBh if y > 0.0 else c.downBh) - m) * DirBands.BH / maxf(1.0, absf(y)))
	var gx: float = SimWrap.wrap(P.x + x * part)
	return PackedFloat64Array([P.x + x * part, maxf(P.y + y * part, maxf(WorldTerrain.groundY(S, gx, z), WorldWater.surfaceAt(S, gx)))])


## The top of the house the player is by (DirHorde._roofTop).
static func _roof(S: SimState, P) -> float:
	if _m == null:
		return DirHorde._roofTop(S, P)
	if not _m.has("roof"):
		_m.roof = DirHorde._roofTop(S, P)
	return _m.roof


## A place x across and y up from P, in body heights: [x, y, by how much it had to be lifted], in units.
static func _floored(S: SimState, P, z: float, x: float, y: float) -> PackedFloat64Array:
	var dx: float = x * DirBands.BH
	var to: float = y * DirBands.BH
	if to < 0.0 and DirHorde.roofOn() and DirHorde._tg(P, DirHorde.T_RNEAR) != 0:
		to = minf(0.0, maxf(to, _roof(S, P) + float(DirHorde._rc().fold.floorBh) * DirBands.BH - P.y))
	var gx: float = SimWrap.wrap(P.x + dx)
	to = maxf(to, maxf(WorldTerrain.groundY(S, gx, z), WorldWater.surfaceAt(S, gx)) - P.y)
	return PackedFloat64Array([dx, to, to - y * DirBands.BH])


## Whether enemy k can hold post n now: no building there; nobody above a player who's high up, or for one who leans down over a town; and below only with air under the player (airBh over the ground or
## the water, roofBh over a house). A post outside the picture is shut too when a building stands where its step in would end.
static func _open(S: SimState, P, n: int, k: int) -> bool:
	return n >= 0 and _clear(S, P, n, k) and not _few(S, P, n, k)


## ... the one rule of these that isn't about the place: nobody hangs back outside the picture while fewer than stepIn.fromPack enemies are on the player.
static func _few(S: SimState, P, n: int, k: int) -> bool:
	return _outside(S, P, n, k) and _pack(S, S.fighters.find(P)).size() < int(cfg().stepIn.fromPack) and skipForTests != "back"


static func _clear(S: SimState, P, n: int, k: int) -> bool:
	if _m == null:
		return _free(S, P, n, k)
	var key: Array = [n + POSTS.size(), _lower(S, P, k), S.fighters[k].z]
	if not _m.has(key):
		_m[key] = _free(S, P, n, k)
	return _m[key]


static func _free(S: SimState, P, n: int, k: int) -> bool:
	var p: Dictionary = cfg().posts[POSTS[n]]
	if bool(p.get("notHigh", false)) and (_g(P, W_HIGH) == 1 or _lower(S, P, k) > 0.0):
		return false
	if p.has("airBh"):
		if DirFinish.over(S, P) < float(p.airBh) * DirBands.BH:
			return false
		if DirHorde.roofOn() and DirHorde._tg(P, DirHorde.T_RNEAR) != 0 and P.y - _roof(S, P) < float(p.roofBh) * DirBands.BH:
			return false
	var w: PackedFloat64Array = _rests(S, P, n, k)
	var z: float = S.fighters[k].z
	if not DirHorde._placeOpen(S, SimWrap.wrap(w[0]), w[1], z):
		return false
	if not _outside(S, P, n, k):
		return true
	w = _within(S, P, w, z)
	return w[1] - P.y <= float(box(P).upBh) * DirBands.BH and DirHorde._placeOpen(S, SimWrap.wrap(w[0]), w[1], z)   # (nor where the ground there is higher than the picture shows)


# ---- who attacks ----

## Enemy f may be chosen to swing at P now: rested by the tick its warning would start (or with no more than early ticks of its rest left then), its opening over by then, where P can see it, P free to move by
## then, and not held back by the rear third's gap.
static func _may(S: SimState, f, P, early: int = 0) -> bool:
	var start: int = S.tick + lead()
	if P.out or P.hd.phase != 2 or _g(f, W_START) != 0 or start + early < f.hd.ready or start < _g(P, W_FORM) - 1:
		return false
	if f.hd.phase != 2 and not (f.hd.phase == 4 and f.hd.t < start):
		return false
	if not _seen(f, P) or _sided(f, P, start) or not _from(S, f, P, start):
		return false
	return not (_rear(f, P) and start < P.hd.ready and skipForTests != "gap")


## Whether another swing at P starts within sameSide.ticks of start from the same side as f is on: less than sameSide.deg between the two, seen from P. Two such would look like one.
static func _sided(f, P, start: int) -> bool:
	var c: Dictionary = cfg().sameSide
	if skipForTests == "side":
		return false
	var x: float = SimWrap.sdx(P.x, f.x)
	var y: float = f.y - P.y
	var near: float = SimDetMath.cos(float(c.deg) * SimMathx.PI / 180.0)
	for n in range(RING):
		var at_: int = _g(P, W_RING + n * 3)
		if at_ == 0 or absi(start - (at_ - 1)) >= int(c.ticks):
			continue
		var ox: float = float(_g(P, W_RING + n * 3 + 1))
		var oy: float = float(_g(P, W_RING + n * 3 + 2))
		if x * ox + y * oy > near * SimDetMath.hypot(x, y) * SimDetMath.hypot(ox, oy):
			return true
	return false


## Whether f is where P can see it, now and, as the two are moving, when its warning would start.
static func _seen(f, P) -> bool:
	return _inBox(f, P, 0.0) and _inBox(f, P, float(lead()) * SimConst.DT)


## ... that many seconds from now.
static func _inBox(f, P, n: float) -> bool:
	return not _past(P, SimWrap.sdx(P.x, f.x) + (f.vx - P.vx) * n, f.y - P.y + (f.vy - P.vy) * n)


## From P's rear third, however far back: it comes in along that line, so a blow begun there would land there (DirHorde.inRear asks only within play.rear.bh, where the blow lands).
static func _rear(f, P) -> bool:
	if not DirHorde.rearOn():
		return false
	var beh: float = SimWrap.sdx(f.x, P.x) * float(P.face)
	var dy: float = P.y - f.y
	var c: float = SimDetMath.cos(float(DirHorde._rearCfg().coneDeg) * SimMathx.PI / 180.0)
	return beh > 0.0 and beh * beh >= c * c * (beh * beh + dy * dy)


## P has struck one enemy twice running, and no cut-in came too short a while ago.
static func _cutDue(S: SimState, P) -> bool:
	var c: Dictionary = cfg().cutIn
	return bool(c.enabled) and _g(P, W_SN) >= int(c.strikes) and S.tick - (_g(P, W_ST) - 1) <= int(c.withinTicks) and S.tick >= _g(P, W_CUT) - 1


## The choice for player s, on one tick: one enemy at the most is chosen (any: between the regular ticks only one who cuts in). The three best candidates go to the feed.
static func _pick(S: SimState, P, s: int, any: bool) -> void:
	var c: Dictionary = cfg().score
	var cut: bool = _cutDue(S, P)
	var list: Array = []   # [score, slot, how, whether it's one who cuts in]
	for k in _pack(S, s):
		var f = S.fighters[k]
		var cuts: bool = cut and k != _g(P, W_SB) - 1 and POSTS[maxi(0, post(S, k))] != "close"   # (one who would cut in may leave the last part of its rest out: cutIn.restMul)
		if not (any or cuts) or not _may(S, f, P, int(float(f.hd.ready - (_g(f, W_SINCE) - 1)) * (1.0 - float(cfg().cutIn.restMul))) if cuts else 0):
			continue
		var waited: int = S.tick - (_g(f, W_SINCE) - 1)
		var v: int = int(c.single) + waited / int(c.waitPer) + _draw(S, "swarm.pick", int(c.chance) + 1, k)
		if _g(P, W_LAST) == k + 1:
			v -= int(c.again)
		var how: int = 1
		if waited >= int(_lv(cfg().waitTicks)) and skipForTests != "wait":
			v += 1000   # past the bar: the longest first (they come in that order), whatever else there is
			how = 2
		elif _g(f, W_COMES) == s + 1:
			v += int(c.payback)
			how = 4
		elif cuts:
			v += int(c.cutIn)
			how = 3
		list.append([v, k, how, cuts])
	if list.is_empty():
		return
	list.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and _older(S, a[1], b[1])))
	var told: PackedStringArray = []
	for e in list.slice(0, 3):
		told.append(HOW[e[2]] + " " + String(S.fighters[e[1]].keys) + " " + str(e[0]))
	SimEvents.feed(S, P.name + " SWARM", "|".join(told))
	if list[0][3]:   # (whatever else speaks for it: one pair of blows brings one)
		_s(P, W_SN, 0)
		var r: Array = cfg().cutIn.restTicks
		_s(P, W_CUT, S.tick + int(r[0]) + _draw(S, "swarm.cut", int(r[1]) - int(r[0]) + 1, s) + 1)
	_decide(S, S.fighters[list[0][1]], P, list[0][2], list[0][3])


## It's decided: enemy f swings at P. Its warning starts play.leadTicks from now; its blow lands when the warning is over, or when it can be there if that's later, or play.spacingTicks after the last one due at
## this player.
static func _decide(S: SimState, f, P, how: int, cuts: bool = false) -> void:
	var start: int = S.tick + lead()
	var rear: bool = _rear(f, P)
	var w: int = warning(S, f.hd.kind, rear) if skipForTests != "warning" else 10
	var due: int = start + maxi(w, _way(S, f, P) if skipForTests != "warning" else 0)
	if skipForTests != "space":
		due = maxi(due, P.hd.due + int(SimHorde.data().play.spacingTicks))
	P.hd.due = due
	if rear:
		P.hd.ready = due + DirHorde.rearGap() - int(DirHorde._rearCfg().windupTicks)   # (as DirHorde has it: _strike reads from it that this blow was warned)
	_s(P, W_LAST, S.fighters.find(f) + 1)
	var n: int = W_RING + _g(P, W_RN) % RING * 3
	_s(P, n, start + 1)
	_s(P, n + 1, int(round(SimWrap.sdx(P.x, f.x))))
	_s(P, n + 2, int(round(f.y - P.y)))
	_s(P, W_RN, (_g(P, W_RN) + 1) % RING)
	_s(f, W_START, start + 1)
	_s(f, W_LAND, due)
	_s(f, W_TO, S.fighters.find(P) + 1)
	_s(f, W_REAR, 1 if rear else 0)
	_s(f, W_HOW, how)
	_s(f, W_CUTS, 1 if cuts else 0)


## Enemy f's warning would show now, and the two have moved since the choice, or P has turned: its place is asked again (docs/design/swarm.md section 3, "No blow from nowhere"). In P's rear third by now,
## it's marked and shown for as long as any blow from there, and takes the turn from behind; false when that turn isn't free, and it stays at its post, as one held back there does. Out of it by now, it's an
## ordinary swing, and the turn is there again. One who gets behind P after this is left as it is.
static func _sideAgain(S: SimState, f, P) -> bool:
	var rear: bool = _rear(f, P)
	if rear == (_g(f, W_REAR) == 1) or skipForTests == "label":
		return true
	if rear and S.tick < P.hd.ready and skipForTests != "gap":
		return false
	var due: int = S.tick + (maxi(warning(S, f.hd.kind, rear), _way(S, f, P)) if skipForTests != "warning" else 10)
	if skipForTests != "space":
		due = _spaced(S, f, P, due)
	_s(f, W_REAR, 1 if rear else 0)
	_s(f, W_LAND, due)
	P.hd.due = maxi(P.hd.due, due)
	P.hd.ready = due + DirHorde.rearGap() - int(DirHorde._rearCfg().windupTicks) if rear else mini(P.hd.ready, S.tick)   # (as in _decide)
	return true


## The first tick from `due` on that is play.spacingTicks or more from every blow another enemy has due at P, before it or after.
static func _spaced(S: SimState, f, P, due: int) -> int:
	var space: int = int(SimHorde.data().play.spacingTicks)
	var p: int = S.fighters.find(P)
	var ats: Array = []
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var b = S.fighters[k]
		if b == f or b.out:
			continue
		if b.hd.phase == 3 and S.horde.mark[k] == p:
			ats.append(b.hd.at)
		elif _g(b, W_START) != 0 and _g(b, W_TO) == p + 1:
			ats.append(_g(b, W_LAND))
	ats.sort()
	for at_ in ats:
		if absi(at_ - due) < space:
			due = at_ + space
	return due


## Its warning starts.
static func _start(S: SimState, f, P) -> void:
	f.hd.phase = 3
	f.hd.ln = -1
	f.hd.at = _g(f, W_LAND)
	for w in [W_GO, W_STEP, W_BACK]:   # (one that stepped in stays where it is, W_THERE, and the next may set off)
		_s(f, w, 0)
	var owed: int = _g(f, W_COMES)
	_s(f, W_COMES, -owed if owed == _g(f, W_TO) else maxi(0, owed))   # (a swing at the other player pays nothing back)
	DirPileChase.swings(f)
	SimFx.cue(S, f, "horde_wind", String(P.keys), "behind" if _g(f, W_REAR) == 1 else "")
	S.out.fx[S.out.fx.size() - 1].cause = HOW[_g(f, W_HOW)]   # (view fields: why, and for how many ticks it's shown)
	S.out.fx[S.out.fx.size() - 1].n = f.hd.at - S.tick


# ---- how it flies ----

## Enemy f's stick on one tick, in the fight (phase 2) or winding up (phase 3), in place of the circle. i.dash is set by the caller.
static func play(S: SimState, f, P, i: SimIntent) -> void:
	if DirSwarmFour.leaving(f):
		DirSwarmFour.fly(S, f, P, i)
		return
	if f.hd.phase == 3 and _in(S, f, P, i):
		return
	var k: int = S.fighters.find(f)
	var n: int = post(S, k)
	if n < 0:
		return
	var u: float = SimDetMath.sin(2.0 * SimMathx.PI * (float(S.tick % maxi(1, _g(f, W_MOVE))) / float(maxi(1, _g(f, W_MOVE))) + float(_g(f, W_PHASE)) / 64.0))
	_m = {} if skipForTests != "kept" else null
	var to: PackedFloat64Array = at(S, P, n, u, k, _g(f, W_SIDE))
	_m = null
	if _g(f, W_STEP) != 0 or _g(f, W_THERE) == 1:
		to = _within(S, P, to, f.z)   # (along its own line, to just inside the picture)
	var by: Array = DirHorde._wayRound(P, f, SimWrap.wrap(to[0]), to[1])
	var cx: float = SimWrap.sdx(f.x, float(by[0]))
	var cy: float = float(by[1]) - f.y
	var d: float = SimDetMath.hypot(cx, cy)
	var sm: float = float(SimHorde.packCfg(f.hd.kind).speedMul)
	var push: float = DirHorde.circlePush(f, P, sm)   # (full past play.farBh of its player, as the circle's was)
	if push <= sm:
		push = sm * clampf(d / (float(cfg().easeBh) * DirBands.BH), 0.0, 1.0)
	if d > 1.0:
		i.mx = cx / d * push
		i.my = cy / d * push
	DirWalls.steer(S, f, i, absf(cx))


## The ticks enemy f needs from where it is to beside P: the way at its own pace (its kind's speedMul, as it always stepped in), and easeTicks to gather speed and ease off.
static func _way(S: SimState, f, P) -> int:
	return _ticks(S, f, maxf(0.0, DirBands.dist(f, P) - float(cfg().comeIn.besideBh) * DirBands.BH))


## ... and for a way of that many units.
static func _ticks(S: SimState, f, far: float) -> int:
	var v: float = SimFighter.flightSpeed(S, f, true) * SimConst.DT * float(SimHorde.packCfg(f.hd.kind).speedMul)
	return int(ceil(far / maxf(1.0, v))) + int(cfg().comeIn.easeTicks)


## The way in: one clean line to beside its player, on the side it comes from (above, below or level), begun so late that it arrives as its blow lands. False while it isn't time yet: it shows its swing at
## its post. At its own pace, so it flies and never kicks off.
static func _in(S: SimState, f, P, i: SimIntent) -> bool:
	if _g(f, W_GO) == 0:
		if f.hd.at - S.tick > _way(S, f, P):
			return false
		_s(f, W_GO, 1)
	var ax: float = SimWrap.sdx(P.x, f.x)
	var ay: float = f.y - P.y
	var d: float = SimDetMath.hypot(ax, ay)
	var stop: float = float(cfg().comeIn.besideBh) * DirBands.BH
	var tx: float = ax / d * stop if d > 1.0 else P.face * stop
	var ty: float = ay / d * stop if d > 1.0 else 0.0
	ty = maxf(ty, WorldTerrain.groundY(S, SimWrap.wrap(P.x + tx), f.z) - P.y)
	if S.wallsOn and not DirHorde._placeOpen(S, SimWrap.wrap(P.x + tx), P.y + ty, f.z) and DirHorde._placeOpen(S, P.x, P.y + stop, f.z):
		tx = 0.0   # (a building stands there: over the player)
		ty = stop
	var q: float = 1.0 - SimDetMath.pow(COAST, SimConst.DT)
	var coast: float = SimConst.DT * (1.0 - q) / q   # a speed let go carries it on for this many seconds' worth
	var ex: float = tx - ax - (f.vx - P.vx) * coast
	var ey: float = ty - ay - (f.vy - P.vy) * coast
	var e: float = SimDetMath.hypot(ex, ey)
	if e > 1.0:
		var g: float = minf(float(SimHorde.packCfg(f.hd.kind).speedMul), e / maxf(1.0, SimFighter.flightSpeed(S, f, true) * SimConst.DT))
		i.mx = ex / e * g
		i.my = ey / e * g
	DirWalls.steer(S, f, i, absf(SimWrap.sdx(f.x, P.x)))
	return true
