class_name DirThrower
extends RefCounted
## The computer thrower (docs/design/the-skid.md section 5, step 1; docs/combat/pending/thrower/README.md). A match whose setup says "thrower" has player two throw player one along the ground, again and
## again, each time on a fair line, and leaves player one only LT. It presses what a player would: the right stick toward, held to the top and let go. Between throws the ring turns round the player to a line
## that runs clear (World's own test for a first fight), wounds and energy are as at the start, and nobody's power grows.
## setup.thrower: true, or {"tap": true} for a thrower who also taps X after each throw (or {"chase": true}, who follows a take-off too: DirThrowerChase); then player one has guard and dodge too, from the tick they have control until the stick goes over again (the-skid.md, step 1). Numbers: data/director/thrower.json. A match not set up for it holds one empty slot read a tick and is the same to the bit.

const DATA := "res://data/director/thrower.json"
const BH := 75.0

# On player two, past the throw's own slots (DirHorde.T_US and T_TL); sized only in a match set up for it.
const P_AT: int = 84     # what it's doing, plus 1 (READY and on); 0 in every other match
const P_T: int = 85      # the tick that began, plus 1
const P_K: int = 86      # READY: ticks both have been free and up. PICK: the next bearing. HOLD: ticks at the top. GONE: 1 once they're thrown, 2 once it gives chase
const P_BEST: int = 87   # PICK: the best bearing so far, plus 1
const P_RUN: int = 88    # ... and how far it runs clear, whole units
const P_TAP: int = 89    # 1: X is tapped after each throw
const P_N: int = 90      # throws that landed so far
const P_MISS: int = 91   # let go, and nobody was sent
const P_COL: int = 92    # PICK: how far along that bearing it has read, in columns
const P_X: int = 93      # COME: where the player stood as the line was picked, whole units plus 1
const P_TURN: int = 94   # the ring's turn still to ask for, in tenths of a degree, plus 10000; 0 none
const P_ANS: int = 95    # tap on: 1 while player one's guard and dodge are theirs

const READY: int = 0
const PICK: int = 1
const COME: int = 2
const HOLD: int = 3
const GONE: int = 4
const MOVE: int = 5

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(DATA, FileAccess.READ)
		var j = JSON.parse_string(f.get_as_text()) if f != null else null
		if j is Dictionary and j.get("schema", "") == "director.thrower/1":
			_data = j
		else:
			push_error("DirThrower: %s is missing or not a thrower's" % DATA)
	return _data


## Can this build play it: the right stick's strikes and the throw along the ground are on (data/director/stick.json).
static func ready() -> bool:
	return DirStick.on() and (DirStick.throwForce == 1 if DirStick.throwForce >= 0 else bool(DirStick.cfg().get("fullSend", {}).get("groundThrow", {}).get("enabled", false)))


## The whole setup for one: the folded range by World's first-fight start, both at the data's tier, no entrance (so nobody lands a crater on the line). {} when that planet has no such start, World's starts
## are off (data/biomes/starts.json), or this build has no throw: a host then offers nothing.
## `chase`: the second round against a thrower that comes after a take-off too (DirThrowerChase), with the skid's take-off and stamina on for the match.
static func setupFor(planet: int, tap: bool = false, chase: bool = false) -> Dictionary:
	if not ready():
		return {}
	var su: Dictionary = {"planet": planet, "planetGen": 3, "planetSize": "medium", "touch": 3, "horde": false, "intro": false, "v2": [true, true], "startTier": int(data().get("tier", 3))}
	var st: Dictionary = WorldStarts.baked(su)
	if st.is_empty():
		return {}
	su["arena"] = st.arena
	su["thrower"] = {"tap": tap or chase, "chase": chase} if chase else {"tap": tap}
	if chase:
		su["takeOff"] = true
		su["stamina"] = true
	su["skid"] = true   # the skid's ways out, for this match alone (Simulation's data/fight/skid.json stays off); a build without them reads nothing
	return su


static func _g(f, k: int) -> int:
	return DirHorde._tg(f, k)


static func _s(f, k: int, v: int) -> void:
	DirHorde._ts(f, k, v)


static func on(S: SimState) -> bool:
	return _who(S) != null


## Who throws: the one in the match's list who carries the mark (P_AT). Nobody in any other match.
static func _who(S: SimState):
	if S.fighters.size() == 2:   # (one against one only; a Pile-On is turned away before its list is read)
		for f in S.fighters:
			if _g(f, P_AT) != 0:
				return f
	return null


## The other one in the match's list.
static func _other(S: SimState, f):
	for o in S.fighters:
		if o != f:
			return o
	return null


## The match is made: a setup that asks for it turns it on. One against one only.
static func setup(S: SimState, su: Dictionary) -> void:
	var t = su.get("thrower", false)
	if not (t is Dictionary or t == true) or S.hordeOn or S.stage != null or S.fighters.size() != 2 or data().is_empty():
		return
	var A = S.fighters.back()   # the last in the list throws, at the other
	for f in S.fighters:
		f.ai = null
	var V = _other(S, A)   # World's fair ground lies ahead of where player one starts, beyond the rival: so the thrower takes that place, and the player the rival's
	var at: Array = [V.x, V.y, V.face]
	V.x = A.x; V.y = A.y; V.face = A.face
	A.x = at[0]; A.y = at[1]; A.face = at[2]
	_s(A, P_ANS, 0)   # (the last slot: the block is sized once)
	_s(A, P_AT, READY + 1)
	_s(A, P_T, 1)
	var follows: bool = t is Dictionary and t.get("chase", false) == true
	_s(A, P_TAP, 1 if follows or (t is Dictionary and t.get("tap", false) == true) else 0)
	if follows:
		DirThrowerChase.setup(A)


## One fighter's input this tick (SimControl.control): player one's is cut down to LT, player two's is written here.
static func input(S: SimState, f, i: SimIntent) -> void:
	var A = _who(S)
	if A == null:
		return
	if f == A:
		_thrower(S, A, _other(S, A), i)
	else:
		_only(S, f, A, i)


## Only LT. On the feet it is no stance either: a held LT there would slip the throw it's waiting for. They stay down on the ground (a fighter left alone drifts up off it), and one who ended in the water,
## or where no line runs clear, is flown back the way they came: no throw goes along the ground from there.
static func _only(S: SimState, f, A, i: SimIntent) -> void:
	var lt: bool = (i.stanceMask & SimBrake.BIT) != 0
	var ans: Array = [i.guard, i.guardPress, i.dodge, i.mx, i.my] if _g(A, P_TAP) == 1 and _answers(S, f, A) else []
	var fly: Array = [i.mx, i.my, i.sprint, i.dash]
	var kept: Array = []
	for k in _ltFields(i):
		kept.append(i.get(k))
	SimIntent.clearIntent(i)
	for k in range(kept.size()):
		i.set(_fields[k], kept[k])
	if f.state == "launched":
		i.stanceMask = SimBrake.BIT if lt else 0
		if DirThrowerChase.on(A):   # the take-off is LT let go with the stick up
			i.mx = fly[0]
			i.my = fly[1]
	elif DirThrowerChase.away(A, f, _g(A, P_AT) == GONE + 1):   # taken off: they fly while it's after them
		i.mx = fly[0]
		i.my = fly[1]
		i.sprint = fly[2]
		i.dash = fly[3]
	elif f.state == "free":
		var back: float = 1.0 if SimWrap.sdx(f.x, A.x) >= 0.0 else -1.0
		var wet: bool = _g(A, P_AT) == MOVE + 1 or WorldTerrain.seaAt(S, f.x) or WorldTerrain.seaAt(S, f.x - back * float(data().shoreBh) * BH)
		var on_: bool = not wet and _g(A, P_AT) == COME + 1 and not _stepped(S, A, f) and _g(A, P_TURN) == 0 and not (S.swing != null and S.swing.active)
		i.mx = back if wet else (-back if on_ else 0.0)
		i.my = 0.0 if wet or on_ else -1.0
		if i.my < 0.0 and DirThrowerChase.on(A) and f.y - WorldTerrain.groundY(S, f.x, f.z) > 10.0 * BH:   # a flight away can end high up: down in a hurry
			i.sprint = true
			i.dash = true
	if not ans.is_empty():
		i.guard = ans[0]
		i.guardPress = ans[1]
		i.dodge = ans[2]
		if i.dodge:   # the way they dodge
			i.mx = ans[3]
			i.my = ans[4]


## Round two (tap on): guard and dodge are the player's from the tick they have control after a throw until the next one starts, so the X that comes as they stand has an answer. Not while they're sent or caught out of a skid,
## nor from the stick going over to the send; and a blow that sends them again takes both away until they're up from that.
static func _answers(S: SimState, f, A) -> bool:
	var at: int = _g(A, P_AT) - 1
	var over: bool = at == HOLD and _g(A, P_T) != S.tick + 1   # (on the tick the hold is settled the stick hasn't moved yet, whichever of the two is read first)
	if f.state == "launched" or over or (at == GONE and _g(A, P_K) == 0) or _g(A, P_N) == 0:
		_s(A, P_ANS, 0)
	elif _up(S, f):
		_s(A, P_ANS, 1)
	return _g(A, P_ANS) == 1


static var _fields: Array = []

## Has the player gone the few steps along the new line that clear the heap the last skid ended in? (Thrown from behind it, half the bodies leave the ground on it.)
static func _stepped(S: SimState, A, V) -> bool:
	return absf(SimWrap.sdx(float(_g(A, P_X) - 1), V.x)) >= float(data().stepBh) * BH


## The record's own fields for LT: Controls' two for the skid (docs/sim/pending/skid-ways/CONTRACT.md) as soon as the record has them, and the one it has today.
static func _ltFields(i: SimIntent) -> Array:
	if _fields.is_empty():
		for k in ["dodgeHeld", "brakeHeld", "brakeLetGo"]:
			if k in i:
				_fields.append(k)
	return _fields


static func _go(S: SimState, A, to: int) -> void:
	_s(A, P_AT, to + 1)
	_s(A, P_T, S.tick + 1)
	_s(A, P_K, 0)


static func _low(S: SimState, f) -> bool:
	return f.y - WorldTerrain.groundY(S, f.x, f.z) < 0.5 * BH


static func _up(S: SimState, f) -> bool:
	return f.state == "free" and f.stunTicks == 0 and DirBrawl.exOf(S) == null


static func _thrower(S: SimState, A, V, i: SimIntent) -> void:
	SimIntent.clearIntent(i)
	var c: Dictionary = data()
	var way: float = 1.0 if SimWrap.sdx(A.x, V.x) >= 0.0 else -1.0
	var since: int = S.tick + 1 - _g(A, P_T)
	match _g(A, P_AT) - 1:
		READY:
			var k: int = _g(A, P_K) + 1 if _up(S, V) and _up(S, A) and _low(S, V) else 0
			_s(A, P_K, k)
			_steer(S, A, V, way, i)   # (it is on its way back before the player is up)
			if k >= int(c.readyTicks) and not (S.swing != null and S.swing.active):
				_fresh(S)
				_s(A, P_BEST, 0)
				_s(A, P_RUN, -1)
				_s(A, P_COL, 0)
				_go(S, A, PICK)
		PICK:
			_steer(S, A, V, way, i)
			_pick(S, A, V, way)
		MOVE:
			_steer(S, A, V, way, i)
			if since >= int(c.moveTicks):
				_go(S, A, READY)
		COME:
			var there: bool = _steer(S, A, V, way, i)
			var turn: int = _g(A, P_TURN)
			if turn != 0 and there and not S.swing.active:
				if SimSwing.ask(S, {"deg": float(turn - 10000) / 10.0, "cause": "launch", "pivotX": V.x}) or since >= int(c.comeTicks):
					_s(A, P_TURN, 0)
				return
			var still: bool = there and turn == 0 and not (S.swing != null and S.swing.active) and _up(S, V) and _up(S, A) and _stepped(S, A, V) and _low(S, V)
			_s(A, P_K, _g(A, P_K) + 1 if still else 0)
			if _g(A, P_K) >= int(c.settleTicks) or (since >= int(c.comeTicks) and _up(S, V) and _up(S, A)):
				_go(S, A, HOLD)
		HOLD:
			var held: int = since - 1   # (the tick that began the hold was the last one's)
			i.rsLevel = int(DirStick._reader().level_at(held))
			var at: bool = DirStick._atTop(A, i.rsLevel)   # the staged hold's last stage, or the plain ladder's
			if at:
				_s(A, P_K, _g(A, P_K) + 1)
			var go: bool = (_g(A, P_K) >= int(c.topTicks) and DirBrawl.exOf(S) != null) or _g(A, P_K) >= int(c.waitTicks) or held >= 300   # (at the top, and there: its lunge is slower over a rise)
			i.rsDir = SimStrikeRead.RIGHT if way > 0.0 else SimStrikeRead.LEFT
			i.rsStart = held == 0
			i.rsHeld = not go
			i.rsRelease = go
			if go:
				_go(S, A, GONE)
		GONE:
			if V.state == "launched":
				if _g(A, P_K) == 0:
					_s(A, P_K, 1)
					_s(A, P_N, _g(A, P_N) + 1)
				if _g(A, P_TAP) == 1 and _g(A, P_K) == 1 and since % int(c.tapEvery) == 0:   # X, tapped until it takes, and then left alone
					i.light = true
				if DirChase.chasing(A):
					_s(A, P_K, 2)
			elif _g(A, P_K) != 0:
				if not DirThrowerChase.follow(S, A, V, i):
					_go(S, A, READY)
			elif since >= int(c.missTicks):
				_s(A, P_MISS, _g(A, P_MISS) + 1)
				_go(S, A, READY)
	A.ki = 100.0


## Wounds, health and energy as they were at the start, for both; and the power that would raise a tier goes back to its tier's first step.
static func _fresh(S: SimState) -> void:
	for f in S.fighters:
		for r in range(4):
			f.wear[r] = 0
		SimWounds.updateStages(S, f)
		f.hp = f.maxhp
		DirThrowerChase.fresh(S, f)
		SimBoons._start(S, f, int(data().get("tier", 3)) - 1)   # what a match set up at this tier starts with
		f.ki = 100.0
		for q in range(20):   # ... and every throw goes as far as the first: a send of a kind just used is a shorter one (DirBrawl.freshMul)
			if DirBrawl._lg(f, DirBrawl.LA_FRESH + q) != 0:
				DirBrawl._ls(f, DirBrawl.LA_FRESH + q, 0)


## Fly to the place it throws from: gapBh behind the player on its own side, a little off the ground (a body in the air doesn't slow the ring's turn). True once there.
static func _steer(S: SimState, A, V, way: float, i: SimIntent) -> bool:
	var c: Dictionary = data()
	var to: float = SimWrap.sdx(A.x, V.x) - way * float(c.gapBh) * BH   # how far it has to go, signed
	var ground: float = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, A.x + (3.0 * BH if to > 0.0 else -3.0 * BH), A.z))
	var up: float = ground + float(c.hoverBh) * BH - A.y
	var slack: float = float(c.gapSlackBh) * BH
	if absf(to) > 0.3 * BH:
		i.mx = clampf(to / (4.0 * BH), -1.0, 1.0)
		if absf(to) > 10.0 * BH:   # a long way back: it hurries
			i.sprint = true
			i.dash = true
	i.my = clampf(up / (2.0 * BH), -1.0, 1.0)
	if absf(up) > 10.0 * BH and DirThrowerChase.on(A):   # ... or a long way down, after a chase
		i.sprint = true
		i.dash = true
	return absf(to) <= slack


## The bearings, from the smallest turn up, a few columns of ground a tick (the read is the dear part). The first that runs clear for enoughBh is taken; with none, the longest.
static func _pick(S: SimState, A, V, way: float) -> void:
	var p: Dictionary = data().pick
	var k: int = _g(A, P_K)
	var step: float = float(p.stepDeg)
	var most: int = int(float(p.mostDeg) / step)
	var enough: float = float(p.enoughBh) * BH
	if S.frame != null and k <= 2 * most:
		var fr = S.frame.copy()
		SimSwing._applyTurn(fr, V.x, _turnOf(k, step))
		var from: int = maxi(_g(A, P_COL), int(float(p.fromBh) * BH / 32.0))   # (past the heap at the end of the last trench: a throw comes down over it)
		var to: int = mini(from + int(p.columns), int(ceil(enough / 32.0)))
		var at: int = _clearTo(S, fr, V.x, way, from, to)
		if at == to and to * 32.0 < enough:
			_s(A, P_COL, to)
			return
		var run: float = minf(enough, 32.0 * float(at))
		if run > float(_g(A, P_RUN)):
			run = _built(S, fr, way, run)
		if run > float(_g(A, P_RUN)):
			_s(A, P_RUN, int(run))
			_s(A, P_BEST, k + 1)
		_s(A, P_COL, 0)
		_s(A, P_K, k + 1)
		if run < enough:
			return
	if _g(A, P_RUN) < int(float(p.leastBh) * BH):   # no line worth a throw from here: the player is flown back the way they came, and it looks again
		_go(S, A, MOVE)
		return
	var deg: float = _turnOf(maxi(0, _g(A, P_BEST) - 1), step)
	_s(A, P_TURN, 0 if deg == 0.0 else int(round(deg * 10.0)) + 10000)
	_s(A, P_X, int(round(V.x)) + 1)
	_go(S, A, COME)


static func _turnOf(k: int, step: float) -> float:
	return step * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)


## The first column from `from` on, short of `to`, that a throw from x along this frame's line couldn't pass on a first fight's ground; `to` when it passes them all. World's test (WorldStarts.Job._line, the
## same numbers), on the ground as it is now with its craters and trenches, and water ends it. Read only.
static func _clearTo(S: SimState, fr, x: float, way: float, from: int, to: int) -> int:
	var f: Dictionary = WorldStarts.data().first
	var halfAt: int = int(float(f.halfFromBH) * BH / 32.0)
	var up: float = WorldStarts._tanDeg(float(f.upDeg))
	var v0: float = float(f.throwSpeed)
	var tv: float = float(f.boost)
	var dt: float = SimConst.DT
	var ratio: float = v0 / (sqrt(float(f.throwForce)) * WorldTrench.SPEED_REF)
	var deep0: float = WorldTrench.depth(float(f.throwForce), ratio, String(f.ground))
	var deep1: float = WorldTrench.depth(float(f.throwForce), 0.5 * ratio, String(f.ground))
	var H := PackedFloat64Array()   # from column `from` on
	var x0: float = x + way * 32.0 * float(from)
	for j in range(to - from):
		var i: int = from + j
		_read(S, fr, x0, way, H, j + 6)
		var h0: float = H[j]
		var h1: float = H[j + 1]
		if h1 <= -1.0e8 or (i % 6 == 0 and (H[j + 6] - h0) / 192.0 > up):
			return i
		var v: float = v0 if i < halfAt else 0.5 * v0
		var deep: float = deep0 if i < halfAt else deep1
		var vy: float = (h1 - h0) / 32.0 * v   # World's leave test, then the hop walked as it walks it
		var yb: float = h0 + (vy - 1000.0 * dt) * dt
		var xa: float = v * tv * SimDetMath.pow(0.55, dt) * dt
		var ca: int = j + int(xa / 32.0)
		_read(S, fr, x0, way, H, ca + 1)
		if yb - SimMathx.jlerp(H[ca], H[ca + 1], fposmod(xa, 32.0) / 32.0) <= WorldContact.K_CLEAR:
			continue
		var hx: float = 32.0 * float(j)
		var hy: float = h0
		var vx: float = v * tv
		var drag: float = SimDetMath.pow(WorldContact.K_AIRDRAG, dt)
		for _t in range(WorldContact.STAY_TICKS):
			vy -= 1000.0 * dt * WorldContact.K_GMUL
			vx *= drag
			hx += vx * dt
			hy += vy * dt
			var c: int = int(hx / 32.0)
			_read(S, fr, x0, way, H, c + 1)
			var gap: float = hy - SimMathx.jlerp(H[c], H[c + 1], hx / 32.0 - float(c))
			if gap <= 0.0:
				break
			if gap > deep:
				return i
	return to


## The ground along the line, read as far as step `to`; water is a hole with no floor.
static func _read(S: SimState, fr, x: float, way: float, H: PackedFloat64Array, to: int) -> void:
	while H.size() <= to:
		var h: float = SimField.groundIn(S, fr, SimWrap.wrap(x + way * 32.0 * float(H.size())), false)
		H.append(-1.0e9 if h < 0.0 or WorldField.recordWater(S, SimField.ox, SimField.oy, SimField.oz, h) > 0.0 else h)


## The line's length up to the first standing building within offBh of it.
static func _built(S: SimState, fr, way: float, full: float) -> float:
	var out: float = full
	var off: float = float(data().pick.offBh) * BH
	var kx: float = fr.ty * fr.pz - fr.tz * fr.py
	var ky: float = fr.tz * fr.px - fr.tx * fr.pz
	var kz: float = fr.tx * fr.py - fr.ty * fr.px
	var near: float = 1.0 - (full + off) * (full + off) / (2.0 * SimField.R * SimField.R)   # (no nearer than the cosine of that angle: most of the planet's buildings go on this line)
	var px: float = fr.px
	var py: float = fr.py
	var pz: float = fr.pz
	var B: PackedFloat64Array = S.bDir
	for b in range(B.size() / 3):
		var bx: float = B[b * 3]
		var by: float = B[b * 3 + 1]
		var bz: float = B[b * 3 + 2]
		if bx * px + by * py + bz * pz < near or S.bAlive[b] == 0:
			continue
		var along: float = (bx * fr.tx + by * fr.ty + bz * fr.tz) * way * SimField.R
		if along > -off and along - off < out and absf(bx * kx + by * ky + bz * kz) * SimField.R < off:
			out = maxf(0.0, along - off)
	return out
